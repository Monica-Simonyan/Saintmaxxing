class_name GoldDust
extends CPUParticles2D
## Tiny glowing yellow motes drifting slowly in every direction over the whole screen, like dust in a sunbeam.

const MOTE_COUNT: int = 70
const LIFETIME: float = 8.0
const SPEED: Vector2 = Vector2(8.0, 30.0)
const SCALE: Vector2 = Vector2(0.12, 0.4)  # of the 64 px glow
const GLOW_SIZE: int = 64
const COLORS: PackedColorArray = [Color(1.0, 0.9, 0.4, 0.0), Color(1.0, 0.88, 0.35, 0.9), Color(1.0, 0.8, 0.2, 0.0)]
const OFFSETS: PackedFloat32Array = [0.0, 0.3, 1.0]


## Fills `area` (the size of the screen) with drifting dust.
func _init(area: Vector2 = Vector2.ZERO) -> void:
	position = area / 2.0
	amount = MOTE_COUNT
	lifetime = LIFETIME
	preprocess = LIFETIME  # the air is already full when it appears
	emission_shape = EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = area / 2.0
	direction = Vector2.UP
	spread = 180.0
	gravity = Vector2.ZERO
	initial_velocity_min = SPEED.x
	initial_velocity_max = SPEED.y
	scale_amount_min = SCALE.x
	scale_amount_max = SCALE.y
	texture = _make_glow()
	var fade := Gradient.new()
	fade.colors = COLORS
	fade.offsets = OFFSETS
	color_ramp = fade
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


static func _make_glow() -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = GLOW_SIZE
	tex.height = GLOW_SIZE
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	tex.gradient = grad
	return tex
