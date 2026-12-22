class_name FishingSimulation
extends RefCounted
## The fishing loop (pure logic: no nodes, no rendering). One hook hangs under the water:
##
##   WAITING     the hook hangs at its rest spot; after a random delay the nearest swimming fish is called
##   APPROACHING that fish swims to the hook at top speed (FishSimulation's BITING state)
##   REELING     it is attached to the hook and reeled to the boat; the hook rides on its mouth
##   RECASTING   the fish arrived (FishSimulation.catch_completed); the hook goes back down, then WAITING again
##
## The fish that is caught is a fish that was really swimming in the scene, not a spawned copy.
## If no fish is near enough, or the called fish never reaches the hook, the boat just waits again.

enum Phase { WAITING, APPROACHING, REELING, RECASTING }

## The fish counts as attached to the hook when it is this close (ocean units).
const ATTACH_DISTANCE := 0.12
## Wait before trying again when no fish was in range.
const RETRY_DELAY := 2.0

## Where the hook is drawn: its rest spot while waiting, on the fish's mouth while reeling.
var hook_position := Vector3.ZERO
var phase: Phase = Phase.WAITING

var _settings: FishingSettings
var _rng := RandomNumberGenerator.new()
var _timer: float = 0.0
var _target: int = -1
var _approach_time: float = 0.0
var _recast_from := Vector3.ZERO


func setup(settings: FishingSettings, random_seed: int, rest_hook: Vector3 = Vector3.ZERO) -> void:
	_settings = settings
	_rng.seed = random_seed
	hook_position = rest_hook
	_timer = _next_bite_delay()


func get_phase_name() -> String:
	return Phase.keys()[phase]


## The fish being called to the hook or reeled in, or -1.
func get_target_index() -> int:
	return _target


## Seconds until the next fish is called while WAITING (0 in the other phases).
func get_time_to_next_bite() -> float:
	return maxf(_timer, 0.0) if phase == Phase.WAITING else 0.0


## Skips the rest of the wait: the next step calls a fish. Does nothing outside WAITING.
func bite_now() -> void:
	if phase == Phase.WAITING:
		_timer = 0.0


## Advances the fishing by [param delta] seconds. [param rest_hook] is where the hook hangs
## (the boat moves, so it changes every call). Returns the index of a fish that was attached
## to the hook in this step (and is now being reeled in), otherwise -1. The catch itself counts
## later, when the fish arrives (FishSimulation.catch_completed).
func step(delta: float, fish: FishSimulation, rest_hook: Vector3) -> int:
	fish.hook_position = rest_hook
	var attached := -1
	match phase:
		Phase.WAITING:
			hook_position = rest_hook
			_timer -= delta
			if _timer <= 0.0:
				_call_fish(fish, rest_hook)
		Phase.APPROACHING:
			hook_position = rest_hook
			_approach_time += delta
			if fish.alive[_target] != FishSimulation.SWIMMING or fish.states[_target] != FishSimulation.State.BITING:
				_give_up(fish, false)
			elif fish.positions[_target].distance_to(rest_hook) <= ATTACH_DISTANCE:
				var respawn_min := _settings.respawn_delay_min
				var respawn_max := maxf(_settings.respawn_delay_max, respawn_min)
				fish.begin_catch(_target, _rng.randf_range(respawn_min, respawn_max), _settings.catch_animation_seconds)
				phase = Phase.REELING
				attached = _target
			elif _approach_time >= _settings.approach_timeout:
				_give_up(fish, true)
		Phase.REELING:
			if fish.alive[_target] == FishSimulation.GONE:
				_recast_from = hook_position
				_target = -1
				phase = Phase.RECASTING
				_timer = _settings.recast_delay
			else:
				hook_position = _mouth(fish, _target)
		Phase.RECASTING:
			_timer -= delta
			var progress := 1.0 if _settings.recast_delay <= 0.0 else clampf(1.0 - _timer / _settings.recast_delay, 0.0, 1.0)
			hook_position = _recast_from.lerp(rest_hook, smoothstep(0.0, 1.0, progress))
			if _timer <= 0.0:
				phase = Phase.WAITING
				_timer = _next_bite_delay()
	return attached


func _call_fish(fish: FishSimulation, rest_hook: Vector3) -> void:
	var index := fish.nearest_free_fish(rest_hook, _settings.bite_range)
	if index < 0 or not fish.begin_approach(index):
		_timer = RETRY_DELAY
		return
	_target = index
	_approach_time = 0.0
	phase = Phase.APPROACHING


## The called fish lost interest (timed out) or was taken away: back to waiting for the next bite.
func _give_up(fish: FishSimulation, release: bool) -> void:
	if release:
		fish.end_approach(_target)
	_target = -1
	phase = Phase.WAITING
	_timer = _next_bite_delay()


## Where the hook sits on a fish: its mouth, at the nose.
func _mouth(fish: FishSimulation, index: int) -> Vector3:
	var half_length := fish.species[fish.species_of[index]].body_length * 0.5 * fish.scales[index]
	return fish.positions[index] + fish.orientations[index] * Vector3.FORWARD * half_length


func _next_bite_delay() -> float:
	var shortest := _settings.bite_delay_min
	return _rng.randf_range(shortest, maxf(_settings.bite_delay_max, shortest))
