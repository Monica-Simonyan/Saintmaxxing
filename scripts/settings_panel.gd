class_name SettingsPanel
extends ColorRect
## Gray full-screen overlay with the language buttons and the sound toggle; owned by PauseMenu.

signal closed

const SOUND_ON: Texture2D = preload("res://assets/ui/sound_on.png")
const SOUND_OFF: Texture2D = preload("res://assets/ui/sound_off.png")
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(220, 56)
const LANGUAGE_BUTTON_SIZE: Vector2 = Vector2(150, 44)
const SOUND_ICON_SIZE: Vector2 = Vector2(84, 64)
const LANGUAGE_FONT_SIZE: int = 20
const TITLE_FONT_SIZE: int = 36
const LABEL_FONT_SIZE: int = 28
const TEXT_COLOR: Color = Color(0.91, 0.84, 0.70)
const MENU_GAP: int = 22
const ROW_GAP: int = 12

var _title: Label
var _sound_label: Label
var _sound_button: Button
var _close_button: Button
var _language_buttons: Dictionary = {}  # language code -> Button


func _init(shade: Color) -> void:
	color = shade
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", MENU_GAP)
	center.add_child(box)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	box.add_child(_title)

	var languages := HBoxContainer.new()
	languages.alignment = BoxContainer.ALIGNMENT_CENTER
	languages.add_theme_constant_override("separation", ROW_GAP)
	box.add_child(languages)
	for code in Localization.LANGUAGES:
		var language_button := Button.new()
		language_button.custom_minimum_size = LANGUAGE_BUTTON_SIZE
		MenuButtonStyle.apply(language_button, LANGUAGE_FONT_SIZE)
		language_button.pressed.connect(Localization.set_language.bind(code))
		languages.add_child(language_button)
		_language_buttons[code] = language_button

	var sound := HBoxContainer.new()
	sound.alignment = BoxContainer.ALIGNMENT_CENTER
	sound.add_theme_constant_override("separation", ROW_GAP)
	box.add_child(sound)
	_sound_label = Label.new()
	_sound_label.add_theme_font_override("font", GameState.STORY_FONT)
	_sound_label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	_sound_label.add_theme_color_override("font_color", TEXT_COLOR)
	sound.add_child(_sound_label)
	_sound_button = Button.new()
	_sound_button.flat = true
	_sound_button.expand_icon = true
	_sound_button.custom_minimum_size = SOUND_ICON_SIZE
	_sound_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_sound_button.focus_mode = Control.FOCUS_NONE
	_sound_button.pressed.connect(_toggle_sound)
	sound.add_child(_sound_button)

	_close_button = Button.new()
	_close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MenuButtonStyle.apply(_close_button)
	_close_button.pressed.connect(closed.emit)
	box.add_child(_close_button)

	Localization.language_changed.connect(_apply_language)
	_apply_language()
	_refresh_sound_icon()


func _apply_language() -> void:
	_title.text = Localization.t("ui.settings")
	_sound_label.text = Localization.t("settings.sound")
	_close_button.text = Localization.t("ui.close")
	for code in _language_buttons:
		var language_button: Button = _language_buttons[code]
		var active: bool = code == Localization.language
		language_button.text = Localization.t("language." + code)
		language_button.disabled = active
		language_button.modulate.a = 1.0 if active else 0.6


func _toggle_sound() -> void:
	Audio.set_muted(not Audio.is_muted())
	_refresh_sound_icon()


func _refresh_sound_icon() -> void:
	_sound_button.icon = SOUND_OFF if Audio.is_muted() else SOUND_ON
