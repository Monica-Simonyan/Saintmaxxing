extends Node
## Looping background music and menu click sound (Autoload: Audio).

signal narration_finished

const MUSIC: AudioStream = preload("res://assets/audio/exploration.ogg")
const CLICK: AudioStream = preload("res://assets/audio/menu_click.wav")
const STAT_UP: AudioStream = preload("res://assets/audio/magical_1.ogg")
const STAT_DOWN: AudioStream = preload("res://assets/audio/magical_4.ogg")

const MUSIC_BUS: StringName = &"Music"
const NARRATION_DUCK_DB: float = -5.0  # how far the music sinks under the narrator
const DUCK_FADE: float = 0.4
const MUSIC_SWAP_FADE: float = 0.8  # each half of a change of track
const SILENT_DB: float = -60.0
const MUSIC_VOLUME_DB: float = -5.0  # sits under the effects so they stay audible
const STAT_SOUND_VOLUME_DB: float = 4.0
const SETTINGS_PATH: String = "user://settings.cfg"
const MASTER_BUS: StringName = &"Master"

var _music_player: AudioStreamPlayer
var _click_player: AudioStreamPlayer
var _narration_player: AudioStreamPlayer
var _duck_tween: Tween
var _music_volume: float = 1.0  # the player's slider, 0..1
var _duck_db: float = 0.0  # the extra dip while the narrator speaks
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, MUSIC_BUS)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = MUSIC_BUS
	_music_player.stream = MUSIC
	_music_player.volume_db = MUSIC_VOLUME_DB
	_music_player.process_mode = Node.PROCESS_MODE_PAUSABLE  # music halts with the tree and resumes in place
	_music_player.finished.connect(_music_player.play)
	add_child(_music_player)
	_music_player.play()

	_click_player = AudioStreamPlayer.new()
	_click_player.stream = CLICK
	add_child(_click_player)

	_narration_player = AudioStreamPlayer.new()
	_narration_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_narration_player.finished.connect(_duck_music.bind(false))
	_narration_player.finished.connect(narration_finished.emit)
	add_child(_narration_player)

	get_tree().node_added.connect(_on_node_added)
	_load_settings()


## Linear 0..1 volume of the "Master" (everything) or "Music" bus, saved between runs.
func set_volume(bus: StringName, linear: float) -> void:
	_apply_volume(bus, linear)
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	settings.set_value("audio", String(bus).to_lower(), clampf(linear, 0.0, 1.0))
	_save(settings)


func get_volume(bus: StringName) -> float:
	if bus == MUSIC_BUS:
		return _music_volume
	return db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus)))


func _apply_volume(bus: StringName, linear: float) -> void:
	linear = clampf(linear, 0.0, 1.0)
	if bus == MUSIC_BUS:
		_music_volume = linear
		_refresh_music_bus()
	else:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(linear))


## The Music bus plays at the slider's level, lowered by the narration dip.
func _refresh_music_bus() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS), linear_to_db(_music_volume) + _duck_db)


func _load_settings() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) != OK:
		return
	for bus in [MASTER_BUS, MUSIC_BUS]:
		var linear: float = settings.get_value("audio", String(bus).to_lower(), 1.0)
		_apply_volume(bus, linear)


func _save(settings: ConfigFile) -> void:
	if settings.save(SETTINGS_PATH) != OK:
		push_warning("Audio: could not save the sound settings.")


## Plays one narrator clip at a time, at `speed` times normal (pitch rises with it); a missing file
## (e.g. a language without a voice) stays silent.
func play_narration(path: String, speed: float = 1.0) -> void:
	_narration_player.stop()
	_narration_player.pitch_scale = speed
	var has_voice: bool = ResourceLoader.exists(path)
	if has_voice:
		_narration_player.stream = load(path) as AudioStream
		_narration_player.play()
	_duck_music(has_voice)


func stop_narration() -> void:
	_narration_player.stop()
	_duck_music(false)


func _duck_music(ducked: bool) -> void:
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	var target_db: float = NARRATION_DUCK_DB if ducked else 0.0
	var set_duck := func(db: float) -> void:
		_duck_db = db
		_refresh_music_bus()
	_duck_tween.tween_method(set_duck, _duck_db, target_db, DUCK_FADE)


## Fades to `stream` (a scene's own track), or back to the default exploration music if none is given.
func play_music(stream: AudioStream = MUSIC) -> void:
	if _music_player.stream == stream:
		return
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", SILENT_DB, MUSIC_SWAP_FADE)
	_music_tween.tween_callback(func() -> void:
		_music_player.stream = stream
		_music_player.play())
	_music_tween.tween_property(_music_player, "volume_db", MUSIC_VOLUME_DB, MUSIC_SWAP_FADE)


func play_click() -> void:
	_click_player.play()


## One chime per direction, so several stats moving together don't stack the same sound.
func play_stat_change(increased: bool) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = STAT_UP if increased else STAT_DOWN
	player.volume_db = STAT_SOUND_VOLUME_DB
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not (node as BaseButton).pressed.is_connected(play_click):
		(node as BaseButton).pressed.connect(play_click)
