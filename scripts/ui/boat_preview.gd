class_name BoatPreview
extends SubViewportContainer
## Interactive 3D picture of the boat for the boat panel: the real hull model (BoatModel) on a soft
## patch of water, in its own World3D so it never touches the ocean. Drag rotates, the wheel zooms,
## a double click resets; it turns slowly on its own and bobs a little.
##
## Only the picture: it reads no game state. It renders only while the panel window is visible.

const IDLE_SPIN := 0.35 ## rad/s
const IDLE_RESUME_SEC := 3.0
const DRAG_SENSITIVITY := 0.011
const DEFAULT_YAW := 0.55
const DEFAULT_PITCH := -0.32
const PITCH_LIMITS := Vector2(-0.75, -0.04)
const DEFAULT_DISTANCE := 2.5
const DISTANCE_LIMITS := Vector2(1.6, 4.2)
const WATER_LEVEL := 0.05

var _viewport: SubViewport
var _camera: Camera3D
var _pivot: Node3D
var _hull: Node3D
var _yaw: float = DEFAULT_YAW
var _pitch: float = DEFAULT_PITCH
var _distance: float = DEFAULT_DISTANCE
var _dragging: bool = false
var _idle_timer: float = 0.0
var _time: float = 0.0


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8fb4d4")
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_viewport.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, -0.6, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color("fff1dc")
	_viewport.add_child(sun)

	_viewport.add_child(_build_water())

	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	_hull = BoatModel.create_hull()
	_pivot.add_child(_hull)

	_camera = Camera3D.new()
	_camera.fov = 32.0
	_camera.near = 0.05
	_camera.far = 20.0
	_viewport.add_child(_camera)
	_update_camera()
	gui_input.connect(_on_gui_input)


func reset_view() -> void:
	_yaw = DEFAULT_YAW
	_pitch = DEFAULT_PITCH
	_distance = DEFAULT_DISTANCE
	_idle_timer = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_idle_timer += delta
	if not _dragging and _idle_timer >= IDLE_RESUME_SEC:
		_yaw += IDLE_SPIN * delta
	# A gentle bob and roll so the boat does not look nailed to the picture.
	_hull.position.y = sin(_time * 1.3) * 0.012
	_hull.rotation = Vector3(sin(_time * 0.9) * 0.018, 0.0, sin(_time * 1.1 + 1.0) * 0.022)
	_update_camera()


func _update_camera() -> void:
	var rotation_basis := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var target := Vector3(0.0, 0.17, 0.0)
	_camera.position = target + rotation_basis * Vector3(0.0, 0.0, _distance)
	_camera.look_at(target, Vector3.UP)


func _on_gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				if button.pressed and button.double_click:
					reset_view()
				_dragging = button.pressed
				_idle_timer = 0.0
			MOUSE_BUTTON_WHEEL_UP:
				_distance = clampf(_distance * 0.92, DISTANCE_LIMITS.x, DISTANCE_LIMITS.y)
				_idle_timer = 0.0
			MOUSE_BUTTON_WHEEL_DOWN:
				_distance = clampf(_distance / 0.92, DISTANCE_LIMITS.x, DISTANCE_LIMITS.y)
				_idle_timer = 0.0
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		_yaw -= motion.relative.x * DRAG_SENSITIVITY
		_pitch = clampf(_pitch - motion.relative.y * DRAG_SENSITIVITY, PITCH_LIMITS.x, PITCH_LIMITS.y)
		_idle_timer = 0.0
		accept_event()


## A round patch of water that fades out at the edge (a radial gradient is the alpha).
func _build_water() -> MeshInstance3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color("2a6f93", 0.95), Color("1b5575", 0.75), Color("0b2f48", 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var plane := PlaneMesh.new()
	plane.size = Vector2(2.3, 2.3)
	var instance := MeshInstance3D.new()
	instance.mesh = plane
	instance.material_override = material
	instance.position.y = WATER_LEVEL
	return instance
