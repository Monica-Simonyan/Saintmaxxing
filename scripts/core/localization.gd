extends Node
## Text lookup for the game's single language (Autoload: Localization).
## Every player-facing string lives in res://locales/en.json under a dotted key.

const LANGUAGE: String = "en"
## Covers the arrows and other symbols the story and dialogue fonts lack.
const SYMBOL_FONT: Font = preload("res://assets/fonts/DejaVuSans.ttf")

var _table: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var resource := load("res://locales/%s.json" % LANGUAGE) as JSON
	if resource == null or not resource.data is Dictionary:
		push_error("Localization: could not load the '%s' table." % LANGUAGE)
	else:
		_table = resource.data
	var story_font: Font = GameState.STORY_FONT
	story_font.fallbacks = [SYMBOL_FONT]
	var dialogue_font: Font = GameState.DIALOGUE_FONT
	dialogue_font.fallbacks = [SYMBOL_FONT]


## The text for a key, or the key itself (with a warning) when it is missing.
func t(key: String) -> String:
	if _table.has(key):
		return _table[key]
	push_warning("Localization: missing '%s'." % key)
	return key
