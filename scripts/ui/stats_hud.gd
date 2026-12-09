extends CanvasLayer
## Top-centre stats bar: an icon with its score below, and a tooltip below on hover (Autoload: StatsHud).

const BAR_SCALE: float = 0.6  # the whole bar, plate and contents, relative to the plate picture
const ICON_SIZE: float = 30.0 * BAR_SCALE
const ROW_TOP: float = 4.0
const PLATE_TEXTURE: Texture2D = preload("res://assets/ui/stats_plate.png")
const PLATE_BOTTOM_GAP: float = 14.0 * BAR_SCALE  # from the score labels to the plate's inner bottom edge
const PLATE_BOTTOM_FRAME: float = 17.0 * BAR_SCALE  # the plate's bottom border, in picture pixels
const ROW_SEPARATION: int = roundi(72 * BAR_SCALE)  # spreads the four icons across the plate
const POPUP_FONT_SIZE: int = 20
const POPUP_OUTLINE_SIZE: int = 6
const POPUP_HEIGHT: float = 28.0
const POPUP_GAP: float = 4.0
const POPUP_DRIFT: float = 10.0
const POPUP_FADE_IN: float = 0.25
const POPUP_HOLD: float = 2.0
const POPUP_FADE_OUT: float = 0.6
const GAIN_COLOR: Color = Color(0.45, 0.95, 0.5)
const LOSS_COLOR: Color = Color(1.0, 0.4, 0.4)
const OUTLINE_COLOR: Color = Color(0.05, 0.02, 0.08)
const SCORE_FONT_SIZE: int = roundi(11 * BAR_SCALE)
const SCORE_OUTLINE_SIZE: int = 4
const TOOLTIP_MARGIN: float = 8.0
const NARRATION_SPEED: float = 1.1
const NARRATION_PATH: String = "res://assets/audio/narration/%s/%s.ogg"  # language, stat id
const TOUR_SHADE: Color = Color(0.0, 0.0, 0.0, 0.6)
const TOUR_UNLIT: Color = Color(1.0, 1.0, 1.0, 0.3)
const TOUR_LIT: Color = Color(1.6, 1.6, 1.6)  # above 1 so the lit icon glows
const TOUR_HINT_FONT_SIZE: int = 16
const STATS: Array[Dictionary] = [
	{"id": "love", "icon": "res://assets/ui/stats/love.png"},
	{"id": "faith", "icon": "res://assets/ui/stats/faith.png"},
	{"id": "justice", "icon": "res://assets/ui/stats/justice.png"},
	{"id": "magic", "icon": "res://assets/ui/stats/magic.png"},
]

var _score_labels: Dictionary = {}
var _row: HBoxContainer
var _plate: TextureRect
var _tooltip: PanelContainer
var _tooltip_label: Label
var _forced_hidden: bool = false
var _stat_boxes: Dictionary = {}
var _pending_changes: Dictionary = {}
var _showing_popups: bool = false
var _tour_shade: ColorRect
var _tour_hint: Label
var _touring: bool = false
var _tour_id: int = 0  # changes whenever a tour starts or ends, so a stale tour loop can tell it was cut short

signal _tour_advanced


func _ready() -> void:
	layer = 100
	GameState.stat_changed.connect(_on_stat_changed)
	process_mode = Node.PROCESS_MODE_ALWAYS

	_plate = TextureRect.new()
	_plate.texture = PLATE_TEXTURE
	_plate.stretch_mode = TextureRect.STRETCH_KEEP  # drawn at its own size, never stretched
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)

	_row = HBoxContainer.new()
	_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_row.offset_top = ROW_TOP
	_row.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(_row)

	for stat in STATS:
		_row.add_child(_make_stat(stat))

	_tooltip = PanelContainer.new()
	_tooltip.visible = false
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.05, 0.14, 0.95)
	style.border_color = Color(0.88, 0.74, 0.42, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(7)
	_tooltip.add_theme_stylebox_override("panel", style)
	_tooltip_label = Label.new()
	_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_label.custom_minimum_size.x = 170.0
	_tooltip_label.add_theme_font_size_override("font_size", 11)
	_tooltip.add_child(_tooltip_label)
	add_child(_tooltip)

	_row.item_rect_changed.connect(_fit_plate)
	GameState.view_changed.connect(_refresh_visibility)
	_fit_plate.call_deferred()
	_refresh_visibility.call_deferred()  # the first scene is not in the tree yet


## Hides the bar on the menu, the monologue and in dialogues, and plays the stat changes that piled up while it was away.
func _refresh_visibility() -> void:
	var shown: bool = not GameState.is_intro_scene() and not GameState.is_scene_open(GameState.DIALOGUE_SCENE) and not _forced_hidden
	_row.visible = shown
	_plate.visible = shown
	if not shown:
		_tooltip.visible = false
		_end_tour()
	elif not _pending_changes.is_empty() and not _showing_popups:
		_show_delta_popups()


## Greys out the screen and lights the stats one by one, each with its tooltip; every click moves on. Returns after the last one.
func play_intro_tour() -> void:
	if _touring:
		return
	_touring = true
	_tour_id += 1
	_tour_shade = ColorRect.new()
	_tour_shade.color = TOUR_SHADE
	_tour_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tour_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_tour_shade.gui_input.connect(_on_tour_shade_input)
	add_child(_tour_shade)
	move_child(_tour_shade, 0)  # under the plate and the stats, over the scene
	_tour_hint = Label.new()
	_tour_hint.text = Localization.t("stats.tour-hint")
	_tour_hint.add_theme_font_size_override("font_size", TOUR_HINT_FONT_SIZE)
	_tour_hint.add_theme_color_override("font_color", Color.WHITE)
	_tour_hint.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	_tour_hint.add_theme_constant_override("outline_size", SCORE_OUTLINE_SIZE)
	_tour_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tour_hint.visible = false
	add_child(_tour_hint)
	for stat in STATS:
		var box: Control = _stat_boxes[stat["id"]]
		box.modulate = TOUR_UNLIT
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tour_id: int = _tour_id
	for stat in STATS:
		(_stat_boxes[stat["id"]] as Control).modulate = TOUR_LIT
		await _show_tooltip(_stat_boxes[stat["id"]], stat["id"])
		if tour_id != _tour_id:
			return  # the tour was cut short (e.g. a restart) while waiting; _end_tour already reset everything
		_place_tour_hint()
		Audio.play_narration(NARRATION_PATH % [Localization.language, stat["id"]], NARRATION_SPEED)
		await _tour_advanced
		if tour_id != _tour_id:
			return
		(_stat_boxes[stat["id"]] as Control).modulate = TOUR_UNLIT
	_end_tour()


## The reminder sits centred just under the tooltip.
func _place_tour_hint() -> void:
	if not _touring:
		return
	_tour_hint.visible = true
	_tour_hint.reset_size()
	var tip := _tooltip.get_global_rect()
	_tour_hint.position = Vector2(tip.get_center().x - _tour_hint.size.x * 0.5, tip.end.y + TOOLTIP_MARGIN)


## _input, not _unhandled_input: a focused button underneath (a map tag) would otherwise take the Enter first.
func _input(event: InputEvent) -> void:
	if _touring and not get_tree().paused and KeyboardFocus.is_confirm(event):
		get_viewport().set_input_as_handled()
		_tour_advanced.emit()


func _on_tour_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_tour_advanced.emit()


func _end_tour() -> void:
	if not _touring:
		return
	_touring = false
	_tour_id += 1
	Audio.stop_narration()
	_tour_shade.queue_free()
	_tour_hint.queue_free()
	for box: Control in _stat_boxes.values():
		box.modulate = Color.WHITE
		box.mouse_filter = Control.MOUSE_FILTER_STOP
	_tooltip.visible = false
	_tour_advanced.emit()


## The plate follows the row, which changes size with its scores and the window.
func _fit_plate() -> void:
	var rect := _row.get_global_rect()
	var plate_size := PLATE_TEXTURE.get_size() * BAR_SCALE
	var bottom := rect.end.y + PLATE_BOTTOM_GAP + PLATE_BOTTOM_FRAME
	_plate.size = PLATE_TEXTURE.get_size()
	_plate.scale = Vector2.ONE * BAR_SCALE
	_plate.position = Vector2(rect.get_center().x - plate_size.x / 2.0, bottom - plate_size.y)


## Hides the bar, e.g. while a full-screen ending scene is shown.
func set_forced_hidden(value: bool) -> void:
	_forced_hidden = value
	_refresh_visibility()


func _on_stat_changed(stat_id: String, _value: int, applied_delta: int) -> void:
	_refresh(stat_id)
	if applied_delta != 0:
		_pending_changes[stat_id] = int(_pending_changes.get(stat_id, 0)) + applied_delta
		_refresh_visibility()


func _show_delta_popups() -> void:
	_showing_popups = true
	var deltas := _pending_changes.duplicate()
	_pending_changes.clear()
	await get_tree().process_frame  # let the freshly shown row lay out
	var values: Array = deltas.values()
	if values.any(func(delta: int) -> bool: return delta > 0):
		Audio.play_stat_change(true)
	if values.any(func(delta: int) -> bool: return delta < 0):
		Audio.play_stat_change(false)
	for stat_id in deltas:
		var delta: int = deltas[stat_id]
		var box := _stat_boxes[stat_id] as Control
		var rect := box.get_global_rect()
		var label := Label.new()
		label.text = "%+d" % delta
		label.add_theme_font_size_override("font_size", POPUP_FONT_SIZE)
		label.add_theme_color_override("font_color", GAIN_COLOR if delta > 0 else LOSS_COLOR)
		label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
		label.add_theme_constant_override("outline_size", POPUP_OUTLINE_SIZE)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.custom_minimum_size = Vector2(rect.size.x, POPUP_HEIGHT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(rect.position.x, rect.end.y + POPUP_GAP)
		label.modulate.a = 0.0
		add_child(label)
		var tween := create_tween()
		tween.tween_property(label, "modulate:a", 1.0, POPUP_FADE_IN)
		tween.parallel().tween_property(label, "position:y", label.position.y + POPUP_DRIFT, POPUP_FADE_IN)
		tween.tween_interval(POPUP_HOLD)
		tween.tween_property(label, "modulate:a", 0.0, POPUP_FADE_OUT)
		tween.tween_callback(label.queue_free)
	_showing_popups = false


func _make_stat(stat: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_constant_override("separation", 2)

	var icon := TextureRect.new()
	icon.texture = load(stat["icon"]) as Texture2D
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)

	var score := Label.new()
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score.add_theme_font_size_override("font_size", SCORE_FONT_SIZE)
	score.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	score.add_theme_constant_override("outline_size", SCORE_OUTLINE_SIZE)
	score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(score)
	_score_labels[stat["id"]] = score
	_stat_boxes[stat["id"]] = box
	_refresh(stat["id"])

	box.mouse_entered.connect(_show_tooltip.bind(box, stat["id"]))
	box.mouse_exited.connect(_hide_tooltip)
	return box


func _refresh(stat_id: String) -> void:
	if _score_labels.has(stat_id):
		(_score_labels[stat_id] as Label).text = "%d/%d" % [GameState.stats[stat_id], GameState.STAT_MAX]


func _show_tooltip(anchor: Control, stat_id: String) -> void:
	_tooltip_label.text = Localization.t("stats.%s.tip" % stat_id)
	_tooltip.reset_size()
	_tooltip.visible = true
	await get_tree().process_frame
	var viewport_width: float = get_viewport().get_visible_rect().size.x
	var rect := anchor.get_global_rect()
	var x: float = clampf(rect.get_center().x - _tooltip.size.x * 0.5, TOOLTIP_MARGIN, viewport_width - _tooltip.size.x - TOOLTIP_MARGIN)
	_tooltip.position = Vector2(x, rect.end.y + TOOLTIP_MARGIN)


func _hide_tooltip() -> void:
	_tooltip.visible = false
