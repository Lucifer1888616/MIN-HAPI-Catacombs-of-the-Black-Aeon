class_name Panels
## The Pilgrim's own books: pack, attributes, arts, journal, paths, library and maps.

const TABS: Array = [["inventory", "Pack"], ["character", "Self"], ["skills", "Arts"], ["journal", "Journal"],
		["religion", "Paths"], ["library", "Library"], ["archive", "Archive"], ["bestiary", "Bestiary"], ["worldmap", "Map"]]


static func make(main: Node, tab: String) -> Screen:
	var state := {"tab": tab, "drop": false, "page": "", "leaf": ""}
	return Screen.new(func(s: Screen) -> void:
		var bar := UI.hbox(2)
		bar.alignment = BoxContainer.ALIGNMENT_CENTER
		for t: Array in TABS:
			var b := UI.button(t[1], func() -> void:
				state.tab = t[0]
				s.refresh())
			b.toggle_mode = true
			b.button_pressed = state.tab == t[0]
			bar.add_child(b)
		bar.add_child(UI.button("X", func() -> void: main.call("close_screen")))
		s.body.add_child(bar)
		var content := UI.vbox()
		content.custom_minimum_size = Vector2(560, 272)
		s.body.add_child(content)
		_fill(main, s, content, state))


static func _fill(main: Node, s: Screen, content: VBoxContainer, state: Dictionary) -> void:
	match state.tab:
		"inventory":
			_inventory(main, s, content, state)
		"character":
			_character(s, content)
		"skills":
			_skills(s, content, state)
		"journal":
			_journal(content)
		"religion":
			_religion(content)
		"library":
			_library(s, content, state)
		"archive":
			_archive(func(id: String) -> void: main.call("show_screen", Screens.recording(main, id)), s, content, state)
		"bestiary":
			_bestiary(content)
		"worldmap":
			_worldmap(content)


static func slot_button(it: ItemInstance, placeholder: String = "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(30, 30)
	b.add_theme_stylebox_override("normal", UI.box("slot", 2))
	if it == null:
		b.text = placeholder
		b.add_theme_font_size_override("font_size", UI.MIN_SIZE)
		b.add_theme_color_override("font_color", UI.DIM)
		return b
	b.icon = load("res://assets/interface/icon_%s.png" % it.def().icon)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	b.tooltip_text = it.describe()
	b.self_modulate = it.color().lerp(Color.WHITE, 0.55)
	if it.qty > 1:
		var q := UI.label(str(it.qty), Color.WHITE, 8)
		q.position = Vector2(18, 17)
		b.add_child(q)
	return b


static func _describe_on_focus(b: Button, info: Label, text: String) -> void:
	b.focus_entered.connect(func() -> void: info.text = text)
	b.mouse_entered.connect(func() -> void: info.text = text)


static func _inventory(main: Node, s: Screen, root: VBoxContainer, state: Dictionary) -> void:
	var c := Game.character
	var row := UI.hbox(10)
	root.add_child(row)
	var info := UI.label("Select an object to read it.", UI.PARCH, 9, 140)

	var worn := UI.vbox(2)
	worn.add_child(UI.label("Worn", UI.GOLD))
	for slot: String in CharacterState.SLOTS:
		var it: ItemInstance = c.equipment.get(slot)
		var line := UI.hbox(4)
		var b := slot_button(it, "-")
		b.pressed.connect(func() -> void:
			if c.unequip(slot):
				Audio.play("pickup")
				Game.changed.emit()
				s.refresh())
		if it != null:
			_describe_on_focus(b, info, it.describe() + "\n\n[select to remove]")
		line.add_child(b)
		line.add_child(UI.label(slot.capitalize(), UI.DIM, 9))
		worn.add_child(line)
	row.add_child(worn)

	var pack := UI.vbox(4)
	pack.add_child(UI.label("Pack   %d gold" % c.gold, UI.GOLD))
	var grid := GridContainer.new()
	grid.columns = Inventory.COLS
	grid.add_theme_constant_override("h_separation", 1)
	grid.add_theme_constant_override("v_separation", 1)
	for i in c.inventory.slots.size():
		var it := c.inventory.slots[i]
		var b := slot_button(it)
		if it != null:
			var hint := c.equip_block_reason(it) if it.is_equipment() else ""
			var gain := c.compare(it)
			# Right under the name: a long description would push it out of sight,
			# and a controller cannot scroll to it.
			var text := it.describe()
			if not gain.is_empty():
				var cut := (text + "\n").find("\n")
				text = text.left(cut) + "\nIf worn: " + ", ".join(gain) + "\n" + text.substr(cut)
			_describe_on_focus(b, info, text + ("\n\n" + hint if hint != "" else ""))
			b.pressed.connect(func() -> void: _use(main, s, i, state))
		grid.add_child(b)
	pack.add_child(grid)
	var toggle := CheckBox.new()
	toggle.text = "Drop mode"
	toggle.button_pressed = state.drop
	toggle.toggled.connect(func(on: bool) -> void: state.drop = on)
	pack.add_child(toggle)
	pack.add_child(UI.label("Select: wear, drink or identify.", UI.DIM, 9))
	row.add_child(pack)

	var sc := UI.scroll(150, 250)
	(sc[1] as VBoxContainer).add_child(info)
	row.add_child(sc[0])


static func _use(main: Node, s: Screen, i: int, state: Dictionary) -> void:
	var c := Game.character
	var it := c.inventory.slots[i]
	if it == null:
		return
	if state.drop:
		c.inventory.remove_at(i)
		main.call("drop_item", it)
	elif not it.identified:
		if c.inventory.consume("scroll_identify"):
			it.identified = true
			Audio.play("spell")
		else:
			Game.say("You need a Scroll of Discernment, or the chandler's eye.")
	elif it.def().slot == "potion":
		(main.get("level") as Level).player._potion_cd = 0.0
		(main.get("level") as Level).player.drink(it.def_id)
	elif it.is_equipment():
		if c.equip(i):
			Audio.play("pickup")
		else:
			Game.say(c.equip_block_reason(it))
	Game.changed.emit()
	s.refresh()


static func _character(s: Screen, root: VBoxContainer) -> void:
	var c := Game.character
	root.add_child(UI.label("%s, %s, level %d    XP %d / %d" % [c.name, c.class_def().name, c.level, c.xp, CombatMath.xp_for_level(c.level)], UI.GOLD))
	var row := UI.hbox(30)
	root.add_child(row)
	var left := UI.vbox(2)
	left.add_child(UI.label("Points to spend: %d" % c.attribute_points, UI.EMERALD))
	for a: String in CharacterState.ATTRIBUTES:
		var line := UI.hbox()
		var l := UI.label(a.capitalize())
		l.custom_minimum_size.x = 90
		line.add_child(l)
		var v := UI.label(str(int(c.stat(a))))
		v.custom_minimum_size.x = 30
		line.add_child(v)
		var b := UI.button("+", func() -> void:
			c.spend_attribute(a)
			s.refresh(), 18)
		b.disabled = c.attribute_points <= 0
		line.add_child(b)
		left.add_child(line)
	row.add_child(left)
	var right := UI.vbox(1)
	var rows: Array = [
		["Health", "%d / %d" % [c.hp, c.stat("max_hp")]], ["Spiritual energy", "%d / %d" % [c.spirit, c.stat("max_spirit")]],
		["Damage", "%d - %d" % [c.stat("dmg_min"), c.stat("dmg_max")]], ["Armour", str(int(c.stat("armor")))],
		["Attacks per second", "%.2f" % (1.0 / c.stat("attack_time"))], ["Movement", "%.1f" % c.stat("move_speed")],
		["Critical chance", "%d%%" % c.stat("crit")], ["Block chance", "%d%%" % (c.stat("block") * 0.5)],
		["Fire resistance", "%d%%" % c.stat("resist_fire")], ["Poison resistance", "%d%%" % c.stat("resist_poison")],
		["Shadow and frost resistance", "%d%% / %d%%" % [c.stat("resist_shadow"), c.stat("resist_frost")]], ["Corruption resistance", "%d%%" % c.stat("corruption_resist")],
		["Corruption", "%d / 100" % c.corruption]]
	for r: Array in rows:
		var line := UI.hbox()
		var l := UI.label(r[0], UI.DIM)
		l.custom_minimum_size.x = 130
		line.add_child(l)
		line.add_child(UI.label(r[1]))
		right.add_child(line)
	row.add_child(right)


static func _skills(s: Screen, root: VBoxContainer, state: Dictionary) -> void:
	var c := Game.character
	var shown: String = state.get("tree", c.class_id)
	var chosen: String = state.get("skill", Db.class_def(shown).skills[0])
	root.add_child(UI.label("Skill points: %d    Keys 1-4 use your first four active arts." % c.skill_points, UI.EMERALD))
	var tabs := UI.hbox(2)
	for cid: String in ["knight", "hierophant", "seer", "ranger", "necromancer", "ascetic"]:
		var b := UI.button(cid.capitalize(), func() -> void:
			state.tree = cid
			state.skill = Db.class_def(cid).skills[0]
			s.refresh())
		b.toggle_mode = true
		b.button_pressed = cid == shown
		if cid == c.class_id:
			b.text += " *"
		tabs.add_child(b)
	root.add_child(tabs)
	var row := UI.hbox(8)
	root.add_child(row)
	var tree := SkillTree.new(shown, chosen, func(id: String) -> void:
		state.skill = id
		s.refresh())
	row.add_child(tree)

	var info := UI.vbox(4)
	var sk: SkillDef = Db.skill(chosen)
	info.add_child(UI.label(sk.name, UI.GOLD, 11, 170))
	info.add_child(UI.label("%s  %d/%d" % ["Passive" if sk.kind == "passive" else "Art (%d spirit)" % sk.cost,
			c.skill_ranks.get(chosen, 0), sk.max_rank], UI.DIM, 9))
	info.add_child(UI.label(sk.desc, UI.PARCH, 10, 170))
	if sk.requires != "":
		info.add_child(UI.label("Grows from " + Db.skill(sk.requires).name, UI.DIM, 9, 170))
	if shown != c.class_id:
		info.add_child(UI.label("Another path: level 8+, 2 points a rank.", UI.DIM, 9, 170))
	var reason := c.skill_block_reason(chosen)
	var learn := UI.button("Learn" if reason == "" else reason, func() -> void:
		if c.learn(chosen):
			Audio.play("levelup", 0.0)
			Game.changed.emit()
		s.refresh(), 170)
	learn.disabled = reason != ""
	info.add_child(learn)
	row.add_child(info)


static func _journal(root: VBoxContainer) -> void:
	root.add_child(UI.title("Journal", 18))
	for id: String in Db.quests:
		var stage := Game.quest_stage(id)
		if stage < 0:
			continue
		var q: Dictionary = Db.quests[id]
		root.add_child(UI.label(q.name + ("  (completed)" if Game.quest_done(id) else ""), UI.DIM if Game.quest_done(id) else UI.GOLD))
		root.add_child(UI.label(q.stages[stage], UI.PARCH, 10, 540))
		if id == "pages" and stage == 0:
			root.add_child(UI.label("Manuscripts found: %d / %d" % [Game.manuscripts_found(), Game.manuscripts_wanted()], UI.DIM))


static func _religion(root: VBoxContainer) -> void:
	var r := Game.character.religion
	root.add_child(UI.title("The Seven Arms", 18))
	root.add_child(UI.label("Devotion grows from deeds, not from combat. Pledge a path at any shrine to deepen it faster.", UI.DIM, 9, 540))
	for p: String in Religion.PRINCIPLES:
		var info: Dictionary = Religion.INFO[p]
		var line := UI.hbox()
		var n := UI.label(info.name + ("  *pledged*" if r.pledge == p else ""), UI.EMERALD if r.pledge == p else UI.GOLD)
		n.custom_minimum_size.x = 140
		line.add_child(n)
		var rank := UI.label("Rank %d/%d" % [r.rank(p), Religion.MAX_RANK])
		rank.custom_minimum_size.x = 56
		line.add_child(rank)
		var bonus: PackedStringArray = []
		for k: String in info.bonus:
			bonus.append("+%s %s" % [str(info.bonus[k]), k.replace("_", " ")])
		line.add_child(UI.label("%s  (%s per rank)" % [info.deed, ", ".join(bonus)], UI.PARCH, 9, 340))
		root.add_child(line)


static func _library(s: Screen, root: VBoxContainer, state: Dictionary) -> void:
	root.add_child(UI.title("Sacred Manuscripts", 18))
	for m: Dictionary in Db.manuscripts:
		var found := Game.flags.has(m.id)
		var b := UI.button(m.title if found else "( a lost leaf )", func() -> void:
			state.leaf = m.id
			s.refresh(), 320)
		b.disabled = not found
		root.add_child(b)
	if state.leaf != "":
		var sc := UI.scroll(550, 150)
		(sc[1] as VBoxContainer).add_child(UI.label(Db.manuscript(state.leaf).text, UI.PARCH, 10, 530))
		root.add_child(sc[0])


static func codex() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://resources/quests/codex.json"))


static func codex_open(entry: Dictionary) -> bool:
	var kind: String = str(entry.when).get_slice(":", 0)
	var arg: String = str(entry.when).get_slice(":", 1)
	match kind:
		"floor":
			return Game.mode != Game.Mode.ENDLESS and Game.portal_floor >= int(arg)
		"flag":
			return Game.flags.has(arg)
	return true


const BOOKS: Dictionary = {"PW1": "The Pleiadian Wars, Vol. 1", "PW2": "The Pleiadian Wars, Vol. 2", "PW3": "The Pleiadian Wars, Vol. 3",
		"ADR": "Anātmanic Divine Regression", "MLF_I": "The Monad–Logos Framework, Vol. I", "MLF_II": "The Monad–Logos Framework, Vol. II"}


static func _archive(main_play: Callable, s: Screen, root: VBoxContainer, state: Dictionary) -> void:
	root.add_child(UI.title("The Pleiadian Archive", 18))
	var row := UI.hbox(8)
	root.add_child(row)
	var list := UI.scroll(180, 240)
	row.add_child(list[0])
	var chosen: Dictionary = {}
	for entry: Dictionary in codex():
		var open := codex_open(entry)
		var b := UI.button(entry.title if open else "( sealed )", func() -> void:
			state.page = entry.id
			s.refresh(), 168)
		b.disabled = not open
		(list[1] as VBoxContainer).add_child(b)
		if open and (state.page == entry.id or chosen.is_empty()):
			chosen = entry
	(list[1] as VBoxContainer).add_child(UI.label("Recordings  %d/%d" % [Game.recordings_heard(), Game.recordings().size()], UI.GOLD, 9))
	for rec: Dictionary in Game.recordings():
		var heard := Game.flags.has(rec.id)
		var b := UI.button(rec.title if heard else "( unheard, floor %d )" % rec.floor, func() -> void:
			main_play.call(rec.id), 168)
		b.disabled = not heard
		(list[1] as VBoxContainer).add_child(b)
	var text := UI.scroll(365, 240)
	row.add_child(text[0])
	var page: VBoxContainer = text[1]
	page.add_child(UI.label(chosen.title, UI.GOLD, 11, 350))
	for q: Dictionary in chosen.quotes:
		page.add_child(UI.label("“" + q.t + "”", UI.PARCH, 10, 350))
		page.add_child(UI.label("%s, p. %d" % [BOOKS[q.vol], q.p], UI.DIM, 8, 350))
	page.add_child(UI.label("In Aethyra: " + chosen.game, UI.EMERALD, 9, 350))


static func _bestiary(root: VBoxContainer) -> void:
	var sc := UI.scroll(560, 265)
	var list: VBoxContainer = sc[1]
	root.add_child(sc[0])
	var ids: Array = Db.enemies.keys()
	ids.sort()
	for id: String in ids:
		if not Game.flags.has("seen_" + id):
			continue
		var e: EnemyDef = Db.enemy(id)
		var notes: PackedStringArray = []
		for k: String in e.resist:
			var v: float = e.resist[k]
			notes.append("%s %s" % ["weak to" if v < 0 else ("immune to" if v >= 1.0 else "resists"), k])
		list.add_child(UI.label("%s   (slain %d)" % [e.name, int(Game.flags.get("slain_" + id, 0))], UI.GOLD))
		list.add_child(UI.label(e.desc + "  " + ", ".join(notes).capitalize(), UI.PARCH, 9, 540))
	if list.get_child_count() == 0:
		list.add_child(UI.label("You have met nothing yet.", UI.DIM))


static func _worldmap(root: VBoxContainer) -> void:
	root.add_child(UI.title("Aethyra", 22))
	var here := Game.floor_index
	if Game.mode == Game.Mode.ENDLESS:
		root.add_child(UI.label("Endless Catacombs: depth %d, deepest reached %d." % [here, Game.portal_floor], UI.GOLD))
		return
	var row := GridContainer.new()
	row.columns = 3
	row.add_theme_constant_override("h_separation", 8)
	root.add_child(row)
	for act in [1, 2, 3, 4, 5]:
		var list := UI.vbox(0)
		list.custom_minimum_size.x = 176
		list.add_child(UI.label(["I - Sevenfold Light", "II - Blackened Kingdom", "III - Hyperborea", "IV - The Dominion", "V - The Black Aeon"][act - 1], UI.GOLD))
		if act == 1:
			list.add_child(UI.label(("> " if here == 0 else "  ") + "Sanctuary", UI.EMERALD if here == 0 else UI.PARCH, 8))
		for i: int in Stages.STORY:
			if Stages.STORY[i].act != act:
				continue
			var known := i <= Game.portal_floor
			list.add_child(UI.label(("> " if here == i else "  ") + (Stages.name_of(i, false) if known else "?????"), UI.EMERALD if here == i else (UI.PARCH if known else UI.DIM), 8))
		row.add_child(list)
