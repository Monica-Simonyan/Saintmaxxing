extends Node
## Fullscreen choice, saved between runs and restored at launch (Autoload: DisplaySettings).

const SETTINGS_PATH: String = "user://settings.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK and OS.has_feature("pc"):
		_apply(settings.get_value("display", "fullscreen", false))


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func set_fullscreen(on: bool) -> void:
	_apply(on)
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	settings.set_value("display", "fullscreen", on)
	if settings.save(SETTINGS_PATH) != OK:
		push_warning("DisplaySettings: could not save the fullscreen choice.")


func _apply(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
