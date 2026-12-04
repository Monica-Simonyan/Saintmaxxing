extends Control
## Dev harness: opens each narrated screen on its own, with its voiceover, so it can be checked without playing the game.
## Run it with F6 in the editor, or: godot --path . res://scenes/dev_narration_preview.tscn
## - Stats tour: the stats lighting up one by one after the monologue.
## - News scroll: the ending newspaper for the outcomes picked above it.

const CHOICES: Array[String] = ["Down", "Neutral", "Up"]
const STAT_VALUES: Array[int] = [20, 50, 80]  # matches CHOICES
const PANEL_GAP: int = 14
const BUTTON_WIDTH: float = 200.0

var _pickers: Dictionary = {}  # stat id -> OptionButton


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", PANEL_GAP)
	center.add_child(box)

	for stat_id in TownNews.ORDER:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = stat_id.capitalize()
		label.custom_minimum_size.x = BUTTON_WIDTH * 0.6
		row.add_child(label)
		var picker := OptionButton.new()
		picker.custom_minimum_size.x = BUTTON_WIDTH
		for choice in CHOICES:
			picker.add_item(choice)
		picker.select(1)
		row.add_child(picker)
		box.add_child(row)
		_pickers[stat_id] = picker

	var tour := Button.new()
	tour.text = "Play stats tour"
	tour.pressed.connect(_play_stats_tour)
	box.add_child(tour)

	var language := Button.new()
	language.text = "Language: %s" % Localization.language
	language.pressed.connect(func() -> void:
		var next: String = Localization.LANGUAGES[(Localization.LANGUAGES.find(Localization.language) + 1) % Localization.LANGUAGES.size()]
		Localization.set_language(next)
		language.text = "Language: %s" % next)
	box.add_child(language)

	var open := Button.new()
	open.text = "Open news scroll"
	open.pressed.connect(_open_scroll)
	box.add_child(open)


func _play_stats_tour() -> void:
	GameState.reset_state()
	StatsHud.play_intro_tour()


func _open_scroll() -> void:
	GameState.reset_state()
	for stat_id in _pickers:
		GameState.stats[stat_id] = STAT_VALUES[(_pickers[stat_id] as OptionButton).selected]
	add_child(StoryScroll.new(TownNews.compose, "scroll.hint", TownNews.voice_paths()))
