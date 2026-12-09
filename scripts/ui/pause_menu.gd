extends CanvasLayer
## Corner buttons (back, settings, pause) plus the gray pause overlay with a Resume/Restart/Exit card (Autoload: PauseMenu).
## Hidden on the menu and the unicorn monologue.

const BACK_BUTTON_POS: Vector2 = Vector2(16, 10)
const SETTINGS_BUTTON_POS: Vector2 = Vector2(64, 10)
const PAUSE_BUTTON_POS: Vector2 = Vector2(112, 10)
const BACK_ICON: Texture2D = preload("res://assets/ui/back.png")
const SETTINGS_ICON: Texture2D = preload("res://assets/ui/settings.png")
const CORNER_BUTTON_SIZE: Vector2 = Vector2(40, 40)
const MENU_BUTTON_SIZE: Vector2 = Vector2(220, 56)
const OVERLAY_COLOR: Color = Color(0.25, 0.25, 0.25, 0.8)
const MENU_GAP: int = 18
const ICON_PADDING: int = 6
const BACK_ICON_PADDING: int = 11  # the arrow reads smaller than the gear
const BEIGE_NORMAL: Color = Color(0.91, 0.84, 0.70)
const BEIGE_HOVER: Color = Color(0.96, 0.90, 0.78)
const BEIGE_PRESSED: Color = Color(0.82, 0.74, 0.60)
const BEIGE_BORDER: Color = Color(0.62, 0.50, 0.36)
const BEIGE_TEXT: Color = Color(0.30, 0.20, 0.12)
const BEIGE_RADIUS: int = 8
const BEIGE_BORDER_WIDTH: int = 2

var _button: Button
var _purse: CoinPurse
var _back_button: Button
var _overlay: ColorRect
var _title: Label
var _resume_button: Button
var _restart_button: Button
var _exit_button: Button
var _settings_button: Button
var _settings_panel: SettingsPanel
var _ending: bool = false


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS

	_back_button = _make_corner_button("", BACK_BUTTON_POS, _go_back)
	_settings_button = _make_corner_button("", SETTINGS_BUTTON_POS, open_settings)
	_set_button_icon(_back_button, BACK_ICON, BACK_ICON_PADDING)
	_set_button_icon(_settings_button, SETTINGS_ICON, ICON_PADDING)
	_button = _make_corner_button("II", PAUSE_BUTTON_POS, _pause)

	_purse = CoinPurse.new()
	add_child(_purse)

	_overlay = ColorRect.new()
	_overlay.color = OVERLAY_COLOR
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var card := MenuPanel.new()
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", MENU_GAP)
	card.add_child(box)

	_title = MenuPanel.make_title()
	box.add_child(_title)
	box.add_child(MenuPanel.make_separator())

	_resume_button = _make_menu_button(_resume)
	box.add_child(_resume_button)
	_restart_button = _make_menu_button(_restart)
	box.add_child(_restart_button)
	_exit_button = _make_menu_button(_exit_game)
	box.add_child(_exit_button)
	_settings_panel = SettingsPanel.new(OVERLAY_COLOR)
	_settings_panel.closed.connect(_close_settings)
	add_child(_settings_panel)

	Localization.language_changed.connect(_apply_language)
	_set_ending_mode(false)
	GameState.view_changed.connect(_refresh_buttons)
	_refresh_buttons.call_deferred()  # the first scene is not in the tree yet


func _make_menu_button(on_pressed: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = MENU_BUTTON_SIZE
	MenuButtonStyle.apply(button)
	button.pressed.connect(on_pressed)
	return button


func _set_button_icon(button: Button, icon: Texture2D, padding: int) -> void:
	button.icon = icon
	button.expand_icon = true
	for style_name in ["normal", "hover", "pressed"]:
		(button.get_theme_stylebox(style_name) as StyleBoxFlat).set_content_margin_all(padding)


func _make_corner_button(label: String, pos: Vector2, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = CORNER_BUTTON_SIZE
	button.position = pos
	button.pressed.connect(on_pressed)
	button.add_theme_stylebox_override("normal", _beige_style(BEIGE_NORMAL))
	button.add_theme_stylebox_override("hover", _beige_style(BEIGE_HOVER))
	button.add_theme_stylebox_override("pressed", _beige_style(BEIGE_PRESSED))
	button.add_theme_stylebox_override("focus", KeyboardFocus.ring_style(BEIGE_RADIUS))
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, BEIGE_TEXT)
	add_child(button)
	return button


func _beige_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(BEIGE_RADIUS)
	style.set_border_width_all(BEIGE_BORDER_WIDTH)
	style.border_color = BEIGE_BORDER
	return style


func _refresh_buttons() -> void:
	if not is_inside_tree():
		return  # a quest closing while the game quits
	var intro: bool = GameState.is_intro_scene()
	var in_quest: bool = not get_tree().get_nodes_in_group(GameState.QUEST_GROUP).is_empty()
	var panels_closed: bool = not _overlay.visible and not _settings_panel.visible
	_button.visible = not intro and panels_closed
	_settings_button.visible = _button.visible
	var purse_free: bool = get_tree().get_nodes_in_group(GameState.QUEST_GROUP).all(func(quest: QuestOverlay) -> bool: return quest.shows_coin_purse)
	_purse.visible = _button.visible and purse_free
	_back_button.visible = panels_closed and (in_quest or (_button.visible and GameState.is_scene_open(GameState.DIALOGUE_SCENE)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_overlay.visible or _settings_panel.visible or _button.visible):
		if _settings_panel.visible:
			_close_settings()
		elif _overlay.visible:
			if _resume_button.visible:
				_resume()
			else:
				return
		else:
			_pause()
		get_viewport().set_input_as_handled()


## The closing screen: like the pause screen, but the only way forward is Restart.
func show_ending() -> void:
	GameState.clear_save()
	_set_ending_mode(true)
	_pause()


func _set_ending_mode(ending: bool) -> void:
	_ending = ending
	_resume_button.visible = not ending
	_apply_language()


func _apply_language() -> void:
	_button.tooltip_text = Localization.t("ui.pause")
	_back_button.tooltip_text = Localization.t("ui.back")
	_title.text = Localization.t("ui.the-end" if _ending else "ui.paused")
	_resume_button.text = Localization.t("ui.resume")
	_restart_button.text = Localization.t("ui.restart")
	_exit_button.text = Localization.t("ui.exit")
	_settings_button.tooltip_text = Localization.t("ui.settings")


func _go_back() -> void:
	var from_quest: bool = not get_tree().get_nodes_in_group(GameState.QUEST_GROUP).is_empty()
	SceneTransition.change_scene(GameState.DIALOGUE_SCENE if from_quest else GameState.MAP_SCENE)


func _pause() -> void:
	_overlay.visible = true
	get_tree().paused = true
	_refresh_buttons()
	(_restart_button if _ending else _resume_button).grab_focus()


## Also opened from the main menu, where the corner button is hidden.
func open_settings() -> void:
	_settings_panel.visible = true
	get_tree().paused = true
	_refresh_buttons()
	_settings_panel.focus_first()


func _close_settings() -> void:
	_settings_panel.visible = false
	get_tree().paused = false
	_refresh_buttons()


func _resume() -> void:
	_overlay.visible = false
	get_tree().paused = false
	_refresh_buttons()


func _restart() -> void:
	if SceneTransition.is_transitioning():
		return  # the scene change would be dropped after the progress was already wiped
	_set_ending_mode(false)
	_resume()
	GameState.reset_state()
	SceneTransition.change_scene(GameState.MENU_SCENE)


func _exit_game() -> void:
	if OS.has_feature("web"):
		# Browsers usually refuse to close a tab the page didn't open, so fall back to the menu.
		JavaScriptBridge.eval("window.close()")
		_restart()
		return
	get_tree().quit()
