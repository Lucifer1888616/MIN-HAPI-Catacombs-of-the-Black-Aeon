extends Node
## Headless test suite:  godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn

var failures := 0
var checks := 0
var main: Node


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + what)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.dir = "user://test_saves"
	test_data()
	test_combat()
	test_inventory()
	test_character()
	test_generation()
	await test_world()
	await test_playthrough()
	await test_act_two()
	await test_old_save()
	await test_act_three()
	await test_act_four()
	await test_act_five()
	await test_extras()
	await test_canon()
	await test_recordings()
	await test_late_choice()
	await test_comforts()
	await test_sight_lines()
	test_saving()
	for s: String in SaveManager.SLOTS:
		SaveManager.delete(s)
	print("%d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func test_data() -> void:
	check(Db.classes.size() == 6, "six classes")
	check(Religion.PRINCIPLES.size() == 7, "seven principles")
	for id: String in Db.classes:
		var c: ClassDef = Db.classes[id]
		for s: String in c.skills:
			check(Db.skills.has(s), "skill %s of %s exists" % [s, id])
		for i: String in c.start_items:
			check(Db.items.has(i), "start item %s exists" % i)
		var ch := CharacterState.create("t", id)
		for slot: String in ch.equipment:
			var it: ItemInstance = ch.equipment[slot]
			ch.unequip(slot)
			var idx := ch.inventory.slots.find(it)
			check(ch.equip_block_reason(it) == "", "%s can wear starting %s: %s" % [id, it.def_id, ch.equip_block_reason(it)])
			ch.equip(idx)
	for id: String in Db.items:
		var d: ItemDef = Db.items[id]
		check(ResourceLoader.exists("res://assets/interface/icon_%s.png" % d.icon), "icon for " + id)
		if d.layer != "":
			var folder := "equipment" if d.slot in ["weapon", "offhand"] else "characters"
			check(ResourceLoader.exists("res://assets/%s/%s.png" % [folder, d.layer]), "sprite layer for " + id)
	for id: String in Db.enemies:
		check(ResourceLoader.exists("res://assets/enemies/%s.png" % Db.enemy(id).sheet), "sheet for " + id)


func test_combat() -> void:
	check(CombatMath.final_damage(20, "physical", 0, 0, 1) == 20, "unarmoured damage")
	check(CombatMath.final_damage(20, "physical", 40, 0, 1) < 20, "armour reduces")
	check(CombatMath.final_damage(20, "physical", 100000, 0, 1) >= 1, "armour never immunises")
	check(CombatMath.final_damage(20, "fire", 500, 0.5, 1) == 10, "armour ignored by fire, resist halves")
	check(CombatMath.final_damage(20, "poison", 0, 1.0, 1) == 0, "immunity")
	check(CombatMath.final_damage(20, "sacred", 0, -0.5, 1) == 30, "vulnerability")


func test_inventory() -> void:
	var inv := Inventory.new()
	check(inv.add(ItemInstance.make("potion_health", 25)), "add stack")
	check(inv.count("potion_health") == 25 and inv.free_slots() == 38, "stacks split at 20")
	check(not inv.consume("potion_health", 26), "cannot over-consume")
	check(inv.count("potion_health") == 25, "failed consume changes nothing")
	check(inv.consume("potion_health", 22) and inv.count("potion_health") == 3, "consume across stacks")
	while inv.add(ItemInstance.make("short_sword")):
		pass
	check(inv.free_slots() == 0, "fills up")
	check(not inv.add(ItemInstance.make("potion_spirit")), "full pack refuses")
	check(inv.add(ItemInstance.make("potion_health", 2)), "full pack still merges stacks")
	check(not inv.add(ItemInstance.make("potion_health", 40)), "partial stack is refused whole")
	check(inv.count("potion_health") == 5, "refused stack changes nothing")
	var copy := Inventory.new()
	copy.from_array(JSON.parse_string(JSON.stringify(inv.to_array())))
	check(copy.count("potion_health") == 5 and copy.free_slots() == 0, "inventory survives JSON")


func test_character() -> void:
	var c := CharacterState.create("t", "knight")
	var before := c.stat("armor")
	check(c.unequip("body") and c.stat("armor") < before, "unequip lowers armour")
	var plate := ItemInstance.make("plate")
	c.inventory.add(plate)
	check(c.equip_block_reason(plate) != "", "level requirement enforced")
	c.gain_xp(100000)
	check(c.level > 10 and c.attribute_points == (c.level - 1) * 5, "levels grant points")
	check(c.equip(c.inventory.slots.find(plate)), "equip once qualified")
	var bow := ItemInstance.make("hunting_bow")
	c.inventory.add(bow)
	check(c.equip(c.inventory.slots.find(bow)) and not c.equipment.has("offhand"), "a bow displaces the shield")
	check(c.inventory.count("kite_shield") == 1, "displaced shield is kept")
	c.gain_xp(2000000000)
	check(c.level == 99, "level cap 99")
	check(c.learn("emerald_bolt"), "hybrid skill learnable")
	var r := Religion.new()
	r.gain("wisdom", 2)
	check(r.rank("wisdom") == 0, "below first rank")
	r.gain("wisdom", 1)
	check(r.rank("wisdom") == 1 and r.bonuses().spell_power == 4, "rank grants bonus")
	r.gain("wisdom", 999)
	check(r.rank("wisdom") == Religion.MAX_RANK, "rank cap")
	c.corruption = 0
	c.add_corruption(20)
	check(c.corruption > 0 and c.corruption < 20, "corruption resistance applies")


func test_generation() -> void:
	var bad := 0
	for s in range(1, 501):
		for depth in [1, 2]:
			var m := DungeonGenerator.generate(s, depth)
			if not m.validate().is_empty() or m.title.begins_with("Collapsed"):
				bad += 1
				continue
			var types: Dictionary = {}
			for e in m.entities:
				types[e.type] = int(types.get(e.type, 0)) + 1
			if types.get("key", 0) != 1 or types.get("door", 0) != 1 or types.get("secret", 0) != 1 or types.get("manuscript", 0) != 1 \
					or types.get("shrine", 0) != 2 or types.get("stairs", 0) != 1 or types.get("portal", 0) != 1 or types.get("enemy", 0) < 8:
				bad += 1
				continue
			# A vault must really be closed until its door opens.
			var closed := m.reachable(m.start)
			for e in m.entities:
				if e.get("hidden_room", false) and closed.has((e.cell as Vector2i) + Vector2i.RIGHT):
					bad += 1
	check(bad == 0, "1000 generated floors are valid (%d bad)" % bad)
	var a := DungeonGenerator.generate(777, 2)
	var b := DungeonGenerator.generate(777, 2)
	check(a.cells == b.cells and str(a.entities) == str(b.entities), "generation is deterministic")
	check(DungeonGenerator.generate(778, 2).cells != a.cells, "seeds differ")
	for m: MapData in [Handcrafted.sanctuary(), Handcrafted.arena(3)]:
		check(m.validate().is_empty(), "%s valid: %s" % [m.title, m.validate()])


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_world() -> void:
	Settings.seen_help = true
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	await frames(3)
	for id: String in Db.classes:
		main.begin("t", id, 0, 1, false, 0, 4242)
		await frames(2)
		main.enter(1)
		await frames(5)
		var p: Player = main.level.player
		# Every skill of the class runs without script errors.
		p.character.gain_xp(200000)
		for sid: String in Db.class_def(id).skills:
			p.character.skill_points = 5
			p.character.learn(sid)
			var sk: SkillDef = Db.skill(sid)
			if sk.kind != "passive":
				p.busy = 0.0
				p.cooldowns.clear()
				p.character.spirit = 999.0
				SkillExecutor.cast(p, sk, 1, p.wpos + Vector2(2, 0))
				await frames(90)
		check(is_instance_valid(main.level) and main.level.player != null, id + " skills ran")
	for tab: Array in Panels.TABS:
		main.show_screen(Panels.make(main, tab[0]))
		await frames(2)
	main.show_screen(Shop.make(main))
	await frames(2)
	main.show_screen(Screens.settings(main, main.close_screen))
	await frames(2)
	main.close_screen()


## Walks the pilgrim up to each target and fights it with ordinary attacks.
func clear_floor(limit_frames: int) -> int:
	var p: Player = main.level.player
	var left := limit_frames
	var target: Enemy = null
	while left > 0:
		# Commit to one monster: re-picking every frame makes a bot pace between two.
		var near: Enemy = main.level.nearest_enemy(p.wpos, 4.0)
		if near != null and not near.illusion:
			target = near
		elif not is_instance_valid(target) or target.dead:
			target = null
			for e: Enemy in main.level.enemies:
				if not e.dead and not e.illusion and (target == null or e.wpos.distance_to(p.wpos) < target.wpos.distance_to(p.wpos)):
					target = e
		var goal: Enemy = target
		if goal == null:
			break
		# This checks that a floor can be finished, not that an unspent test
		# character survives it: a burst between two heals used to kill it.
		p.character.restore()
		p.invulnerable = 1.0
		if p.wpos.distance_to(goal.wpos) > p.character.stat("attack_range") or not main.level.line_clear(p.wpos, goal.wpos):
			if p.path.is_empty() or left % 30 == 0:
				p.move_to(goal.wpos)
		else:
			p.path = PackedVector2Array()
			p.melee_toward(goal.wpos)
		await frames(1)
		left -= 1
	var rest: Array = main.level.enemies.filter(func(e: Enemy) -> bool: return not e.dead and not e.illusion)
	if not rest.is_empty():
		print("STUCK floor %d left %d time_used %d player %s dead %s hp %d busy %.2f path %d screen %s target %s" % [main.level.depth, rest.size(), (limit_frames - left) / 60, p.wpos, p.dead, p.character.hp, p.busy, p.path.size(), main.screen != null, main.level.nearest_enemy(p.wpos, 999.0).display_name()])
		for e: Enemy in rest.slice(0, 4):
			print("   %s at %s hp %d state %d dist %.1f los %s pathlen %d clear %s" % [e.display_name(), e.wpos, e.hp, e.state, p.wpos.distance_to(e.wpos), main.level.line_clear(p.wpos, e.wpos), main.level.find_path(p.wpos, e.wpos).size(), main.level.is_clear(e.wpos, 0.28)])
	return rest.size()


func test_playthrough() -> void:
	main.begin("Tester", "knight", 0, 1, false, 0, 99)
	await frames(3)
	var p: Player = main.level.player
	check(Game.floor_index == 0 and main.level.map.safe, "starts in the sanctuary")
	# Walk to the Prophet and speak.
	var moshe: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.data.get("npc", "") == "moshe")[0]
	p.interact_target = moshe
	p.move_to(moshe.approach_point(p.wpos))
	await frames(400)
	check(main.screen != null, "walking to Moshe opens dialogue")
	main.dialogue_action("accept")
	check(Game.quest_stage("ashes") == 1, "quest accepted")

	var portal: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "portal")[0]
	p.interact_target = portal
	p.move_to(portal.approach_point(p.wpos))
	await frames(400)
	check(Game.floor_index == 1, "portal leads to floor 1")

	for depth in [1, 2, 3]:
		if Game.floor_index != depth:
			main.enter(depth)
			await frames(3)
		p = main.level.player
		p.character.gain_xp(2500 * depth)
		var xp_before: int = p.character.xp + p.character.level * 100000
		var alive := await clear_floor(60 * 600)
		check(alive == 0, "floor %d can be fought through (%d left)" % [depth, alive])
		if depth < 3:
			check(p.character.xp + p.character.level * 100000 > xp_before, "kills grant xp on floor %d" % depth)
			# Loot, key, vault door, shrine, manuscript.
			for d: LootDrop in main.level.drops.duplicate():
				main.level.interact(d)
			for kind: String in ["key", "manuscript", "door", "chest", "secret"]:
				p.character.religion.gain("discernment", 3)
				for prop: Prop in main.level.props.duplicate():
					if prop.type == kind and not prop.is_queued_for_deletion() and prop.verb != "":
						p.place(prop.approach_point(p.wpos))
						main.level.interact(prop)
						main.close_screen()
						await frames(2)
			for prop: Prop in main.level.props:
				if prop.type == "shrine" and prop.data.get("corrupt", false):
					main.purify(prop)
			check(main.level.props.filter(func(x: Prop) -> bool: return x.type in ["door", "secret"]).is_empty(), "vault and secret opened on floor %d" % depth)
	check(Game.quest_stage("shrines") == 1, "two shrines purified")
	for prop: Prop in main.level.props.duplicate():
		if prop.type == "manuscript":
			main.level.interact(prop)
			main.close_screen()
	await frames(150)
	check(Game.flags.has("abbot_dead") and main.screen != null, "killing the Abbot offers the choice")
	# Overlapping blasts count once.
	var pl: Player = main.level.player
	pl.invulnerable = 0.0
	pl.barrier = 0.0
	pl.character.restore()
	var full: float = pl.character.hp
	for i in 3:
		main.level.telegraph(pl.wpos, 1.0, 0.05, 20.0, "fire", 1)
	main.close_screen()
	await frames(12)
	var lost: float = full - pl.character.hp
	check(lost > 1.0 and lost <= 21.0, "three stacked blasts hit once (lost %.1f)" % lost)
	check(Shop.armoury(3).is_empty() and Shop.armoury(10)[1] == "star_bow" and Shop.armoury(25)[0] == "martian_blade", "armoury tiers by depth")
	# Quitting before choosing must not strand the quest.
	main.close_screen()
	main.save_game("slot3", true)
	main.to_title()
	main.load_game("slot3")
	await frames(150)
	check(main.screen != null, "the Abbot choice is offered again after reloading")
	check(Game.manuscripts_found() == 3 and Game.quest_stage("pages") == 1, "all three Act I manuscripts can be collected (%d)" % Game.manuscripts_found())
	main.resolve("abbot", "released")
	check(Game.quest_stage("ashes") == 2, "quest advances")
	main.close_screen()
	main.enter(0)
	await frames(3)
	check(Screens.dialogue_entry("moshe") == "report", "Moshe asks for the report")
	main.dialogue_action("finish_ashes")
	check(Game.quest_done("ashes"), "main quest completes")

	# Save, wreck the state, load.
	main.save_game("slot1", true)
	var gold: int = Game.character.gold
	var lv: int = Game.character.level
	var gone: int = Game.floor_state(1).gone.size()
	main.begin("Other", "seer", 0, 1, false, 0, 5)
	await frames(2)
	main.load_game("slot1")
	await frames(3)
	check(Game.character.name == "Tester" and Game.character.gold == gold and Game.character.level == lv, "character restored")
	check(Game.floor_state(1).gone.size() == gone and Game.quest_done("ashes"), "world state restored")
	main.enter(1)
	await frames(3)
	check(main.level.enemies.is_empty(), "slain enemies stay slain")

	var wares := Shop.stock(1).size()
	Game.flags["sold_1_0"] = true
	check(Shop.stock(1).size() == wares - 1, "bought equipment stays sold")

	# Death and revival.
	var before: int = Game.character.gold
	main.level.player.die()
	await frames(150)
	check(main.screen != null, "death screen shown")
	main.revive()
	await frames(3)
	check(Game.floor_index == 0 and not main.level.player.dead and Game.character.gold < before + 1, "revived in sanctuary")

	# Hardcore erases saves.
	main.begin("Once", "ascetic", 0, 1, true, 0, 6)
	await frames(2)
	main.save_game("slot2", true)
	var uid: String = Game.character.uid
	main.level.player.die()
	check(SaveManager.read("slot2").is_empty() and SaveManager.read("auto").get("character", {}).get("uid", "") != uid, "hardcore death deletes saves")
	await frames(100)

	# Endless mode: the fourth floor generates and the third boss opens a stair.
	main.begin("E", "knight", 0, 0, false, 1, 8)
	await frames(2)
	main.enter(4)
	await frames(3)
	check(main.level.enemies.size() > 0, "endless floor 4 populates")
	main.enter(3)
	await frames(3)
	for e: Enemy in main.level.enemies.duplicate():
		if e.def.behavior == "boss":
			e.hurt(99999, "sacred", e.wpos)
	check(main.level.props.any(func(x: Prop) -> bool: return x.type == "stairs"), "endless boss opens the way down")


func test_act_two() -> void:
	var bad := 0
	for n in range(1, 151):
		for depth: int in [4, 5, 7, 9]:
			var m := Stages.map_for(n, depth, false)
			var types: Dictionary = {}
			for e in m.entities:
				types[e.type] = int(types.get(e.type, 0)) + 1
			var ok: bool = m.validate().is_empty() and not m.title.begins_with("Collapsed") and types.get("enemy", 0) >= 8
			if depth == 5:
				ok = ok and types.get("relic", 0) == 1
			if depth == 7:
				ok = ok and types.get("cage", 0) == 2
			ok = ok and types.get("seal" if depth == 9 else "stairs", 0) == 1
			if not ok:
				bad += 1
	check(bad == 0, "600 Act II floors are valid (%d bad)" % bad)
	for boss: String in ["paladin", "inquisitor"]:
		var m := Handcrafted.arena(6 if boss == "paladin" else 8, boss)
		check(m.validate().is_empty(), "%s arena valid: %s" % [boss, m.validate()])
	var data := Screens.outcomes()
	for id: String in data:
		for c: Dictionary in data[id].choices:
			check(not c.has("item") or Db.items.has(c.item), "reward exists for %s/%s" % [id, c.fate])
			for p: String in c.get("devote", {}):
				check(p in Religion.PRINCIPLES, "principle exists: " + p)

	# Story, from the end of Act I to the broken seal.
	main.begin("Second", "knight", 0, 1, false, 0, 321)
	await frames(3)
	Game.quests = {"ashes": 2, "pages": 2, "shrines": 2}
	Game.flags["abbot_dead"] = true
	Game.flags["abbot_fate"] = "released"
	Game.portal_floor = 3
	main.enter(0)
	await frames(3)
	check(not main.level.props.any(func(x: Prop) -> bool: return x.data.get("npc", "") == "jacob"), "King not yet arrived")
	main.dialogue_action("finish_ashes")
	await frames(3)
	check(main.level.props.any(func(x: Prop) -> bool: return x.data.get("npc", "") == "jacob"), "King arrives when Act I is reported")
	check(Game.quest_stage("blackened") == 0 and Screens.dialogue_entry("jacob") == "intro", "King opens Act II")
	main.dialogue_action("accept_act2")
	check(Game.portal_floor == 4 and Game.quest_stage("blackened") == 1, "the north road opens")
	main.show_screen(Screens.travel(main))
	await frames(2)
	main.travel(4)
	await frames(3)
	check(Game.floor_index == 4 and main.level.map.floor_style == "forest", "travel reaches the Forest")

	for depth in [4, 5, 6, 7, 8, 9]:
		if Game.floor_index != depth:
			main.enter(depth)
			await frames(3)
		var p: Player = main.level.player
		p.character.gain_xp(4000)
		if depth == 6 or depth == 8:
			check(not main.level.props.any(func(x: Prop) -> bool: return x.type == "stairs"), "no way down before the boss falls on %d" % depth)
			check(Game.quest_stage("blackened") == (2 if depth == 6 else 4), "journal notes arrival at %d" % depth)
		var alive := await clear_floor(60 * 900)
		check(alive == 0, "floor %d can be fought through (%d left)" % [depth, alive])
		for d: LootDrop in main.level.drops.duplicate():
			main.level.interact(d)
		for prop: Prop in main.level.props.duplicate():
			if prop.type in ["relic", "cage", "manuscript"] and prop.verb != "":
				p.place(prop.approach_point(p.wpos))
				main.level.interact(prop)
				main.close_screen()
				await frames(2)
		if depth == 6 or depth == 8:
			await frames(150)
			var boss := "paladin" if depth == 6 else "inquisitor"
			check(main.screen != null and Game.flags.has(boss + "_dead"), boss + " offers a choice")
			if depth == 6:
				check(Game.flags.has("paladin_head"), "the head was found in the castle")
				main.resolve("paladin", "restored")
				var carried: int = Game.character.inventory.count("emerald_plate")
				var lying: int = main.level.drops.filter(func(d: LootDrop) -> bool: return d.item != null and d.item.def_id == "emerald_plate").size()
				print("cuirass: carried %d, on the floor %d, free pack slots %d" % [carried, lying, Game.character.inventory.free_slots()])
				check(carried + lying >= 1, "restoring the knight grants his cuirass")
			else:
				main.resolve("inquisitor", "returned")
			main.close_screen()
			await frames(2)
			check(main.level.props.any(func(x: Prop) -> bool: return x.type == "stairs"), boss + " opens the stair")
			main.enter(depth)
			await frames(3)
			check(main.screen == null and main.level.enemies.is_empty() and main.level.props.any(func(x: Prop) -> bool: return x.type == "stairs"), "beaten arena %d stays beaten and open" % depth)

	check(int(Game.flags.get("freed", 0)) == 3 and Game.quest_stage("captives") == 1, "three captives freed (%d)" % int(Game.flags.get("freed", 0)))
	var seal: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "seal")[0]
	main.level.interact(seal)
	check(main.screen != null and main.screen.closable, "the seal can be left for later")
	main.resolve("seal", "broken")
	main.close_screen()
	check(Game.quest_stage("blackened") == 6 and seal.verb == "", "the seal breaks once")
	main.enter(0)
	await frames(3)
	check(Screens.dialogue_entry("jacob") == "report", "the King awaits the report")
	main.dialogue_action("finish_act2")
	check(Game.quest_done("blackened") and Screens.dialogue_entry("jacob") == "freed", "Act II completes")
	main.dialogue_action("finish_captives")
	check(Game.quest_done("captives"), "captives quest completes")
	check(Screens.dialogue_entry("moshe") == "after_act2", "Moshe speaks of Act II")
	for tab: String in ["journal", "worldmap", "library", "bestiary"]:
		main.show_screen(Panels.make(main, tab))
		await frames(2)
	main.close_screen()


func _solve_lenses() -> void:
	for colour: String in Game.lens_order():
		for x: Prop in main.level.props:
			if x.type == "lens" and x.data.colour == colour:
				main.level.interact(x)


func test_act_three() -> void:
	var bad := 0
	for n in range(1, 151):
		for depth: int in [10, 11, 13, 14]:
			var m := Stages.map_for(n, depth, false)
			var types: Dictionary = {}
			for e in m.entities:
				types[e.type] = int(types.get(e.type, 0)) + 1
			var ok: bool = m.validate().is_empty() and not m.title.begins_with("Collapsed") and types.get("enemy", 0) >= 8 and types.get("stairs", 0) == 1
			if depth == 11:
				ok = ok and types.get("relic", 0) == 1
			if depth == 13:
				ok = ok and types.get("lens", 0) == 3 and types.get("stele", 0) == 1 and types.get("npc", 0) == 1
			else:
				ok = ok and types.get("manuscript", 0) == 1
			if not ok:
				bad += 1
	check(bad == 0, "600 Act III floors are valid (%d bad)" % bad)
	for pair: Array in [[12, "serpent"], [15, "malachar"]]:
		var m := Handcrafted.arena(pair[0], pair[1])
		check(m.validate().is_empty(), "%s arena valid: %s" % [pair[1], m.validate()])
	var orders: Dictionary = {}
	for n in 60:
		Game.run_seed = n
		orders[str(Game.lens_order())] = true
	check(orders.size() == 6, "lens order varies with the world seed (%d orders)" % orders.size())

	# A real 0.2.0 save leads into Act III.
	var f := FileAccess.open(SaveManager.dir + "/slot1.json", FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://tests/save_v020.json"))
	f.close()
	main.load_game("slot1")
	await frames(5)
	check(Game.character.name == "Northbound" and Game.quest_done("blackened"), "0.2.0 save loads")
	check(Game.quest_stage("frontier") == 0 and Screens.dialogue_entry("sean") == "intro", "0.2.0 veteran is offered Act III")
	check(main.level.props.any(func(x: Prop) -> bool: return x.data.get("npc", "") == "sean"), "King Master Sean is waiting")
	main.dialogue_action("accept_act3")
	check(Game.portal_floor == 10 and Game.quest_stage("frontier") == 1, "the mountain road opens")
	Game.difficulty = 0

	for depth in [10, 11, 12, 13, 14, 15]:
		main.enter(depth)
		await frames(3)
		var p: Player = main.level.player
		p.character.gain_xp(12000)
		if depth == 13:
			var stair: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "stairs")[0]
			main.level.interact(stair)
			await frames(3)
			check(Game.floor_index == 13, "dark lenses bar the stair")
			var order := Game.lens_order()
			var lens := {}
			for x: Prop in main.level.props:
				if x.type == "lens":
					lens[x.data.colour] = x
			main.level.interact(lens[order[0]])
			check(int(Game.flags.lens_progress) == 1, "first lens wakes")
			main.level.interact(lens[order[2]])
			check(int(Game.flags.lens_progress) == 0 and not Game.flags.has("lenses_lit"), "a wrong lens resets")
			_solve_lenses()
			check(Game.flags.has("lenses_lit") and Game.quest_stage("frontier") == 4, "right order opens the way")
			main.show_screen(Screens.stele(main))
			await frames(2)
			main.close_screen()
			main.show_screen(Screens.dialogue(main, "architect"))
			await frames(2)
			main.dialogue_action("architect_gift")
			check(Game.character.inventory.count("pleiadian_prism") >= 1 and Screens.dialogue_entry("architect") == "again", "the Architect's gift is given once")
		var alive := await clear_floor(60 * 1200)
		check(alive == 0, "floor %d can be fought through (%d left)" % [depth, alive])
		for d: LootDrop in main.level.drops.duplicate():
			main.level.interact(d)
		for prop: Prop in main.level.props.duplicate():
			if prop.type in ["relic", "manuscript"] and prop.verb != "":
				p.place(prop.approach_point(p.wpos))
				main.level.interact(prop)
				main.close_screen()
				await frames(2)
		if depth == 12 or depth == 15:
			await frames(150)
			var boss := "serpent" if depth == 12 else "malachar"
			check(main.screen != null and Game.flags.has(boss + "_dead"), boss + " offers a choice")
			if depth == 12:
				check(Game.flags.has("sun_stone"), "the Sun Stone was found")
				main.resolve("serpent", "healed")
			else:
				main.resolve("malachar", "unmade")
			main.close_screen()
			await frames(2)
			# Corruption may conjure fresh phantoms at any time; those are not the boss's.
			check(main.level.enemies.filter(func(e: Enemy) -> bool: return not e.dead and (not e.illusion or e.convincing)).is_empty(), "no foes or doubles survive " + boss)
			check(main.level.props.any(func(x: Prop) -> bool: return x.type == "stairs") == (depth == 12), "stair state after " + boss)
	check(Game.quest_stage("records") == 1, "three northern leaves recovered")
	check(Game.quest_stage("frontier") == 6, "Malachar is faced")
	main.enter(0)
	await frames(3)
	check(Screens.dialogue_entry("sean") == "report", "King Master Sean awaits the report")
	main.dialogue_action("finish_act3")
	main.dialogue_action("finish_records")
	check(Game.quest_done("frontier") and Game.quest_done("records"), "Act III completes")
	check(Game.quest_stage("dominion") == 0 and Screens.dialogue_entry("moshe") == "act4_intro", "Moshe opens Act IV")
	for tab: String in ["journal", "worldmap", "library", "bestiary", "character"]:
		main.show_screen(Panels.make(main, tab))
		await frames(2)
	main.close_screen()

	# A phantom cannot wound and vanishes when struck; frost slows.
	main.enter(10)
	await frames(3)
	main.level.spawn_phantom("malachar", main.level.player.wpos + Vector2(1, 0))
	var ghost: Enemy = main.level.enemies.back()
	ghost.hurt(1.0, "physical", ghost.wpos)
	check(not ghost in main.level.enemies, "striking a double dispels it")
	var walker: Player = main.level.player
	walker.invulnerable = 0.0
	walker.hurt(10.0, "frost", walker.wpos, 1)
	check(walker.slow_time > 0.0 or walker.barrier > 0.0, "frost slows")


func test_act_four() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var early := 0
	for i in 4000:
		var it := Loot.roll_equipment(rng, 1 + i % 15, 0.3)
		if it.def().level >= Loot.DOMINION_LEVEL:
			early += 1
	check(early == 0, "no Dominion gear before Act IV (%d dropped)" % early)
	var bad := 0
	for n in range(1, 121):
		for depth: int in [16, 18, 20, 22, 24]:
			var m := Stages.map_for(n, depth, false)
			var types: Dictionary = {}
			for e in m.entities:
				types[e.type] = int(types.get(e.type, 0)) + 1
			var ok: bool = m.validate().is_empty() and not m.title.begins_with("Collapsed") and types.get("enemy", 0) >= 8 and types.get("stairs", 0) == 1
			if depth in [16, 18]:
				ok = ok and types.get("vat", 0) == 2
			if depth == 22:
				ok = ok and types.get("pylon", 0) == 4 and types.get("stele", 0) == 1
			if depth == 24:
				ok = ok and types.get("npc", 0) == 1
			if depth < 22:
				ok = ok and types.get("manuscript", 0) == 1
			if not ok:
				bad += 1
	check(bad == 0, "600 Act IV floors are valid (%d bad)" % bad)
	var arenas: Dictionary = {17: "abomination", 19: "sethkhar", 21: "hierophant", 23: "machine_god", 25: "guardian"}
	for depth: int in arenas:
		var m := Handcrafted.arena(depth, arenas[depth])
		check(m.validate().is_empty(), "%s arena valid: %s" % [arenas[depth], m.validate()])
		check(Db.enemies.has(arenas[depth]), arenas[depth] + " is defined")
	# Every possible pylon state can be darkened.
	for start in range(1, 16):
		var solvable := false
		for pulls in 16:
			var mask: int = start
			for i in 4:
				if (pulls >> i) & 1:
					for k in [i - 1, i, i + 1]:
						mask ^= 1 << posmod(k, 4)
			solvable = solvable or mask == 0
		check(solvable, "pylon state %d is solvable" % start)

	var f := FileAccess.open(SaveManager.dir + "/slot1.json", FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://tests/save_v030.json"))
	f.close()
	main.load_game("slot1")
	await frames(5)
	check(Game.character.name == "Deepwalker" and Game.quest_done("frontier"), "0.3.0 save loads")
	check(Game.quest_stage("dominion") == 0 and Screens.dialogue_entry("moshe") == "act4_intro", "0.3.0 veteran is offered Act IV")
	main.dialogue_action("accept_act4")
	check(Game.portal_floor == 16 and Game.quest_stage("dominion") == 1, "the Dominion opens")
	Game.difficulty = 0

	for depth in range(16, 26):
		main.enter(depth)
		await frames(3)
		var p: Player = main.level.player
		p.character.gain_xp(40000)
		var boss: String = arenas.get(depth, "")
		if depth == 22:
			var stair: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "stairs")[0]
			main.level.interact(stair)
			await frames(3)
			check(Game.floor_index == 22, "live pylons bar the stair")
			var pylons := {}
			for x: Prop in main.level.props:
				if x.type == "pylon":
					pylons[int(x.data.index)] = x
			var start := Game.pylon_mask()
			for pulls in range(1, 16):
				var mask := start
				for i in 4:
					if (pulls >> i) & 1:
						for k in [i - 1, i, i + 1]:
							mask ^= 1 << posmod(k, 4)
				if mask == 0:
					for i in 4:
						if (pulls >> i) & 1:
							main.level.interact(pylons[i])
					break
			check(Game.flags.has("pylons_dark"), "the pylons can be darkened in play")
			main.show_screen(Screens.stele(main))
			await frames(2)
			main.close_screen()
		if depth == 24:
			check(Screens.dialogue_entry("architect") == "lab", "the Architect speaks in its own rooms")
		var alive := await clear_floor(60 * 1500)
		check(alive == 0, "floor %d can be fought through (%d left)" % [depth, alive])
		for d: LootDrop in main.level.drops.duplicate():
			main.level.interact(d)
		for prop: Prop in main.level.props.duplicate():
			if prop.type in ["vat", "manuscript"] and prop.verb != "":
				p.place(prop.approach_point(p.wpos))
				main.level.interact(prop)
				main.close_screen()
				await frames(2)
		if boss != "":
			await frames(150)
			check(main.screen != null and Game.flags.has(boss + "_dead"), boss + " offers a choice")
			main.resolve(boss, Screens.outcomes()[boss].choices[0].fate)
			main.close_screen()
			await frames(2)
			check(main.level.props.any(func(x: Prop) -> bool: return x.type == "stairs") == (depth != 25), "stair state after " + boss)
	check(int(Game.flags.get("vats", 0)) == 4 and Game.quest_stage("vats") == 1, "four vats opened")
	check(Game.quest_stage("dominion") == 10, "the plans are reached (stage %d)" % Game.quest_stage("dominion"))
	main.enter(0)
	await frames(3)
	check(Screens.dialogue_entry("moshe") == "act4_report", "Moshe awaits the report")
	main.dialogue_action("finish_act4")
	main.dialogue_action("finish_vats")
	check(Game.quest_done("dominion") and Game.quest_done("vats"), "Act IV completes")
	check(Game.quest_stage("aeon") == 0 and Screens.dialogue_entry("moshe") == "act5_intro", "Moshe opens Act V")
	for tab: String in ["journal", "worldmap", "library", "bestiary"]:
		main.show_screen(Panels.make(main, tab))
		await frames(2)
	main.show_screen(Screens.travel(main))
	await frames(2)
	main.close_screen()


func _use(type: String) -> Prop:
	return main.level.props.filter(func(x: Prop) -> bool: return x.type == type)[0]


func test_act_five() -> void:
	var bad := 0
	for n in range(1, 121):
		for depth: int in [26, 27, 29]:
			var m := Stages.map_for(n, depth, false)
			var types: Dictionary = {}
			for e in m.entities:
				types[e.type] = int(types.get(e.type, 0)) + 1
			var real := m.entities.filter(func(e: Dictionary) -> bool: return e.type == "enemy" and not e.get("phantom", false)).size()
			var ok: bool = m.validate().is_empty() and not m.title.begins_with("Collapsed") and real >= 8 and types.get("stairs", 0) == 1 and types.get("manuscript", 0) == 1
			if depth == 26:
				ok = ok and types.get("enemy", 0) - real >= 5
			if depth == 27:
				ok = ok and types.get("rift", 0) == 3
			if not ok:
				bad += 1
	check(bad == 0, "360 Act V floors are valid (%d bad)" % bad)
	var thrones := Handcrafted.thrones()
	check(thrones.validate().is_empty() and thrones.entities.filter(func(e: Dictionary) -> bool: return e.type == "throne").size() == 7, "seven reachable thrones")
	check(Handcrafted.arena(30, "regent").validate().is_empty(), "the Regent's arena is valid")
	for world in [1, 2, 3]:
		var m := Handcrafted.pocket(world)
		check(m.validate().is_empty() and m.safe, "pocket world %d is valid: %s" % [world, m.validate()])
	check(Screens.CLAIMS.size() == 7, "a claim for every principle")

	var f := FileAccess.open(SaveManager.dir + "/slot1.json", FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://tests/save_v040.json"))
	f.close()
	main.load_game("slot1")
	await frames(5)
	check(Game.character.name == "Lastroad" and Game.quest_done("dominion") and Game.ng_plus == 0, "0.4.0 save loads")
	check(Game.quest_stage("aeon") == 0 and Screens.dialogue_entry("moshe") == "act5_intro", "0.4.0 veteran is offered Act V")
	check(Game.mercies() == 10, "mercies are counted from old choices (%d)" % Game.mercies())
	main.dialogue_action("accept_act5")
	check(Game.portal_floor == 26 and Game.quest_stage("aeon") == 1, "the Black Aeon opens")
	Game.difficulty = 0

	for depth in [26, 27, 28, 29, 30]:
		main.enter(depth)
		await frames(3)
		var p: Player = main.level.player
		p.character.gain_xp(60000)
		if depth == 26:
			var phantom: Enemy = main.level.enemies.filter(func(e: Enemy) -> bool: return e.illusion)[0]
			var id := phantom.eid
			phantom.hurt(1.0, "physical", phantom.wpos)
			check(id in Game.floor_state(26).gone, "a dispelled phantom stays dispelled")
		if depth == 27:
			main.level.interact(_use("stairs"))
			await frames(3)
			check(Game.floor_index == 27, "no stair without threads")
			for world in [1, 2, 3]:
				var rift: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "rift" and int(x.data.world) == world)[0]
				main.level.interact(rift)
				await frames(4)
				check(Game.floor_index == 100 + world and main.level.map.safe and Game.portal_floor == 27, "rift %d opens a world without moving the road" % world)
				if world == 2:
					main.save_game("slot3", true)
					main.load_game("slot3")
					await frames(4)
					check(Game.floor_index == 102, "a save inside a false world reloads there")
				var key: String = ["echo_burned", "echo_crowned", "echo_silent"][world - 1]
				main.show_screen(Screens.dialogue(main, key))
				await frames(2)
				main.dialogue_action(Game.THREADS[world - 1])
				check(Game.threads() == world and Screens.dialogue_entry(key) == "again", "thread %d taken once" % world)
				main.level.interact(_use("portal"))
				await frames(4)
				check(Game.floor_index == 27, "the way back leads to the Labyrinth")
			main.level.interact(_use("stairs"))
			await frames(3)
			check(Game.floor_index == 28, "three threads open the stair")
		if depth == 28:
			main.level.interact(_use("stairs"))
			await frames(3)
			check(Game.floor_index == 28, "speaking thrones bar the way")
			var first: Prop = _use("throne")
			var wrong: String = "wisdom" if first.data.principle != "wisdom" else "compassion"
			main.show_screen(Screens.throne(main, first))
			await frames(2)
			var before: int = main.level.enemies.size()
			main.answer_throne(first, wrong)
			check(main.level.enemies.size() > before and Game.thrones_silent() == 0, "a wrong answer brings ministers")
			for throne: Prop in main.level.props.filter(func(x: Prop) -> bool: return x.type == "throne"):
				main.answer_throne(throne, throne.data.principle)
			check(Game.thrones_silent() == 7, "seven right answers silence them")
		var alive := await clear_floor(60 * 1500)
		check(alive == 0, "floor %d can be fought through (%d left)" % [depth, alive])
		for prop: Prop in main.level.props.duplicate():
			if prop.type == "manuscript":
				p.place(prop.approach_point(p.wpos))
				main.level.interact(prop)
				main.close_screen()
				await frames(2)
	await frames(150)
	check(main.screen != null and Game.flags.has("regent_dead") and Game.flags.has("many_hands"), "the Regent offers all three endings")
	for ending: String in ["unmade", "enthroned", "shared"]:
		Game.flags["regent_fate"] = ending
		var pages := Screens.epilogue_pages()
		check(pages.size() == 6 and pages[0].title != "" and pages.back().text.length() > 40, "epilogue for " + ending)
	Game.flags.erase("regent_fate")
	main.resolve("regent", "shared")
	main.close_screen()
	check(Game.quest_stage("aeon") == 6, "the story turns home")
	main.enter(0)
	await frames(3)
	check(Screens.dialogue_entry("moshe") == "act5_report", "Moshe awaits the whole account")
	main.dialogue_action("epilogue")
	check(main.screen != null and not main.screen.closable, "the epilogue is read through")
	await frames(3)
	main.end_story()
	check(Game.quest_done("aeon") and Screens.dialogue_entry("moshe") == "after_act5", "the story is complete")

	# New Game Plus keeps the Pilgrim and renews the world.
	var level_before: int = Game.character.level
	var gear: String = str(Game.character.to_dict().equipment)
	main.dialogue_action("new_game_plus")
	await frames(3)
	check(Game.ng_plus == 1 and Game.floor_index == 0 and Game.portal_floor == 1 and Game.quest_stage("ashes") == 0, "New Game Plus restarts the road")
	check(Game.character.level == level_before and str(Game.character.to_dict().equipment) == gear, "the Pilgrim is unchanged")
	check(Game.flags.is_empty() and not main.level.props.any(func(x: Prop) -> bool: return x.data.get("npc", "") == "jacob"), "the world has forgotten")
	main.enter(1)
	await frames(3)
	var foe: Enemy = main.level.enemies[0]
	check(foe.max_hp > foe.def.hp * 3.0, "monsters return far stronger (%d)" % foe.max_hp)
	main.save_game("slot3", true)
	main.load_game("slot3")
	await frames(3)
	check(Game.ng_plus == 1, "New Game Plus survives saving")
	Game.ng_plus = 0


func test_extras() -> void:
	# Skill branches: every passive grows from something of the same class, with no loops.
	for cid: String in Db.classes:
		var ids: Array = Array(Db.class_def(cid).skills)
		check(ids.size() == 8, cid + " has eight arts")
		for id: String in ids:
			var seen: Array = [id]
			var at: String = Db.skill(id).requires
			while at != "" and not at in seen:
				check(at in ids, "%s grows within its class" % id)
				seen.append(at)
				at = Db.skill(at).requires
			check(at == "", "%s has no loop" % id)
	main.begin("Sworn", "knight", 0, 1, false, 0, 12)
	await frames(3)
	var c := Game.character
	c.gain_xp(2000000)
	for cid: String in Db.classes:
		main.show_screen(Panels.make(main, "skills"))
		await frames(2)
	for i in 8:
		for id: String in Db.class_def("knight").skills:
			c.learn(id)
	check(Db.class_def("knight").skills.size() == 8 and Array(Db.class_def("knight").skills).all(func(id: String) -> bool: return int(c.skill_ranks.get(id, 0)) == 5), "a whole tree can be mastered")
	main.close_screen()
	var tree := SkillTree.new("knight", "aegis", func(_i: String) -> void: pass)
	check(tree.get_child_count() == 16 and tree._links.size() >= 4, "tree draws nodes and links (%d links)" % tree._links.size())
	tree.free()

	# Monastery, brotherhoods and pilgrimage.
	var m := Handcrafted.monastery()
	check(m.validate().is_empty() and m.safe, "monastery is valid: %s" % [m.validate()])
	check(Handcrafted.sanctuary().validate().is_empty(), "sanctuary with the road is valid")
	var road: Prop = _use("waymark")
	main.level.interact(road)
	await frames(4)
	check(Game.floor_index == Stages.MONASTERY and Game.portal_floor == 1, "the road leads to the monastery without moving progress")
	for who: String in ["abbess", "master_hand", "master_watch", "master_lamp"]:
		main.show_screen(Screens.monastic(main, who))
		await frames(2)
		check(main.level.props.any(func(x: Prop) -> bool: return x.data.get("npc", "") == who), who + " is present")
	main.close_screen()
	var hp_before := c.stat("max_hp")
	c.brotherhood = "hand"
	Game.flags["purified"] = 1
	Game.check_brotherhood()
	check(int(c.standing.get("hand", 0)) == 0, "no rank before the deeds")
	Game.flags["purified"] = 5
	Game.check_brotherhood()
	check(int(c.standing.hand) == 2 and c.stat("max_hp") == hp_before + 40, "deeds raise rank and grant its gifts")
	Game.flags.clear()
	c.refresh()
	check(c.stat("max_hp") == hp_before + 40, "attained rank is not lost")
	c.brotherhood = ""
	c.refresh()
	check(c.stat("max_hp") == hp_before, "setting down the vow removes its gifts")
	c.brotherhood = "hand"
	for place in 8:
		Game.record_shrine(place)
	Game.record_shrine(3)
	check(c.shrines.size() == 8, "each shrine counts once")
	main.save_game("slot3", true)
	main.load_game("slot3")
	await frames(4)
	c = Game.character
	check(Game.floor_index == Stages.MONASTERY and c.brotherhood == "hand" and c.shrines.size() == 8 and int(c.standing.hand) == 2, "vows and pilgrimage are saved")
	main.level.interact(_use("portal"))
	await frames(4)
	check(Game.floor_index == 0, "the monastery leads home")

	# Pilgrimage mode: creatures leave the walker be until struck.
	main.begin("Walker", "knight", 0, 1, false, 2, 12)
	await frames(3)
	main.enter(1)
	await frames(3)
	var p: Player = main.level.player
	var foe: Enemy = main.level.enemies[0]
	_place_beside(p, foe)
	var hp: float = p.character.hp
	await frames(240)
	check(foe.state == Enemy.State.IDLE and p.character.hp >= hp - 0.1, "a pilgrim is left in peace")
	foe.hurt(1.0, "physical", p.wpos)
	check(foe.state != Enemy.State.IDLE, "a struck creature answers")
	main.show_screen(Panels.make(main, "worldmap"))
	await frames(2)
	main.close_screen()
	check(await clear_floor(60 * 600) == 0, "a pilgrimage floor can be walked through")

	# Controller remapping moves a button and leaves no two deeds on it.
	var keep: Dictionary = Settings.pad_overrides.duplicate()
	Settings.rebind_pad("dodge", JOY_BUTTON_X)
	check(Settings.pad_button("dodge") == JOY_BUTTON_X and Settings.pad_button("skill1") == -1, "pad button moves")
	var bound: Array = InputMap.action_get_events("dodge").filter(func(e: InputEvent) -> bool: return e is InputEventJoypadButton)
	check(bound.size() == 1 and bound[0].button_index == JOY_BUTTON_X, "input map follows")
	Settings.reset_bindings()
	check(Settings.pad_button("skill1") == JOY_BUTTON_X and Settings.pad_button("dodge") == JOY_BUTTON_B, "defaults restore")
	Settings.pad_overrides = keep
	Settings.build_input()


func test_canon() -> void:
	var codex := Panels.codex()
	var ids: Dictionary = {}
	for entry: Dictionary in codex:
		ids[entry.id] = true
		check(entry.quotes.size() > 0 and entry.game != "", "archive entry %s is complete" % entry.id)
		for q: Dictionary in entry.quotes:
			check(Panels.BOOKS.has(q.vol) and int(q.p) > 0, "%s cites a known book and page" % entry.id)
	check(ids.size() == codex.size(), "archive ids are unique")
	check(Screens.THRONES.size() == 7 and Screens.THRONES.equanimity[0] == "NULLTHRONE", "seven named thrones")
	for p: String in Religion.PRINCIPLES:
		check(Screens.THRONES.has(p), "a throne for " + p)

	main.begin("Reader", "seer", 0, 0, false, 0, 77)
	await frames(3)
	check(not Panels.codex_open(codex.filter(func(e: Dictionary) -> bool: return e.id == "vaults")[0]), "later pages start sealed")
	main.show_screen(Panels.make(main, "archive"))
	await frames(3)
	main.close_screen()
	for seed_value in [77, 3, 1201]:
		Game.run_seed = seed_value
		for depth: int in Level.WARDENS:
			Game.floors = {}
			main.enter(depth)
			await frames(2)
			var posted: Array = main.level.enemies.filter(func(e: Enemy) -> bool: return e.warden != "")
			check(posted.size() == 1 and posted[0].warden == Level.WARDENS[depth][0], "%s holds floor %d (seed %d)" % [Level.WARDENS[depth][0], depth, seed_value])
			if depth == Level.UNNAMED_FLOOR:
				var who: Array = main.level.props.filter(func(x: Prop) -> bool: return x.data.get("npc", "") == "unnamed")
				check(who.size() == 1 and main.level.find_path(main.level.player.wpos, who[0].approach_point(main.level.player.wpos)).size() > 0, "the unnamed one can be reached (seed %d)" % seed_value)
	# A slain Warden stays slain and is not replaced.
	main.enter(29)
	await frames(2)
	var warden: Enemy = main.level.enemies.filter(func(e: Enemy) -> bool: return e.warden != "")[0]
	warden.hurt(9999999.0, "sacred", warden.wpos)
	check(Game.flags.has("warden_MANDATOR") and Panels.codex_open(codex.filter(func(e: Dictionary) -> bool: return e.id == "wardens")[0]), "its fall opens the page")
	main.level.save_state()
	main.enter(29)
	await frames(2)
	check(main.level.enemies.filter(func(e: Enemy) -> bool: return e.warden != "").is_empty(), "no second MANDATOR")

	main.enter(16)
	await frames(2)
	check(Screens.dialogue_entry("unnamed") == "meet", "the question waits")
	main.show_screen(Screens.dialogue(main, "unnamed"))
	await frames(2)
	main.dialogue_action("named_one")
	check(Screens.dialogue_entry("unnamed") == "again" and Game.flags.get("named_fate", "") == "yes", "a name may be chosen once")
	Game.flags["regent_fate"] = "unmade"
	check(Screens.epilogue_pages().any(func(pg: Dictionary) -> bool: return "never registered" in pg.text), "the epilogue remembers them")


func test_recordings() -> void:
	var recs := Game.recordings()
	check(recs.size() == 7, "seven recordings")
	var floors: Dictionary = {}
	for r: Dictionary in recs:
		floors[int(r.floor)] = true
		check(Panels.BOOKS.has(r.vol) and r.lines.size() >= 3, r.id + " is complete")
		check(Stages.STORY.has(int(r.floor)) and Stages.arena_of(int(r.floor), false) == "", r.id + " is on a walkable floor")
	check(floors.size() == 7, "one recording to a floor")
	main.begin("Listener", "ranger", 0, 0, false, 0, 9)
	await frames(3)
	for seed_value in [9, 512, 4040]:
		Game.run_seed = seed_value
		for r: Dictionary in recs:
			Game.floors = {}
			Game.flags = {}
			main.enter(int(r.floor))
			await frames(2)
			var found: Array = main.level.props.filter(func(x: Prop) -> bool: return x.type == "record")
			var reach := false
			if found.size() == 1:
				var p: Player = main.level.player
				var at: Vector2 = found[0].approach_point(p.wpos)
				reach = not main.level.find_path(p.wpos, at).is_empty() and at.distance_to(found[0].wpos) < 1.7
			check(reach, "%s can be walked to (seed %d)" % [r.id, seed_value])
	# Hearing all seven leaves the blade, once.
	Game.flags = {}
	var c := Game.character
	for r: Dictionary in recs:
		check(c.inventory.count("resonance_blade") == 0, "no blade early")
		Game.hear(r.id)
	check(Game.recordings_heard() == 7 and c.inventory.count("resonance_blade") == 1, "the seventh voice leaves the blade")
	Game.hear(recs[0].id)
	Game.flags = {}
	for r: Dictionary in recs:
		Game.hear(r.id)
	check(c.inventory.count("resonance_blade") == 1, "only one blade for one Pilgrim")
	main.show_screen(Screens.recording(main, "rec_aion"))
	await frames(2)
	main.show_screen(Panels.make(main, "archive"))
	await frames(3)
	main.close_screen()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var dropped := 0
	for i in 4000:
		if Loot.roll_equipment(rng, 30, 0.5).def_id == "resonance_blade":
			dropped += 1
	check(dropped == 0, "the blade never drops at random")


## Found by random play: a choice made away from the boss's hall must not put a
## stair there, and the Library must not trip on the Archive's chosen page.
func test_late_choice() -> void:
	main.begin("Late", "knight", 0, 0, false, 0, 5)
	await frames(3)
	for where: int in [0, 30, 19]:
		main.enter(where)
		await frames(2)
		Game.flags["sethkhar_dead"] = true
		Game.flags.erase("sethkhar_fate")
		main.resolve("sethkhar", "relieved")
		main.close_screen()
		await frames(2)
		var stairs: bool = main.level.props.any(func(x: Prop) -> bool: return x.type == "stairs")
		check(stairs == (where == 19), "stair only in Seth-Khar's own hall (floor %d)" % where)
	main.enter(0)
	await frames(2)
	Game.flags["rec_faces"] = true
	var screen: Screen = Panels.make(main, "archive")
	main.show_screen(screen)
	await frames(2)
	var press := func(text: String) -> void:
		var found: Array = screen.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text)
		check(not found.is_empty(), "button " + text)
		(found[0] as Button).pressed.emit()
	press.call("The Monad")
	await frames(2)
	press.call("Library")
	await frames(2)
	check(main.screen == screen, "library opens after the archive")
	main.close_screen()


func test_comforts() -> void:
	# The help page appears once, on the first pilgrimage.
	Settings.seen_help = false
	main.begin("New", "knight", 0, 0, false, 0, 5)
	await frames(3)
	check(main.screen != null and get_tree().paused and Settings.seen_help, "help greets a first pilgrimage")
	main.close_screen()
	main.begin("Again", "knight", 0, 0, false, 0, 5)
	await frames(3)
	check(main.screen == null, "and only once")
	check(Handcrafted.sanctuary().validate().is_empty(), "sanctuary with the chest is valid")

	var c := Game.character
	var plate := ItemInstance.make("plate")
	var worn: ItemInstance = c.equipment.body
	var armour := c.stat("armor")
	var hp := c.hp
	var lines := c.compare(plate)
	check(lines.has("+%d armor" % roundi(plate.def().armor - worn.def().armor)), "comparison shows the armour gained: %s" % [lines])
	check(c.equipment.body == worn and c.stat("armor") == armour and c.hp == hp, "comparing changes nothing")
	var bow := ItemInstance.make("hunting_bow")
	check(Array(c.compare(bow)).any(func(l: String) -> bool: return "block" in l) and c.equipment.has("offhand"), "a bow shows the shield given up")

	# The chest keeps what it is given, through a save.
	var chest: Prop = _use("stash")
	main.level.interact(chest)
	await frames(3)
	check(main.screen != null, "the chest opens")
	c.inventory.add(ItemInstance.make("war_sword"))
	var at := c.inventory.slots.find(c.inventory.slots.filter(func(i: ItemInstance) -> bool: return i != null and i.def_id == "war_sword")[0])
	main.screen.refresh()
	await frames(2)
	var buttons: Array = main.screen.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion() and b.text != "Close the lid")
	(buttons[at] as Button).pressed.emit()
	await frames(2)
	check(c.stash.count("war_sword") == 1 and c.inventory.count("war_sword") == 0, "an object moves to the chest")
	main.close_screen()
	main.save_game("slot3", true)
	main.load_game("slot3")
	await frames(3)
	c = Game.character
	check(c.stash.count("war_sword") == 1, "the chest is saved")

	# Selling plain gear spares anything remarkable.
	c.inventory = Inventory.new()
	c.inventory.add(ItemInstance.make("mace"))
	var fine := ItemInstance.make("axe")
	fine.rarity = 3
	c.inventory.add(fine)
	c.inventory.add(ItemInstance.make("resonance_blade"))
	c.inventory.add(ItemInstance.make("potion_health", 3))
	check(Shop.plain_gear() == [0], "only the plain mace counts as plain: %s" % [Shop.plain_gear()])
	# Small text must never drop to a size where the font confuses digits.
	check(UI.fit(9) == 11 and UI.fit(12) == 12 and UI.label("9", Color.WHITE, 7).get_theme_font_size("font_size") >= 11, "no text below the readable size")
	main.show_screen(Screens.help(main, main.close_screen))
	await frames(2)
	main.close_screen()


func _place_beside(p: Player, foe: Enemy) -> void:
	for d: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		if main.level.is_clear(foe.wpos + d, 0.3):
			p.place(foe.wpos + d)
			return


## Whatever the game calls a clear line, an arrow must actually be able to fly it.
func test_sight_lines() -> void:
	main.begin("L", "ranger", 0, 1, false, 0, 5)
	await frames(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var clear := 0
	var lied := 0
	for depth in [3, 5]:
		main.enter(depth)
		await frames(2)
		var level: Level = main.level
		var floor_cells: Array = level.map.reachable(level.map.start).keys()
		for i in 6000:
			var a := Vector2(floor_cells[rng.randi() % floor_cells.size()]) + Vector2(rng.randf(), rng.randf())
			var b := a + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 8.0)
			if level.blocks_shot(b) or not level.line_clear(a, b):
				continue
			clear += 1
			# Fly it the way Projectile does, at several frame rates.
			var dir := (b - a).normalized()
			for dt: float in [1.0 / 60.0, 1.0 / 30.0, 1.0 / 144.0]:
				var at := a + dir * 0.4
				var steps := maxi(1, ceili(11.0 * dt / 0.25))
				while at.distance_to(a) < a.distance_to(b):
					at += dir * 11.0 * dt / steps
					if at.distance_to(a) < a.distance_to(b) - 0.45 and level.blocks_shot(at):
						lied += 1
						break
	check(clear > 500 and lied == 0, "clear sight lines are really clear (%d of %d blocked)" % [lied, clear])


## A save written by the released 0.1.0 code must open and lead into Act II.
func test_old_save() -> void:
	var f := FileAccess.open(SaveManager.dir + "/slot1.json", FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://tests/save_v010.json"))
	f.close()
	main.load_game("slot1")
	await frames(5)
	check(Game.character.name == "Veteran" and Game.floor_index == 0, "0.1.0 save loads")
	check(Game.quest_stage("blackened") == 0, "0.1.0 veteran is offered Act II")
	check(main.level.props.any(func(x: Prop) -> bool: return x.data.get("npc", "") == "jacob"), "King is waiting")
	main.enter(3)
	await frames(3)
	check(main.level.enemies.is_empty() and main.level.props.any(func(x: Prop) -> bool: return x.type == "manuscript"), "the missing third manuscript is now in the old chapter house")


func test_saving() -> void:
	check(SaveManager.write("slot3", {"character": {"name": "x"}}), "write")
	check(SaveManager.read("slot3").version == SaveManager.VERSION, "read back with version")
	var f := FileAccess.open(SaveManager.path("slot3"), FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	check(SaveManager.read("slot3").is_empty(), "damaged save ignored")
	f = FileAccess.open(SaveManager.path("slot3"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 999, "character": {}}))
	f.close()
	check(SaveManager.read("slot3").is_empty(), "newer save ignored")
	var old := CharacterState.from_dict({"name": "Old", "class": "nonexistent"})
	check(old.class_id == "knight" and old.hp > 0, "sparse legacy data loads")
