class_name UserSettings
extends RefCounted
## The player's choices (language, volumes, fullscreen), kept in one file between runs.

const PATH: String = "user://settings.cfg"


static func read(section: String, key: String, default: Variant) -> Variant:
	var settings := ConfigFile.new()
	if settings.load(PATH) != OK:
		return default
	return settings.get_value(section, key, default)


## Writes one value, keeping the rest of the file. Returns false (after a warning) if it couldn't be saved.
static func write(section: String, key: String, value: Variant) -> bool:
	var settings := ConfigFile.new()
	settings.load(PATH)  # a missing file just starts a new one
	settings.set_value(section, key, value)
	if settings.save(PATH) != OK:
		push_warning("UserSettings: could not save %s/%s to %s." % [section, key, PATH])
		return false
	return true
