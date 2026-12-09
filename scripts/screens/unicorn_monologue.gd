extends Control

const LINE_COUNT: int = 5  # keys monologue.line-1 .. monologue.line-N
const VOICE_PATH: String = "res://assets/audio/narration/%s/unicorn/line_%d.ogg"  # language, line number

const TYPE_SPEED: float = 0.03   # seconds per character
const DRIFT_SECONDS: float = 1.2
const DRIFT_TEXTURE: Texture2D = preload("res://assets/characters/unicorn/unicorn_hair.png")
const FADE_SHADER: Shader = preload("res://shaders/hair_fade.gdshader")
const LINE_FADE_IN: float = 0.25  # seconds for a line bubble to appear
const AGE_RATING: String = "16+"  # the same in every language
const AGE_FONT_SIZE: int = 40
const AGE_MARGIN: Vector2 = Vector2(28, 18)
const AGE_COLOR: Color = Color(0.93, 0.88, 0.8, 0.85)

@onready var hair_panel: MarginContainer = $HairPanel
@onready var lines_container: VBoxContainer = $HairPanel/ScrollContainer/LinesContainer
@onready var continue_button: Button = $ContinueButton

var _current_line: int = 0
var _bubbles: Dictionary = {}  # RichTextLabel -> line number, for re-translating
var _typing_bubble: RichTextLabel
var _is_typing: bool = false
var _skip_typing: bool = false
var _finished: bool = false
var _busy: bool = true  # blocks clicks until the unicorn has drifted in


func _ready() -> void:
	_add_age_rating()
	_place_hair_panel()
	MenuButtonStyle.apply(continue_button, 28)
	continue_button.pressed.connect(_on_continue)
	_update_button_text()
	Localization.language_changed.connect(_apply_language)
	await _drift_unicorn_in()
	_busy = false
	_show_next_line()


func _add_age_rating() -> void:
	var label := Label.new()
	label.text = AGE_RATING
	label.add_theme_font_override("font", GameState.STORY_FONT)
	label.add_theme_font_size_override("font_size", AGE_FONT_SIZE)
	label.add_theme_color_override("font_color", AGE_COLOR)
	label.position = AGE_MARGIN
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


# The monologue is written on the unicorn's mane, wherever the final pose puts it.
func _place_hair_panel() -> void:
	var view_size: Vector2 = get_viewport_rect().size
	var area: Rect2 = UnicornPose.hair_text_rect(view_size)
	hair_panel.add_theme_constant_override("margin_left", int(area.position.x))
	hair_panel.add_theme_constant_override("margin_top", int(area.position.y))
	hair_panel.add_theme_constant_override("margin_right", int(view_size.x - area.end.x))
	hair_panel.add_theme_constant_override("margin_bottom", int(view_size.y - area.end.y))


# The maned unicorn drifts from the menu pose to its centre/right monologue pose.
func _drift_unicorn_in() -> void:
	var view_w: float = get_viewport_rect().size.x
	var drifter := TextureRect.new()
	drifter.texture = DRIFT_TEXTURE
	drifter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	drifter.stretch_mode = TextureRect.STRETCH_SCALE
	drifter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drifter.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	var fade := ShaderMaterial.new()
	fade.shader = FADE_SHADER
	fade.set_shader_parameter("strength", 1.0)  # the mane melts into the dark background on the left
	fade.set_shader_parameter("min_alpha", 0.0)
	drifter.material = fade
	add_child(drifter)
	move_child(drifter, 1)
	var set_slide := func(t: float) -> void:
		UnicornPose.apply(drifter, view_w, t)
	set_slide.call(0.0)
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(0.3)  # stand still first, as on the menu
	tween.tween_method(set_slide, 0.0, 1.0, DRIFT_SECONDS)
	await tween.finished


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if continue_button.get_global_rect().has_point(event.position):
			return  # let the button receive the click
		get_viewport().set_input_as_handled()
		_advance()
	elif KeyboardFocus.is_confirm(event) and not continue_button.has_focus():
		get_viewport().set_input_as_handled()
		if _finished:
			_on_continue()
		else:
			_advance()


## Skips the typing line, or brings in the next one.
func _advance() -> void:
	if _is_typing:
		_skip_typing = true
	elif not _busy and _current_line < LINE_COUNT:
		_show_next_line()


func _show_next_line() -> void:
	if _current_line >= LINE_COUNT:
		_finish_monologue()
		return

	_busy = true
	var line_number: int = _current_line + 1
	_current_line += 1

	var bubble := _make_bubble()
	_bubbles[bubble] = line_number
	lines_container.add_child(bubble)

	# Fade the line in
	bubble.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(bubble, "modulate:a", 1.0, LINE_FADE_IN)
	await tween.finished

	Audio.play_narration(VOICE_PATH % [Localization.language, line_number])
	await _type_text(bubble, line_number)
	_busy = false

	if _current_line >= LINE_COUNT:
		_finish_monologue()


func _make_bubble() -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	label.add_theme_color_override("default_color", Color(0.95, 0.90, 1.0, 1.0))
	label.add_theme_font_override("normal_font", GameState.STORY_FONT)
	label.add_theme_font_size_override("normal_font_size", 22)
	label.add_theme_color_override("font_shadow_color", Color(0.1, 0.0, 0.12, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


func _line_text(line_number: int) -> String:
	return Localization.t("monologue.line-%d" % line_number)


## Types the line out; the text is looked up each step so a language change mid-line takes effect.
func _type_text(label: RichTextLabel, line_number: int) -> void:
	_is_typing = true
	_skip_typing = false
	_typing_bubble = label

	label.text = ""
	var typed: int = 0
	while typed < _line_text(line_number).length():
		if _skip_typing:
			break
		typed += 1
		label.text = _line_text(line_number).substr(0, typed)
		await get_tree().create_timer(TYPE_SPEED).timeout
	label.text = _line_text(line_number)

	_typing_bubble = null
	_is_typing = false
	_skip_typing = false


## The button skips the intro while the unicorn talks and becomes "Begin" after her last line.
func _update_button_text() -> void:
	continue_button.text = Localization.t("monologue.begin" if _finished else "monologue.skip")


func _apply_language() -> void:
	_update_button_text()
	for bubble in _bubbles:
		if bubble != _typing_bubble:
			bubble.text = _line_text(_bubbles[bubble])


func _finish_monologue() -> void:
	_finished = true
	_update_button_text()


func _on_continue() -> void:
	Audio.stop_narration()
	SceneTransition.change_scene(GameState.MAP_SCENE)
