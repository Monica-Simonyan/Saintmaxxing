class_name FloatingHearts
extends Control
## A few tiny glowing hearts that rise slowly from some parts of the scene, like dust in a beam of light.

const HEART: Texture2D = preload("res://assets/fx/heart.png")
const HEART_COUNT: int = 14
const PLUME_COUNT: int = 3  # the spots the hearts drift up from
const PLUME_WIDTH: float = 0.1  # share of the screen width each plume spreads over
const SPAWN_Y: Vector2 = Vector2(0.55, 1.05)  # min, max share of the screen height where a heart appears
const HEART_SCALE: Vector2 = Vector2(0.14, 0.26)  # min, max scale of the 64 px picture
const RISE_SPEED: Vector2 = Vector2(10.0, 26.0)  # px/s
const SWAY_AMPLITUDE: Vector2 = Vector2(6.0, 18.0)
const SWAY_SPEED: Vector2 = Vector2(0.4, 1.0)  # radians per second
const LIFETIME: Vector2 = Vector2(7.0, 13.0)
const PEAK_ALPHA: float = 0.85
const TWINKLE_SPEED: Vector2 = Vector2(1.5, 3.5)
const TWINKLE_DEPTH: float = 0.35  # share of the brightness that flickers
const GLOW_SIZE: int = 64
const GLOW_SCALE: float = 4.5  # glow size relative to the heart
const GLOW_COLOR: Color = Color(1.0, 0.55, 0.7, 0.45)

var _plumes: Array[float] = []  # horizontal centres, as shares of the screen width
var _hearts: Array[Heart] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in PLUME_COUNT:
		_plumes.append(randf_range(0.1, 0.9))
	var glow := _make_glow_texture()
	for i in HEART_COUNT:
		var heart := Heart.new(glow)
		add_child(heart.sprite)
		_respawn(heart)
		heart.age = randf() * heart.lifetime  # already scattered through their flight at the start
		_hearts.append(heart)


func _process(delta: float) -> void:
	for heart in _hearts:
		heart.age += delta
		if heart.age >= heart.lifetime:
			_respawn(heart)
		heart.update(delta)


func _respawn(heart: Heart) -> void:
	var screen: Vector2 = get_viewport_rect().size
	var plume: float = _plumes.pick_random()
	var x: float = clampf(plume + randf_range(-PLUME_WIDTH, PLUME_WIDTH), 0.0, 1.0)
	heart.reset(Vector2(x, randf_range(SPAWN_Y.x, SPAWN_Y.y)) * screen)


func _make_glow_texture() -> GradientTexture2D:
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


## One heart with its own pace, sway and glow; its glow is a child, so fading the heart fades both.
class Heart:
	var sprite: Sprite2D
	var age: float = 0.0
	var lifetime: float = 10.0
	var _start: Vector2
	var _rise: float
	var _sway: float
	var _sway_speed: float
	var _sway_phase: float
	var _twinkle_speed: float
	var _twinkle_phase: float
	var _spin: float

	func _init(glow_texture: Texture2D) -> void:
		sprite = Sprite2D.new()
		sprite.texture = HEART
		var glow := Sprite2D.new()
		glow.texture = glow_texture
		glow.modulate = GLOW_COLOR
		glow.scale = Vector2.ONE * GLOW_SCALE * float(HEART.get_width()) / GLOW_SIZE
		glow.show_behind_parent = true
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		sprite.add_child(glow)

	func reset(start: Vector2) -> void:
		_start = start
		age = 0.0
		lifetime = randf_range(LIFETIME.x, LIFETIME.y)
		_rise = randf_range(RISE_SPEED.x, RISE_SPEED.y)
		_sway = randf_range(SWAY_AMPLITUDE.x, SWAY_AMPLITUDE.y)
		_sway_speed = randf_range(SWAY_SPEED.x, SWAY_SPEED.y)
		_sway_phase = randf() * TAU
		_twinkle_speed = randf_range(TWINKLE_SPEED.x, TWINKLE_SPEED.y)
		_twinkle_phase = randf() * TAU
		_spin = randf_range(-0.25, 0.25)
		sprite.scale = Vector2.ONE * randf_range(HEART_SCALE.x, HEART_SCALE.y)
		update(0.0)

	func update(_delta: float) -> void:
		sprite.position = _start + Vector2(sin(_sway_phase + age * _sway_speed) * _sway, -_rise * age)
		sprite.rotation = _spin * sin(_sway_phase + age * _sway_speed)
		var envelope: float = sin(PI * clampf(age / lifetime, 0.0, 1.0))
		var twinkle: float = 1.0 - TWINKLE_DEPTH * (0.5 + 0.5 * sin(_twinkle_phase + age * _twinkle_speed))
		sprite.modulate.a = PEAK_ALPHA * envelope * twinkle
