class_name SaveData
## Progress and settings, saved to user://save.json (on the web this lives in
## the browser's storage, so it survives closing the tab).

const PATH := "user://save.json"

static var stars := {} # level id -> best stars (0..3)
static var best := {} # level id -> best % in goal
static var ink := {} # level id -> least ink used (% of the level's ink) on a 100% pour
static var music_on := true
static var sfx_on := true
static var vibrate_on := true
static var show_stats := false
## Fewer moving effects: no screen shake, no wipe between screens, gentler pops.
static var reduce_motion := false
## Paid unlock. No store purchase exists yet, so the test build has a switch for it.
static var full_game := false
static var sound_style := "glass" # glass, wood or bubble (see Sfx.STYLES)
static var loaded := false
static var is_new := true # nothing saved yet: first launch


static func load_data() -> void:
	if loaded:
		return
	loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	is_new = false
	stars = d.get("stars", {})
	best = d.get("best", {})
	ink = d.get("ink", {})
	music_on = d.get("music", true)
	sfx_on = d.get("sfx", true)
	vibrate_on = d.get("vibrate", true)
	show_stats = d.get("stats", false)
	reduce_motion = d.get("calm", false)
	sound_style = d.get("style", "glass")
	full_game = d.get("full", false)


static func save() -> void:
	is_new = false
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"version": 1, "stars": stars, "best": best, "ink": ink, "music": music_on,
		"sfx": sfx_on, "vibrate": vibrate_on, "stats": show_stats, "calm": reduce_motion, "style": sound_style, "full": full_game}))


static func stars_of(id: String) -> int:
	return int(stars.get(id, 0))


static func best_of(id: String) -> float:
	return float(best.get(id, -1.0))


static func ink_of(id: String) -> float:
	return float(ink.get(id, -1.0))


## Records the ink used on a 100% pour. Returns true if it's the least so far.
static func record_ink(id: String, ink_pct: float) -> bool:
	var old := ink_of(id)
	if old >= 0.0 and ink_pct >= old - 0.05:
		return false
	ink[id] = ink_pct
	save()
	return true


static func perfect_count() -> int:
	var n := 0
	for k in best:
		if float(best[k]) >= 99.95:
			n += 1
	return n


static func total_stars() -> int:
	var t := 0
	for k in stars:
		t += int(stars[k])
	return t


## A level is open if it's the first, or the one before it has been passed.
static func is_unlocked(i: int) -> bool:
	return i == 0 or stars_of(Levels.get_level(i - 1).id) > 0


## Records a result. Returns true if it's a new best.
static func record(id: String, st: int, pct: float) -> bool:
	var better := st > stars_of(id) or pct > float(best.get(id, -1.0))
	stars[id] = maxi(st, stars_of(id))
	best[id] = maxf(pct, float(best.get(id, 0.0)))
	save()
	return better


## The first level not yet passed (or the last level if all are done).
static func next_level() -> int:
	for i in Levels.count():
		if stars_of(Levels.get_level(i).id) == 0:
			return i
	return Levels.count() - 1


static func reset_progress() -> void:
	stars = {}
	best = {}
	ink = {}
	save()
