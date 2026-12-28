extends Node
## Fast regression checks for faults found by reading the code.

var main: Node
var total := 0
var failed := 0


func check(ok: bool, what: String) -> void:
	total += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func fresh() -> CharacterState:
	main.begin("Audit", "knight", 0, 1, false, 0, 11)
	main.close_screen()
	await frames(2)
	return Game.character


func fill(c: CharacterState) -> void:
	for i in c.inventory.slots.size():
		if c.inventory.slots[i] == null:
			c.inventory.slots[i] = ItemInstance.make("mace")


func dropped(id: String) -> int:
	var n := 0
	for d: LootDrop in main.level.drops:
		if d.item != null and d.item.def_id == id:
			n += d.item.qty
	return n


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.dir = "user://audit_saves"
	for s: String in SaveManager.SLOTS:
		SaveManager.delete(s)
	Settings.seen_help = true
	Settings.reset_bindings()
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)

	# 1. Rewards must not vanish when the pack is full.
	for row: Array in [["finish_captives", 3], ["finish_records", 3], ["finish_vats", 4], ["finish_ashes", 2]]:
		var c := await fresh()
		fill(c)
		main.dialogue_action(row[0])
		await frames(2)
		check(dropped("emerald_shard") == row[1], "%s with a full pack leaves %d shards at your feet, found %d" % [row[0], row[1], dropped("emerald_shard")])

	# 2. A shard never makes an object worse.
	var c := await fresh()
	var blade: ItemInstance = c.equipment.weapon
	blade.rarity = 1
	c.refresh()
	var damage := c.stat("dmg_max")
	c.gold = 500
	c.inventory.add(ItemInstance.make("emerald_shard"))
	var shop := Shop.make(main)
	main.show_screen(shop)
	await frames(2)
	for b: Button in shop.find_children("*", "Button", true, false):
		if b.text == "Services":
			b.pressed.emit()
			break
	await frames(2)
	for b: Button in shop.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and b.text.begins_with("Set an Emerald Shard in your %s" % blade.def().name):
			b.pressed.emit()
			break
	await frames(2)
	check(c.inventory.count("emerald_shard") == 0, "the shard was set")
	check(c.stat("dmg_max") >= damage, "a Superior weapon keeps its quality: %.1f -> %.1f" % [damage, c.stat("dmg_max")])
	main.close_screen()

	# 3. The comparison shows rings that give only attributes or resistances.
	c = await fresh()
	var ring := ItemInstance.make("iron_ring") if Db.items.has("iron_ring") else null
	for id: String in Db.items:
		if ring == null and Db.items[id].slot == "ring" and Db.items[id].unique_rarity < 0:
			ring = ItemInstance.make(id)
	ring.affixes = {"resist_fire": 12, "discernment": 4}
	var lines := " ".join(c.compare(ring))
	check("fire resistance" in lines and "discernment" in lines, "comparison lists resistances and attributes: '%s'" % lines)

	# 4. A boss choice is not offered in a save where the boss still lives.
	c = await fresh()
	main.save_game("slot1", true)
	Game.flags["abbot_dead"] = true
	main._offer_choice("abbot")
	main.load_game("slot1")
	await frames(130)
	check(main.screen == null, "no choice for a living boss after loading")

	# 5. A new pilgrimage does not wipe the only save of the last one.
	for s: String in SaveManager.SLOTS:
		SaveManager.delete(s)
	c = await fresh()
	c.name = "Elder"
	c.level = 9
	main.save_game("auto", true)
	await fresh()
	var kept := SaveManager.SLOTS.any(func(s: String) -> bool: return SaveManager.read(s).get("character", {}).get("name", "") == "Elder")
	check(kept, "the earlier pilgrim survives a new game")
	check(SaveManager.newest() != "" and SaveManager.read(SaveManager.newest()).character.name == "Audit", "Continue still takes the new pilgrim")

	# 6. A key on the floor with a full pack says so.
	c = await fresh()
	fill(c)
	var heard: PackedStringArray = []
	var listen := func(t: String, _col: Color) -> void: heard.append(t)
	Game.message.connect(listen)
	main.level._add_prop({"type": "key", "cell": Vector2i(main.level.player.wpos.floor()), "id": "audit_key"})
	main.level.interact(main.level.props.back())
	check("Your pack is full." in heard, "a full pack is reported for keys")
	Game.message.disconnect(listen)

	# 7. New Game Plus leaves no old keys in the chest either.
	c = await fresh()
	c.stash.add(ItemInstance.make("iron_key", 2))
	Game.begin_again()
	check(c.stash.count("iron_key") == 0, "old keys do not follow into New Game Plus")

	# 8. One key, one deed.
	Settings.rebind("interact", KEY_Q)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_Q
	ev.pressed = true
	check(ev.is_action("interact") and not ev.is_action("potion_health"), "a rebound key leaves its old action")
	Settings.rebind("interact", KEY_UP)
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	check(w.is_action("move_up"), "an action with a second key keeps the other one")
	Settings.reset_bindings()

	# 9. Prayer and waking cure poison.
	c = await fresh()
	var p: Player = main.level.player
	p.poison_time = 4.0
	p.poison_dps = 3.0
	var shrine: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "shrine")[0]
	main.show_screen(Screens.shrine(main, shrine))
	await frames(2)
	for b: Button in main.screen.find_children("*", "Button", true, false):
		if b.text.begins_with("Pray"):
			b.pressed.emit()
			break
	check(p.poison_time <= 0.0, "praying ends poison")
	main.close_screen()

	# 10. The dead do not strike.
	c = await fresh()
	p = main.level.player
	var struck := [false]
	p.act("attack", 0.5, func() -> void: struck[0] = true)
	p._impact = 0.0001
	c.hp = 0.1
	p.poison_time = 2.0
	p.poison_dps = 100.0
	p._process(0.05)
	check(p.dead and not struck[0], "a blow does not land after death by poison")

	print("%d audit checks, %d failures" % [total, failed])
	get_tree().quit(1 if failed else 0)
