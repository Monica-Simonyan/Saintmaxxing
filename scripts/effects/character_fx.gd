class_name CharacterFx
extends Node
## Life for the character art of a dialogue: a shimmering, clickable `pulse_layers` layer that swells and
## sheds sparkles, `blink_layers` eyelids, the `shadow_layers` darkness before the first choice, and the
## single sound effect a line may play. Created by `Dialogue`, which hands it each layer and every click.

const SHIMMER_COLOR: Color = Color(1.5, 1.4, 1.1)
const SHIMMER_TIME: float = 1.1
const BLINK_GAP: Vector2 = Vector2(2.0, 5.0)  # shortest and longest wait between blinks, seconds
const BLINK_TIME: float = 0.15
const PULSE_AMPLITUDE: float = 0.08  # how far the clicked layer swells, as a fraction of its size
const PULSE_WAVES: float = 3.0
const PULSE_SECONDS: float = 3.0  # also how long the sparkles keep emitting
const OPAQUE_ALPHA: float = 0.1  # a click on art fainter than this misses the layer
const GLINT_COUNT: int = 10
const GLINT_LIFETIME: float = 1.2
const GLINT_SPREAD: float = 70.0
const GLINT_SPEED: Vector2 = Vector2(25.0, 60.0)  # slowest and fastest, px/s
const GLINT_SIZE: Vector2 = Vector2(0.9, 1.8)  # smallest and largest scale
const GLINT_AREA: float = 0.4  # share of the layer's art that sparkles spawn over
const GLINT_TEXTURE_SIZE: int = 16
const GLINT_CORE_COLOR: Color = Color(1.0, 0.95, 0.6, 1.0)
const GLINT_EDGE_COLOR: Color = Color(1.0, 0.85, 0.4, 0.0)
const SHADOW_COLOR: Color = Color(0.12, 0.12, 0.16)
const SHADOW_LIFT_SECONDS: float = 1.2

var _pulse_layer: TextureRect
var _pulse_image: Image
var _pulse_tween: Tween
var _sparkles: CPUParticles2D
var _sparkle_run: int = 0
var _shadowed: Array[TextureRect] = []
var _effect_player: AudioStreamPlayer
var _pulse_player: AudioStreamPlayer
var _effect_cut: Tween


## Applies the character's `pulse_layers` (and its `pulse_sound`), `blink_layers` and `shadow_layers` entries to one start layer.
func add_layer(layer: TextureRect, path: String, data: Dictionary) -> void:
	if path in data.get("pulse_layers", []):
		_pulse_layer = layer
		if data.has("pulse_sound"):
			_pulse_player = AudioStreamPlayer.new()
			_pulse_player.stream = load(data["pulse_sound"]) as AudioStream
			add_child(_pulse_player)
		_pulse_image = (layer.texture as Texture2D).get_image()
		_shimmer(layer)
	if data.get("blink_layers", {}).has(path):
		_blink(layer, load(data["blink_layers"][path]) as Texture2D)
	if path in data.get("shadow_layers", []):
		_shadowed.append(layer)


## Plays a sound owned by the dialogue, so leaving it also ends the sound; a positive max_seconds cuts it
## short. One effect at a time: a new one replaces the one still playing.
func play_effect(stream: AudioStream, max_seconds: float = 0.0) -> void:
	if _effect_cut:
		_effect_cut.kill()
	if _effect_player == null:
		_effect_player = AudioStreamPlayer.new()
		add_child(_effect_player)
	_effect_player.stream = stream
	_effect_player.play()
	if max_seconds > 0.0:
		_effect_cut = create_tween()
		_effect_cut.tween_callback(_effect_player.stop).set_delay(max_seconds)


## The `shadow_layers` stay dark while `in_shadow` is set; the shadow lifts slowly once it is cleared.
func set_shadow(in_shadow: bool) -> void:
	var target: Color = SHADOW_COLOR if in_shadow else Color.WHITE
	for layer in _shadowed:
		if layer.modulate == target:
			continue
		if in_shadow:
			layer.modulate = target
		else:
			layer.create_tween().tween_property(layer, "modulate", target, SHADOW_LIFT_SECONDS)


## Swells the pulse layer and sheds sparkles if a click at `pos` (in screen space) lands on its art.
func try_pulse(pos: Vector2) -> void:
	if _pulse_layer == null or not _pulse_layer.visible or _pulse_image == null:
		return
	var local := pos - _pulse_layer.global_position
	var scale_f := maxf(_pulse_layer.size.x / _pulse_image.get_width(), _pulse_layer.size.y / _pulse_image.get_height())
	var offset := (_pulse_layer.size - _pulse_image.get_size() * scale_f) / 2.0
	var px := Vector2i((local - offset) / scale_f)
	if px.x < 0 or px.y < 0 or px.x >= _pulse_image.get_width() or px.y >= _pulse_image.get_height():
		return
	if _pulse_image.get_pixelv(px).a < OPAQUE_ALPHA:
		return
	var bounds := _pulse_image.get_used_rect()
	_pulse_layer.pivot_offset = (Vector2(bounds.get_center()) * scale_f) + offset
	if _pulse_tween:
		_pulse_tween.kill()
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(func(t: float) -> void:
		var k := 1.0 + PULSE_AMPLITUDE * sin(t * TAU * PULSE_WAVES)
		_pulse_layer.scale = Vector2(k, k), 0.0, 1.0, PULSE_SECONDS)
	_pulse_tween.tween_callback(func() -> void: _pulse_layer.scale = Vector2.ONE)
	_emit_sparkles(_pulse_layer.global_position + _pulse_layer.pivot_offset, bounds.size * scale_f)
	if _pulse_player:
		_pulse_player.play()


## Briefly shows `closed_eyes` over the layer at random intervals, for as long as the scene lives.
func _blink(layer: TextureRect, closed_eyes: Texture2D) -> void:
	var lids := TextureRect.new()
	lids.set_anchors_preset(Control.PRESET_FULL_RECT)
	lids.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lids.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lids.texture = closed_eyes
	lids.visible = false
	layer.add_child(lids)
	while is_inside_tree():
		await get_tree().create_timer(randf_range(BLINK_GAP.x, BLINK_GAP.y)).timeout
		lids.visible = true
		await get_tree().create_timer(BLINK_TIME).timeout
		lids.visible = false


## A slow glint that tells the player the layer can be clicked.
func _shimmer(layer: TextureRect) -> void:
	var glint := layer.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	glint.tween_property(layer, "self_modulate", SHIMMER_COLOR, SHIMMER_TIME)
	glint.tween_property(layer, "self_modulate", Color.WHITE, SHIMMER_TIME)


## A few soft golden sparkles drifting off the pulsing layer.
func _emit_sparkles(center: Vector2, extent: Vector2) -> void:
	if _sparkles == null:
		_sparkles = _make_sparkles()
		add_child(_sparkles)
	_sparkles.position = center
	_sparkles.emission_rect_extents = extent * GLINT_AREA
	_sparkles.emitting = false
	_sparkles.emitting = true
	_sparkle_run += 1
	var run := _sparkle_run
	get_tree().create_timer(PULSE_SECONDS).timeout.connect(func() -> void:
		if run == _sparkle_run:
			_sparkles.emitting = false)


func _make_sparkles() -> CPUParticles2D:
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = GLINT_TEXTURE_SIZE
	texture.height = GLINT_TEXTURE_SIZE
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([GLINT_CORE_COLOR, GLINT_EDGE_COLOR])
	var sparkles := CPUParticles2D.new()
	sparkles.texture = texture
	sparkles.amount = GLINT_COUNT
	sparkles.lifetime = GLINT_LIFETIME
	sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparkles.direction = Vector2.UP
	sparkles.spread = GLINT_SPREAD
	sparkles.gravity = Vector2.ZERO
	sparkles.initial_velocity_min = GLINT_SPEED.x
	sparkles.initial_velocity_max = GLINT_SPEED.y
	sparkles.scale_amount_min = GLINT_SIZE.x
	sparkles.scale_amount_max = GLINT_SIZE.y
	sparkles.color_ramp = Gradient.new()
	sparkles.color_ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return sparkles
