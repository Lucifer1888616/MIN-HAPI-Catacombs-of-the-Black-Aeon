class_name Title
## Title and character creation.


static func menu(main: Node) -> Control:
	var root := Control.new()
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/interface/title_bg.png")
	root.add_child(bg)
	var art := TextureRect.new()
	art.texture = load("res://assets/religious/min_hapi.png")
	art.position = Vector2(220, 82)
	root.add_child(art)
	var head := UI.title("MIN-HAPI", 56)
	head.position = Vector2(0, 0)
	head.size = Vector2(640, 56)
	root.add_child(head)
	var sub := UI.title("Catacombs of the Black Aeon", 20, UI.EMERALD)
	sub.position = Vector2(0, 52)
	sub.size = Vector2(640, 22)
	root.add_child(sub)
	var list := UI.vbox(3)
	list.position = Vector2(34, 188)
	var newest := SaveManager.newest()
	var cont := UI.button("Continue", func() -> void: main.load_game(newest), 130)
	cont.disabled = newest == ""
	list.add_child(cont)
	var fresh := UI.button("New Pilgrimage", func() -> void: main.show_creation(), 130)
	list.add_child(fresh)
	list.add_child(UI.button("Load", func() -> void: main.show_screen(Screens.saveload(main, false)), 130))
	list.add_child(UI.button("Options", func() -> void: main.show_screen(Screens.settings(main, func() -> void: main.close_screen())), 130))
	list.add_child(UI.button("How to Play", func() -> void: main.show_screen(Screens.help(main, func() -> void: main.close_screen())), 130))
	list.add_child(UI.button("Quit", func() -> void: main.get_tree().quit(), 130))
	root.add_child(list)
	var ver := UI.label("v%s" % ProjectSettings.get_setting("application/config/version"), UI.DIM, 8)
	ver.position = Vector2(606, 346)
	root.add_child(ver)
	(cont if newest != "" else fresh).grab_focus.call_deferred()
	return root


static func creation(main: Node) -> Screen:
	var state := {"class": "knight", "tint": 0, "difficulty": 1, "hardcore": false, "mode": 0, "name": "Pilgrim", "seed": ""}
	var screen := Screen.new(func(s: Screen) -> void:
		s.body.add_child(UI.title("A Pilgrim of the Sevenfold Light", 20))
		var row := UI.hbox(10)
		s.body.add_child(row)

		var classes := UI.vbox(2)
		for id: String in ["knight", "hierophant", "seer", "ranger", "necromancer", "ascetic"]:
			var b := UI.button(Db.class_def(id).name, func() -> void:
				state["class"] = id
				s.refresh(), 160)
			b.toggle_mode = true
			b.button_pressed = state["class"] == id
			classes.add_child(b)
		row.add_child(classes)

		var cd: ClassDef = Db.class_def(state["class"])
		var preview := Control.new()
		preview.custom_minimum_size = Vector2(100, 130)
		var holder := Turntable.new()
		holder.position = Vector2(50, 118)
		holder.scale = Vector2(1.6, 1.6)
		var layers: PackedStringArray = []
		var body := cd.body_layer
		var head := cd.head_layer
		var extra: PackedStringArray = []
		for item_id: String in cd.start_items:
			var d: ItemDef = Db.item(item_id)
			if d.slot == "body":
				body = d.layer.trim_prefix("body_")
			elif d.slot == "head":
				head = d.layer.trim_prefix("head_")
			elif d.layer != "":
				extra.append("res://assets/equipment/%s.png" % d.layer)
		layers.append("res://assets/characters/body_%s.png" % body)
		layers.append("res://assets/characters/head_%s.png" % head)
		layers.append_array(extra)
		holder.set_layers(layers)
		holder.modulate = Player.TINTS[state.tint]
		preview.add_child(holder)
		row.add_child(preview)

		var info := UI.vbox(3)
		info.add_child(UI.label(cd.desc, UI.PARCH, 10, 230))
		var attrs: PackedStringArray = []
		for a: String in CharacterState.ATTRIBUTES:
			attrs.append("%s %d" % [a.substr(0, 3).capitalize(), cd.attributes[a]])
		info.add_child(UI.label("  ".join(attrs), UI.DIM, 9, 230))
		for sid: String in cd.skills.slice(0, 5):
			info.add_child(UI.label("- " + Db.skill(sid).name, UI.EMERALD, 9))
		row.add_child(info)

		var line := UI.hbox(6)
		line.add_child(UI.label("Name"))
		var edit := LineEdit.new()
		edit.text = state.name
		edit.max_length = 18
		edit.custom_minimum_size.x = 120
		edit.text_changed.connect(func(t: String) -> void: state.name = t)
		line.add_child(edit)
		line.add_child(UI.button("Complexion %d" % (state.tint + 1), func() -> void:
			state.tint = (state.tint + 1) % Player.TINTS.size()
			s.refresh()))
		line.add_child(UI.label("World seed"))
		var seed_edit := LineEdit.new()
		seed_edit.placeholder_text = "random"
		seed_edit.text = state.seed
		seed_edit.custom_minimum_size.x = 80
		seed_edit.text_changed.connect(func(t: String) -> void: state.seed = t)
		line.add_child(seed_edit)
		s.body.add_child(line)

		var line2 := UI.hbox(6)
		line2.add_child(UI.button("Difficulty: " + ["Novice", "Initiate", "Adept"][state.difficulty], func() -> void:
			state.difficulty = (state.difficulty + 1) % 3
			s.refresh(), 140))
		line2.add_child(UI.button("Mode: " + ["Story", "Endless Catacombs", "Pilgrimage"][state.mode], func() -> void:
			state.mode = (state.mode + 1) % 3
			s.refresh(), 160))
		var hc := CheckBox.new()
		hc.text = "Hardcore"
		hc.button_pressed = state.hardcore
		hc.toggled.connect(func(on: bool) -> void: state.hardcore = on)
		line2.add_child(hc)
		s.body.add_child(line2)
		s.body.add_child(UI.label(["The five Acts.", "Descend for as long as you can.",
				"The story at a walking pace: creatures leave you be, fights are gentle, shrines and leaves are marked."][state.mode], UI.DIM, 9))

		var line3 := UI.hbox(8)
		line3.alignment = BoxContainer.ALIGNMENT_CENTER
		line3.add_child(UI.button("Back", func() -> void: main.to_title(), 100))
		line3.add_child(UI.button("Begin", func() -> void:
			var n: String = state.name.strip_edges()
			var seed_text: String = state.seed.strip_edges()
			var seed_value := 0 if seed_text == "" else (int(seed_text) if seed_text.is_valid_int() else absi(seed_text.hash()))
			main.begin(n if n != "" else "Pilgrim", state["class"], state.tint, state.difficulty, state.hardcore, state.mode, seed_value), 140))
		s.body.add_child(line3), false)
	screen.dim = 0.0
	return screen
