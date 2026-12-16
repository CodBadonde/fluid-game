class_name Sfx
## Sound effects and music. All sounds are made by tools/make_audio.py.
## Static so any script can call Sfx.play("chime") without setup.
##
## There are three sound styles (Settings > Sound style). Each style has its own
## folder in res://audio/ with the same file names, so switching style just
## reloads the effects. Music belongs to the world, not the style:
## res://audio/music/<world>.ogg, the same for every player.

const NAMES := ["tick", "tick_last", "clunk", "splash", "chime", "star", "tap", "plip",
	"fanfare", "so_close", "fail", "clear", "preview"]
const STYLES := ["glass", "wood", "bubble"]
const STYLE_NAMES := {"glass": "Glass", "wood": "Wood", "bubble": "Bubble"}
## Glass is free. Wood and Bubble come with the full game (anyone can hear a preview).
const FREE_STYLES := ["glass"]
const POOL := 8
const MUSIC_DB := -9.0

static var _streams := {}
static var _players: Array[AudioStreamPlayer] = []
static var _next := 0
static var _music: AudioStreamPlayer
static var _loops := {}
static var _root: Node
static var _style := ""
static var _world := ""
static var _duck_tween: Tween
static var _last_plip := 0
static var _shown := "" # style on the Settings button (may be a locked one being previewed)


static func _ensure() -> void:
	if _root != null and is_instance_valid(_root):
		return
	var tree := Engine.get_main_loop() as SceneTree
	_root = Node.new()
	_root.name = "Sfx"
	_root.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_root)
	_players.clear()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		_root.add_child(p)
		_players.append(p)
	for n in ["pour_loop", "pencil_loop"]:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		_root.add_child(p)
		_loops[n] = p
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	_root.add_child(_music)
	_style = ""
	_world = ""
	_load_style()


## Loads the sounds of the chosen style (SaveData.sound_style).
static func _load_style() -> void:
	var style: String = SaveData.sound_style if is_unlocked(SaveData.sound_style) else "glass"
	if style == _style:
		return
	_style = style
	var dir := "res://audio/%s/" % style
	for n in NAMES:
		_streams[n] = load(dir + n + ".wav")
	for n in _loops:
		var s: AudioStreamOggVorbis = load(dir + n + ".ogg")
		s.loop = true
		var p: AudioStreamPlayer = _loops[n]
		var was_playing := p.playing
		p.stop()
		p.stream = s
		if was_playing:
			p.play()
	if _music.stream == null:
		set_world(Levels.WORLDS[0]["name"])



## Switches the music to a world's own track (e.g. "Spring").
static func set_world(world_name: String) -> void:
	_ensure()
	var key := world_name.to_lower()
	if key == _world:
		return
	_world = key
	var path := "res://audio/music/%s.ogg" % key
	if not ResourceLoader.exists(path):
		path = "res://audio/music/spring.ogg"
	var m: AudioStreamOggVorbis = load(path)
	m.loop = true
	var music_was_playing := _music.playing
	_music.stop()
	_music.stream = m
	if music_was_playing:
		_music.play()


static func is_unlocked(style: String) -> bool:
	return style in STYLES and (SaveData.full_game or style in FREE_STYLES)


## Moves the Settings button to the next sound style and plays its preview.
## An unlocked style is chosen and saved; a locked one is only previewed, and the
## game keeps playing the style already chosen. Only the chosen style's sounds
## are ever loaded, so having three styles costs nothing while playing.
static func next_style() -> void:
	_ensure()
	var cur := _shown if _shown != "" else SaveData.sound_style
	var nxt: String = STYLES[(STYLES.find(cur) + 1) % STYLES.size()]
	_shown = nxt
	if is_unlocked(nxt):
		SaveData.sound_style = nxt
		SaveData.save()
		_load_style()
		play("preview")
	elif SaveData.sfx_on:
		# Just the one short preview file of the locked style.
		var p := _players[_next]
		if not p.is_inside_tree():
			return
		_next = (_next + 1) % POOL
		p.stream = load("res://audio/%s/preview.wav" % nxt)
		p.pitch_scale = 1.0
		p.volume_db = 0.0
		p.play()


## Text for the Settings button, e.g. "Sound: Wood (full game)".
static func style_label() -> String:
	var s := _shown if _shown != "" else SaveData.sound_style
	if not is_unlocked(s):
		return "Sound: %s (full game)" % STYLE_NAMES[s]
	return "Sound style: " + STYLE_NAMES.get(s, "Glass")


## Call when a menu opens so its button shows the style in use.
static func reset_shown() -> void:
	_shown = ""
	_ensure()
	_load_style()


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


## A tiny drop sound as water lands in the goal. Limited to a few per second
## so a big pour doesn't turn into a rattle.
static func plip() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_plip < 140:
		return
	_last_plip = now
	play("plip", randf_range(-2.0, 5.0), -12.0)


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


## Turns the music down for a moment so a key sound (a ring, the result)
## stands out, then brings it back gently.
static func duck(seconds := 2.0, drop_db := 10.0) -> void:
	_ensure()
	if not _music.is_inside_tree():
		return
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = _root.create_tween()
	_duck_tween.tween_property(_music, "volume_db", MUSIC_DB - drop_db, 0.15)
	_duck_tween.tween_interval(seconds)
	_duck_tween.tween_property(_music, "volume_db", MUSIC_DB, 1.2)


## Silences everything while the game is in the background (phone call,
## switched app, browser tab hidden) and brings it back on return.
static func set_background(away: bool) -> void:
	AudioServer.set_bus_mute(0, away)


static func buzz(ms := 25) -> void:
	if SaveData.vibrate_on:
		Input.vibrate_handheld(ms)
