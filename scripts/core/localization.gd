extends Node
## Translation tables and the active language (Autoload: Localization).
## Every player-facing string lives in res://locales/<code>.json under a dotted key.

signal language_changed

const LANGUAGES: Array[String] = ["en", "ru"]
const DEFAULT_LANGUAGE: String = "en"
# The story fonts have no Cyrillic glyphs, so Russian text falls back to these.
const CYRILLIC_STORY_FONT: Font = preload("res://assets/fonts/RuslanDisplay.ttf")
const CYRILLIC_DIALOGUE_FONT: Font = preload("res://assets/fonts/Underdog.ttf")
## Covers the arrows and other symbols the story and dialogue fonts lack.
const SYMBOL_FONT: Font = preload("res://assets/fonts/DejaVuSans.ttf")

var language: String = DEFAULT_LANGUAGE
var _tables: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for code in LANGUAGES:
		_tables[code] = _load_table(code)
	var saved: String = UserSettings.read("game", "language", DEFAULT_LANGUAGE)
	if saved in LANGUAGES:
		language = saved
	var story_font: Font = GameState.STORY_FONT
	story_font.fallbacks = [CYRILLIC_STORY_FONT, SYMBOL_FONT]
	var dialogue_font: Font = GameState.DIALOGUE_FONT
	dialogue_font.fallbacks = [CYRILLIC_DIALOGUE_FONT, SYMBOL_FONT]


## The text for a key in the active language, falling back to English and then to the key itself.
func t(key: String) -> String:
	var table: Dictionary = _tables.get(language, {})
	if table.has(key):
		return table[key]
	push_warning("Localization: missing '%s' for language '%s'." % [key, language])
	return _tables.get(DEFAULT_LANGUAGE, {}).get(key, key)


func set_language(code: String) -> void:
	if code == language or not code in LANGUAGES:
		return
	language = code
	UserSettings.write("game", "language", code)
	language_changed.emit()


func _load_table(code: String) -> Dictionary:
	var resource := load("res://locales/%s.json" % code) as JSON
	if resource == null or not resource.data is Dictionary:
		push_error("Localization: could not load the '%s' table." % code)
		return {}
	return resource.data
