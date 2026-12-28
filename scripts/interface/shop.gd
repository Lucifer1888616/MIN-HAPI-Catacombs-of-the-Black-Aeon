class_name Shop
## Neferu the Chandler: trade, repair, identification, natron and relic enhancement.


static func stock(depth: int) -> Array[ItemInstance]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Game.run_seed, "shop", depth])
	var out: Array[ItemInstance] = [ItemInstance.make("potion_health"), ItemInstance.make("potion_spirit"),
			ItemInstance.make("potion_purify"), ItemInstance.make("scroll_identify")]
	for id: String in armoury(depth):
		out.append(ItemInstance.make(id))
	for i in 8:
		var it := Loot.roll_equipment(rng, depth, -0.03)
		it.identified = true
		# Equipment is one of a kind: once bought it does not come back.
		if not Game.flags.has(_sold_key(depth, i)):
			it.set_meta("sold_key", _sold_key(depth, i))
			out.append(it)
	return out


static func _sold_key(depth: int, i: int) -> String:
	return "sold_%d_%d" % [depth, i]


## Weapons of proven make, always on the shelf once the road is deep enough, so
## that no build depends on luck for an upgrade. Depth -> [blade, bow, staff].
const ARMOURY: Array = [[4, ["war_sword", "war_bow", "ankh_staff"]], [10, ["sun_khopesh", "star_bow", "crystal_staff"]],
		[18, ["martian_blade", "void_bow", "aeon_staff"]]]


static func armoury(depth: int) -> Array[String]:
	var out: Array[String] = []
	for tier: Array in ARMOURY:
		if depth >= tier[0]:
			out.assign(tier[1])
	return out


## Pack slots holding unremarkable equipment: Common, identified and no named piece.
static func plain_gear() -> Array:
	var out: Array = []
	var slots := Game.character.inventory.slots
	for i in slots.size():
		var it: ItemInstance = slots[i]
		if it != null and it.is_equipment() and it.rarity == 0 and it.identified and it.def().unique_rarity < 0 and it.affixes.is_empty():
			out.append(i)
	return out


static func repair_cost() -> int:
	var total := 0.0
	for slot: String in Game.character.equipment:
		var it: ItemInstance = Game.character.equipment[slot]
		var d := it.def()
		if d.durability > 0:
			total += (d.durability - it.durability) * d.price / float(d.durability) * 0.35
	return ceili(total)


static func make(main: Node) -> Screen:
	var state := {"tab": "buy"}
	var wares := stock(Game.portal_floor)
	return Screen.new(func(s: Screen) -> void:
		var c := Game.character
		s.body.add_child(UI.title("Neferu the Chandler", 20))
		var bar := UI.hbox(3)
		for t: Array in [["buy", "Buy"], ["sell", "Sell"], ["craft", "Services"]]:
			var b := UI.button(t[1], func() -> void:
				state.tab = t[0]
				s.refresh(), 70)
			b.toggle_mode = true
			b.button_pressed = state.tab == t[0]
			bar.add_child(b)
		bar.add_child(UI.label("   Your gold: %d" % c.gold, UI.GOLD))
		s.body.add_child(bar)
		var sc := UI.scroll(440, 220)
		var list: VBoxContainer = sc[1]
		s.body.add_child(sc[0])
		if state.tab == "buy":
			for it in wares:
				var price := it.value()
				var b := _row(list, it, "Buy %d" % price, func() -> void:
					var copy := ItemInstance.from_dict(it.to_dict())
					if c.inventory.add(copy):
						c.gold -= price
						Audio.play("coin")
						if it.has_meta("sold_key"):
							Game.flags[it.get_meta("sold_key")] = true
							wares.erase(it)
					else:
						Game.say("Your pack is full.")
					s.refresh())
				b.disabled = c.gold < price
		elif state.tab == "sell":
			var plain: Array = plain_gear()
			var worth := 0
			for i: int in plain:
				worth += maxi(1, c.inventory.slots[i].value() / 4)
			var all := UI.button("Sell all %d plain (Common) pieces for %d gold" % [plain.size(), worth], func() -> void:
				for i: int in plain_gear():
					c.gold += maxi(1, c.inventory.slots[i].value() / 4)
					c.inventory.remove_at(i)
				Audio.play("coin")
				s.refresh(), 430)
			all.disabled = plain.is_empty()
			list.add_child(all)
			for i in c.inventory.slots.size():
				var it := c.inventory.slots[i]
				if it == null or it.def().slot == "key":
					continue
				var price := maxi(1, it.value() / (4 if it.identified else 8))
				_row(list, it, "Sell %d" % price, func() -> void:
					c.inventory.remove_at(i)
					c.gold += price
					Audio.play("coin")
					s.refresh())
		else:
			# Nobody is left stranded: cleared halls pay nothing, so the poor are fed.
			if c.gold < 30 and c.inventory.count("potion_health") < 4:
				_service(s, list, "Neferu's charity: vials of Renewal for an empty purse", 0, true, func() -> void:
					c.inventory.add(ItemInstance.make("potion_health", 4 - c.inventory.count("potion_health"))))
			_service(s, list, "Repair all worn equipment", repair_cost(), repair_cost() > 0, func() -> void:
				for slot: String in c.equipment:
					c.equipment[slot].durability = c.equipment[slot].def().durability
				c.refresh())
			var unknown := c.inventory.slots.filter(func(i: ItemInstance) -> bool: return i != null and not i.identified)
			_service(s, list, "Identify everything in your pack", 30 * unknown.size(), not unknown.is_empty(), func() -> void:
				for it: ItemInstance in unknown:
					it.identified = true)
			_service(s, list, "Alchemy: 2 Renewal + 1 Spirit into Purifying Natron", 10,
					c.inventory.count("potion_health") >= 2 and c.inventory.count("potion_spirit") >= 1, func() -> void:
				c.inventory.consume("potion_health", 2)
				c.inventory.consume("potion_spirit", 1)
				c.inventory.add(ItemInstance.make("potion_purify")))
			for slot: String in ["weapon", "body"]:
				var it: ItemInstance = c.equipment.get(slot)
				if it == null:
					continue
				_service(s, list, "Set an Emerald Shard in your %s (adds a property)" % it.def().name, 100,
						c.inventory.count("emerald_shard") >= 1 and it.affixes.size() < 5, func() -> void:
					var rng := RandomNumberGenerator.new()
					rng.randomize()
					c.inventory.consume("emerald_shard")
					Loot.add_affixes(it, rng, 1, Game.portal_floor)
					# A Superior object keeps its name: its finer make is part of it.
					if it.rarity == 0:
						it.rarity = 2
					c.refresh())
			list.add_child(UI.label("Emerald shards carried: %d" % c.inventory.count("emerald_shard"), UI.DIM))
		s.body.add_child(UI.button("Leave", main.close_screen, 120)))


static func _row(list: VBoxContainer, it: ItemInstance, action: String, fn: Callable) -> Button:
	var line := UI.hbox()
	var icon := TextureRect.new()
	icon.texture = load("res://assets/interface/icon_%s.png" % it.def().icon)
	line.add_child(icon)
	var name := UI.label(it.display_name(), it.color())
	name.custom_minimum_size.x = 300
	name.mouse_filter = Control.MOUSE_FILTER_STOP
	name.tooltip_text = it.describe()
	line.add_child(name)
	var b := UI.button(action, fn, 70)
	b.tooltip_text = it.describe()
	line.add_child(b)
	list.add_child(line)
	return b


static func _service(s: Screen, list: VBoxContainer, text: String, cost: int, possible: bool, fn: Callable) -> void:
	var b := UI.button("%s  -  %d gold" % [text, cost], func() -> void:
		Game.character.gold -= cost
		fn.call()
		Audio.play("chain")
		Game.changed.emit()
		s.refresh(), 430)
	b.disabled = not possible or Game.character.gold < cost
	list.add_child(b)
