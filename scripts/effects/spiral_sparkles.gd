class_name SpiralSparkles
extends Control
## Yellow glowing motes that fly across the scene in spirals, each shedding a trail of sparkles.

const MOTE_COUNT: int = 3
const GLOW_SIZE: int = 64
const GLOW_COLOR: Color = Color(1.0, 0.85, 0.3, 0.85)
const GLOW_SCALE: float = 0.7
const GLOW_PULSE_SPEED: float = 7.0
const GLOW_PULSE_DEPTH: float = 0.3  # share of the glow that flickers
const FLIGHT_TIME: float = 9.0  # seconds from spawning until a mote leaves the screen
const FIRST_DELAY: float = 0.8
const STAGGER: float = 2.5  # seconds between the motes' first launches
const RESPAWN_DELAY: Vector2 = Vector2(1.5, 4.0)  # min, max pause before a mote returns
const FADE_IN_TIME: float = 1.0
const EXIT_MARGIN: float = 120.0
const SPAWN_AREA: Rect2 = Rect2(0.2, 0.25, 0.6, 0.4)  # shares of the screen where a mote appears
const SPIRAL_SPEED: float = 3.2  # radians per second
const SPIRAL_RADIUS: Vector2 = Vector2(40.0, 110.0)  # radius at the start and the end of the flight
const TRAIL_AMOUNT: int = 24
const TRAIL_LIFETIME: float = 1.6
const TRAIL_SPEED: Vector2 = Vector2(4.0, 18.0)  # min, max initial speed
const TRAIL_SCALE: Vector2 = Vector2(0.12, 0.28)  # min, max sparkle scale
const TRAIL_DRIFT: Vector2 = Vector2(0.0, -12.0)  # gentle upward pull in px/s²
const TRAIL_COLORS: PackedColorArray = [Color(1.0, 0.95, 0.55, 1.0), Color(1.0, 0.8, 0.2, 0.0)]

var _motes: Array[Mote] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var light := _make_light_texture()
	for i in MOTE_COUNT:
		var mote := Mote.new(light, FIRST_DELAY + STAGGER * i)
		_motes.append(mote)
		add_child(mote.trail)
		add_child(mote.glow)


func _process(delta: float) -> void:
	var screen: Vector2 = get_viewport_rect().size
	for mote in _motes:
		mote.advance(delta, screen)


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


## One glowing point and its sparkle trail; spirals from a random spot to a random screen edge.
class Mote:
	var glow: Sprite2D
	var trail: CPUParticles2D
	var _time: float = 0.0
	var _wait: float
	var _flying: bool = false
	var _start: Vector2
	var _end: Vector2
	var _phase: float = 0.0
	var _clockwise: float = 1.0

	func _init(light: Texture2D, first_delay: float) -> void:
		_wait = first_delay
		glow = Sprite2D.new()
		glow.texture = light
		glow.scale = Vector2.ONE * GLOW_SCALE
		glow.modulate = GLOW_COLOR
		glow.visible = false
		glow.material = _additive_material()
		trail = _make_trail(light)

	func advance(delta: float, screen: Vector2) -> void:
		if not _flying:
			_wait -= delta
			if _wait <= 0.0:
				_launch(screen)
			return
		_time += delta
		if _time >= FLIGHT_TIME:
			_land()
			return
		var progress: float = _time / FLIGHT_TIME
		var radius: float = lerpf(SPIRAL_RADIUS.x, SPIRAL_RADIUS.y, progress)
		var angle: float = _phase + _clockwise * _time * SPIRAL_SPEED
		var centre: Vector2 = _start.lerp(_end, smoothstep(0.0, 1.0, progress))
		glow.position = centre + Vector2(cos(angle), sin(angle)) * radius
		trail.position = glow.position
		var flicker: float = 1.0 - GLOW_PULSE_DEPTH * (0.5 + 0.5 * sin(_time * GLOW_PULSE_SPEED))
		glow.modulate.a = GLOW_COLOR.a * flicker * minf(_time / FADE_IN_TIME, 1.0)

	func _launch(screen: Vector2) -> void:
		_start = screen * (SPAWN_AREA.position + Vector2(randf(), randf()) * SPAWN_AREA.size)
		_end = _random_exit(screen)
		_phase = randf() * TAU
		_clockwise = 1.0 if randf() < 0.5 else -1.0
		_time = 0.0
		_flying = true
		glow.position = _start
		trail.position = _start
		glow.visible = true
		trail.emitting = true

	func _land() -> void:
		_flying = false
		_wait = randf_range(RESPAWN_DELAY.x, RESPAWN_DELAY.y)
		glow.visible = false
		trail.emitting = false

	func _random_exit(screen: Vector2) -> Vector2:
		var edge: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		var half: Vector2 = screen * 0.5
		return half + edge * (half.length() + EXIT_MARGIN)

	func _additive_material() -> CanvasItemMaterial:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		return mat

	func _make_trail(light: Texture2D) -> CPUParticles2D:
		var particles := CPUParticles2D.new()
		particles.texture = light
		particles.amount = TRAIL_AMOUNT
		particles.lifetime = TRAIL_LIFETIME
		particles.local_coords = false
		particles.gravity = TRAIL_DRIFT
		particles.initial_velocity_min = TRAIL_SPEED.x
		particles.initial_velocity_max = TRAIL_SPEED.y
		particles.spread = 180.0
		particles.scale_amount_min = TRAIL_SCALE.x
		particles.scale_amount_max = TRAIL_SCALE.y
		var fade := Gradient.new()
		fade.colors = TRAIL_COLORS
		particles.color_ramp = fade
		particles.material = _additive_material()
		particles.emitting = false
		return particles
