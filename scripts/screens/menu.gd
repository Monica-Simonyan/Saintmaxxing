extends Control

const UNICORN_TEXTURE: Texture2D = preload("res://assets/characters/unicorn/unicorn_hair.png")

const BUTTON_SIZE: Vector2 = Vector2(340, 56)
const BUTTON_FONT_SIZE: int = 24
const PLAY_FONT_SIZE: int = 28
const MENU_GAP: int = 14

@onready var play_button: Button = $CenterContainer/MarginContainer/PlayButton
@onready var unicorn: TextureRect = $PortraitTexture

var _starting: bool = false
var _new_game_button: Button
var _settings_button: Button
var _exit_button: Button
var _confirm: ConfirmPanel


func _ready() -> void:
	MenuButtonStyle.apply(play_button, PLAY_FONT_SIZE)
	play_button.pressed.connect(_on_play_pressed)
	_build_buttons()
	_apply_language()
	unicorn.texture = UNICORN_TEXTURE
	unicorn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	unicorn.stretch_mode = TextureRect.STRETCH_SCALE
	unicorn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	UnicornPose.apply(unicorn, get_viewport_rect().size.x, 0.0)


## Stacks New Game, Settings and Exit under Play.
func _build_buttons() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", MENU_GAP)
	var holder: Node = play_button.get_parent()
	holder.add_child(column)
	play_button.reparent(column, false)

	_new_game_button = Button.new()
	_new_game_button.custom_minimum_size = BUTTON_SIZE
	_new_game_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_new_game_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MenuButtonStyle.apply(_new_game_button, BUTTON_FONT_SIZE)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_new_game_button.visible = GameState.has_save()
	column.add_child(_new_game_button)

	_settings_button = _add_option_button(column, PauseMenu.open_settings)
	if not OS.has_feature("web"):  # a browser tab can't be closed by the page
		_exit_button = _add_option_button(column, get_tree().quit)


func _add_option_button(column: Container, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MenuButtonStyle.apply(button, BUTTON_FONT_SIZE)
	button.pressed.connect(on_pressed)
	column.add_child(button)
	return button


func _unhandled_input(event: InputEvent) -> void:
	KeyboardFocus.wake(get_viewport(), event, play_button)


func _apply_language() -> void:
	play_button.text = Localization.t("menu.continue" if GameState.has_save() else "menu.start")
	_new_game_button.text = Localization.t("menu.new-game")
	_settings_button.text = Localization.t("ui.settings")
	if _exit_button:
		_exit_button.text = Localization.t("ui.exit")


func _on_play_pressed() -> void:
	if _starting:
		return
	_starting = true
	play_button.disabled = true
	if GameState.has_save() and GameState.load_game():
		SceneTransition.change_scene(GameState.MAP_SCENE, 0.2)
	else:
		SceneTransition.change_scene(GameState.UNICORN_MONOLOGUE_SCENE, 0.2)


## Wiping a save is irreversible, so it asks first.
func _on_new_game_pressed() -> void:
	if _starting or _confirm:
		return
	_confirm = ConfirmPanel.new("menu.new-game-confirm", "menu.new-game-erase", "ui.cancel")
	_confirm.cancelled.connect(_close_confirm)
	_confirm.confirmed.connect(_start_new_game)
	add_child(_confirm)


func _close_confirm() -> void:
	_confirm.queue_free()
	_confirm = null
	_new_game_button.grab_focus()


func _start_new_game() -> void:
	_starting = true
	_confirm.queue_free()
	GameState.clear_save()
	GameState.reset_state()
	SceneTransition.change_scene(GameState.UNICORN_MONOLOGUE_SCENE, 0.2)
