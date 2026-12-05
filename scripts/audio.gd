extends Node
## Looping background music and menu click sound (Autoload: Audio).

signal narration_finished

const MUSIC: AudioStream = preload("res://assets/audio/exploration.wav")
const CLICK: AudioStream = preload("res://assets/audio/menu_click.wav")
const STAT_UP: AudioStream = preload("res://assets/audio/magical_1.ogg")
const STAT_DOWN: AudioStream = preload("res://assets/audio/magical_4.ogg")

const MUSIC_BUS: StringName = &"Music"
const NARRATION_DUCK_DB: float = -12.0  # how far the music sinks under the narrator
const DUCK_FADE: float = 0.4
const MUSIC_VOLUME_DB: float = -10.0  # sits under the effects so they stay audible
const STAT_SOUND_VOLUME_DB: float = 4.0

var _music_player: AudioStreamPlayer
var _click_player: AudioStreamPlayer
var _narration_player: AudioStreamPlayer
var _duck_tween: Tween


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


func set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MUSIC_BUS), muted)


func is_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(MUSIC_BUS))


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
	var bus: int = AudioServer.get_bus_index(MUSIC_BUS)
	var target_db: float = NARRATION_DUCK_DB if ducked else 0.0
	var set_volume := func(db: float) -> void:
		AudioServer.set_bus_volume_db(bus, db)
	_duck_tween.tween_method(set_volume, AudioServer.get_bus_volume_db(bus), target_db, DUCK_FADE)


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
