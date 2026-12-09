class_name ConfirmPanel
extends ColorRect
## A shaded full-screen question with a confirm and a cancel button on a MenuPanel card.
## Focus starts on Cancel so a stray Enter never confirms; Esc cancels.

signal confirmed
signal cancelled

const SHADE: Color = Color(0.0, 0.0, 0.0, 0.55)
const PANEL_WIDTH: float = 640.0
const MESSAGE_FONT_SIZE: int = 28
const BUTTON_SIZE: Vector2 = Vector2(260, 56)
const BUTTON_FONT_SIZE: int = 22
const SECTION_GAP: int = 24
const BUTTON_GAP: int = 16

var _cancel_button: Button


func _init(message_key: String, confirm_key: String, cancel_key: String) -> void:
	color = SHADE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := MenuPanel.new()
	card.custom_minimum_size.x = PANEL_WIDTH
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", SECTION_GAP)
	card.add_child(box)

	var message := Label.new()
	message.text = Localization.t(message_key)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_override("font", GameState.STORY_FONT)
	message.add_theme_font_size_override("font_size", MESSAGE_FONT_SIZE)
	message.add_theme_color_override("font_color", MenuPanel.TEXT_COLOR)
	box.add_child(message)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", BUTTON_GAP)
	box.add_child(buttons)
	_cancel_button = _add_button(buttons, cancel_key, cancelled.emit)
	_add_button(buttons, confirm_key, confirmed.emit)


func _ready() -> void:
	_cancel_button.grab_focus()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancelled.emit()


func _add_button(parent: Control, text_key: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = Localization.t(text_key)
	button.custom_minimum_size = BUTTON_SIZE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MenuButtonStyle.apply(button, BUTTON_FONT_SIZE)
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button
