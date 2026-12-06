class_name MenuPanel
extends PanelContainer
## The dark rounded card the pause and settings menus sit on.

const FILL_COLOR: Color = Color(0.16, 0.11, 0.09, 0.96)
const BORDER_COLOR: Color = Color(0.62, 0.50, 0.36)
const TEXT_COLOR: Color = Color(0.91, 0.84, 0.70)
const BORDER_WIDTH: int = 3
const RADIUS: int = 18
const MARGIN: int = 40
const TITLE_FONT_SIZE: int = 40
const SEPARATOR_COLOR: Color = Color(0.62, 0.50, 0.36, 0.5)


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = FILL_COLOR
	style.border_color = BORDER_COLOR
	style.set_border_width_all(BORDER_WIDTH)
	style.set_corner_radius_all(RADIUS)
	style.set_content_margin_all(MARGIN)
	add_theme_stylebox_override("panel", style)


## A centred heading in the story font.
static func make_title() -> Label:
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", GameState.STORY_FONT)
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	title.add_theme_color_override("font_color", TEXT_COLOR)
	return title


static func make_separator() -> HSeparator:
	var line := HSeparator.new()
	var style := StyleBoxLine.new()
	style.color = SEPARATOR_COLOR
	style.thickness = 2
	line.add_theme_stylebox_override("separator", style)
	return line
