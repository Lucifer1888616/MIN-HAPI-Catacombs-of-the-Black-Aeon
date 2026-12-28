extends Node
## Session state shared between scenes: the Pilgrim, the run, quests and persistence.

signal message(text: String, color: Color)
signal changed

enum Mode { STORY, ENDLESS, PILGRIMAGE }

const SANCTUARY := 0

var character: CharacterState
var mode: Mode = Mode.STORY
var difficulty := 1
var hardcore := false
var run_seed := 1
var floor_index := SANCTUARY
## Deepest floor the sanctuary portal returns to.
var portal_floor := 1
var quests: Dictionary = {}
var flags: Dictionary = {}
## Per floor: {"gone": [entity ids], "drops": [[x, y, item or gold]], "pos": [x, y], "seen": [cells]}
var floors: Dictionary = {}
var play_time := 0.0
## How many times the whole road has been walked already.
var ng_plus := 0

const THREADS: Array[String] = ["thread_burned", "thread_crowned", "thread_silent"]
## Boss outcomes that spared, released or gave back.
const MERCIES: Dictionary = {"abbot": ["released"], "paladin": ["restored", "vigil"], "inquisitor": ["returned", "burned"],
		"serpent": ["healed", "soothed"], "malachar": ["witnessed", "unmade"], "abomination": ["comforted", "released"],
		"sethkhar": ["relieved", "bound"], "hierophant": ["mourned", "emptied"], "machine_god": ["disassembled", "stilled"],
		"guardian": ["shared", "destroyed"]}
const MANY_HANDS := 7


func new_game(p_name: String, p_class: String, p_tint: int, p_difficulty: int, p_hardcore: bool, p_mode: Mode, p_seed: int = 0) -> void:
	character = CharacterState.create(p_name, p_class, p_tint)
	difficulty = p_difficulty
	hardcore = p_hardcore
	mode = p_mode
	run_seed = p_seed if p_seed != 0 else (randi() % 1000000 + 1)
	floor_index = SANCTUARY
	portal_floor = 1
	quests = {}
	flags = {}
	floors = {}
	play_time = 0.0
	ng_plus = 0


## New Game Plus: the Pilgrim keeps everything they are; the world begins again.
func begin_again() -> void:
	ng_plus += 1
	quests = {"ashes": 0}
	flags = {}
	floors = {}
	portal_floor = 1
	floor_index = SANCTUARY
	run_seed = randi() % 1000000 + 1
	character.corruption = 0.0
	for box: Inventory in [character.inventory, character.stash]:
		box.consume("iron_key", box.count("iron_key"))
	character.restore()


func threads() -> int:
	return THREADS.filter(func(t: String) -> bool: return flags.has(t)).size()


func thrones_silent() -> int:
	return Religion.PRINCIPLES.filter(func(p: String) -> bool: return flags.has("throne_" + p)).size()


func mercies() -> int:
	var n := 0
	for boss: String in MERCIES:
		if flags.get(boss + "_fate", "") in MERCIES[boss]:
			n += 1
	return n


func floor_state(i: int = -1) -> Dictionary:
	var key := str(floor_index if i < 0 else i)
	if not floors.has(key):
		floors[key] = {"gone": [], "drops": [], "seen": []}
	return floors[key]


func say(text: String, color: Color = Color(0.9, 0.85, 0.7)) -> void:
	message.emit(text, color)


func quest_stage(id: String) -> int:
	return int(quests.get(id, -1))


func quest_done(id: String) -> bool:
	return quest_stage(id) >= Db.quests[id].stages.size() - 1


func set_quest(id: String, stage: int) -> void:
	if quest_stage(id) >= stage:
		return
	var fresh := quest_stage(id) < 0
	quests[id] = stage
	if quest_done(id):
		say("Quest completed: " + Db.quests[id].name, Color(0.5, 1.0, 0.7))
		Audio.play("bell", 0.0)
	else:
		say(("Quest: " if fresh else "Journal updated: ") + Db.quests[id].name, Color(1.0, 0.85, 0.45))
	changed.emit()


## Raises brotherhood standing when deeds have earned it.
func check_brotherhood() -> void:
	var id := character.brotherhood
	if id == "":
		return
	var rank := Brotherhoods.earned(id)
	if rank > int(character.standing.get(id, 0)):
		character.standing[id] = rank
		character.refresh()
		say("%s: you are raised to %s." % [Brotherhoods.ALL[id].name, Brotherhoods.ALL[id].titles[rank - 1]], Color(1.0, 0.85, 0.45))
		Audio.play("bell", 0.0)


func record_shrine(place: int) -> void:
	if place in character.shrines:
		return
	character.shrines.append(place)
	say("A new station of the pilgrimage. (%d shrines)" % character.shrines.size(), Color(0.7, 0.9, 1.0))


func recordings() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://resources/quests/recordings.json"))


func recordings_heard() -> int:
	return recordings().filter(func(r: Dictionary) -> bool: return flags.has(r.id)).size()


## Marks a recording heard. The seventh leaves the blade, once for each Pilgrim.
func hear(id: String) -> void:
	if not flags.has(id):
		flags[id] = true
		say("Recording added to the Archive. (%d of %d)" % [recordings_heard(), recordings().size()], Color(0.6, 0.85, 1.0))
		devote("wisdom", 1)
	if recordings_heard() < recordings().size() or "resonance_blade" in character.gifts:
		return
	var blade := ItemInstance.make("resonance_blade")
	if character.inventory.add(blade):
		character.gifts.append("resonance_blade")
		flags["blade_won"] = true
		say("The last voice leaves something behind: a Resonance Blade.", Color(1.0, 0.85, 0.45))
		Audio.play("bell", 0.0)
	else:
		say("Something waits in the recording. Make room in your pack and listen again.", Color(1.0, 0.85, 0.45))


func devote(principle: String, amount: int) -> void:
	var gained := character.religion.gain(principle, amount)
	character.refresh()
	say("Devotion to %s deepens." % Religion.INFO[principle].name, Color(0.45, 1.0, 0.7))
	if gained > 0:
		say("%s rank %d attained." % [Religion.INFO[principle].name, character.religion.rank(principle)], Color(1.0, 0.85, 0.45))
		Audio.play("bell", 0.0)
	check_brotherhood()
	changed.emit()


func found_manuscript(id: String) -> void:
	if flags.has(id):
		return
	flags[id] = true
	say("Manuscript recovered: " + Db.manuscript(id).title, Color(1.0, 0.85, 0.45))
	devote("wisdom", 2)
	if quest_stage("records") == 0 and Db.manuscripts.all(func(m: Dictionary) -> bool: return int(m.act) != 3 or flags.has(m.id)):
		set_quest("records", 1)
	if quest_stage("pages") == 0 and manuscripts_found() >= manuscripts_wanted():
		set_quest("pages", 1)


## The order the Observatory's lenses must be woken in, fixed by the world seed.
func lens_order() -> Array[String]:
	var all: Array = [["emerald", "gold", "violet"], ["emerald", "violet", "gold"], ["gold", "emerald", "violet"],
			["gold", "violet", "emerald"], ["violet", "emerald", "gold"], ["violet", "gold", "emerald"]]
	var out: Array[String] = []
	out.assign(all[absi(hash([run_seed, "lenses"])) % all.size()])
	return out


## Which of the four Cathedral pylons burn, as bits. Never starts solved.
func pylon_mask() -> int:
	if flags.has("pylons"):
		return int(flags.pylons)
	return 1 + absi(hash([run_seed, "pylons"])) % 15


## Moshe's errand concerns only the first Act's leaves.
func manuscripts_wanted() -> int:
	return Db.manuscripts.filter(func(m: Dictionary) -> bool: return int(m.act) == 1).size()


func manuscripts_found() -> int:
	var n := 0
	for m: Dictionary in Db.manuscripts:
		if int(m.act) == 1 and flags.has(m.id):
			n += 1
	return n


func to_dict() -> Dictionary:
	return {"character": character.to_dict(), "mode": mode, "difficulty": difficulty, "hardcore": hardcore,
			"seed": run_seed, "floor": floor_index, "portal_floor": portal_floor, "quests": quests,
			"flags": flags, "floors": floors, "play_time": play_time, "ng_plus": ng_plus}


func from_dict(d: Dictionary) -> void:
	character = CharacterState.from_dict(d.character)
	mode = int(d.get("mode", 0)) as Mode
	difficulty = int(d.get("difficulty", 1))
	hardcore = bool(d.get("hardcore", false))
	run_seed = int(d.get("seed", 1))
	floor_index = int(d.get("floor", 0))
	portal_floor = int(d.get("portal_floor", 1))
	quests = {}
	for k: String in d.get("quests", {}):
		quests[k] = int(d.quests[k])
	flags = d.get("flags", {})
	floors = d.get("floors", {})
	play_time = float(d.get("play_time", 0.0))
	ng_plus = int(d.get("ng_plus", 0))
