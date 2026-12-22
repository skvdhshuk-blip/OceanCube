extends Node
## Persistent application preferences (autoload: SettingsManager).
##
## Backed by a ConfigFile at user://settings.cfg (PROJECT_DESIGN.md 26.1).
## Writes are debounced so high-frequency changes (zoom, resizing) do not hit
## the disk every frame. Pending changes are always flushed on exit.
##
## Sections used in Phase 1:
##   window      size:int, position:Vector2i, always_on_top:bool
##   view        rotation:Quaternion, zoom:float (CameraZoom view height)
##   performance low_power:bool
##   debug       overlay_visible:bool

const DEFAULT_SETTINGS_PATH := "user://settings.cfg"
const SAVE_DEBOUNCE_SEC := 0.75

## Overridable so tests never touch the real user settings.
var settings_path: String = DEFAULT_SETTINGS_PATH

var _config := ConfigFile.new()
var _dirty: bool = false
var _save_timer: Timer


func _ready() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DEBOUNCE_SEC
	_save_timer.timeout.connect(flush)
	add_child(_save_timer)
	reload()


## Discards in-memory state and loads [member settings_path] from disk.
func reload() -> void:
	_config.clear()
	var error := _config.load(settings_path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("SettingsManager: could not read %s (error %d); using defaults." % [settings_path, error])
		_config.clear()
	_dirty = false


func has_value(section: String, key: String) -> bool:
	return _config.has_section_key(section, key)


func get_value(section: String, key: String, default_value: Variant = null) -> Variant:
	# ConfigFile treats a null default as "no default" and logs an error for missing keys.
	if not _config.has_section_key(section, key):
		return default_value
	return _config.get_value(section, key)


func set_value(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	_dirty = true
	if _save_timer != null and _save_timer.is_inside_tree():
		_save_timer.start() # Restarting a running one-shot timer re-arms the debounce.


## Writes pending changes to disk immediately.
func flush() -> void:
	if not _dirty:
		return
	var error := _config.save(settings_path)
	if error == OK:
		_dirty = false
	else:
		push_warning("SettingsManager: could not write %s (error %d)." % [settings_path, error])


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()


func _exit_tree() -> void:
	flush()
