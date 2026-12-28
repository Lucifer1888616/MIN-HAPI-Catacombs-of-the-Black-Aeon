class_name SaveManager
## JSON save slots with a version number and an atomic write.

const VERSION := 1
const SLOTS: Array[String] = ["auto", "slot1", "slot2", "slot3"]

static var dir := "user://saves"


static func path(slot: String) -> String:
	return "%s/%s.json" % [dir, slot]


static func write(slot: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var tmp := path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	# A full disk must not replace a good save with half of a new one.
	var stored := f.store_string(JSON.stringify(data))
	f.flush()
	stored = stored and f.get_error() == OK
	f.close()
	if not stored:
		DirAccess.remove_absolute(tmp)
		return false
	return DirAccess.rename_absolute(tmp, path(slot)) == OK


## Returns {} for a missing, damaged or too-new file.
static func read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(path(slot)):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path(slot))) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if int(d.get("version", 0)) > VERSION or not d.has("character"):
		return {}
	return d


## Before a new pilgrim takes over the autosave: if it is the only trace of the
## last one (or newer than their slots), copy it to a free slot, date and all.
## Returns that slot, "" if nothing needed keeping, or "full".
static func preserve_auto() -> String:
	var auto := read("auto")
	if auto.is_empty():
		return ""
	var uid: String = auto.character.get("uid", "")
	for s: String in SLOTS:
		if s == "auto":
			continue
		var d := read(s)
		if not d.is_empty() and d.character.get("uid", "") == uid and str(d.get("saved_at", "")) >= str(auto.get("saved_at", "")):
			return ""
	for s: String in SLOTS:
		if s != "auto" and not FileAccess.file_exists(path(s)):
			return s if DirAccess.copy_absolute(path("auto"), path(s)) == OK else "full"
	return "full"


static func delete(slot: String) -> void:
	if FileAccess.file_exists(path(slot)):
		DirAccess.remove_absolute(path(slot))


static func delete_character(uid: String) -> void:
	for s: String in SLOTS:
		if read(s).get("character", {}).get("uid", "") == uid:
			delete(s)


static func summary(slot: String) -> String:
	var d := read(slot)
	if d.is_empty():
		return "empty"
	var c: Dictionary = d.character
	return "%s, level %d %s  %s" % [c.get("name", "?"), int(c.get("level", 1)), str(c.get("class", "")).capitalize(), d.get("saved_at", "")]


static func newest() -> String:
	var best := ""
	var stamp := ""
	for s: String in SLOTS:
		var d := read(s)
		# On a tie the autosave wins: it comes first and is what was being played.
		if not d.is_empty() and str(d.get("saved_at", "")) > stamp:
			stamp = str(d.get("saved_at", ""))
			best = s
	return best
