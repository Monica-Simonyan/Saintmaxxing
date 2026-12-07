class_name MazeScenery
extends RefCounted
## The glitter maze's backdrop dressing: a dark vignette and slow red specks drifting upward.

const VIGNETTE_COLOR: Color = Color(0.03, 0.0, 0.02, 0.55)
const VIGNETTE_CLEAR_UNTIL: float = 0.55  # share of the radius that stays untouched
const MOTE_COUNT: int = 16
const MOTE_SECONDS: float = 8.0
const MOTE_SPEED_RANGE: Vector2 = Vector2(8.0, 28.0)
const MOTE_SIZE_RANGE: Vector2 = Vector2(1.5, 4.0)
const MOTE_COLOR: Color = Color(0.9, 0.2, 0.25, 0.35)


static func add_vignette(parent: Control) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(VIGNETTE_COLOR, 0.0))
	gradient.set_color(1, VIGNETTE_COLOR)
	gradient.add_point(VIGNETTE_CLEAR_UNTIL, Color(VIGNETTE_COLOR, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var vignette := TextureRect.new()
	vignette.texture = texture
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(vignette)


static func add_motes(parent: Control) -> void:
	var motes := CPUParticles2D.new()
	motes.position = parent.size / 2.0
	motes.amount = MOTE_COUNT
	motes.lifetime = MOTE_SECONDS
	motes.preprocess = MOTE_SECONDS
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = parent.size / 2.0
	motes.direction = Vector2.UP
	motes.spread = 25.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = MOTE_SPEED_RANGE.x
	motes.initial_velocity_max = MOTE_SPEED_RANGE.y
	motes.scale_amount_min = MOTE_SIZE_RANGE.x
	motes.scale_amount_max = MOTE_SIZE_RANGE.y
	motes.color = MOTE_COLOR
	parent.add_child(motes)
