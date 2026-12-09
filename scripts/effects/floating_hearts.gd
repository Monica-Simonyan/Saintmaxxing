class_name FloatingHearts
extends CPUParticles2D
## Tiny glowing hearts drifting slowly in every direction over the whole screen, like the gold dust in Rose's quest.

const HEART: Texture2D = preload("res://assets/fx/heart.png")
const HEART_COUNT: int = 40
const LIFETIME: float = 8.0
const SPEED: Vector2 = Vector2(8.0, 30.0)
const SCALE: Vector2 = Vector2(0.14, 0.26)  # of the 64 px picture
const COLORS: PackedColorArray = [Color(1.0, 0.7, 0.8, 0.0), Color(1.0, 0.75, 0.85, 0.9), Color(1.0, 0.6, 0.75, 0.0)]
const OFFSETS: PackedFloat32Array = [0.0, 0.3, 1.0]


## Fills `area` (the size of the screen) with drifting hearts.
func _init(area: Vector2 = Vector2.ZERO) -> void:
	position = area / 2.0
	amount = HEART_COUNT
	lifetime = LIFETIME
	preprocess = LIFETIME  # the air is already full when it appears
	emission_shape = EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = area / 2.0
	direction = Vector2.UP
	spread = 180.0
	gravity = Vector2.ZERO
	initial_velocity_min = SPEED.x
	initial_velocity_max = SPEED.y
	angle_min = -15.0
	angle_max = 15.0
	scale_amount_min = SCALE.x
	scale_amount_max = SCALE.y
	texture = HEART
	var fade := Gradient.new()
	fade.colors = COLORS
	fade.offsets = OFFSETS
	color_ramp = fade
