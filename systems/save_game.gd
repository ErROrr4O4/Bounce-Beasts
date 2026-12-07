## The save file: plain JSON in user://, written atomically, versioned and migrated
## (docs/design/save.md, skill save-systems). Pure functions; GameData owns the state.
class_name SaveGame
extends RefCounted

## Bump when the shape changes, and add a migration from the old version to MIGRATIONS.
const VERSION := 3

enum Status { OK, NONE, NEWER, CORRUPT }


## temp file -> keep the old one as .bak -> rename into place. A crash at any point leaves a
## loadable file (the new one, the old one, or the .bak).
static func write_atomic(path: String, data: Dictionary) -> Error:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	if not f.store_string(JSON.stringify(data, "\t")):
		f.close()
		return ERR_FILE_CANT_WRITE
	f.close()
	if FileAccess.file_exists(path):
		var err := DirAccess.rename_absolute(path, path + ".bak")
		if err != OK:
			return err
	return DirAccess.rename_absolute(tmp, path)


## Reads the save (or its .bak). Returns {status, data, error}. A file from a newer game in
## either place stops the load: falling back would let the next save overwrite it.
static func read(path: String) -> Dictionary:
	var found := false
	var error := ""
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		found = true
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) != OK or not (j.data is Dictionary) or not (j.data as Dictionary).has("version"):
			error = "%s: %s" % [p.get_file(), j.get_error_message()]
			continue
		var d: Dictionary = j.data
		if int(d["version"]) > VERSION:
			return {"status": Status.NEWER, "data": {}, "error": "saved by a newer version (%d)" % int(d["version"])}
		return {"status": Status.OK, "data": migrate(d), "error": error}
	return {"status": Status.CORRUPT if found else Status.NONE, "data": {}, "error": error}


## Upgrades an older save one version at a time. Keep every step forever.
static func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	while v < VERSION:
		match v:
			1:
				_v1_to_v2(d)
			2:
				_v2_to_v3(d)
			_:
				pass
		v += 1
	d["version"] = v
	return d


## v2 (2026-12-05, docs/history/mobile/onboarding.md): Dewdrop and Sparkbug join through the story
## instead of starting on loan, so a v1 player keeps all three starters, skips the tutorial and
## has seen the stories and guides.
static func _v1_to_v2(d: Dictionary) -> void:
	var beasts: Dictionary = d.get("beasts", {})
	for id: String in ["ember_fox", "jelly_slime", "bolt_beetle"]:
		if not beasts.has(id):
			beasts[id] = {"level": 1, "form": 1, "stars": 1, "shards": 0, "skill": 1}
	d["beasts"] = beasts
	var stages: Dictionary = d.get("stages", {})
	var done: Array = stages.get("cleared", [])
	if not done.has("w1_t"):
		done.append("w1_t")
	stages["cleared"] = done
	d["stages"] = stages
	d["onboarding"] = {"stories": ["intro", "trapped", "brood"], "guides": ["level_up", "summon"]}


## v3 (2026-12-07, fire_chapter_prototype.md §4): the PC incremental. Everything from the phone
## game moves into "mobile_archive" (kept, never read); progress starts empty, Valor at 0.
static func _v2_to_v3(d: Dictionary) -> void:
	var archive := {}
	for k: String in d.keys():
		if k not in ["version", "saved_at", "settings"]:
			archive[k] = d[k]
			d.erase(k)
	if not archive.is_empty():
		d["mobile_archive"] = archive
	d["worlds"] = {}


## Removes everything about one save from disk (RESET ALL).
static func erase(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## A random id for a new guest account (hex, 32 chars). Never changes once made.
static func new_player_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var s := ""
	for i in 16:
		s += "%02x" % rng.randi_range(0, 255)
	return s


static func now() -> int:
	return int(Time.get_unix_time_from_system())
