class_name KeyboardFocus
## Shared keyboard support: the gold focus ring, making plain Controls focusable, and the
## "press Enter or Space to continue" check used by screens that otherwise wait for a click.

const RING_COLOR: Color = Color(1.0, 0.82, 0.25)
const RING_WIDTH: int = 3
const RING_MARGIN: int = 3
const IGNORED_KEYS: Array[Key] = [KEY_ESCAPE, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]  # Esc pauses; modifiers are held for shortcuts
const NAVIGATION_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept", &"ui_focus_next"]


## A transparent outline drawn over a focused control.
static func ring_style(radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = RING_COLOR
	style.set_border_width_all(RING_WIDTH)
	style.set_corner_radius_all(radius)
	style.set_expand_margin_all(RING_MARGIN)
	return style


## Lets a Control that is not a Button take the focus: it shows the ring while focused and calls
## `on_activate` when Enter or Space is pressed on it.
static func make_activatable(control: Control, on_activate: Callable, radius: int = 10) -> void:
	control.focus_mode = Control.FOCUS_ALL
	if control is Container:
		# A container would lay a ring child out as one more item, so the ring is drawn by the control itself.
		var style := ring_style(radius)
		control.draw.connect(func() -> void:
			if control.has_focus():
				control.draw_style_box(style, Rect2(Vector2.ZERO, control.size)))
		control.focus_entered.connect(control.queue_redraw)
		control.focus_exited.connect(control.queue_redraw)
	else:
		var ring := Panel.new()
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_theme_stylebox_override("panel", ring_style(radius))
		ring.visible = false
		control.add_child(ring)
		control.focus_entered.connect(ring.show)
		control.focus_exited.connect(ring.hide)
	control.gui_input.connect(func(event: InputEvent) -> void:
		if is_confirm(event):
			control.accept_event()
			on_activate.call())


## True for a fresh Enter, Keypad Enter or Space press.
static func is_confirm(event: InputEvent) -> bool:
	return event.is_action_pressed(&"ui_accept") and not event.is_echo()


## True for a fresh key press other than Esc (which pauses), or a left click.
static func is_any_press(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.pressed and not key.echo and key.physical_keycode not in IGNORED_KEYS
	var click := event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT


## Keyboard users start navigating with an arrow key, Tab or Enter while nothing has the focus:
## that press puts the focus on `first` instead of being lost. Returns true when it did.
static func wake(viewport: Viewport, event: InputEvent, first: Control) -> bool:
	if first == null or not first.is_visible_in_tree() or first.focus_mode == Control.FOCUS_NONE or viewport.gui_get_focus_owner() != null:
		return false
	for action in NAVIGATION_ACTIONS:
		if event.is_action_pressed(action):
			first.grab_focus()
			viewport.set_input_as_handled()
			return true
	return false
