extends Control
## Illustrated conversation layout: the character speaks from a speech bubble,
## and the unicorn answers from its own cloud of choices.

const CHARS_PER_SECOND: float = 65.0
const BUBBLE_RECT: Rect2 = Rect2(380, 20, 520, 200)
const CHOICES_RECT: Rect2 = Rect2(520, 430, 520, 270)
const UNICORN_BLEED: float = 104.0
const UNICORN_HEIGHT: float = 560.0
const TEXT_AREA_HEIGHT: float = 180.0  # tallest the text may grow; the cloud then stretches to match instead of the font shrinking
const TEXT_TOP: float = 30.0
const BUBBLE_TAIL_SPACE: float = 50.0
const CHOICES_INSET: Vector4 = Vector4(50, 32, 56, 58)  # left, top, right, bottom inside the cloud
const SCREEN_MARGIN: float = 16.0
const MIN_CLOUD_HEIGHT: float = 100.0
const BUBBLE_FONT_SIZE: int = 24
const OUTCOME_FONT_SIZE: int = 28
const CHOICE_FONT_SIZE: int = 17
const GLOW_COLOR: Color = Color(1.0, 0.93, 0.88)
const GLOOM_COLOR: Color = Color(0.05, 0.03, 0.07)
const SCENE_WASH_IN: float = 0.45
const SCENE_WASH_OUT: float = 1.1
const VANISH_HOLD: float = 1.2
const VANISH_FADE: float = 1.8
const CLOUD_OPACITY: float = 0.6
const CLOUD_TEXT_COLOR: Color = CloudLabel.TEXT_COLOR
const LOCK_ICON: Texture2D = preload("res://assets/ui/lock.png")
const UNICORN_TEXTURE: Texture2D = preload("res://assets/characters/unicorn/unicorn.png")
const LOCK_SIZE: Vector2 = Vector2(72, 84)
const BUBBLE_TEXT_PADDING_X: Vector2 = Vector2(56, 40)  # left and right padding of the speech text
const CHOICE_GAP: int = 6
const CHOICE_PADDING: Vector2 = Vector2(12, 5)  # horizontal, vertical content margin of a choice pill
const CHOICE_CORNER_RADIUS: int = 10
const OUTCOME_MARGIN_X: float = 80.0
const OUTCOME_MARGIN_Y: float = 30.0
const OUTCOME_HEIGHT: float = 200.0
const OUTCOME_PANEL_COLOR: Color = Color(0.1, 0.03, 0.12, 0.82)
const OUTCOME_TEXT_COLOR: Color = Color(0.98, 0.93, 0.85)
const OUTCOME_PANEL_RADIUS: int = 14
const OUTCOME_PANEL_PADDING: int = 24
const SPARKLE_ORIGIN: Vector2 = Vector2(640, 760)
const GLINT_SPREAD_EXTENTS: Vector2 = Vector2(660, 10)
const SPARKLE_LIFETIME: float = 2.2
const SPARKLE_COLORS: PackedColorArray = [Color(1, 0.95, 0.75, 0.0), Color(1, 0.95, 0.75, 1.0), Color(1, 0.85, 0.95, 0.0)]
const SPARKLE_OFFSETS: PackedFloat32Array = [0.0, 0.25, 1.0]
const VOICE_PATH: String = "res://assets/audio/narration/%s/%s/%s.wav"  # language, character, node key
const QUEST_INTRO_CLIP: String = "quest-intro"  # voiceover names next to the node clips
const QUEST_SCROLL_CLIP: String = "quest-scroll"
const EFFECT_SECONDS: float = 1.5  # how long a line's `effect` sound plays
const SHIMMER_COLOR: Color = Color(1.5, 1.4, 1.1)
const SHIMMER_TIME: float = 1.1
const BLINK_GAP: Vector2 = Vector2(2.0, 5.0)  # shortest and longest wait between blinks, seconds
const BLINK_TIME: float = 0.15
const PULSE_AMPLITUDE: float = 0.08  # how far the clicked layer swells, as a fraction of its size
const PULSE_WAVES: float = 3.0
const PULSE_SECONDS: float = 3.0  # also how long the sparkles keep emitting
const GLINT_COUNT: int = 10
const GLINT_LIFETIME: float = 1.2
const GLINT_SPREAD: float = 70.0
const GLINT_SPEED: Vector2 = Vector2(25.0, 60.0)  # slowest and fastest, px/s
const GLINT_SIZE: Vector2 = Vector2(0.9, 1.8)  # smallest and largest scale
const GLINT_AREA: float = 0.4  # share of the layer's art that sparkles spawn over
const SHADOW_COLOR: Color = Color(0.12, 0.12, 0.16)  # tint of a `shadow_layers` character before the conversation starts
const SHADOW_LIFT_SECONDS: float = 1.2
const CHOICE_ALPHA: Dictionary = {"normal": 0.3, "hover": 0.55, "pressed": 0.7, "focus": 0.3}

var _dialogue_nodes: Dictionary = {}
var _current_choices: Array = []
var _cloud_tex: AtlasTexture
var _quest_intro: QuestIntroPopup
var _locked: bool = false  # a pending quest hides the choices behind a lock
var _typewriter_tween: Tween
var _scene_only: bool = false
var _current_node: Dictionary = {}
var _outcome_key: String = ""
var _showing_scene: bool = false
var _choices_bottom: float = 0.0

var _background: TextureRect
var _bubble: Control
var _choices_bubble: TextureRect
var _scene_overlay: TextureRect
var _start_layers: Array[TextureRect] = []
var _effect_player: AudioStreamPlayer
var _effect_cut: Tween
var _pulse_layer: TextureRect
var _pulse_image: Image
var _pulse_tween: Tween
var _sparkles: CPUParticles2D
var _sparkle_run: int = 0
var _bubble_text: RichTextLabel
var _unicorn: TextureRect
var _hint_badge: HintBadge
var _choices_scroll: ScrollContainer
var _choices_box: VBoxContainer
var _bats: BatFlock  # the vampire's scene only
var _outcome_panel: PanelContainer
var _outcome_label: RichTextLabel


func _ready() -> void:
	var data: Dictionary = GameState.get_selected_character()
	_dialogue_nodes = data.get("dialogue", {})
	_build_ui(data)
	Localization.language_changed.connect(_apply_language)
	show_dialogue_node(GameState.dialogue_progress.get(GameState.selected_character_id, data.get("start_node", "start")))


## A full-screen cover-scaled picture that ignores the mouse.
func _make_layer(texture: Texture2D) -> TextureRect:
	var layer := TextureRect.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.texture = texture
	return layer


func _build_ui(data: Dictionary) -> void:
	_background = _make_layer(load(data.get("start_scene", "")) as Texture2D)
	_background.mouse_filter = Control.MOUSE_FILTER_STOP
	_background.gui_input.connect(_on_background_input)
	add_child(_background)

	if data.get("mist", false):
		add_child(PoisonMist.new())

	# Optional transparent layers stacked over the background during the conversation.
	for layer_path in data.get("start_layers", []):
		var layer := _make_layer(load(layer_path) as Texture2D)
		layer.set_meta("path", layer_path)
		layer.set_meta("persistent", layer_path in data.get("persistent_layers", []))
		if layer_path in data.get("pulse_layers", []):
			_pulse_layer = layer
			_pulse_image = (layer.texture as Texture2D).get_image()
			_shimmer(layer)
		if data.get("blink_layers", {}).has(layer_path):
			_blink(layer, load(data["blink_layers"][layer_path]) as Texture2D)
		layer.set_meta("shadowed", layer_path in data.get("shadow_layers", []))
		add_child(layer)
		_start_layers.append(layer)

	_scene_overlay = _make_layer(null)
	_scene_overlay.visible = false
	add_child(_scene_overlay)

	if data.get("id", "") == "vampire":
		_bats = BatFlock.new()
		add_child(_bats)

	_cloud_tex = AtlasTexture.new()
	var cloud_tex := _cloud_tex
	cloud_tex.atlas = load(data["bubble_texture"]) as Texture2D if data.has("bubble_texture") else GameState.SPEECH_BUBBLE_TEXTURE
	cloud_tex.region = data.get("bubble_region", GameState.SPEECH_BUBBLE_REGION)

	_bubble = _make_cloud(cloud_tex, data.get("bubble_rect", BUBBLE_RECT), CLOUD_OPACITY, false)
	_bubble_text = _make_bubble_text(data.get("cloud_text_color", CLOUD_TEXT_COLOR))
	_bubble.add_child(_bubble_text)

	_unicorn = _make_unicorn()
	add_child(_unicorn)

	_hint_badge = HintBadge.new()
	_hint_badge.clickable = data.has("hint_game")
	_hint_badge.pressed.connect(_on_hint_pressed)
	add_child(_hint_badge)

	# Choices live in their own mirrored cloud beside the unicorn, its tail pointing at him.
	_choices_bubble = _make_cloud(cloud_tex, data.get("choices_rect", CHOICES_RECT), CLOUD_OPACITY, true)
	_choices_bottom = _choices_bubble.position.y + _choices_bubble.size.y
	_choices_scroll = _make_choices_scroll()
	_choices_box = _make_choices_box()
	_choices_scroll.add_child(_choices_box)
	_choices_bubble.add_child(_choices_scroll)

	_build_outcome_panel(data.get("outcome_on_top", false))


## A translucent cloud picture placed on screen; only the cloud fades, never its children.
func _make_cloud(texture: Texture2D, rect: Rect2, opacity: float, mirrored: bool) -> TextureRect:
	var cloud := TextureRect.new()
	cloud.texture = texture
	cloud.flip_h = mirrored
	cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cloud.stretch_mode = TextureRect.STRETCH_SCALE
	cloud.position = rect.position
	cloud.size = rect.size
	cloud.self_modulate.a = opacity
	cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cloud)
	return cloud


func _make_bubble_text(color: Color) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_left = BUBBLE_TEXT_PADDING_X.x
	label.offset_right = -BUBBLE_TEXT_PADDING_X.y
	label.offset_top = TEXT_TOP
	label.offset_bottom = TEXT_TOP + TEXT_AREA_HEIGHT
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("normal_font", GameState.DIALOGUE_FONT)
	label.add_theme_color_override("default_color", color)
	return label


func _make_unicorn() -> TextureRect:
	var texture := UNICORN_TEXTURE
	var width: float = UNICORN_HEIGHT * texture.get_width() / texture.get_height()
	var unicorn := TextureRect.new()
	unicorn.texture = texture
	unicorn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	unicorn.stretch_mode = TextureRect.STRETCH_SCALE
	unicorn.flip_h = true
	unicorn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	unicorn.offset_left = -width + UNICORN_BLEED
	unicorn.offset_right = UNICORN_BLEED
	unicorn.offset_top = -UNICORN_HEIGHT
	unicorn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return unicorn


## Choices scroll inside the cloud when they are too many or too long to fit on screen.
func _make_choices_scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = CHOICES_INSET.x
	scroll.offset_top = CHOICES_INSET.y
	scroll.offset_right = -CHOICES_INSET.z
	scroll.offset_bottom = -CHOICES_INSET.w
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED  # enabled only when the choices outgrow the cloud
	return scroll


func _make_choices_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL  # fills the scroll so short lists stay centred
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", CHOICE_GAP)
	return box


## Characters whose ending art sits low on screen put the outcome text at the top.
func _build_outcome_panel(text_on_top: bool) -> void:
	_outcome_panel = PanelContainer.new()
	_outcome_panel.set_anchors_preset(Control.PRESET_TOP_WIDE if text_on_top else Control.PRESET_BOTTOM_WIDE)
	_outcome_panel.offset_left = OUTCOME_MARGIN_X
	_outcome_panel.offset_right = -OUTCOME_MARGIN_X
	_outcome_panel.offset_top = OUTCOME_MARGIN_Y if text_on_top else -(OUTCOME_MARGIN_Y + OUTCOME_HEIGHT)
	_outcome_panel.offset_bottom = OUTCOME_MARGIN_Y + OUTCOME_HEIGHT if text_on_top else -OUTCOME_MARGIN_Y
	_outcome_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = OUTCOME_PANEL_COLOR
	panel_style.set_corner_radius_all(OUTCOME_PANEL_RADIUS)
	panel_style.set_content_margin_all(OUTCOME_PANEL_PADDING)
	_outcome_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_outcome_panel)

	_outcome_label = RichTextLabel.new()
	_outcome_label.scroll_active = false
	_outcome_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outcome_label.add_theme_font_override("normal_font", GameState.STORY_FONT)
	_outcome_label.add_theme_font_size_override("normal_font_size", OUTCOME_FONT_SIZE)
	_outcome_label.add_theme_color_override("default_color", OUTCOME_TEXT_COLOR)
	_outcome_panel.add_child(_outcome_label)


func _unhandled_input(event: InputEvent) -> void:
	if SceneTransition.is_transitioning():
		return
	if _scene_only and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave_conversation()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int = int(event.keycode) - int(KEY_1)
		if not _locked and index >= 0 and index < _current_choices.size():
			get_viewport().set_input_as_handled()
			_select_choice(index)


## Swaps the art of the character's `expression_layer` to the node's `expression`, or back to the base art.
func _apply_expression(node_data: Dictionary) -> void:
	var data: Dictionary = GameState.get_character(GameState.selected_character_id)
	var base_path: String = data.get("expression_layer", "")
	if base_path.is_empty():
		return
	for layer in _start_layers:
		if layer.get_meta("path") == base_path:
			layer.texture = load(node_data.get("expression", base_path)) as Texture2D


## `shadow_layers` stay in shadow while the opening node shows; the shadow lifts once the conversation moves on.
func _update_shadow(node_key: String) -> void:
	var in_shadow: bool = node_key == GameState.get_selected_character().get("start_node", "start")
	var target: Color = SHADOW_COLOR if in_shadow else Color.WHITE
	for layer in _start_layers:
		if not layer.get_meta("shadowed", false) or layer.modulate == target:
			continue
		if in_shadow or not layer.is_inside_tree():
			layer.modulate = target
		else:
			create_tween().tween_property(layer, "modulate", target, SHADOW_LIFT_SECONDS)


## Voiceover clip of the selected character for a dialogue node key or a quest clip name.
func _voice_path(clip: String) -> String:
	return VOICE_PATH % [Localization.language, GameState.selected_character_id, clip]


func show_dialogue_node(node_key: String) -> void:
	if not _dialogue_nodes.has(node_key):
		_leave_conversation()
		return

	var node_data: Dictionary = _dialogue_nodes[node_key]
	_current_node = node_data
	_apply_expression(node_data)
	_update_shadow(node_key)
	if not node_data.get("choices", []).is_empty():
		GameState.dialogue_progress[GameState.selected_character_id] = node_key
	else:
		GameState.dialogue_progress.erase(GameState.selected_character_id)
		GameState.finish_conversation("converted" if node_data.get("converted", false) else "spared")
	Audio.play_narration(_voice_path(node_key))
	if _show_full_scene(node_data):
		return
	_showing_scene = false
	if node_data.has("effect"):
		_play_effect(load(node_data["effect"]) as AudioStream, EFFECT_SECONDS)
	_show_line(true)


## Puts the current node's line and choices into the clouds, typed out when animate is set.
func _show_line(animate: bool, animate_hint: bool = animate) -> void:
	var line_text: String = Localization.t(_current_node.get("text", ""))
	_current_choices = _current_node.get("choices", [])
	if _typewriter_tween and _typewriter_tween.is_running():
		_typewriter_tween.kill()
	_bubble_text.text = line_text
	_bubble_text.visible_ratio = 0.0 if animate else 1.0
	_bubble_text.offset_bottom = TEXT_TOP + TEXT_AREA_HEIGHT
	var quest_pending: bool = _hint_badge.clickable and not GameState.is_quest_complete(GameState.selected_character_id) and _current_choices.any(func(choice: Dictionary) -> bool: return choice.get("helps", false))
	_locked = quest_pending
	_rebuild_choices()
	_hint_badge.show_hint(_hint_tip_key(quest_pending), animate_hint)
	# Size the choices cloud as soon as the buttons have laid out, not after the (slower) text fit.
	await get_tree().process_frame
	_fit_choices_cloud()
	await TextFit.shrink_to_fit(_bubble_text, BUBBLE_FONT_SIZE)
	_compact_clouds()
	if animate:
		var duration: float = clampf(float(line_text.length()) / CHARS_PER_SECOND, 0.25, 2.2)
		_typewriter_tween = create_tween()
		_typewriter_tween.tween_property(_bubble_text, "visible_ratio", 1.0, duration)


## The tooltip of the hint icon: the quest to beat, a finished quest that can go on, or none.
func _hint_tip_key(quest_pending: bool) -> String:
	if quest_pending:
		return "ui.hint-ready"
	if _can_replay_quest():
		return "ui.hint-continue"
	return ""


## A won quest can be played again; a multi-level one only while a level is left.
func _can_replay_quest() -> bool:
	var data: Dictionary = GameState.get_selected_character()
	if not _hint_badge.clickable or not GameState.is_quest_complete(GameState.selected_character_id):
		return false
	var levels: int = data.get("hint_levels", 0)
	return levels == 0 or GameState.quest_levels.get(GameState.selected_character_id, 0) < levels


func _on_hint_pressed() -> void:
	if GameState.is_quest_complete(GameState.selected_character_id):
		_start_quest()
	else:
		_show_quest_intro()


func _show_quest_intro() -> void:
	if is_instance_valid(_quest_intro):
		return
	var intro_key: String = GameState.get_selected_character().get("quest_intro", "")
	if intro_key.is_empty():
		_start_quest()
		return
	_quest_intro = QuestIntroPopup.new()
	_quest_intro.setup(_cloud_tex, _choices_bubble.get_rect(), Localization.t(intro_key))
	_quest_intro.started.connect(func() -> void:
		Audio.stop_narration()
		_quest_intro.queue_free()
		_start_quest())
	add_child(_quest_intro)
	Audio.play_narration(_voice_path(QUEST_INTRO_CLIP))


## Maps a character's `hint_game` value to the QuestOverlay it opens.
func _create_quest_game(kind: String) -> QuestOverlay:
	match kind:
		"coins":
			return CoinCatch.new()
		"cards":
			return CardMatchingQuest.new()
		"dress":
			return DressUpQuest.new()
		"maze":
			return GlitterMaze.new()
		_:
			return PlaceholderQuest.new()


func _start_quest() -> void:
	var game: QuestOverlay = _create_quest_game(GameState.get_selected_character()["hint_game"])
	game.won.connect(_show_quest_reward.bind(game))
	if _bats:
		_bats.hide()  # the maze game flies its own
		game.tree_exited.connect(_bats.show)
	add_child(game)


## Unrolls the character's scroll over the won game; dismissing it returns to the conversation.
## A quest played again has no scroll: it goes straight back.
func _show_quest_reward(game: QuestOverlay) -> void:
	if GameState.is_quest_complete(GameState.selected_character_id):
		game.queue_free()
		_show_line(false, true)
		return
	var key: String = game.reward_scroll_key()
	if key.is_empty():
		key = GameState.get_selected_character().get("quest_scroll", "")
	var voice: Array[String] = [_voice_path(QUEST_SCROLL_CLIP)]
	var scroll := StoryScroll.new(func() -> String: return Localization.t(key), "scroll.return", voice)
	scroll.dismissed.connect(func() -> void:
		scroll.queue_free()
		game.queue_free()
		GameState.complete_quest(GameState.selected_character_id)
		_show_line(false, true))
	add_child(scroll)


## Re-translates whatever is on screen without replaying the line.
func _apply_language() -> void:
	if _current_node.is_empty():
		return
	if not _showing_scene:
		_show_line(false)
	elif not _outcome_key.is_empty():
		_outcome_label.text = Localization.t(_outcome_key)
		TextFit.shrink_to_fit(_outcome_label, OUTCOME_FONT_SIZE)


## Trims the speech cloud to its text.
func _compact_clouds() -> void:
	var text_height: float = float(_bubble_text.get_content_height())
	_bubble_text.offset_bottom = TEXT_TOP + text_height
	_bubble.size.y = maxf(MIN_CLOUD_HEIGHT, TEXT_TOP + text_height + BUBBLE_TAIL_SPACE)
	_fit_choices_cloud()


## Fits the choices cloud around its buttons, growing upward from its fixed bottom edge;
## the choices scroll only if they would not fit on screen.
func _fit_choices_cloud() -> void:
	if _current_choices.is_empty():
		return
	var wanted: float = _choices_box.get_combined_minimum_size().y + CHOICES_INSET.y + CHOICES_INSET.w
	var height: float = clampf(wanted, MIN_CLOUD_HEIGHT, maxf(MIN_CLOUD_HEIGHT, _choices_bottom - SCREEN_MARGIN))
	_choices_bubble.size.y = height
	_choices_bubble.position.y = _choices_bottom - height
	var overflows: bool = wanted > height + 0.5
	_choices_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if overflows else ScrollContainer.SCROLL_MODE_DISABLED


func _rebuild_choices() -> void:
	for child in _choices_box.get_children():
		_choices_box.remove_child(child)
		child.queue_free()
	_choices_bubble.visible = not _current_choices.is_empty()
	_choices_scroll.scroll_vertical = 0
	if _locked:
		_add_lock()
		return
	for i in range(_current_choices.size()):
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", GameState.DIALOGUE_FONT)
		btn.add_theme_font_size_override("font_size", CHOICE_FONT_SIZE)
		_style_choice_button(btn)
		btn.text = Localization.t(_current_choices[i].get("label", "ui.continue"))
		btn.pressed.connect(_select_choice.bind(i))
		_choices_box.add_child(btn)


func _add_lock() -> void:
	var lock := TextureButton.new()
	lock.texture_normal = LOCK_ICON
	lock.ignore_texture_size = true
	lock.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	lock.custom_minimum_size = LOCK_SIZE
	lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lock.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	lock.pressed.connect(_show_quest_intro)
	_choices_box.add_child(lock)


func _select_choice(index: int) -> void:
	if _locked:
		return
	if index < 0 or index >= _current_choices.size():
		return
	var next_key: String = _current_choices[index].get("next", "")
	if next_key.is_empty():
		GameState.finish_conversation("spared")
		_leave_conversation()
	else:
		show_dialogue_node(next_key)


## Replaces the whole screen with the node's `scene` illustration; returns true if shown.
func _show_full_scene(node_data: Dictionary) -> bool:
	var scene_path: String = node_data.get("scene", "")
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return false
	_current_choices = []
	_outcome_key = node_data.get("text", "")
	_showing_scene = true
	_play_scene_change(node_data)
	return true


## Swaps to the outcome illustration through a wash of colour: warm light and sparkles when
## the conversion succeeded, a slow fade through darkness when it did not.
func _play_scene_change(node_data: Dictionary) -> void:
	var scene_path: String = node_data["scene"]
	var outcome_text: String = node_data.get("text", "")
	var back_path: String = node_data.get("scene_back", "")
	var vanish_path: String = node_data.get("scene_vanish_from", "")
	var happy: bool = node_data.get("converted", false)
	var glow := ColorRect.new()
	glow.color = GLOW_COLOR if happy else GLOOM_COLOR
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_STOP
	glow.modulate.a = 0.0
	add_child(glow)

	var wash_in := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	wash_in.tween_property(glow, "modulate:a", 1.0, SCENE_WASH_IN)
	await wash_in.finished

	if not back_path.is_empty():
		_background.texture = load(back_path) as Texture2D
		_scene_overlay.texture = load(vanish_path if not vanish_path.is_empty() else scene_path) as Texture2D
		_scene_overlay.visible = true
	else:
		_background.texture = load(scene_path) as Texture2D
		_scene_overlay.visible = false
	# Persistent layers only stay when `scene` is drawn over the bare background; with a
	# `scene_back` the overlay already contains the character, so keeping one would ghost behind it.
	for layer in _start_layers:
		layer.visible = back_path.is_empty() and layer.get_meta("persistent", false)
	_background.mouse_filter = Control.MOUSE_FILTER_STOP
	for node in [_bubble, _choices_bubble, _unicorn, _hint_badge]:
		node.visible = false
	_outcome_label.text = Localization.t(outcome_text) if not outcome_text.is_empty() else ""
	_outcome_panel.visible = not outcome_text.is_empty()
	_outcome_panel.modulate.a = 0.0
	TextFit.shrink_to_fit(_outcome_label, OUTCOME_FONT_SIZE)

	if happy:
		_add_sparkles()
	if node_data.has("scene_sound"):
		_play_effect(load(node_data["scene_sound"]) as AudioStream)
	var wash_out := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	wash_out.tween_property(glow, "modulate:a", 0.0, SCENE_WASH_OUT)
	wash_out.parallel().tween_property(_outcome_panel, "modulate:a", 1.0, SCENE_WASH_OUT).set_delay(0.3)
	await wash_out.finished
	glow.queue_free()
	if not vanish_path.is_empty():
		await _vanish_into(scene_path)
	_scene_only = true


## Plays a sound owned by this scene, so leaving the conversation also ends it; a positive max_seconds cuts it short. One effect at a time:
## a new one replaces the one still playing.
func _play_effect(stream: AudioStream, max_seconds: float = 0.0) -> void:
	if _effect_cut:
		_effect_cut.kill()
	if _effect_player == null:
		_effect_player = AudioStreamPlayer.new()
		add_child(_effect_player)
	_effect_player.stream = stream
	_effect_player.play()
	if max_seconds > 0.0:
		_effect_cut = create_tween()
		_effect_cut.tween_callback(_effect_player.stop).set_delay(max_seconds)


## Holds the art the scene opened on, then fades it out and fades in the final scene art.
func _vanish_into(final_path: String) -> void:
	await get_tree().create_timer(VANISH_HOLD).timeout
	var fade_out := create_tween()
	fade_out.tween_property(_scene_overlay, "modulate:a", 0.0, VANISH_FADE)
	await fade_out.finished
	_scene_overlay.texture = load(final_path) as Texture2D
	_scene_overlay.modulate.a = 1.0


func _add_sparkles() -> void:
	var sparkles := CPUParticles2D.new()
	sparkles.position = SPARKLE_ORIGIN
	sparkles.emitting = true
	sparkles.one_shot = true
	sparkles.explosiveness = 0.2
	sparkles.amount = 70
	sparkles.lifetime = SPARKLE_LIFETIME
	sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparkles.emission_rect_extents = GLINT_SPREAD_EXTENTS
	sparkles.direction = Vector2.UP
	sparkles.spread = 25.0
	sparkles.gravity = Vector2.ZERO
	sparkles.initial_velocity_min = 120.0
	sparkles.initial_velocity_max = 320.0
	sparkles.scale_amount_min = 2.0
	sparkles.scale_amount_max = 5.0
	var fade := Gradient.new()
	fade.colors = SPARKLE_COLORS
	fade.offsets = SPARKLE_OFFSETS
	sparkles.color_ramp = fade
	add_child(sparkles)
	get_tree().create_timer(sparkles.lifetime + 0.5).timeout.connect(sparkles.queue_free)


func _on_background_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_pulse(event.position)
	if _scene_only and event is InputEventMouseButton and event.pressed:
		_leave_conversation()


## Briefly shows `closed_eyes` over the layer at random intervals, for as long as the scene lives.
func _blink(layer: TextureRect, closed_eyes: Texture2D) -> void:
	var lids := _make_layer(closed_eyes)
	lids.visible = false
	layer.add_child(lids)
	while is_inside_tree():
		await get_tree().create_timer(randf_range(BLINK_GAP.x, BLINK_GAP.y)).timeout
		lids.visible = true
		await get_tree().create_timer(BLINK_TIME).timeout
		lids.visible = false


## A slow glint that tells the player the layer can be clicked.
func _shimmer(layer: TextureRect) -> void:
	var glint := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	glint.tween_property(layer, "self_modulate", SHIMMER_COLOR, SHIMMER_TIME)
	glint.tween_property(layer, "self_modulate", Color.WHITE, SHIMMER_TIME)


## Pulsates the clickable layer for 3 seconds when its opaque pixels are clicked.
func _try_pulse(pos: Vector2) -> void:
	if _pulse_layer == null or not _pulse_layer.visible or _pulse_image == null:
		return
	var local := pos - _pulse_layer.global_position
	var scale_f := maxf(_pulse_layer.size.x / _pulse_image.get_width(), _pulse_layer.size.y / _pulse_image.get_height())
	var offset := (_pulse_layer.size - _pulse_image.get_size() * scale_f) / 2.0
	var px := Vector2i((local - offset) / scale_f)
	if px.x < 0 or px.y < 0 or px.x >= _pulse_image.get_width() or px.y >= _pulse_image.get_height():
		return
	if _pulse_image.get_pixelv(px).a < 0.1:
		return
	var bounds := _pulse_image.get_used_rect()
	_pulse_layer.pivot_offset = (Vector2(bounds.get_center()) * scale_f) + offset
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(func(t: float) -> void:
		var k := 1.0 + PULSE_AMPLITUDE * sin(t * TAU * PULSE_WAVES)
		_pulse_layer.scale = Vector2(k, k), 0.0, 1.0, PULSE_SECONDS)
	_pulse_tween.tween_callback(func() -> void: _pulse_layer.scale = Vector2.ONE)
	_emit_sparkles(_pulse_layer.global_position + _pulse_layer.pivot_offset, bounds.size * scale_f)


## A few soft golden sparkles drifting off the cat while it pulses.
func _emit_sparkles(center: Vector2, extent: Vector2) -> void:
	if _sparkles == null:
		var tex := GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 16
		tex.height = 16
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 0.95, 0.6, 1), Color(1, 0.85, 0.4, 0)])
		tex.gradient = grad
		_sparkles = CPUParticles2D.new()
		_sparkles.texture = tex
		_sparkles.amount = GLINT_COUNT
		_sparkles.lifetime = GLINT_LIFETIME
		_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_sparkles.direction = Vector2.UP
		_sparkles.spread = GLINT_SPREAD
		_sparkles.gravity = Vector2.ZERO
		_sparkles.initial_velocity_min = GLINT_SPEED.x
		_sparkles.initial_velocity_max = GLINT_SPEED.y
		_sparkles.scale_amount_min = GLINT_SIZE.x
		_sparkles.scale_amount_max = GLINT_SIZE.y
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		_sparkles.color_ramp = fade
		add_child(_sparkles)
	_sparkles.position = center
	_sparkles.emission_rect_extents = extent * GLINT_AREA
	_sparkles.emitting = false
	_sparkles.emitting = true
	_sparkle_run += 1
	var run := _sparkle_run
	get_tree().create_timer(PULSE_SECONDS).timeout.connect(func() -> void:
		if run == _sparkle_run:
			_sparkles.emitting = false)


func _exit_tree() -> void:
	Audio.stop_narration()


func _leave_conversation() -> void:
	SceneTransition.change_scene(GameState.MAP_SCENE)


## Soft translucent pill that sits quietly inside the cloud.
func _style_choice_button(btn: Button) -> void:
	for state in CHOICE_ALPHA:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, CHOICE_ALPHA[state])
		box.set_corner_radius_all(CHOICE_CORNER_RADIUS)
		box.content_margin_left = CHOICE_PADDING.x
		box.content_margin_right = CHOICE_PADDING.x
		box.content_margin_top = CHOICE_PADDING.y
		box.content_margin_bottom = CHOICE_PADDING.y
		btn.add_theme_stylebox_override(state, box)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(color_name, CLOUD_TEXT_COLOR)
