extends Node
## Drives the game with synthetic mouse/key events, then measures whether each class
## survives the first floor with nothing but its starting kit and what it picks up.

var main: Node
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Feeds events through Input in window coordinates, as the OS would.
func click(world: Vector2) -> void:
	var view: Vector2 = get_viewport().get_canvas_transform() * Iso.to_screen(world)
	var at := get_window().get_final_transform() * view
	get_viewport().warp_mouse(view)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	await frames(2)
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await frames(2)


func key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await frames(3)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.dir = "user://input_saves"
	Settings.seen_help = true
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	await frames(3)
	if "campaign" in OS.get_cmdline_user_args():
		await campaign()
	elif "balance" in OS.get_cmdline_user_args():
		await balance()
	else:
		await inputs()
	for slot: String in SaveManager.SLOTS:
		SaveManager.delete(slot)
	print("%s: %d failures" % ["input test" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0], failures])
	get_tree().quit(1 if failures > 0 else 0)


func inputs() -> void:
	main.begin("In", "knight", 0, 1, false, 0, 99)
	await frames(30)
	var p: Player = main.level.player
	var from := p.wpos
	await click(from + Vector2(3, 0))
	await frames(120)
	check(p.wpos.distance_to(from + Vector2(3, 0)) < 0.6, "left click walks there (%s -> %s)" % [from, p.wpos])
	for pair: Array in [[KEY_I, "inventory"], [KEY_C, "character"], [KEY_J, "journal"], [KEY_P, "religion"]]:
		await key(pair[0])
		check(main.screen != null and get_tree().paused, "%s opens" % pair[1])
		await key(KEY_ESCAPE)
		check(main.screen == null and not get_tree().paused, "%s closes" % pair[1])
	await key(KEY_ESCAPE)
	check(main.screen != null, "escape opens the menu")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	check(main.hud.automap == 1, "tab shows automap")
	from = p.wpos
	Input.action_press("move_left")
	await frames(30)
	Input.action_release("move_left")
	check(p.wpos.distance_to(from) > 0.5, "movement keys walk")
	var stamina := p.character.stamina
	await key(KEY_SPACE)
	check(p.character.stamina < stamina, "space dodges")
	p.character.hp = 20.0
	await key(KEY_Q)
	check(p.character.hp > 40.0, "Q drinks a health vial")

	main.enter(1)
	await frames(10)
	p = main.level.player
	var foe: Enemy = main.level.enemies[0]
	for d: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		if main.level.is_clear(foe.wpos + d, 0.3):
			p.place(foe.wpos + d)
			break
	main.level._camera.reset_smoothing()
	await frames(2)
	var hp := foe.hp
	for i in 6:
		await click(foe.wpos)
		await frames(40)
	check(foe.hp < hp or foe.dead, "clicking a monster attacks it")



func balance() -> void:
	for id: String in Db.classes:
		var wins := 0
		var potions := 0
		var killed := 0
		var total := 0
		for n: int in [11, 14, 33]:
			seed(n)
			var r: Array = await fight(id, n)
			wins += r[0]
			potions += r[1]
			killed += r[2]
			total += r[3]
		check(wins >= 2, id + " can survive the first floor")
		print("balance %-12s survived %d/3, killed %d/%d, potions used %d" % [id, wins, killed, total, potions])


## Floors 1-30 in order. A snapshot at floor 16 lets Act IV be replayed alone:
##   -- campaign <class> <seed> resume with one character: points spent, potions bought, no dodging.
func campaign() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = [args[1]] if args.size() > 1 else Db.classes.keys()
	for id: String in ids:
		var world := int(args[2]) if args.size() > 2 else 5
		seed(world)
		main.begin("C", id, 0, 1, false, 0, world)
		await frames(2)
		var report: PackedStringArray = []
		Game.portal_floor = 1
		var first := 1
		# "resume" replays from floor 16, "late" from floor 26.
		var marks := {"resume": ["user://snap.json", 16], "late": ["user://snap26.json", 26]}
		if args.size() > 3 and marks.has(args[3]) and FileAccess.file_exists(marks[args[3]][0]):
			Game.from_dict(JSON.parse_string(FileAccess.get_file_as_string(marks[args[3]][0])))
			first = marks[args[3]][1]
		# "ng": a Pilgrim who has finished (level 51) begins the road again.
		if args.size() > 3 and args[3] == "ng":
			Game.from_dict(JSON.parse_string(FileAccess.get_file_as_string("user://snap26.json")))
			while Game.character.level < 51:
				Game.character.gain_xp(2000)
			Game.begin_again()
		for depth in range(first, int(args[4]) + 1 if args.size() > 4 else 31):
			if depth == 26 and first != 26 and Game.ng_plus == 0:
				var g := FileAccess.open("user://snap26.json", FileAccess.WRITE)
				g.store_string(JSON.stringify(Game.to_dict()))
				g.close()
			if depth == 16 and first == 1 and Game.ng_plus == 0:
				var f := FileAccess.open("user://snap.json", FileAccess.WRITE)
				f.store_string(JSON.stringify(Game.to_dict()))
				f.close()
			prepare()
			var deaths := 0
			var drank := 0
			while deaths < 5:
				main.enter(depth)
				await frames(3)
				var r: Array = await play_floor()
				drank += r[1]
				if r[0] == 1:
					break
				deaths += 1
				main.level.player.character.restore()
				main.level.player.dead = false
				prepare()
			var left: int = main.level.enemies.filter(func(e: Enemy) -> bool: return not e.dead).size()
			report.append("f%d L%d d%d p%d%s" % [depth, Game.character.level, deaths, drank, "" if left == 0 else " LEFT%d" % left])
			if Stages.arena_of(depth, false) != "":
				var boss: String = Stages.arena_of(depth, false)
				check(Game.flags.has(boss + "_dead"), "%s can beat the %s" % [id, boss])
				Game.flags[boss + "_fate"] = "x"
		print("campaign %-12s seed %-3d %s" % [id, world, " | ".join(report)])


## What a sensible player does at the Sanctuary.
func prepare() -> void:
	var c := Game.character
	c.restore()
	c.corruption = 0.0
	var main_attr: String = {"knight": "strength", "ranger": "dexterity", "ascetic": "dexterity"}.get(c.class_id, "intellect")
	while c.attribute_points > 0:
		c.spend_attribute(main_attr if c.attribute_points % 2 == 0 else "vitality")
	var progressed := true
	while c.skill_points > 0 and progressed:
		progressed = false
		for sid: String in c.class_def().skills:
			if c.learn(sid):
				progressed = true
				break
	c.gold += c.level * 8  # sale of spare gear, which the bot does not do
	var bill := Shop.repair_cost()
	if c.gold >= bill:
		c.gold -= bill
		for slot: String in c.equipment:
			c.equipment[slot].durability = c.equipment[slot].def().durability
		c.refresh()
	# Buy the best weapon of the kind already carried, as the shop offers it.
	var held: ItemInstance = c.equipment.get("weapon")
	for offer: String in Shop.armoury(Game.portal_floor):
		var d: ItemDef = Db.item(offer)
		if held != null and d.style == held.def().style and d.dmg_max > held.def().dmg_max and c.gold >= d.price:
			var fresh := ItemInstance.make(offer)
			if c.equip_block_reason(fresh) == "" and c.inventory.add(fresh):
				c.gold -= d.price
				c.equip(c.inventory.slots.find(fresh))
	while c.inventory.count("potion_health") < 12 and c.gold >= 30:
		c.gold -= 30
		c.inventory.add(ItemInstance.make("potion_health"))
	while c.inventory.count("potion_spirit") < 6 and c.gold >= 30:
		c.gold -= 30
		c.inventory.add(ItemInstance.make("potion_spirit"))
	for i in c.inventory.slots.size():
		var it := c.inventory.slots[i]
		if it == null or not it.is_equipment():
			continue
		it.identified = true
		var slot := it.def().slot
		var worn: ItemInstance = c.equipment.get(slot)
		var better := false
		if slot == "weapon":
			better = worn != null and it.def().style == worn.def().style and it.def().dmg_max > worn.def().dmg_max
		elif it.def().armor > 0 and (slot != "offhand" or c.equipment.has("offhand")):
			better = worn == null or it.def().armor > worn.def().armor
		if better:
			c.equip(i)


## A plain player: walk to the nearest monster, hit it, use the first skill, drink when low.
func fight(id: String, s: int) -> Array:
	main.begin("B", id, 0, 1, false, 0, s)
	await frames(2)
	main.enter(1)
	await frames(3)
	return await play_floor()


## Returns [survived, potions used, kills, monsters].
func play_floor() -> Array:
	var p: Player = main.level.player
	var total: int = main.level.enemies.size()
	var used := 0
	var c := p.character
	var target: Enemy = null
	for i in 60 * 600:
		if p.dead or main.level == null:
			break
		if main.screen != null:
			main.close_screen()
		# Commit to one monster: re-picking every frame makes a bot pace between two.
		var close: Enemy = main.level.nearest_enemy(p.wpos, 4.0)
		if close != null:
			target = close
		elif not is_instance_valid(target) or target.dead:
			target = main.level.nearest_enemy(p.wpos, 200.0)
		var goal: Enemy = target
		if goal == null:
			break
		if c.hp < c.stat("max_hp") * 0.4 and c.inventory.count("potion_health") > 0 and p._potion_cd <= 0.0:
			p.drink("potion_health")
			used += 1
		if c.spirit < 10 and c.inventory.count("potion_spirit") > 0:
			p.drink("potion_spirit")
		var reach := c.stat("attack_range")
		var kind: String = Db.skill(p.character.hotbar()[0]).kind
		var can_cast: bool = c.spirit >= Db.skill(c.hotbar()[0]).cost
		if kind == "bolt" and can_cast:
			reach = 6.0
		var d := p.wpos.distance_to(goal.wpos)
		if d <= reach and main.level.line_clear(p.wpos, goal.wpos):
			p.path = PackedVector2Array()
			p.face(goal.wpos - p.wpos)
			if kind in ["bolt", "strike", "volley", "summon"] and c.spirit >= Db.skill(c.hotbar()[0]).cost and p.cooldowns.get(c.hotbar()[0], 0.0) <= 0.0:
				p.use_skill(0, goal.wpos)
			else:
				p.melee_toward(goal.wpos)
		elif p.path.is_empty() or i % 30 == 0:
			p.move_to(goal.wpos)
		# Step out of marked circles, as an attentive player would.
		var away := Vector2.ZERO
		for n in main.level._floor_root.get_children():
			if n is Effect and n.kind == "telegraph" and n.wpos.distance_to(p.wpos) < n.radius + 0.35:
				var off: Vector2 = p.wpos - n.wpos
				away += off.normalized() if off.length() > 0.05 else (goal.wpos - p.wpos).orthogonal().normalized()
		if away != Vector2.ZERO:
			for angle: float in [0.0, 1.2, -1.2, 2.2, -2.2]:
				var to := p.wpos + away.normalized().rotated(angle) * 2.0
				if main.level.is_clear(to, 0.3):
					p.move_to(to)
					break
			await frames(1)
			continue
		for drop: LootDrop in main.level.drops.duplicate():
			if drop.wpos.distance_to(p.wpos) < 1.5:
				main.level.interact(drop)
		await frames(1)
	var alive: int = main.level.enemies.filter(func(e: Enemy) -> bool: return not e.dead).size()
	return [0 if p.dead else 1, used, total - alive, total]
