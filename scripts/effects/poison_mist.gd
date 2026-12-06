class_name PoisonMist
extends Control
## A faint green glow that drifts across the scene, leaving a poisonous mist that rises behind it.

const GLOW_SIZE: int = 64
const GLOW_COLOR: Color = Color(0.45, 0.95, 0.3, 0.7)
const GLOW_SCALE: float = 1.4
const DRIFT_SPEED: float = 2.2  # radians per second of the looping sway
const DRIFT_RADIUS: float = 90.0
const FLIGHT_TIME: float = 11.0  # seconds from entering until it leaves through a corner
const FIRST_DELAY: float = 1.0
const RESPAWN_DELAY: float = 5.0
const FADE_IN_TIME: float = 1.0
const EXIT_MARGIN: float = 160.0
const HIGH_LANE: float = 0.2  # start and end heights as shares of the screen height
const LOW_LANE: float = 0.8
const MIST_AMOUNT: int = 40
const MIST_LIFETIME: float = 3.5
const MIST_RISE: float = -30.0  # upward pull in px/s²
const MIST_SPEED: Vector2 = Vector2(5.0, 20.0)  # min, max initial speed
const MIST_SCALE: Vector2 = Vector2(0.8, 1.8)  # min, max puff scale
const MIST_ALPHA: float = 0.45

var _glow: Sprite2D
var _mist: CPUParticles2D
var _flight_time: float = 0.0
var _wait: float = FIRST_DELAY
var _flying: bool = false
var _start: Vector2
var _end: Vector2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var light := _make_light_texture()
	_mist = _make_mist(light)
	_glow = _make_glow(light)
	add_child(_mist)
	add_child(_glow)


func _process(delta: float) -> void:
	if not _flying:
		_wait -= delta
		if _wait <= 0.0:
			_launch()
		return
	_flight_time += delta
	if _flight_time >= FLIGHT_TIME:
		_land()
		return
	var sway := Vector2(cos(_flight_time * DRIFT_SPEED), sin(_flight_time * DRIFT_SPEED * 1.3)) * DRIFT_RADIUS
	_glow.position = _start.lerp(_end, _flight_time / FLIGHT_TIME) + sway
	_mist.position = _glow.position
	_glow.modulate.a = GLOW_COLOR.a * minf(_flight_time / FADE_IN_TIME, 1.0)


func _launch() -> void:
	var from_left: bool = randf() < 0.5
	var start_y: float = LOW_LANE if randf() < 0.5 else HIGH_LANE
	var end_y: float = HIGH_LANE + LOW_LANE - start_y
	var screen: Vector2 = get_viewport_rect().size
	_start = Vector2(-EXIT_MARGIN if from_left else screen.x + EXIT_MARGIN, screen.y * start_y)
	_end = Vector2(screen.x + EXIT_MARGIN if from_left else -EXIT_MARGIN, screen.y * end_y)
	_flight_time = 0.0
	_flying = true
	_glow.position = _start
	_mist.position = _start
	_glow.visible = true
	_mist.emitting = true


func _land() -> void:
	_flying = false
	_wait = RESPAWN_DELAY
	_glow.visible = false
	_mist.emitting = false


func _make_glow(light: Texture2D) -> Sprite2D:
	var glow := Sprite2D.new()
	glow.texture = light
	glow.scale = Vector2.ONE * GLOW_SCALE
	glow.modulate = GLOW_COLOR
	glow.visible = false
	return glow


func _make_mist(light: Texture2D) -> CPUParticles2D:
	var mist := CPUParticles2D.new()
	mist.texture = light
	mist.amount = MIST_AMOUNT
	mist.lifetime = MIST_LIFETIME
	mist.local_coords = false
	mist.gravity = Vector2(0.0, MIST_RISE)
	mist.initial_velocity_min = MIST_SPEED.x
	mist.initial_velocity_max = MIST_SPEED.y
	mist.spread = 180.0
	mist.scale_amount_min = MIST_SCALE.x
	mist.scale_amount_max = MIST_SCALE.y
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, MIST_ALPHA), Color(1, 1, 1, 0)])
	mist.color_ramp = fade
	mist.modulate = GLOW_COLOR
	mist.emitting = false
	return mist


func _make_light_texture() -> GradientTexture2D:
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
