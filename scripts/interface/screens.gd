class_name Screens
## Menus and conversations.


static func _head(s: Screen, text: String, size: int = 20) -> void:
	s.body.add_child(UI.title(text, size))


static func pause(main: Node) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		_head(s, "Stillness", 24)
		for e: Array in [["Return", main.close_screen], ["Save", func() -> void: main.show_screen(saveload(main, true))],
				["Load", func() -> void: main.show_screen(saveload(main, false))],
				["Options", func() -> void: main.show_screen(settings(main, func() -> void: main.show_screen(pause(main))))],
				["How to play", func() -> void: main.show_screen(help(main, func() -> void: main.show_screen(pause(main))))],
				["Save and quit to title", func() -> void: main.quit_to_title()]]:
			s.body.add_child(UI.button(e[0], e[1], 180)))


## The first things a new Pilgrim needs. Keys are read from the current bindings.
static func help(main: Node, back: Callable) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		_head(s, "How to Play", 22)
		var k := func(a: String) -> String: return Settings.key_label(a)
		var rows: Array = [
			["Move", "Left click the ground, or %s %s %s %s." % [k.call("move_up"), k.call("move_left"), k.call("move_down"), k.call("move_right")]],
			["Fight", "Click a creature. Right click or %s-%s use your arts. %s dodges, hold %s to block." % [k.call("skill1"), k.call("skill4"), k.call("dodge"), k.call("block")]],
			["Heed the floor", "A marked circle is about to burst. Step out of it."],
			["Act", "Click a thing, or stand near it and press %s." % k.call("interact")],
			["Heal", "%s health, %s spirit, %s natron against corruption." % [k.call("potion_health"), k.call("potion_spirit"), k.call("potion_purify")]],
			["Grow", "%s spends attribute points, %s learns arts, %s opens your pack." % [k.call("character"), k.call("skills"), k.call("inventory")]],
			["Go home", "%s opens a way to the Sanctuary. The portal there takes you back." % k.call("town_portal")],
			["At home", "Shrines restore you. The chandler repairs, identifies and trades. The chest keeps what you cannot carry."],
			["Find the way", "%s shows the map. %s shows the journal." % [k.call("automap"), k.call("journal")]],
		]
		for r: Array in rows:
			var line := UI.hbox(8)
			var head := UI.label(r[0], UI.GOLD)
			head.custom_minimum_size.x = 78
			line.add_child(head)
			line.add_child(UI.label(r[1], UI.PARCH, 10, 360))
			s.body.add_child(line)
		s.body.add_child(UI.button("Back", back, 160)))


## What the pack cannot hold waits here.
static func stash(main: Node) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		var c := Game.character
		_head(s, "The Pilgrim's Chest", 20)
		var row := UI.hbox(14)
		s.body.add_child(row)
		for side: Array in [["Your pack (select to store)", c.inventory, c.stash], ["The chest (select to take)", c.stash, c.inventory]]:
			var from: Inventory = side[1]
			var to: Inventory = side[2]
			var column := UI.vbox(4)
			column.add_child(UI.label(side[0], UI.GOLD))
			var grid := GridContainer.new()
			grid.columns = Inventory.COLS
			grid.add_theme_constant_override("h_separation", 1)
			grid.add_theme_constant_override("v_separation", 1)
			for i in from.slots.size():
				var it := from.slots[i]
				var b := Panels.slot_button(it)
				if it != null:
					b.pressed.connect(func() -> void:
						if to.add(it):
							from.slots[i] = null
							Audio.play("pickup")
						else:
							Game.say("There is no room.")
						Game.changed.emit()
						s.refresh())
				grid.add_child(b)
			column.add_child(grid)
			row.add_child(column)
		s.body.add_child(UI.button("Close the lid", main.close_screen, 180)))


static func saveload(main: Node, saving: bool) -> Screen:
	var state := {"confirm": ""}
	return Screen.new(func(s: Screen) -> void:
		_head(s, "Save" if saving else "Load")
		for slot: String in SaveManager.SLOTS:
			if saving and slot == "auto":
				continue
			var b := UI.button("%s:  %s" % [slot.capitalize(), SaveManager.summary(slot)], func() -> void:
				if saving:
					var there: String = SaveManager.read(slot).get("character", {}).get("uid", "")
					if there != "" and there != Game.character.uid and state.confirm != slot:
						state.confirm = slot
					else:
						state.confirm = ""
						main.save_game(slot)
					s.refresh()
				else:
					main.load_game(slot), 400)
			b.disabled = not saving and SaveManager.read(slot).is_empty()
			if state.confirm == slot:
				b.text = "%s: another pilgrim is here. Press again to replace." % slot.capitalize()
			s.body.add_child(b)
		if saving and Game.hardcore:
			s.body.add_child(UI.label("Hardcore: death erases every save of this Pilgrim.", Color(1.0, 0.45, 0.4)))
		s.body.add_child(UI.button("Back", func() -> void: main.back_from_menu(), 120)))


static func settings(main: Node, back: Callable) -> Screen:
	var state := {"page": "main", "waiting": ""}
	var screen := Screen.new(func(s: Screen) -> void:
		if state.page == "keys":
			_head(s, "Controls")
			var sc := UI.scroll(420, 230)
			var list: VBoxContainer = sc[1]
			for a: Array in Settings.ACTIONS:
				var id: String = a[0]
				var line := UI.hbox()
				var l := UI.label(a[1])
				l.custom_minimum_size.x = 180
				line.add_child(l)
				var key := UI.button("press..." if state.waiting == id else Settings.key_label(id), func() -> void:
					state.waiting = id
					state["pad"] = false
					s.refresh(), 100)
				key.disabled = (a[2] as Array).is_empty()
				line.add_child(key)
				line.add_child(UI.button("press..." if state.waiting == "pad:" + id else "Pad " + Settings.pad_label(id), func() -> void:
					state.waiting = "pad:" + id
					state["pad"] = true
					s.refresh(), 100))
				list.add_child(line)
			s.body.add_child(sc[0])
			s.body.add_child(UI.label("Mouse: click to move and attack, right click for skill 1. The left stick always moves. Esc cancels.", UI.DIM, 9, 360))
			s.body.add_child(UI.button("Restore defaults", func() -> void:
				Settings.reset_bindings()
				s.refresh()))
			s.body.add_child(UI.button("Back", func() -> void:
				state.page = "main"
				s.refresh()))
			return
		_head(s, "Options")
		for v: Array in [["music", "Music"], ["effects", "Effects"], ["ambience", "Ambience"]]:
			var line := UI.hbox()
			var l := UI.label(v[1])
			l.custom_minimum_size.x = 90
			line.add_child(l)
			var sl := HSlider.new()
			sl.max_value = 1.0
			sl.step = 0.05
			sl.value = Settings.get(v[0])
			sl.custom_minimum_size = Vector2(160, 14)
			sl.value_changed.connect(func(x: float) -> void:
				Settings.set(v[0], x)
				Audio.apply_volumes()
				Settings.save())
			line.add_child(sl)
			s.body.add_child(line)
		for v: Array in [["fullscreen", "Fullscreen"], ["integer_scaling", "Integer pixel scaling"], ["fog", "Drifting fog"],
				["screen_shake", "Screen shake"], ["reduce_distortion", "Reduce corruption visual effects"]]:
			var cb := CheckBox.new()
			cb.text = v[1]
			cb.button_pressed = Settings.get(v[0])
			cb.toggled.connect(func(on: bool) -> void:
				Settings.set(v[0], on)
				Settings.apply()
				Settings.save())
			s.body.add_child(cb)
		if main.get("level") != null and not Game.hardcore:
			s.body.add_child(UI.button("Difficulty: %s (from the next floor entered)" % ["Novice", "Initiate", "Adept"][Game.difficulty], func() -> void:
				Game.difficulty = (Game.difficulty + 1) % 3
				s.refresh()))
		s.body.add_child(UI.button("Controls...", func() -> void:
			state.page = "keys"
			s.refresh()))
		s.body.add_child(UI.button("Back", back)))
	var catcher := KeyCatcher.new()
	catcher.state = state
	catcher.screen = screen
	screen.add_child(catcher)
	return screen


static func death(main: Node) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		_head(s, "The Pilgrim has fallen", 28)
		if Game.hardcore:
			s.body.add_child(UI.label("Hardcore: this pilgrimage is over and its saves are erased.", Color(1.0, 0.5, 0.4)))
		else:
			s.body.add_child(UI.label("Nothing that arises is lost entirely. A tenth of your gold stays with the ashes.", UI.PARCH))
			s.body.add_child(UI.button("Wake in the Sanctuary", main.revive, 200))
		s.body.add_child(UI.button("Return to title", main.to_title, 200)), false)


static func outcomes() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://resources/quests/bosses.json"))


static func choice(main: Node, id: String) -> Screen:
	var data: Dictionary = outcomes()[id]
	return Screen.new(func(s: Screen) -> void:
		_head(s, data.title, 24)
		s.body.add_child(UI.label(data.text, UI.PARCH, 10, 400))
		for c: Dictionary in data.choices:
			var b := UI.button(c.label, func() -> void: main.resolve(id, c.fate), 400)
			if c.has("needs") and not Game.flags.has(c.needs):
				b.disabled = true
				b.text = c.get("locked", "(You lack something that was lost in the castle)")
			s.body.add_child(b)
		# A boss cannot be walked away from; the seal can.
		if id == "seal":
			s.body.add_child(UI.button("Not yet", main.close_screen, 400)), id == "seal")


static func epilogue(main: Node, id: String, fate: String) -> Screen:
	var data: Dictionary = outcomes()[id]
	return Screen.new(func(s: Screen) -> void:
		_head(s, data.after_title, 24)
		var result: String = data.choices.filter(func(c: Dictionary) -> bool: return c.fate == fate)[0].result
		s.body.add_child(UI.label(result + "\n\n" + data.after, UI.PARCH, 10, 400))
		s.body.add_child(UI.button("Continue", main.close_screen, 160)))


## The seven thrones of the Saturnian Dominion, as their keepers overreached. Which
## principle answers which throne is this game's reading, not the books'.
const THRONES: Dictionary = {
	"wisdom": ["MNEMOS", "historical preservation"], "discernment": ["ARGUS", "observation"],
	"regeneration": ["TEKTON", "construction"], "interdependence": ["HERMENEUS", "interpretation"],
	"liberation": ["CONTINUUM", "experiential continuity"], "compassion": ["KRITON", "arbitration"],
	"equanimity": ["NULLTHRONE", "review"],
}
const CLAIMS: Dictionary = {
	"wisdom": "I keep every record. Therefore I decide which of them you may know.",
	"discernment": "I see everything. What I have not seen is not there.",
	"regeneration": "I built your world. What I did not design cannot grow in it.",
	"interdependence": "I give each word its meaning. Nothing passes between you except through me.",
	"liberation": "You are preserved. You go on functioning. What more could freedom be?",
	"compassion": "Judgment has been given. Mercy is an error in arbitration.",
	"equanimity": "No one reviews us. This seat is empty. Take it and rule, or be ruled.",
}


static func throne(main: Node, prop: Prop) -> Screen:
	var p: String = prop.data.principle
	return Screen.new(func(s: Screen) -> void:
		_head(s, "The Throne " + THRONES[p][0], 20)
		s.body.add_child(UI.label("Its office was %s." % THRONES[p][1], UI.DIM, 9))
		s.body.add_child(UI.label("\"" + CLAIMS[p] + "\"", UI.PARCH, 10, 380))
		s.body.add_child(UI.label("Which of the seven principles answers it?", UI.GOLD))
		var grid := GridContainer.new()
		grid.columns = 2
		for q: String in Religion.PRINCIPLES:
			var b := UI.button(Religion.INFO[q].name, func() -> void: main.answer_throne(prop, q), 188)
			# Long practice of a path makes its moment recognisable.
			if q == p and Game.character.religion.rank(q) >= 3:
				b.text += "  (you know this)"
			grid.add_child(b)
		s.body.add_child(grid)
		s.body.add_child(UI.button("Say nothing yet", main.close_screen, 380)))


static func epilogue_pages() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/quests/epilogue.json"))
	var ending: String = Game.flags.get("regent_fate", "unmade")
	var pages: Array = [data.endings[ending]]
	for chapter: Dictionary in data.chapters:
		var lines: PackedStringArray = []
		for key: String in chapter.lines:
			var fate: String = Game.flags.get(key + "_fate", "")
			if chapter.lines[key].has(fate):
				lines.append(chapter.lines[key][fate])
		if not lines.is_empty():
			pages.append({"title": chapter.title, "text": "\n\n".join(lines)})
	pages.append(data.last[ending])
	return pages


static func story(main: Node) -> Screen:
	var pages := epilogue_pages()
	var state := {"page": 0}
	return Screen.new(func(s: Screen) -> void:
		var page: Dictionary = pages[state.page]
		_head(s, page.title, 22)
		s.body.add_child(UI.label(page.text, UI.PARCH, 10, 440))
		var last: bool = state.page == pages.size() - 1
		s.body.add_child(UI.button("Close the book" if last else "Turn the page (%d/%d)" % [state.page + 1, pages.size()], func() -> void:
			if last:
				main.end_story()
			else:
				state.page += 1
				s.refresh(), 220)), false)


## The abbess keeps the pilgrimage; each master keeps a brotherhood.
static func monastic(main: Node, who: String) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		var c := Game.character
		if who == "abbess":
			_head(s, "Mother Iset", 20)
			s.body.add_child(UI.label("\"A pilgrimage is only attention, carried from one lamp to the next. Pray at shrines in different places and come to me.\"", UI.PARCH, 10, 400))
			s.body.add_child(UI.label("Shrines visited: %d" % c.shrines.size(), UI.EMERALD))
			for gift: Array in Brotherhoods.PILGRIMAGE:
				var need: int = gift[0]
				var taken: bool = gift[1] in c.gifts
				var b := UI.button("%s  (%d shrines)%s" % [Db.item(gift[1]).name, need, "  - received" if taken else ""], func() -> void:
					var item := ItemInstance.make(gift[1])
					if c.inventory.add(item):
						c.gifts.append(gift[1])
						Audio.play("bell", 0.0)
					else:
						Game.say("Make room in your pack first.")
					s.refresh(), 400)
				b.disabled = taken or c.shrines.size() < need
				s.body.add_child(b)
		else:
			var id := who.trim_prefix("master_")
			var order: Dictionary = Brotherhoods.ALL[id]
			var rank := int(c.standing.get(id, 0))
			_head(s, order.name, 20)
			s.body.add_child(UI.label(order.words, UI.PARCH, 10, 400))
			s.body.add_child(UI.label("Charge: " + order.charge, UI.GOLD, 10, 400))
			var next := "" if rank >= 3 else "   Next rank at %d." % order.steps[rank]
			s.body.add_child(UI.label("Deeds: %d.%s" % [Brotherhoods.deeds(id), next], UI.EMERALD))
			var gains: PackedStringArray = []
			for k: String in order.bonus:
				gains.append("+%d%s %s" % [order.bonus[k], "%" if k.ends_with("_pct") or k == "spell_power" else "", k.trim_suffix("_pct").replace("_", " ")])
			s.body.add_child(UI.label("Each rank: " + ", ".join(gains) + ("   You are %s." % order.titles[rank - 1] if rank > 0 else ""), UI.DIM, 9, 400))
			if c.brotherhood == id:
				s.body.add_child(UI.button("Set down the vow", func() -> void:
					c.brotherhood = ""
					c.refresh()
					s.refresh(), 400))
			else:
				s.body.add_child(UI.button("Swear to this brotherhood" + (" (leaving your present one)" if c.brotherhood != "" else ""), func() -> void:
					c.brotherhood = id
					c.refresh()
					Audio.play("bell", 0.0)
					Game.check_brotherhood()
					s.refresh(), 400))
		s.body.add_child(UI.button("Take leave", main.close_screen, 140)))


## A recording: each quoted line is the book's own; the names are the narrative's.
static func recording(main: Node, id: String) -> Screen:
	var rec: Dictionary = Game.recordings().filter(func(r: Dictionary) -> bool: return r.id == id)[0]
	return Screen.new(func(s: Screen) -> void:
		_head(s, rec.title, 20)
		var sc := UI.scroll(440, 210)
		for line: Dictionary in rec.lines:
			(sc[1] as VBoxContainer).add_child(UI.label(("%s:  " % line.who if line.who != "" else "") + "“" + line.t + "”", UI.PARCH, 10, 425))
		s.body.add_child(sc[0])
		s.body.add_child(UI.label("%s, p. %d" % [Panels.BOOKS[rec.vol], rec.lines[0].p], UI.DIM, 8))
		s.body.add_child(UI.button("The voices stop", main.close_screen, 160)))


static func stele(main: Node) -> Screen:
	if (main.get("level") as Level).props.any(func(x: Prop) -> bool: return x.type == "pylon"):
		return Screen.new(func(s: Screen) -> void:
			_head(s, "Maintenance Stele", 20)
			s.body.add_child(UI.label("Cut in an engineer's plain hand: \"Each pylon answers its own switch and the switches of the two beside it in the ring. To rest the field, every lamp must be dark. There is always a way. Count before you pull.\"", UI.PARCH, 10, 380))
			s.body.add_child(UI.button("Close", main.close_screen, 120)))
	var names: Dictionary = {"emerald": "the field that returns (emerald)", "gold": "the crown that rules (gold)", "violet": "the hour between (violet)"}
	var order := Game.lens_order()
	return Screen.new(func(s: Screen) -> void:
		_head(s, "The Astronomer's Stele", 20)
		s.body.add_child(UI.label("\"We who keep the watch wake our eyes in this order, and no other: first %s, then %s, and last %s. An eye woken out of turn closes them all.\"" %
				[names[order[0]], names[order[1]], names[order[2]]], UI.PARCH, 10, 380))
		s.body.add_child(UI.button("Close", main.close_screen, 120)))


static func travel(main: Node) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		_head(s, "Where will you go?", 22)
		var last := int(Game.flags.get("left_floor", Game.portal_floor))
		s.body.add_child(UI.button("Return to " + Stages.name_of(last, false), func() -> void: main.travel(last), 280))
		var sc := UI.scroll(280, 170)
		for i in range(1, mini(Game.portal_floor, Stages.LAST) + 1):
			(sc[1] as VBoxContainer).add_child(UI.button("Act %s: %s" % [Stages.ROMAN[Stages.STORY[i].act], Stages.name_of(i, false)],
					func() -> void: main.travel(i), 266))
		s.body.add_child(sc[0])
		s.body.add_child(UI.button("Stay", main.close_screen, 120)))


static func manuscript(main: Node, id: String) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		var m := Db.manuscript(id)
		_head(s, m.title, 20)
		s.body.add_child(UI.label(m.text, UI.PARCH, 10, 420))
		s.body.add_child(UI.button("Close", main.close_screen, 120)))


static func statue(main: Node) -> Screen:
	return Screen.new(func(s: Screen) -> void:
		_head(s, "Min-Hapi of the Seven Arms", 20)
		var row := UI.hbox(12)
		var art := TextureRect.new()
		art.texture = load("res://assets/religious/min_hapi.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.custom_minimum_size = Vector2(200, 232)
		row.add_child(art)
		var text := UI.vbox(2)
		text.add_child(UI.label("Deep green as the risen field,\nneither only mother nor only father,\ncrowned, serene, and listening.", UI.PARCH))
		for p: String in Religion.PRINCIPLES:
			text.add_child(UI.label(Religion.INFO[p].name, UI.EMERALD))
		text.add_child(UI.button("Bow and return", main.close_screen, 130))
		row.add_child(text)
		s.body.add_child(row))


static func shrine(main: Node, prop: Prop) -> Screen:
	var state := {"note": ""}
	return Screen.new(func(s: Screen) -> void:
		var c := Game.character
		var r := c.religion
		if prop.data.get("corrupt", false):
			_head(s, "A Dimmed Shrine", 20)
			s.body.add_child(UI.label("Ash and black wax choke the altar. To purify it costs 15 spiritual energy.", UI.PARCH, 10, 360))
			var b := UI.button("Purify the shrine", func() -> void:
				c.spirit -= 15.0
				main.purify(prop)
				s.refresh(), 220)
			b.disabled = c.spirit < 15.0
			s.body.add_child(b)
			s.body.add_child(UI.button("Leave", main.close_screen, 220))
			return
		_head(s, "Shrine of Min-Hapi", 20)
		s.body.add_child(UI.label(state.note if state.note != "" else "The lamps burn steadily.", UI.EMERALD, 10, 360))
		s.body.add_child(UI.button("Pray (restore body and spirit, ease corruption)", func() -> void:
			c.restore()
			c.add_corruption(-25.0)
			(main.get("level") as Level).player.poison_time = 0.0
			Game.record_shrine((main.get("level") as Level).depth)
			Audio.play("bell", 0.0)
			state.note = "Seven hands, none of them grasping. You are restored."
			s.refresh(), 360))
		var key := "%d" % Game.portal_floor
		var offer := UI.button("Offer 25 gold for the hungry (Compassion)", func() -> void:
			c.gold -= 25
			Game.flags["offer_" + key] = true
			Game.devote("compassion", 2)
			state.note = "Bread will be bought with it."
			s.refresh(), 360)
		offer.disabled = c.gold < 25 or Game.flags.has("offer_" + key)
		s.body.add_child(offer)
		var sit := UI.button("Meditate (Equanimity)", func() -> void:
			var troubled := c.corruption >= 25.0
			Game.flags["sit_" + key] = true
			Game.devote("equanimity", 3 if troubled else 2)
			c.add_corruption(-20.0)
			state.note = "Troubled or not, you stay until the breath is even."
			s.refresh(), 360)
		sit.disabled = Game.flags.has("sit_" + key)
		s.body.add_child(sit)
		s.body.add_child(UI.label("Offerings and meditation bear fruit once for each new depth reached.", UI.DIM, 9))
		s.body.add_child(UI.label("Pledge a path:", UI.GOLD))
		var grid := GridContainer.new()
		grid.columns = 4
		for p: String in Religion.PRINCIPLES:
			var b := UI.button(Religion.INFO[p].name, func() -> void:
				r.pledge = p
				state.note = "You pledge yourself to %s." % Religion.INFO[p].name
				s.refresh(), 88)
			b.toggle_mode = true
			b.button_pressed = r.pledge == p
			grid.add_child(b)
		s.body.add_child(grid)
		s.body.add_child(UI.button("Rise", main.close_screen, 120)))


static func _condition(cond: String) -> bool:
	if cond == "":
		return true
	var kind := cond.get_slice(":", 0)
	var expr := cond.get_slice(":", 1)
	if kind == "quest":
		return Game.quest_stage(expr.get_slice("==", 0)) == int(expr.get_slice("==", 1))
	if kind == "rank":
		return Game.character.religion.rank(expr.get_slice(">=", 0)) >= int(expr.get_slice(">=", 1))
	return Game.flags.has(expr)


static func dialogue_entry(npc: String) -> String:
	var tree: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/quests/dialogue.json"))[npc]
	for rule: Dictionary in tree.entry:
		if _condition(rule.get("if", "")):
			return rule.node
	return "hub"


static func dialogue(main: Node, npc: String) -> Screen:
	var tree: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/quests/dialogue.json"))[npc]
	var state := {"node": dialogue_entry(npc)}
	return Screen.new(func(s: Screen) -> void:
		var node: Dictionary = tree.nodes[state.node]
		_head(s, tree.name, 20)
		s.body.add_child(UI.label(node.text, UI.PARCH, 10, 420))
		for choice: Dictionary in node.choices:
			if not _condition(choice.get("if", "")):
				continue
			s.body.add_child(UI.button(choice.text, func() -> void:
				if choice.has("next"):
					state.node = choice.next
					s.refresh()
				else:
					main.dialogue_action(choice.action), 420)))
