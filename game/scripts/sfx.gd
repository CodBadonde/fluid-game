class_name Sfx
## Sound effects and music. All sounds are made by tools/make_audio.py.
## Static so any script can call Sfx.play("chime") without setup.

const NAMES := ["tick", "tick_last", "clunk", "splash", "chime", "star", "tap", "plip",
	"fanfare", "so_close", "fail", "clear"]
const POOL := 8

static var _streams := {}
static var _players: Array[AudioStreamPlayer] = []
static var _next := 0
static var _music: AudioStreamPlayer
static var _loops := {}
static var _root: Node


static func _ensure() -> void:
	if _root != null and is_instance_valid(_root):
		return
	var tree := Engine.get_main_loop() as SceneTree
	_root = Node.new()
	_root.name = "Sfx"
	_root.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_root)
	for n in NAMES:
		_streams[n] = load("res://audio/%s.wav" % n)
	_players.clear()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		_root.add_child(p)
		_players.append(p)
	for n in ["pour_loop", "pencil_loop"]:
		var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n)
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -80.0
		_root.add_child(p)
		_loops[n] = p
	var m: AudioStreamOggVorbis = load("res://audio/music.ogg")
	m.loop = true
	_music = AudioStreamPlayer.new()
	_music.stream = m
	_music.volume_db = -9.0
	_root.add_child(_music)


## Plays a one-shot sound. pitch 1.0 = as recorded; semitones shift it.
static func play(name: String, semitones := 0.0, volume_db := 0.0) -> void:
	if not SaveData.sfx_on:
		return
	_ensure()
	var p := _players[_next]
	if not p.is_inside_tree():
		return
	_next = (_next + 1) % POOL
	p.stream = _streams.get(name)
	p.pitch_scale = pow(2.0, semitones / 12.0)
	p.volume_db = volume_db
	p.play()


## Sets a looping sound's loudness (0 = silent, 1 = full).
static func loop_level(name: String, level: float, pitch := 1.0) -> void:
	_ensure()
	var p: AudioStreamPlayer = _loops[name]
	if not p.is_inside_tree():
		return
	level = level if SaveData.sfx_on else 0.0
	if level <= 0.01:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(level)
	p.pitch_scale = pitch
	if not p.playing:
		p.play()


static func update_music() -> void:
	_ensure()
	if not _music.is_inside_tree():
		_root.ready.connect(update_music, CONNECT_ONE_SHOT)
		return
	if SaveData.music_on and not _music.playing:
		_music.play()
	elif not SaveData.music_on and _music.playing:
		_music.stop()


static func buzz(ms := 25) -> void:
	if SaveData.vibrate_on:
		Input.vibrate_handheld(ms)
