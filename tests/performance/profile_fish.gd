extends Node
## Optional real-window benchmark. The game runs normally, plus two independent
## fish simulations on the same live height field. Only their CPU steps are timed.

var _waves: WaveController
var _reference := FishSimulation.new()
var _candidate := FishSimulation.new()
var _last_update := 0
var _old_first := {}
var _metrics := {}
var _matched := true


func _ready() -> void:
	SettingsManager.settings_path = "user://profile_fish.cfg"
	SettingsManager.reload()
	var game := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	add_child(game)
	(game.get_node("PerformanceController") as PerformanceController).set_showcase(true)
	var ocean: OceanRoot = game.get_node("World/DioramaPivot/OceanRoot")
	_waves = ocean.get_wave_controller()
	if not _waves.is_fft_active():
		printerr("Fish profiling requires the GPU ocean.")
		get_tree().quit(2)
		return
	var fish: FishManager = ocean.get_node("FishManager")
	var bed: Seabed = ocean.get_node("Seabed")
	var surface := func(point: Vector2) -> float:
		return OceanBounds.SURFACE_HEIGHT + _waves.sample_height_approximate(point)
	for sim: FishSimulation in [_reference, _candidate]:
		sim.setup(fish.species, bed.get_terrain_height, surface, bed.get_obstacles(), bed.get_points_of_interest(), fish.random_seed)
		sim.setup_visitors(fish.visitors, fish.first_visit_seconds, fish.visit_interval_seconds, fish.random_seed)
	process_priority = 30


func _step(sim: FishSimulation) -> int:
	var start := Time.get_ticks_usec()
	if sim == _candidate:
		sim.minimum_surface_y = _waves.minimum_surface_y()
	sim.step(1.0 / 60.0)
	return Time.get_ticks_usec() - start


func _process(_delta: float) -> void:
	var updates := _waves.get_fft().update_count
	var phase := "fft" if _last_update != updates else "between"
	_last_update = updates
	var first: bool = _old_first.get(phase, true)
	_old_first[phase] = not first
	var a := _step(_reference if first else _candidate)
	var b := _step(_candidate if first else _reference)
	_matched = _matched and _reference.positions == _candidate.positions and _reference.velocities == _candidate.velocities \
		and _reference.orientations == _candidate.orientations and _reference.states == _candidate.states \
		and _reference.hard_corrections == _candidate.hard_corrections
	_metrics = {
		"phase": phase, "first_variant": "old" if first else "new", "equivalent": _matched,
		"control_sections": {"fish_step": a if first else b},
		"sections": {"fish_step": b if first else a},
	}


func frame_probe_metrics() -> Dictionary:
	return _metrics
