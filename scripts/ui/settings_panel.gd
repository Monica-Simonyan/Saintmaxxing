class_name SettingsPanel
extends ColorRect
## Gray full-screen overlay with the language buttons, the two volume sliders and the fullscreen
## toggle on a MenuPanel card; owned by PauseMenu.

signal closed

const PANEL_WIDTH: float = 720.0
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(220, 56)
const LANGUAGE_BUTTON_SIZE: Vector2 = Vector2(150, 44)
const LANGUAGE_FONT_SIZE: int = 20
const LABEL_FONT_SIZE: int = 26
const SLIDER_LABEL_WIDTH: float = 300.0
const SLIDER_SIZE: Vector2 = Vector2(220, 28)
const PERCENT_LABEL_WIDTH: float = 64.0
const SECTION_GAP: int = 20
const ROW_GAP: int = 12
const CHECK_RING_RADIUS: int = 6

var _title: Label
var _language_label: Label
var _volume_label: Label
var _close_button: Button
var _master_label: Label
var _music_label: Label
var _fullscreen_check: CheckButton
var _language_buttons: Dictionary = {}  # language code -> Button


func _init(shade: Color) -> void:
	color = shade
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := MenuPanel.new()
	card.custom_minimum_size.x = PANEL_WIDTH
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", SECTION_GAP)
	card.add_child(box)

	_title = MenuPanel.make_title()
	box.add_child(_title)
	box.add_child(MenuPanel.make_separator())

	_language_label = _make_label()
	_language_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_language_label)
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
	box.add_child(MenuPanel.make_separator())

	_volume_label = _make_label()
	_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_volume_label)
	_master_label = _add_slider(box, &"Master")
	_music_label = _add_slider(box, &"Music")
	box.add_child(MenuPanel.make_separator())

	_fullscreen_check = CheckButton.new()
	_fullscreen_check.add_theme_font_override("font", GameState.STORY_FONT)
	_fullscreen_check.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		_fullscreen_check.add_theme_color_override(color_name, MenuPanel.TEXT_COLOR)
	_fullscreen_check.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fullscreen_check.flat = true
	_fullscreen_check.add_theme_stylebox_override("focus", KeyboardFocus.ring_style(CHECK_RING_RADIUS))
	_fullscreen_check.button_pressed = DisplaySettings.is_fullscreen()
	_fullscreen_check.toggled.connect(DisplaySettings.set_fullscreen)
	box.add_child(_fullscreen_check)

	_close_button = Button.new()
	_close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	_close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MenuButtonStyle.apply(_close_button)
	_close_button.pressed.connect(closed.emit)
	box.add_child(_close_button)

	Localization.language_changed.connect(_apply_language)
	_apply_language()


func focus_first() -> void:
	_language_buttons[Localization.LANGUAGES[0]].grab_focus()


func _make_label() -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", GameState.STORY_FONT)
	label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	label.add_theme_color_override("font_color", MenuPanel.TEXT_COLOR)
	return label


## One "label + slider + percent" row for a bus volume; returns the label so the language can refresh it.
func _add_slider(parent: Control, bus: StringName) -> Label:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", ROW_GAP)
	parent.add_child(row)
	var label := _make_label()
	label.custom_minimum_size.x = SLIDER_LABEL_WIDTH
	row.add_child(label)
	var slider := HSlider.new()
	slider.custom_minimum_size = SLIDER_SIZE
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Audio.get_volume(bus)
	slider.add_theme_stylebox_override("focus", KeyboardFocus.ring_style(CHECK_RING_RADIUS))
	row.add_child(slider)
	var percent := _make_label()
	percent.custom_minimum_size.x = PERCENT_LABEL_WIDTH
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(percent)
	var show_percent := func(value: float) -> void:
		percent.text = "%d%%" % roundi(value * 100.0)
	show_percent.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		Audio.set_volume(bus, value)
		show_percent.call(value))
	return label


func _apply_language() -> void:
	_title.text = Localization.t("ui.settings")
	_language_label.text = Localization.t("settings.language")
	_volume_label.text = Localization.t("settings.volume")
	_master_label.text = Localization.t("settings.master-volume")
	_music_label.text = Localization.t("settings.music-volume")
	_fullscreen_check.text = Localization.t("settings.fullscreen")
	_close_button.text = Localization.t("ui.close")
	for code in _language_buttons:
		var language_button: Button = _language_buttons[code]
		var active: bool = code == Localization.language
		language_button.text = Localization.t("language." + code)
		language_button.disabled = active
		language_button.modulate.a = 1.0 if active else 0.6
