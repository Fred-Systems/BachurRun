extends Node

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _music_enabled: bool = true
var _sfx_enabled: bool = true
var _voice_enabled: bool = true
var _current_music: String = ""

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "Music"
	add_child(_music_player)
	for i in range(4):
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_sfx_players.append(p)
	set_music_enabled(bool(GameState.get_setting("music")))
	set_sfx_enabled(bool(GameState.get_setting("sfx")))
	set_voice_enabled(bool(GameState.get_setting("voice")))

func _stream(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	var path := "res://assets/audio/%s.wav" % name
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamWAV and name.begins_with("music_"):
		var w: AudioStreamWAV = s
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / 2
	_cache[name] = s
	return s

func play_music(name: String) -> void:
	if _current_music == name and _music_player.playing:
		return
	var s := _stream(name)
	if s == null:
		return
	_current_music = name
	_music_player.stream = s
	_music_player.volume_db = -8.0
	if _music_enabled:
		_music_player.play()

func stop_music() -> void:
	_music_player.stop()
	_current_music = ""

func pause_music(paused: bool) -> void:
	if paused:
		_music_player.stream_paused = true
	else:
		_music_player.stream_paused = false

func play_sfx(name: String, pitch: float = 1.0, volume: float = 0.0) -> void:
	if not _sfx_enabled:
		return
	var s := _stream(name)
	if s == null:
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = s
			p.pitch_scale = pitch
			p.volume_db = volume
			p.play()
			return
	var p := _sfx_players[0]
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = volume
	p.play()

func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	if not enabled:
		_music_player.stop()
	elif _current_music != "":
		_music_player.play()

func set_sfx_enabled(enabled: bool) -> void:
	_sfx_enabled = enabled

func set_voice_enabled(enabled: bool) -> void:
	_voice_enabled = enabled

func play_voice(name: String) -> void:
	if not _voice_enabled or not _sfx_enabled:
		return
	play_sfx(name, 1.0, -3.0)

func vibrate(ms: int = 30) -> void:
	if bool(GameState.get_setting("vibration")):
		Input.vibrate_handheld(ms)
