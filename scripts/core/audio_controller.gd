class_name AudioController
extends Node
## Preloaded zero-allocation audio manager for Critter Raft.
## Drives warm acoustic river music, picnic fanfare + calm loop, crossfaded section ambience,
## and pitch-varied (+/-8%) organic SFX across Master / Music / Ambience / SFX volumes.

@export_range(0.0, 1.0, 0.05) var music_volume: float = 0.72
@export_range(0.0, 1.0, 0.05) var sfx_volume: float = 0.85
@export var is_muted: bool = false

var _music_river_stream: AudioStream = preload("res://assets/audio/music/river_acoustic_loop.wav")
var _music_fanfare_stream: AudioStream = preload("res://assets/audio/music/picnic_fanfare.wav")
var _music_picnic_stream: AudioStream = preload("res://assets/audio/music/picnic_calm_loop.wav")

var _amb_river_stream: AudioStream = preload("res://assets/audio/ambience/river_gentle.wav")
var _amb_rapids_stream: AudioStream = preload("res://assets/audio/ambience/rapids_roar.wav")
var _amb_birds_stream: AudioStream = preload("res://assets/audio/ambience/meadow_birds.wav")
var _amb_crickets_stream: AudioStream = preload("res://assets/audio/ambience/evening_crickets.wav")

var _sfx_streams: Dictionary = {
	"pickup_pop": preload("res://assets/audio/sfx/pickup_pop.wav"),
	"drop_whoosh": preload("res://assets/audio/sfx/drop_whoosh.wav"),
	"thump_heavy": preload("res://assets/audio/sfx/thump_heavy.wav"),
	"thump_medium": preload("res://assets/audio/sfx/thump_medium.wav"),
	"thump_light": preload("res://assets/audio/sfx/thump_light.wav"),
	"critter_squeak": preload("res://assets/audio/sfx/critter_squeak.wav"),
	"splash": preload("res://assets/audio/sfx/splash.wav"),
	"raft_creak": preload("res://assets/audio/sfx/raft_creak.wav"),
	"dock_bell": preload("res://assets/audio/sfx/dock_bell.wav"),
	"rope_untie": preload("res://assets/audio/sfx/rope_untie.wav"),
	"star_chime": preload("res://assets/audio/sfx/star_chime.wav"),
	"confetti": preload("res://assets/audio/sfx/confetti.wav"),
	"ui_click": preload("res://assets/audio/sfx/ui_click.wav"),
}

var _music_player: AudioStreamPlayer = null
var _fanfare_player: AudioStreamPlayer = null
var _amb_river: AudioStreamPlayer = null
var _amb_rapids: AudioStreamPlayer = null
var _amb_birds: AudioStreamPlayer = null
var _amb_crickets: AudioStreamPlayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

var _target_rapids: float = 0.0
var _target_birds: float = 0.45
var _target_crickets: float = 0.0
var _cur_rapids: float = 0.0
var _cur_birds: float = 0.45
var _cur_crickets: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = get_node_or_null("MusicPlayer") as AudioStreamPlayer
	_fanfare_player = get_node_or_null("FanfarePlayer") as AudioStreamPlayer
	_amb_river = get_node_or_null("AmbRiver") as AudioStreamPlayer
	_amb_rapids = get_node_or_null("AmbRapids") as AudioStreamPlayer
	_amb_birds = get_node_or_null("AmbBirds") as AudioStreamPlayer
	_amb_crickets = get_node_or_null("AmbCrickets") as AudioStreamPlayer

	var pool_root: Node = get_node_or_null("SfxPool")
	if pool_root != null:
		for ch in pool_root.get_children():
			if ch is AudioStreamPlayer:
				_sfx_pool.append(ch as AudioStreamPlayer)

	# Ensure loop mode on all looping WAV streams
	for st in [_music_river_stream, _music_picnic_stream, _amb_river_stream, _amb_rapids_stream, _amb_birds_stream, _amb_crickets_stream]:
		if st is AudioStreamWAV:
			var wav: AudioStreamWAV = st as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() >> 1

	if _fanfare_player != null:
		_fanfare_player.stream = _music_fanfare_stream
		_fanfare_player.finished.connect(_on_fanfare_finished)

	_apply_volumes()
	# On Web browsers, defer playback until the first user gesture (play_river_music on Play click)
	if not OS.has_feature("web"):
		_start_ambience_players()
		play_river_music()


func _start_ambience_players() -> void:
	if _amb_river != null and not _amb_river.playing:
		_amb_river.stream = _amb_river_stream
		_amb_river.play()
	if _amb_rapids != null and not _amb_rapids.playing:
		_amb_rapids.stream = _amb_rapids_stream
		_amb_rapids.play()
	if _amb_birds != null and not _amb_birds.playing:
		_amb_birds.stream = _amb_birds_stream
		_amb_birds.play()
	if _amb_crickets != null and not _amb_crickets.playing:
		_amb_crickets.stream = _amb_crickets_stream
		_amb_crickets.play()


func play_river_music() -> void:
	_start_ambience_players()
	if _fanfare_player != null and _fanfare_player.playing:
		_fanfare_player.stop()
	if _music_player != null:
		if _music_player.stream != _music_river_stream or not _music_player.playing:
			_music_player.stream = _music_river_stream
			_music_player.play()
	set_section_ambience(1)


func play_picnic_fanfare() -> void:
	if _music_player != null:
		_music_player.stop()
	if _fanfare_player != null:
		_fanfare_player.volume_db = _lin_to_db(music_volume * 0.95)
		_fanfare_player.play()
	set_section_ambience(4)


func _on_fanfare_finished() -> void:
	if _music_player != null:
		_music_player.stream = _music_picnic_stream
		_music_player.play()


func set_section_ambience(section_idx: int) -> void:
	match section_idx:
		1:
			_target_rapids = 0.0
			_target_birds = 0.50
			_target_crickets = 0.0
		2:
			_target_rapids = 0.20
			_target_birds = 0.35
			_target_crickets = 0.0
		3:
			_target_rapids = 0.85
			_target_birds = 0.0
			_target_crickets = 0.0
		4:
			_target_rapids = 0.0
			_target_birds = 0.12
			_target_crickets = 0.55


func play_sfx(sfx_name: String, pitch_base: float = 1.0) -> void:
	if is_muted or sfx_volume <= 0.001 or _sfx_pool.is_empty():
		return
	var st: AudioStream = _sfx_streams.get(sfx_name, null) as AudioStream
	if st == null:
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = st
	p.pitch_scale = clampf(pitch_base * randf_range(0.92, 1.08), 0.5, 2.0)
	p.volume_db = _lin_to_db(sfx_volume * 0.85)
	p.play()


func play_squeak(pitch_base: float = 1.0) -> void:
	play_sfx("critter_squeak", pitch_base)


func play_star_chime(star_index: int) -> void:
	var pitches := [1.0, 1.189, 1.498] # C -> Eb/E -> G ascending sparkle!
	var pb: float = pitches[clampi(star_index, 0, pitches.size() - 1)]
	play_sfx("star_chime", pb)


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()


func set_muted(m: bool) -> void:
	is_muted = m
	AudioServer.set_bus_mute(0, is_muted)


func toggle_mute() -> void:
	set_muted(not is_muted)


func _process(delta: float) -> void:
	var rate: float = 1.0 - exp(-1.5 * delta)
	_cur_rapids = lerpf(_cur_rapids, _target_rapids, rate)
	_cur_birds = lerpf(_cur_birds, _target_birds, rate)
	_cur_crickets = lerpf(_cur_crickets, _target_crickets, rate)
	_apply_volumes()


func _apply_volumes() -> void:
	var m_mult: float = 0.0 if is_muted else music_volume
	var a_mult: float = 0.0 if is_muted else sfx_volume
	if _music_player != null:
		_music_player.volume_db = _lin_to_db(m_mult * 0.62)
	if _amb_river != null:
		_amb_river.volume_db = _lin_to_db(a_mult * 0.28)
	if _amb_rapids != null:
		_amb_rapids.volume_db = _lin_to_db(a_mult * _cur_rapids * 0.48)
	if _amb_birds != null:
		_amb_birds.volume_db = _lin_to_db(a_mult * _cur_birds * 0.30)
	if _amb_crickets != null:
		_amb_crickets.volume_db = _lin_to_db(a_mult * _cur_crickets * 0.28)


func _lin_to_db(lin: float) -> float:
	if lin <= 0.0005:
		return -80.0
	return linear_to_db(lin)
