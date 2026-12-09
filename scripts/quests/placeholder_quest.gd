class_name PlaceholderQuest
extends QuestOverlay
## Stand-in mini-game for characters whose real quest isn't built yet: a dim backdrop and a
## button that wins immediately. Replace a character's `hint_game` to swap it out.

const BUTTON_FONT_SIZE: int = 28
const BUTTON_BOTTOM_MARGIN: int = 24


func _ready() -> void:
	super()
	_add_backdrop(DIM_COLOR)

	var button := MenuButtonStyle.create(Localization.t("ui.continue"), BUTTON_FONT_SIZE, Vector2.ZERO, func() -> void: won.emit())
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, BUTTON_BOTTOM_MARGIN)
	button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(button)
