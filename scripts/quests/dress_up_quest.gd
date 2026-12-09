class_name DressUpQuest
extends QuestOverlay
## Rose's quest: dress one of her maidens. The maiden sits on a table on the left, wearing
## the basic top and bottom; the grid on the right swaps clothes onto her, one per slot
## (top, bottom). A maiden voices a wish above her head; Finish wins only when she wears the matching set.

const ASSET_DIR: String = "res://assets/minigame/dressup/"
const SLOTS: Array[StringName] = [&"bottom", &"top"]  # draw order, lowest first
const DEFAULT_OUTFIT: Dictionary = {&"top": "basic_top", &"bottom": "basic_bottom"}
const ITEMS: Array[Dictionary] = [
	{"slot": &"top", "name": "basic_top"},
	{"slot": &"bottom", "name": "basic_bottom"},
	{"slot": &"top", "name": "pink_top"},
	{"slot": &"bottom", "name": "pink_bottom"},
	{"slot": &"top", "name": "lace_top"},
	{"slot": &"bottom", "name": "lace_bottom"},
	{"slot": &"top", "name": "green_top"},
	{"slot": &"bottom", "name": "green_bottom"},
]
# What the maiden says, and the set (top, bottom) that answers it.
const WISHES: Array[Dictionary] = [
	{"text": "harlot.wish-floral", "clip": "wish_floral", "outfit": "green", "top": "green_top", "bottom": "green_bottom"},
	{"text": "harlot.wish-lace", "clip": "wish_lace", "outfit": "lace", "top": "lace_top", "bottom": "lace_bottom"},
	{"text": "harlot.wish-ruffle", "clip": "wish_ruffle", "outfit": "pink", "top": "pink_top", "bottom": "pink_bottom"},
]
const GIRL_DRESSED: String = "girl.png"
const GIRL_COVERED: String = "girl_covered.png"  # she hides herself with her arm when stripped bare
const UNDRESSED_TEXT: String = "harlot.undressed"
const VOICE_PATH: String = "res://assets/audio/narration/%s/brothel_worker/%s.ogg"  # language, clip
const UNDRESSED_CLIP: String = "undressed"
const HMM_SOUND: AudioStream = preload("res://assets/audio/rose_hmm.mp3")
const HMM_START: float = 6.0  # seconds into rose_hmm.mp3 where her "hmm" begins: adjust these two to taste
const HMM_END: float = 9.0
const NAKED_OUTFIT: String = "naked"  # the background maiden's set when the coins won her over
const COIN_HINT_TEXT: String = "harlot.coin-hint"
const COIN_ACCEPTED_TEXT: String = "harlot.coin-accepted"
const COIN_TOO_FEW_TEXT: String = "harlot.coin-too-few"
const COIN_HINT_MARGIN: Vector2 = Vector2(24, 62)  # below the coin purse
const COIN_HINT_FONT_SIZE: int = 24
const GIRL_DROP_AREA: Vector2 = Vector2(0.24, 0.85)  # width and height of the drop zone around her, as shares of the screen
const BUBBLE_SIZE: Vector2 = Vector2(300, 120)
const BUBBLE_OFFSET: Vector2 = Vector2(70, 70)  # top-left of the bubble from the maiden's centre, beside her face
const BUBBLE_TEXT_INSET: Vector4 = Vector4(34, 10, 28, 34)  # left, top, right, bottom; the tail takes the bottom
const WISH_FONT_SIZE: int = 22
const POP_SECONDS: float = 0.35
const POP_START_SCALE: float = 0.6
const NUDGE_DISTANCE: float = 12.0
const NUDGE_SECONDS: float = 0.06
const CANVAS_RATIO: float = 16.0 / 9.0  # every layer PNG is a 1920x1080 canvas
const STAGE_CENTER: float = 0.3  # horizontal centre of the maiden, as a fraction of the screen
const PANEL_LEFT: float = 0.58  # where the clothes panel starts, as a fraction of the screen width
const GRID_COLUMNS: int = 2
const ITEM_SIZE: Vector2 = Vector2(108, 108)
const GRID_GAP: int = 10
const FINISH_FONT_SIZE: int = 28
const PANEL_MARGIN: int = 24

var _wish: Dictionary
var _worn: Dictionary = {}  # slot -> item name
var _slot_layers: Dictionary = {}  # slot -> TextureRect
var _item_buttons: Dictionary = {}  # item name -> Button
var _girl_layer: TextureRect
var _wish_bubble: TextureRect
var _wish_label: Label
var _bubble_tween: Tween
var _coin_hint: Label
var _drop_zone: Control
var _dust: GoldDust
var _hmm: AudioStreamPlayer
var _bared: bool = false  # a full purse of coins won her over: she stands bare, unashamed
var _spoken_clip: String = ""  # what her voice last said, so a clip plays once per change of mind


func _init() -> void:
	shows_coin_purse = true


func _ready() -> void:
	super()
	_dim = _add_backdrop(DIM_COLOR)  # _flash_miss flashes it
	_build_stage()
	_build_panel()
	_build_wish_bubble()
	_build_coin_offer()
	_start_round()


func _exit_tree() -> void:
	super()
	Audio.stop_narration()


func _build_stage() -> void:
	var stage := Control.new()
	stage.size = Vector2(size.y * CANVAS_RATIO, size.y)
	stage.position.x = size.x * STAGE_CENTER - stage.size.x / 2.0
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	_add_layer(stage, load(ASSET_DIR + "table.png"))
	_girl_layer = _add_layer(stage, load(ASSET_DIR + GIRL_DRESSED))
	for slot in SLOTS:
		_slot_layers[slot] = _add_layer(stage, null)


func _build_coin_offer() -> void:
	_drop_zone = Control.new()
	_drop_zone.size = size * GIRL_DROP_AREA
	_drop_zone.position = Vector2(size.x * STAGE_CENTER - _drop_zone.size.x / 2.0, size.y - _drop_zone.size.y)
	_drop_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	_drop_zone.set_drag_forwarding(Callable(), _can_drop_coin, _drop_coin)
	add_child(_drop_zone)

	_coin_hint = QuestHud.make_label(COIN_HINT_FONT_SIZE)
	_coin_hint.text = Localization.t(COIN_HINT_TEXT)
	_coin_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_coin_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_coin_hint.offset_right = -COIN_HINT_MARGIN.x
	_coin_hint.offset_top = COIN_HINT_MARGIN.y
	_coin_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coin_hint)
	var purse: CoinPurse = get_tree().get_first_node_in_group(CoinPurse.GROUP)
	if purse:
		purse.offered.connect(_give_coins)


func _can_drop_coin(_at: Vector2, data: Variant) -> bool:
	return data is int


func _drop_coin(_at: Vector2, _data: Variant) -> void:
	_give_coins()


## The coins are handed over for good. Only a purse that caught every coin of the priest's
## quest, without a miss, soothes her.
func _give_coins() -> void:
	if not _drop_zone.visible or _finish != null:
		return  # she is not asking for money (the keyboard can offer it at any time)
	var soothed: bool = GameState.coins >= CoinCatchQuest.TOTAL_COINS
	GameState.set_coins(0)
	if not soothed:
		_update_wish_text()
		_wish_label.text = Localization.t(COIN_TOO_FEW_TEXT)
		_nudge_wish_bubble()
		return
	_bared = true
	GameState.rose_paid = true
	_update_wish_text()
	_play_hmm()
	_dust = GoldDust.new(size)
	add_child(_dust)


## Plays the HMM_START..HMM_END part of her "hmm" recording.
func _play_hmm() -> void:
	if not _hmm:
		_hmm = AudioStreamPlayer.new()
		_hmm.stream = HMM_SOUND
		add_child(_hmm)
	_hmm.play(HMM_START)
	get_tree().create_timer(HMM_END - HMM_START).timeout.connect(_hmm.stop)


func _build_wish_bubble() -> void:
	var texture := AtlasTexture.new()
	texture.atlas = GameState.SPEECH_BUBBLE_TEXTURE
	texture.region = GameState.SPEECH_BUBBLE_REGION
	_wish_bubble = TextureRect.new()
	_wish_bubble.texture = texture
	_wish_bubble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wish_bubble.stretch_mode = TextureRect.STRETCH_SCALE
	_wish_bubble.size = BUBBLE_SIZE
	_wish_bubble.position = _bubble_home()
	_wish_bubble.pivot_offset = Vector2(0.0, BUBBLE_SIZE.y)  # grows out of the tail
	_wish_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wish_bubble)

	_wish_label = CloudLabel.create("", WISH_FONT_SIZE)
	_wish_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wish_label.offset_left = BUBBLE_TEXT_INSET.x
	_wish_label.offset_top = BUBBLE_TEXT_INSET.y
	_wish_label.offset_right = -BUBBLE_TEXT_INSET.z
	_wish_label.offset_bottom = -BUBBLE_TEXT_INSET.w
	_wish_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wish_bubble.add_child(_wish_label)


func _bubble_home() -> Vector2:
	return Vector2(size.x * STAGE_CENTER, 0.0) + BUBBLE_OFFSET


## The bubble springs out of its tail whenever the maiden voices a new wish.
func _pop_wish_bubble() -> void:
	if _bubble_tween:
		_bubble_tween.kill()
	_wish_bubble.position = _bubble_home()
	_wish_bubble.scale = Vector2.ONE * POP_START_SCALE
	_wish_bubble.modulate.a = 0.0
	_bubble_tween = create_tween().set_parallel()
	_bubble_tween.tween_property(_wish_bubble, "scale", Vector2.ONE, POP_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bubble_tween.tween_property(_wish_bubble, "modulate:a", 1.0, POP_SECONDS)


## A wrong outfit makes the bubble shake, restating what she asked for.
func _nudge_wish_bubble() -> void:
	if _bubble_tween:
		_bubble_tween.kill()
	var home_x := _bubble_home().x
	_bubble_tween = create_tween()
	for offset in [NUDGE_DISTANCE, -NUDGE_DISTANCE, NUDGE_DISTANCE / 2.0, 0.0]:
		_bubble_tween.tween_property(_wish_bubble, "position:x", home_x + offset, NUDGE_SECONDS)


func _add_layer(parent: Control, texture: Texture2D) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = texture
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(layer)
	return layer


func _build_panel() -> void:
	var panel := VBoxContainer.new()
	panel.anchor_left = PANEL_LEFT
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = PANEL_MARGIN
	panel.offset_right = -PANEL_MARGIN
	panel.offset_top = PANEL_MARGIN
	panel.offset_bottom = -PANEL_MARGIN
	add_child(panel)

	var middle := CenterContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(middle)

	var grid := GridContainer.new()
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", GRID_GAP)
	grid.add_theme_constant_override("v_separation", GRID_GAP)
	middle.add_child(grid)
	for item in ITEMS:
		grid.add_child(_make_item_button(item))
	grid.get_child(0).grab_focus.call_deferred()

	var finish := Button.new()
	finish.text = Localization.t("ui.finish")
	MenuButtonStyle.apply(finish, FINISH_FONT_SIZE)
	finish.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	finish.pressed.connect(_on_finish)
	panel.add_child(finish)


func _make_item_button(item: Dictionary) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.icon = load(ASSET_DIR + "icons/%s.png" % item.name)
	button.expand_icon = true
	button.custom_minimum_size = ITEM_SIZE
	MenuButtonStyle.apply(button)
	button.toggled.connect(_on_item_toggled.bind(item))
	_item_buttons[item.name] = button
	return button


func _on_finish() -> void:
	if _bared or (GameState.rose_paid and SLOTS.all(func(slot: StringName) -> bool: return _worn.get(slot, "").is_empty())):
		GameState.maiden_outfit = NAKED_OUTFIT  # the background shows her bare
		_offer_finish([_continue_option(), _replay_option()])
	elif _worn.get(&"top") == _wish.top and _worn.get(&"bottom") == _wish.bottom:
		GameState.maiden_outfit = _wish.outfit  # the background shows her in it
		_offer_finish([_continue_option(), _replay_option()])
	else:
		_flash_miss()
		_nudge_wish_bubble()


## A new wish and the default outfit.
func _on_retry() -> void:
	_start_round()


func _start_round() -> void:
	_spoken_clip = ""
	_bared = false
	_wish = WISHES.pick_random()
	for slot in DEFAULT_OUTFIT:
		_wear(slot, DEFAULT_OUTFIT[slot])
	_update_wish_text()
	_pop_wish_bubble()


func _on_item_toggled(pressed: bool, item: Dictionary) -> void:
	_wear(item.slot, item.name if pressed else "")
	_update_wish_text()


## She voices her wish, unless she has been stripped bare and protests instead.
func _update_wish_text() -> void:
	var undressed: bool = SLOTS.all(func(slot: StringName) -> bool: return _worn.get(slot, "").is_empty())
	_bared = _bared and undressed
	if not _bared and _dust:
		_dust.queue_free()
		_dust = null
	var protests: bool = undressed and not GameState.rose_paid
	var text: String = _wish.text
	if _bared:
		text = COIN_ACCEPTED_TEXT
	elif protests:
		text = UNDRESSED_TEXT
	_wish_label.text = Localization.t(text)
	var clip: String = UNDRESSED_CLIP if protests else _wish.clip
	if _bared:
		clip = ""
		Audio.stop_narration()
	if clip != _spoken_clip:
		_spoken_clip = clip
		if not clip.is_empty():
			Audio.play_narration(VOICE_PATH % [Localization.LANGUAGE, clip])
	_girl_layer.texture = load(ASSET_DIR + (GIRL_COVERED if protests else GIRL_DRESSED))
	var offering: bool = protests and GameState.coins > 0
	_coin_hint.visible = offering
	_drop_zone.visible = offering


## Puts `item_name` on `slot` (or strips the slot when empty) and syncs the grid highlights.
func _wear(slot: StringName, item_name: String) -> void:
	_worn[slot] = item_name
	_slot_layers[slot].texture = load(ASSET_DIR + item_name + ".png") if not item_name.is_empty() else null
	for item in ITEMS:
		if item.slot == slot:
			_item_buttons[item.name].set_pressed_no_signal(item.name == item_name)
