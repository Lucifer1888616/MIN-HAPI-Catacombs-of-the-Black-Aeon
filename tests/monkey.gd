extends Node
## Random play: clicks, keys and whatever buttons are on screen, on random floors.
##   godot --headless --fixed-fps 60 --path . res://tests/monkey.tscn -- <seed> <steps>
## Any "SCRIPT ERROR" in the output is a bug. Each line "step" says what preceded it.

var main: Node
var rng := RandomNumberGenerator.new()
var history: PackedStringArray = []

const KEYS: Array = [KEY_W, KEY_A, KEY_S, KEY_D, KEY_1, KEY_2, KEY_3, KEY_4, KEY_Q, KEY_E, KEY_R, KEY_SPACE, KEY_SHIFT, KEY_F,
		KEY_T, KEY_I, KEY_C, KEY_K, KEY_J, KEY_P, KEY_L, KEY_B, KEY_M, KEY_N, KEY_TAB, KEY_ESCAPE, KEY_ENTER]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	rng.seed = int(args[0]) if args.size() > 0 else 1
	seed(rng.seed)
	var steps := int(args[1]) if args.size() > 1 else 3000
	SaveManager.dir = "user://monkey_saves_%d" % rng.seed
	Settings.seen_help = true
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	_new_game()
	for i in steps:
		_act(i)
		for f in rng.randi_range(1, 6):
			await get_tree().process_frame
		if i % 500 == 499:
			print("step %d floor %d level %s screen %s" % [i + 1, Game.floor_index, main.level != null, main.screen != null])
	for s: String in SaveManager.SLOTS:
		SaveManager.delete(s)
	print("MONKEY DONE %d" % rng.seed)
	get_tree().quit()


func _new_game() -> void:
	var classes: Array = Db.classes.keys()
	main.begin("Monkey", classes[rng.randi() % classes.size()], rng.randi() % 5, rng.randi() % 3, rng.randf() < 0.1, rng.randi() % 3, rng.randi() % 100000 + 1)
	_endow()


## A random pilgrim part-way down the road, with things to fiddle with.
func _endow() -> void:
	var c := Game.character
	c.gain_xp(rng.randi_range(0, 200000))
	c.gold = rng.randi_range(0, 20000)
	for i in rng.randi_range(0, 30):
		var it := Loot.roll_equipment(rng, rng.randi_range(1, 30), 0.3)
		c.inventory.add(it)
	for id: String in ["emerald_shard", "scroll_identify", "potion_health", "potion_purify", "iron_key"]:
		c.inventory.add(ItemInstance.make(id, rng.randi_range(1, 4)))
	c.corruption = rng.randf_range(0, 100)
	Game.portal_floor = rng.randi_range(1, 30)
	if rng.randf() < 0.5:
		var ends: Array = ["ashes", "blackened", "frontier", "dominion", "aeon"]
		for q in rng.randi_range(0, 5):
			Game.quests[ends[q]] = Db.quests[ends[q]].stages.size() - 1


func _buttons(n: Node, into: Array) -> void:
	for c in n.get_children():
		if c is BaseButton and not (c as BaseButton).disabled and (c as Control).is_visible_in_tree():
			into.append(c)
		_buttons(c, into)


func _note(what: String) -> void:
	history.append(what)
	if history.size() > 6:
		history.remove_at(0)


func _act(step: int) -> void:
	var roll := rng.randf()
	if main.level == null:
		_note("new game")
		_new_game()
		return
	if main.screen != null and roll < 0.75:
		var found: Array = []
		_buttons(main.screen, found)
		if not found.is_empty():
			var b: BaseButton = found[rng.randi() % found.size()]
			var text: String = b.text if b is Button else ""
			# Leaving the game or starting over ends the walk too early.
			if text in ["Save and quit to title", "Return to title", "Quit", "Fullscreen"]:
				return
			_note("press '%s' at %d floor %d" % [text, step, Game.floor_index])
			if b.toggle_mode:
				b.button_pressed = not b.button_pressed
			b.pressed.emit()
			return
	if roll < 0.02:
		var floors: Array = [0, 104, 101, 102, 103] + range(1, 31)
		var to: int = floors[rng.randi() % floors.size()]
		if Game.mode == Game.Mode.ENDLESS:
			to = rng.randi_range(0, 40)
		_note("enter %d" % to)
		main.enter(to, rng.randf() < 0.5)
	elif roll < 0.025:
		_note("save/load")
		main.save_game("slot1", true)
		main.load_game("slot1")
	elif roll < 0.10 and main.level.player != null and not main.level.player.dead:
		var things: Array = main.level.props.filter(func(p: Prop) -> bool: return p.verb != "") + main.level.drops
		if not things.is_empty():
			var t: Node = things[rng.randi() % things.size()]
			_note("use %s on floor %d" % [t.get("label"), Game.floor_index])
			main.level.player.place(t.call("approach_point", main.level.player.wpos))
			main.level.interact(t)
	elif roll < 0.14 and not main.level.enemies.is_empty():
		var e: Enemy = main.level.enemies[rng.randi() % main.level.enemies.size()]
		_note("strike %s on floor %d" % [e.def.id, Game.floor_index])
		e.hurt(rng.randf_range(1.0, 5000.0), ["physical", "sacred", "fire", "shadow", "frost"][rng.randi() % 5], e.wpos)
	elif roll < 0.16:
		main.level.player.hurt(rng.randf_range(1.0, 400.0), "physical", main.level.player.wpos, 1)
	elif roll < 0.45:
		var at := Vector2(rng.randf_range(0, 640), rng.randf_range(0, 360))
		var button := MOUSE_BUTTON_LEFT if rng.randf() < 0.8 else MOUSE_BUTTON_RIGHT
		for pressed: bool in [true, false]:
			var m := InputEventMouseButton.new()
			m.button_index = button
			m.pressed = pressed
			m.position = at
			get_viewport().push_input(m, true)
	else:
		var code: Key = KEYS[rng.randi() % KEYS.size()]
		for pressed: bool in [true, false]:
			var k := InputEventKey.new()
			k.physical_keycode = code
			k.keycode = code
			k.pressed = pressed
			Input.parse_input_event(k)
