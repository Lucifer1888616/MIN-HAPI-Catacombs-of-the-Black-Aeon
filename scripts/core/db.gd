extends Node
## Read-only registry of data resources.

var items: Dictionary = {}
var skills: Dictionary = {}
var classes: Dictionary = {}
var enemies: Dictionary = {}
var quests: Dictionary = {}
var manuscripts: Array = []


func _ready() -> void:
	_load_dir("res://resources/items", items)
	_load_dir("res://resources/skills", skills)
	_load_dir("res://resources/classes", classes)
	_load_dir("res://resources/enemies", enemies)
	quests = _json("res://resources/quests/quests.json")
	manuscripts = _json("res://lore/manuscripts.json")


func _load_dir(path: String, into: Dictionary) -> void:
	for file: String in ResourceLoader.list_directory(path):
		if file.ends_with(".tres"):
			var r: Resource = load(path + "/" + file)
			into[r.get("id")] = r


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func item(id: String) -> ItemDef:
	return items.get(id)


func skill(id: String) -> SkillDef:
	return skills.get(id)


func class_def(id: String) -> ClassDef:
	return classes.get(id)


func enemy(id: String) -> EnemyDef:
	return enemies.get(id)


func manuscript(id: String) -> Dictionary:
	for m: Dictionary in manuscripts:
		if m.id == id:
			return m
	return {}
