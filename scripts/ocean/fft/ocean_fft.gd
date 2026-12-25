class_name OceanFft
extends RefCounted
## Runs the spectrum -> inverse FFT compute pipeline on the main RenderingDevice.
## Pipeline adapted from GodotOceanWaves (c) 2024 Ethan Truong, MIT License
## (shaders/compute/ocean_fft/LICENSE).
##
## Needs a real GPU device: is_supported() is false headless, and the caller then
## keeps the Gerstner waves. Call free_gpu() before dropping the object.

const MAP_SIZE := 256
const GRAVITY := 9.81
const DEPTH := 20.0
const SHADER_DIR := "res://shaders/compute/ocean_fft/"
const NUM_SPECTRA := 4

var height_field := FftHeightField.new()
var displacement_maps := Texture2DArrayRD.new()
var normal_maps := Texture2DArrayRD.new()
var low_power: bool = false
## Simulation updates since setup (diagnostics).
var update_count: int = 0

var _settings: FftOceanSettings
var _device: RenderingDevice
var _rids: Array[RID] = []
var _pipelines: Dictionary = {}
var _sets: Dictionary = {}
var _displacement: RID
var _spectrum_ready: bool = false
var _pending_time: float = 0.0
var _pending_readbacks: int = 0


static func is_supported() -> bool:
	return RenderingServer.get_rendering_device() != null


func setup(settings: FftOceanSettings) -> void:
	_settings = settings
	_device = RenderingServer.get_rendering_device()
	var count := mini(settings.cascades.size(), FftOceanSettings.MAX_CASCADES)
	var layers := maxi(count, 2) # A texture ARRAY needs at least two layers.
	var stages := roundi(log(MAP_SIZE) / log(2.0))
	var storage := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	var readable := storage | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT \
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT

	var spectrum := _make_texture(RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT, storage, layers)
	_displacement = _make_texture(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, readable, layers)
	var normals := _make_texture(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, readable, layers)
	var butterfly := _keep(_device.storage_buffer_create(stages * MAP_SIZE * 16))
	var buffer := _keep(_device.storage_buffer_create(layers * MAP_SIZE * MAP_SIZE * NUM_SPECTRA * 2 * 8))

	var image := RenderingDevice.UNIFORM_TYPE_IMAGE
	var ssbo := RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	_add_pipeline("spectrum_compute", [[[image, spectrum]]])
	_add_pipeline("spectrum_modulate", [[[image, spectrum]], [[ssbo, buffer]]])
	_add_pipeline("fft_butterfly", [[[ssbo, butterfly]]])
	_add_pipeline("fft_compute", [[[ssbo, butterfly], [ssbo, buffer]]])
	_add_pipeline("transpose", [[[ssbo, butterfly], [ssbo, buffer]]])
	_add_pipeline("fft_unpack", [[[image, _displacement], [image, normals]], [[ssbo, buffer]]])

	var list := _device.compute_list_begin()
	_dispatch(list, "fft_butterfly", PackedByteArray(), Vector3i(MAP_SIZE / 128, stages, 1))
	_device.compute_list_end()

	displacement_maps.texture_rd_rid = _displacement
	normal_maps.texture_rd_rid = normals

	apply_settings()


## Re-reads the settings after a live change; the spectrum is rebuilt on the next update().
func apply_settings() -> void:
	_spectrum_ready = false
	var count := mini(_settings.cascades.size(), FftOceanSettings.MAX_CASCADES)
	height_field.map_size = MAP_SIZE
	height_field.layers.resize(count)
	height_field.uv_scales.resize(count)
	height_field.height_scales.resize(count)
	height_field.choppiness = _settings.choppiness
	for i: int in count:
		var cascade := _settings.cascades[i]
		height_field.uv_scales[i] = _settings.meters_per_unit / cascade.tile_length
		height_field.height_scales[i] = cascade.displacement_scale * _settings.height_scale / _settings.meters_per_unit


## Shader vector per cascade: (tiles per unit, metres -> units, normal scale, 0).
func pack_cascades() -> PackedVector4Array:
	var packed := PackedVector4Array()
	packed.resize(FftOceanSettings.MAX_CASCADES)
	for i: int in height_field.layers.size():
		packed[i] = Vector4(
			height_field.uv_scales[i], height_field.height_scales[i], _settings.cascades[i].normal_scale, 0.0,
		)
	return packed


func get_cascade_count() -> int:
	return height_field.layers.size()


## [param time] is the shared simulation clock (seconds, wraps at 1000 s).
func update(time: float, delta: float) -> void:
	_pending_time += delta
	var rate := _settings.low_power_updates_per_second if low_power else _settings.updates_per_second
	# The 0.9 keeps frame-time jitter from skipping a whole frame when the rate matches the frame rate.
	if _spectrum_ready and _pending_time < 0.9 / rate:
		return
	var step := minf(_pending_time, 0.25)
	_pending_time = 0.0
	update_count += 1

	var list := _device.compute_list_begin()
	for i: int in get_cascade_count():
		_update_cascade(list, i, time, step)
	_device.compute_list_end()
	_spectrum_ready = true
	_request_readback()


func free_gpu() -> void:
	displacement_maps.texture_rd_rid = RID()
	normal_maps.texture_rd_rid = RID()
	# Reverse order: uniform sets and pipelines before the resources they use.
	for i: int in range(_rids.size() - 1, -1, -1):
		_device.free_rid(_rids[i])
	_rids.clear()


func _update_cascade(list: int, index: int, time: float, delta: float) -> void:
	var cascade := _settings.cascades[index]
	var groups := Vector3i(MAP_SIZE / 16, MAP_SIZE / 16, 1)
	if not _spectrum_ready:
		var fetch := cascade.fetch_length * 1000.0
		var alpha := 0.076 * pow(cascade.wind_speed * cascade.wind_speed / (fetch * GRAVITY), 0.22)
		var peak := 22.0 * pow(GRAVITY * GRAVITY / (cascade.wind_speed * fetch), 1.0 / 3.0)
		_dispatch(list, "spectrum_compute", _push([
			cascade.spectrum_seed.x, cascade.spectrum_seed.y, cascade.tile_length, cascade.tile_length,
			alpha, peak, cascade.wind_speed, deg_to_rad(cascade.wind_direction), DEPTH,
			cascade.swell, cascade.detail, cascade.spread, index,
		]), groups)
	# The offset keeps cascades from starting in phase.
	_dispatch(list, "spectrum_modulate", _push([
		cascade.tile_length, cascade.tile_length, DEPTH, time * _settings.time_scale + 120.0 + PI * index, index,
	]), groups)
	var layer := _push([index])
	_dispatch(list, "fft_compute", layer, Vector3i(1, MAP_SIZE, NUM_SPECTRA))
	_dispatch(list, "transpose", layer, Vector3i(MAP_SIZE / 32, MAP_SIZE / 32, NUM_SPECTRA))
	_dispatch(list, "fft_compute", layer, Vector3i(1, MAP_SIZE, NUM_SPECTRA))
	var grow := delta * cascade.foam_amount * 7.5
	var decay := delta * maxf(0.5, 10.0 - cascade.foam_amount) * 1.15
	_dispatch(list, "fft_unpack", _push([index, cascade.whitecap, grow, decay]), groups)


## Copies the displacing layers back for the CPU without stalling the GPU.
func _request_readback() -> void:
	if _pending_readbacks > 0:
		return
	for i: int in get_cascade_count():
		if height_field.height_scales[i] <= 0.0:
			continue
		_pending_readbacks += 1
		_device.texture_get_data_async(_displacement, i, _on_layer_read.bind(i))


func _on_layer_read(data: PackedByteArray, index: int) -> void:
	_pending_readbacks -= 1
	if index < height_field.layers.size():
		height_field.layers[index] = data


func _make_texture(format: RenderingDevice.DataFormat, usage: int, layers: int) -> RID:
	var description := RDTextureFormat.new()
	description.format = format
	description.width = MAP_SIZE
	description.height = MAP_SIZE
	description.array_layers = layers
	description.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY
	description.usage_bits = usage
	var texture := _keep(_device.texture_create(description, RDTextureView.new()))
	if usage & RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT:
		_device.texture_clear(texture, Color(0, 0, 0, 0), 0, 1, 0, layers)
	return texture


## [param sets] is one array per descriptor set of [uniform type, RID] pairs, in binding order.
func _add_pipeline(shader_name: String, sets: Array) -> void:
	var file := load(SHADER_DIR + shader_name + ".glsl") as RDShaderFile
	var shader := _keep(_device.shader_create_from_spirv(file.get_spirv()))
	_pipelines[shader_name] = _keep(_device.compute_pipeline_create(shader))
	var created: Array[RID] = []
	for set_index: int in sets.size():
		var uniforms: Array[RDUniform] = []
		for binding: int in sets[set_index].size():
			var uniform := RDUniform.new()
			uniform.uniform_type = sets[set_index][binding][0]
			uniform.binding = binding
			uniform.add_id(sets[set_index][binding][1])
			uniforms.append(uniform)
		created.append(_keep(_device.uniform_set_create(uniforms, shader, set_index)))
	_sets[shader_name] = created


func _dispatch(list: int, shader_name: String, push_constant: PackedByteArray, groups: Vector3i) -> void:
	_device.compute_list_bind_compute_pipeline(list, _pipelines[shader_name])
	var sets: Array[RID] = _sets[shader_name]
	for i: int in sets.size():
		_device.compute_list_bind_uniform_set(list, sets[i], i)
	if not push_constant.is_empty():
		_device.compute_list_set_push_constant(list, push_constant, push_constant.size())
	_device.compute_list_dispatch(list, groups.x, groups.y, groups.z)
	_device.compute_list_add_barrier(list)


## Push constant bytes: ints and floats, 4 bytes each. The size must match the shader block exactly.
func _push(values: Array) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(values.size() * 4)
	for i: int in values.size():
		if typeof(values[i]) == TYPE_INT:
			data.encode_s32(i * 4, values[i])
		else:
			data.encode_float(i * 4, values[i])
	return data


func _keep(rid: RID) -> RID:
	_rids.append(rid)
	return rid

