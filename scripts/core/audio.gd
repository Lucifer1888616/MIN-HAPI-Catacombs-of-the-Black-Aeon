extends Node
## Music, ambience and pooled sound effects on separate buses.

var _music := AudioStreamPlayer.new()
var _amb := AudioStreamPlayer.new()
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache: Dictionary = {}
var _current_music := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "SFX", "Ambience"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_music.bus = "Music"
	_amb.bus = "Ambience"
	add_child(_music)
	add_child(_amb)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	apply_volumes()


func apply_volumes() -> void:
	var vols := {"Music": Settings.music, "SFX": Settings.effects, "Ambience": Settings.ambience}
	for bus: String in vols:
		var i := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(vols[bus], 0.0001)))
		AudioServer.set_bus_mute(i, vols[bus] <= 0.001)


func _stream(sound: String, loop: bool = false) -> AudioStreamWAV:
	if not _cache.has(sound):
		var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % sound)
		if loop:
			s = s.duplicate()
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		_cache[sound] = s
	return _cache[sound]


func play(sound: String, pitch_jitter: float = 0.08) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _stream(sound)
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func music(track: String, ambient: String = "") -> void:
	if track != _current_music:
		_current_music = track
		_music.stream = _stream(track, true)
		_music.play()
	if ambient.is_empty():
		_amb.stop()
	else:
		var s := _stream(ambient, true)
		if _amb.stream != s or not _amb.playing:
			_amb.stream = s
			_amb.play()
