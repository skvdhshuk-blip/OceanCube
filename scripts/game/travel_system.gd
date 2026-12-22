class_name TravelSystem
extends Node
## Runs the boat's journey (BoatTravel) every frame, remembers where the boat is between sessions
## and tells the rest of the game when it sails and when it anchors.
##
## Update order: this node (priority 5) -> Boat (10) -> Seabed (12) -> fish (20).

signal departed(destination: Vector2)
signal arrived
signal stopped

const SAVE_SECTION := "game"
const SAVE_KEY := "travel"
## Save the position at most this often while sailing (seconds); the file is only written on flush.
const SAVE_INTERVAL := 2.0

var travel := BoatTravel.new()

var _save_timer: float = 0.0


func setup(settings: BoatSettings) -> void:
	process_priority = 5
	travel.configure(settings)
	_restore()


func _process(delta: float) -> void:
	advance(delta)


## Steps the journey. Public so tests can drive it.
func advance(delta: float) -> void:
	var was_moving := travel.is_moving()
	if travel.step(delta):
		arrived.emit()
		_save()
	elif was_moving and not travel.is_moving() and not travel.has_destination:
		stopped.emit()
		_save()
	if travel.is_moving():
		_save_timer += delta
		if _save_timer >= SAVE_INTERVAL:
			_save_timer = 0.0
			_save()


## Sails to [param world_point] (world XZ, ocean units). Fishing carries on while sailing.
func go_to(world_point: Vector2) -> void:
	travel.set_destination(world_point)
	departed.emit(world_point)
	_save()


## Anchors: the boat brakes and stays where it ends up.
func stop() -> void:
	if travel.has_destination:
		travel.clear_destination()
		_save()


func is_sailing() -> bool:
	return travel.is_moving() or travel.has_destination


func get_position() -> Vector2:
	return travel.position


func _save() -> void:
	SettingsManager.set_value(SAVE_SECTION, SAVE_KEY, {
		"position": travel.position,
		"heading": travel.heading,
		"destination": travel.destination if travel.has_destination else null,
	})


func _restore() -> void:
	var saved: Variant = SettingsManager.get_value(SAVE_SECTION, SAVE_KEY, null)
	if not saved is Dictionary:
		return
	var data: Dictionary = saved
	if data.get("position") is Vector2:
		travel.position = data["position"]
	travel.heading = float(data.get("heading", 0.0))
	# A journey that was under way resumes.
	if data.get("destination") is Vector2:
		travel.set_destination(data["destination"])
