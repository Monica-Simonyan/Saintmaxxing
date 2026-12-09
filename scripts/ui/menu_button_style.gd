class_name MenuButtonStyle
## Gives a Button the hand-drawn pink look used by every menu button.

const TEXTURE: Texture2D = preload("res://assets/ui/menu_button.png")
const TEXT_COLOR: Color = Color(0.45, 0.2, 0.2)
const HOVER_TINT: Color = Color(1.06, 1.0, 0.96)
const PRESSED_TINT: Color = Color(0.9, 0.82, 0.82)
const PADDING: Vector2 = Vector2(28, 12)
const RING_RADIUS: int = 18
const DEFAULT_FONT_SIZE: int = 24


## A styled Button; `text` and `min_size` may be left empty when they are set later or by the layout.
static func create(text: String, font_size: int, min_size: Vector2, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	apply(button, font_size)
	button.pressed.connect(on_pressed)
	return button


static func apply(button: Button, font_size: int = DEFAULT_FONT_SIZE) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", GameState.STORY_FONT)
	button.add_theme_font_size_override("font_size", font_size)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, TEXT_COLOR)
	var normal := _style(Color.WHITE)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("focus", KeyboardFocus.ring_style(RING_RADIUS))
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_stylebox_override("hover", _style(HOVER_TINT))
	button.add_theme_stylebox_override("pressed", _style(PRESSED_TINT))


static func _style(tint: Color) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEXTURE
	style.modulate_color = tint
	style.content_margin_left = PADDING.x
	style.content_margin_right = PADDING.x
	style.content_margin_top = PADDING.y
	style.content_margin_bottom = PADDING.y
	return style
