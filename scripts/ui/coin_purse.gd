class_name CoinPurse
extends HBoxContainer
## The coins the unicorn carries from the priest's quest, shown top-right on the game screens.
## Dragging it (or pressing Enter on it) offers the coins to whoever accepts them.

signal offered

const GROUP: StringName = &"coin_purse"
const PREVIEW_SIZE: Vector2 = Vector2(44, 44)

const COIN_ICON: Texture2D = preload("res://assets/minigame/coin.png")
const ICON_SIZE: Vector2 = Vector2(36, 36)
const FONT_SIZE: int = 30
const MARGIN: Vector2 = Vector2(24, 12)
const SEPARATION: int = 10

var _label: Label


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -MARGIN.x
	offset_top = MARGIN.y
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(GROUP)
	set_drag_forwarding(_drag_coins, Callable(), Callable())
	KeyboardFocus.make_activatable(self, offered.emit)
	add_theme_constant_override("separation", SEPARATION)
	var icon := TextureRect.new()
	icon.texture = COIN_ICON
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	_label = QuestHud.make_label(FONT_SIZE)
	add_child(_label)
	GameState.coins_changed.connect(_show)
	_show(GameState.coins)


func _drag_coins(_at: Vector2) -> Variant:
	if GameState.coins <= 0:
		return null
	var preview := TextureRect.new()
	preview.texture = COIN_ICON
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = PREVIEW_SIZE
	preview.position = -PREVIEW_SIZE / 2.0
	var holder := Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	return GameState.coins


func _show(coins: int) -> void:
	_label.text = str(coins)
