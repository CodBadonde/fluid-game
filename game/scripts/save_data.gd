class_name SaveData
## Progress and settings, saved to user://save.json (on the web this lives in
## the browser's storage, so it survives closing the tab).

const PATH := "user://save.json"

static var stars := {} # level id -> best stars (0..3)
static var best := {} # level id -> best % in goal
static var music_on := true
static var sfx_on := true
static var vibrate_on := true
static var show_stats := false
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
	music_on = d.get("music", true)
	sfx_on = d.get("sfx", true)
	vibrate_on = d.get("vibrate", true)
	show_stats = d.get("stats", false)


static func save() -> void:
	is_new = false
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"version": 1, "stars": stars, "best": best, "music": music_on,
		"sfx": sfx_on, "vibrate": vibrate_on, "stats": show_stats}))


static func stars_of(id: String) -> int:
	return int(stars.get(id, 0))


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
	save()
