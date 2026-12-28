extends SceneTree
## Plays a few steps against an exported .pck, to catch faults that only packaging causes.
var n := 0
var main: Node
var failures := 0


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		main = load("res://scenes/interface/main.tscn").instantiate()
		root.add_child(main)
	var db := root.get_node_or_null("Db")
	if n == 5:
		for id: String in db.classes:
			var c: Resource = db.classes[id]
			_check(c.skills.size() == 8 and not c.start_items.is_empty(), id + " class data packed")
		_check(db.items.size() > 30 and db.manuscripts.size() == 15 and db.quests.size() == 10, "data files packed")
		main.begin("Smoke", "seer", 0, 1, false, 0, 7)
	if n == 20:
		main.dialogue_action("accept")
		main.enter(1)
	if n == 40:
		_check(main.level.enemies.size() > 8, "floor 1 populated")
		main.enter(3)
	if n == 60:
		_check(main.level.enemies.size() == 1, "boss floor populated")
		for depth: int in range(4, 31):
			main.enter(depth)
			_check(main.level.enemies.size() >= (1 if depth in [6, 8, 12, 15, 17, 19, 21, 23, 25, 30] else (0 if depth == 28 else 8)), "floor %d populated" % depth)
	if n == 70:
		_check(root.get_node("Game").character != null, "session intact")
		var screens: Script = load("res://scripts/interface/screens.gd")
		_check(screens.outcomes().size() == 12, "boss outcomes packed")
		_check(screens.dialogue_entry("jacob") != "" and screens.dialogue_entry("sean") != "", "King's dialogue packed")
		_check(screens.epilogue_pages().size() >= 2, "epilogue packed")
		for world in [1, 2, 3]:
			main.enter(100 + world)
			_check(main.level.map.safe, "false world %d packed" % world)
		print("packed build check: %d failures" % failures)
		quit(1 if failures > 0 else 0)
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + what)
