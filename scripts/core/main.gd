extends Node
## Root scene: title, level changes, menus and persistence.

var level: Level
var hud: HUD
var screen: Screen
var _world := Node.new()
var _hud_layer := CanvasLayer.new()
var _menu_layer := CanvasLayer.new()
var _fx := ColorRect.new()
var _title: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 1
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/interface/corruption.gdshader")
	_fx.material = mat
	_fx.visible = false
	fx_layer.add_child(_fx)
	add_child(fx_layer)
	_hud_layer.layer = 2
	_menu_layer.layer = 3
	add_child(_hud_layer)
	add_child(_menu_layer)
	get_tree().auto_accept_quit = false
	to_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if level != null and not level.player.dead:
			save_game("auto")
		get_tree().quit()


# ------------------------------------------------------------------ screens
func show_screen(s: Screen) -> void:
	_drop_screen()
	screen = s
	_menu_layer.add_child(s)
	get_tree().paused = true


func _drop_screen() -> void:
	if screen != null:
		_menu_layer.remove_child(screen)
		screen.queue_free()
		screen = null


func close_screen() -> void:
	_drop_screen()
	get_tree().paused = false
	if level == null and _title == null:
		to_title()


func back_from_menu() -> void:
	if level != null:
		show_screen(Screens.pause(self))
	else:
		close_screen()


func to_title() -> void:
	_drop_screen()
	_clear_level()
	get_tree().paused = false
	_clear_title()
	_title = Title.menu(self)
	_menu_layer.add_child(_title)
	Audio.music("music_sanctuary", "amb_sanctuary")


func _clear_title() -> void:
	if _title != null:
		_menu_layer.remove_child(_title)
		_title.queue_free()
		_title = null


func show_creation() -> void:
	_clear_title()
	var bg := TextureRect.new()
	bg.texture = load("res://assets/interface/title_bg.png")
	_title = bg
	_menu_layer.add_child(bg)
	show_screen(Title.creation(self))


func begin(p_name: String, p_class: String, tint: int, difficulty: int, hardcore: bool, mode: int, seed_value: int) -> void:
	var kept := SaveManager.preserve_auto()
	Game.new_game(p_name, p_class, tint, difficulty, hardcore, mode as Game.Mode, seed_value)
	Game.quests["ashes"] = 0
	enter(Game.SANCTUARY)
	Game.say("World seed %d" % Game.run_seed, UI.DIM)
	if kept == "full":
		Game.say("Your save slots are full: the previous autosave was replaced.", Color(1.0, 0.6, 0.4))
	elif kept != "":
		Game.say("The previous pilgrim's autosave was kept in %s." % kept.capitalize(), UI.DIM)
	Game.say("Speak with Prophet Moshe Reed.", UI.GOLD)
	if not Settings.seen_help:
		Settings.seen_help = true
		Settings.save()
		show_screen(Screens.help(self, close_screen))


# ------------------------------------------------------------------ levels
func _clear_level() -> void:
	if level != null:
		_world.remove_child(level)
		level.queue_free()
		level = null
	if hud != null:
		_hud_layer.remove_child(hud)
		hud.queue_free()
		hud = null
	_fx.visible = false


func map_for(index: int) -> MapData:
	return Stages.map_for(Game.run_seed, index, Game.mode == Game.Mode.ENDLESS)


func enter(index: int, fresh_position: bool = false) -> void:
	_drop_screen()
	_clear_title()
	_clear_level()
	get_tree().paused = false
	Game.floor_index = index
	if index > Game.SANCTUARY and index <= Stages.POCKET:
		Game.portal_floor = maxi(Game.portal_floor, index)
	if fresh_position:
		Game.floor_state(index).erase("pos")
	if index > Game.SANCTUARY and index <= Stages.POCKET:
		Game.flags["left_floor"] = index
	_advance_quest(index)
	level = Level.new()
	level.name = "Level"
	_world.add_child(level)
	level.build(map_for(index), index, Game.character)
	level.interaction.connect(_on_interaction)
	level.floor_requested.connect(_on_floor_requested)
	level.died.connect(_on_died)
	level.victory.connect(_on_victory)
	hud = HUD.new(self)
	_hud_layer.add_child(hud)
	Audio.music(level.map.music, level.map.ambience)
	save_game("auto", true)
	# A choice survives a quit, crash or death that happened before it was made.
	if _pending_choice() != "":
		_offer_choice(_pending_choice())


func _advance_quest(index: int) -> void:
	if Game.mode == Game.Mode.ENDLESS:
		return
	if Game.quest_done("ashes"):
		Game.set_quest("blackened", 0)
	if Game.quest_done("blackened"):
		Game.set_quest("frontier", 0)
	if Game.quest_done("frontier"):
		Game.set_quest("dominion", 0)
	if Game.quest_done("dominion"):
		Game.set_quest("aeon", 0)
	# Arriving at a marked floor moves the journal on: floor -> [quest, stage, boss].
	var marks: Dictionary = {6: ["blackened", 2, "paladin"], 8: ["blackened", 4, "inquisitor"],
			12: ["frontier", 2, "serpent"], 13: ["frontier", 3, ""], 15: ["frontier", 5, "malachar"],
			17: ["dominion", 2, "abomination"], 19: ["dominion", 4, "sethkhar"], 23: ["dominion", 7, "machine_god"], 25: ["dominion", 9, "guardian"],
			27: ["aeon", 2, ""], 28: ["aeon", 3, ""], 29: ["aeon", 4, ""], 30: ["aeon", 5, "regent"]}
	if marks.has(index):
		var mark: Array = marks[index]
		if Game.quest_stage(mark[0]) >= 1 and not Game.flags.has(str(mark[2]) + "_fate"):
			Game.set_quest(mark[0], mark[1])


func _pending_choice() -> String:
	for boss: String in Stages.ENDLESS_BOSSES:
		if Game.flags.has(boss + "_dead") and not Game.flags.has(boss + "_fate"):
			return boss
	return ""


func _offer_choice(boss: String) -> void:
	if boss == "regent" and Game.mercies() >= Game.MANY_HANDS:
		Game.flags["many_hands"] = true
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		# Another save may have been loaded in the meantime.
		if level != null and not level.player.dead and Game.flags.has(boss + "_dead") and not Game.flags.has(boss + "_fate"):
			show_screen(Screens.choice(self, boss)))


func _on_floor_requested(index: int) -> void:
	_change_floor.call_deferred(index)


func _change_floor(index: int) -> void:
	level.save_state()
	enter(index)


## Puts a reward in the pack, or at the Pilgrim's feet if it will not fit.
func give(it: ItemInstance) -> void:
	if not Game.character.inventory.add(it):
		drop_item(it)
		Game.say("Your pack is full. %s lies at your feet." % it.display_name(), it.color())


func drop_item(it: ItemInstance) -> void:
	level.spawn_drop(level.player.wpos, it, 0)


func purify(prop: Prop) -> void:
	prop.purify()
	Game.floor_state(level.depth).gone.append(prop.data.id)
	Game.flags["purified"] = int(Game.flags.get("purified", 0)) + 1
	Audio.play("bell", 0.0)
	level.burst(prop.wpos, Color(0.4, 1.0, 0.7), 30)
	Game.devote("regeneration", 3)
	if Game.quest_stage("shrines") == 0 and int(Game.flags.purified) >= 2:
		Game.set_quest("shrines", 1)


func _on_interaction(kind: String, thing: Node) -> void:
	level.player.stop()
	match kind:
		"moshe", "jacob", "sean", "architect", "unnamed", "echo_burned", "echo_crowned", "echo_silent":
			show_screen(Screens.dialogue(self, kind))
		"abbess", "master_hand", "master_watch", "master_lamp":
			show_screen(Screens.monastic(self, kind))
		"throne":
			show_screen(Screens.throne(self, thing as Prop))
		"stash":
			show_screen(Screens.stash(self))
		"record":
			var rec: String = (thing as Prop).data.record
			Game.hear(rec)
			show_screen(Screens.recording(self, rec))
		"stele":
			show_screen(Screens.stele(self))
		"travel":
			show_screen(Screens.travel(self))
		"seal":
			show_screen(Screens.choice(self, "seal"))
		"chandler":
			show_screen(Shop.make(self))
		"shrine":
			show_screen(Screens.shrine(self, thing as Prop))
		"statue":
			show_screen(Screens.statue(self))
		"lectern":
			show_screen(Panels.make(self, "library"))
		"manuscript":
			show_screen(Screens.manuscript(self, (thing as Prop).data.manuscript))


func dialogue_action(action: String) -> void:
	var c := Game.character
	close_screen()
	match action:
		"accept":
			Game.set_quest("ashes", 1)
			Game.set_quest("pages", 0)
			Game.set_quest("shrines", 0)
			if Game.manuscripts_found() >= Game.manuscripts_wanted():
				Game.set_quest("pages", 1)
		"finish_ashes":
			Game.set_quest("ashes", 3)
			c.gold += 300
			c.gain_xp(400)
			give(ItemInstance.make("emerald_shard", 2))
			Game.devote("interdependence", 3)
			# The King rides in: rebuild the Sanctuary around the Pilgrim.
			level.save_state()
			enter(Game.SANCTUARY)
		"accept_act2":
			Game.set_quest("blackened", 1)
			Game.set_quest("captives", 0)
			Game.portal_floor = maxi(Game.portal_floor, 4)
			save_game("auto", true)
		"finish_act2":
			Game.set_quest("blackened", 7)
			c.gold += 600
			c.gain_xp(800)
			give(ItemInstance.make("sevenfold_crown"))
			Game.devote("interdependence", 3)
			level.save_state()
			enter(Game.SANCTUARY)
		"accept_act3":
			Game.set_quest("frontier", 1)
			Game.set_quest("records", 0)
			Game.portal_floor = maxi(Game.portal_floor, 10)
			if _records_found() >= 3:
				Game.set_quest("records", 1)
			save_game("auto", true)
		"finish_records":
			Game.set_quest("records", 2)
			c.gold += 500
			c.gain_xp(600)
			give(ItemInstance.make("emerald_shard", 3))
			Game.devote("wisdom", 3)
		"finish_act3":
			Game.set_quest("frontier", 7)
			Game.set_quest("dominion", 0)
			c.gold += 1000
			c.gain_xp(1500)
			Game.devote("interdependence", 3)
		"accept_act4":
			Game.set_quest("dominion", 1)
			Game.set_quest("vats", 0)
			Game.portal_floor = maxi(Game.portal_floor, 16)
			if int(Game.flags.get("vats", 0)) >= 4:
				Game.set_quest("vats", 1)
			save_game("auto", true)
		"accept_act5":
			Game.set_quest("aeon", 1)
			Game.portal_floor = maxi(Game.portal_floor, 26)
			save_game("auto", true)
		"epilogue":
			Audio.music("music_epilogue", "amb_sanctuary")
			show_screen(Screens.story(self))
		"thread_burned", "thread_crowned", "thread_silent":
			if not Game.flags.has(action):
				Game.flags[action] = true
				Audio.play("bell", 0.0)
				Game.say("A true thread. (%d of 3)" % Game.threads(), Color(1.0, 0.85, 0.45))
				Game.devote("discernment", 1)
		"new_game_plus":
			Game.begin_again()
			enter(Game.SANCTUARY)
			Game.say("The road begins again. It remembers you a little.", UI.GOLD)
		"named_one":
			if not Game.flags.has("named_one"):
				Game.flags["named_one"] = true
				Game.flags["named_fate"] = "yes"
				Game.devote("interdependence", 2)
				Game.devote("compassion", 1)
				Game.say("They think about it for a long time.", UI.GOLD)
		"finish_vats":
			Game.set_quest("vats", 2)
			c.gold += 800
			c.gain_xp(1500)
			give(ItemInstance.make("emerald_shard", 4))
			Game.devote("compassion", 3)
		"finish_act4":
			Game.set_quest("dominion", 11)
			Game.set_quest("aeon", 0)
			c.gold += 2000
			c.gain_xp(4000)
			Game.devote("interdependence", 4)
		"architect_gift":
			if not Game.flags.has("architect_gift"):
				Game.flags["architect_gift"] = true
				var prism := ItemInstance.make("pleiadian_prism")
				give(prism)
				Game.say("The Architect leaves a prism in your hand.", prism.color())
		"finish_captives":
			Game.set_quest("captives", 2)
			c.gold += 250
			c.gain_xp(300)
			give(ItemInstance.make("emerald_shard", 3))
			Game.devote("interdependence", 2)
		"finish_pages":
			Game.set_quest("pages", 2)
			c.gold += 150
			c.gain_xp(200)
			Game.devote("interdependence", 2)
		"finish_shrines":
			Game.set_quest("shrines", 2)
			c.gain_xp(150)
			give(ItemInstance.make("sevenfold_collar"))
			Game.devote("interdependence", 2)


func _on_victory(boss: String) -> void:
	Game.flags[boss + "_dead"] = true
	_offer_choice(boss)


## Applies one outcome from resources/quests/bosses.json.
func resolve(id: String, fate: String) -> void:
	var data: Dictionary = Screens.outcomes()[id]
	var picked: Dictionary = data.choices.filter(func(c: Dictionary) -> bool: return c.fate == fate)[0]
	var c := Game.character
	Game.flags[id + "_fate"] = fate
	var devotion: Dictionary = picked.get("devote", {})
	for principle: String in devotion:
		Game.devote(principle, int(devotion[principle]))
	c.gold += int(picked.get("gold", 0))
	c.add_corruption(float(picked.get("corruption", 0)))
	if picked.has("item"):
		var reward := ItemInstance.make(picked.item)
		if c.inventory.add(reward):
			Game.say("Received " + reward.display_name(), reward.color())
		else:
			drop_item(reward)
	if int(data.xp) > 0 and c.gain_xp(int(data.xp)) > 0:
		Audio.play("levelup", 0.0)
	Game.set_quest(data.quest[0], int(data.quest[1]))
	# A choice can be made far from where it was earned (after a death, a portal
	# home or a reload), so the stair opens only if this is that boss's hall.
	if id != "seal" and not id in Stages.ACT_ENDS and Stages.arena_of(level.depth, Game.mode == Game.Mode.ENDLESS) == id:
		level.open_stairs()
	for prop: Prop in level.props:
		if prop.type == id:
			prop.verb = ""
	save_game("auto", true)
	show_screen(Screens.epilogue(self, id, fate))


func _records_found() -> int:
	return Db.manuscripts.filter(func(m: Dictionary) -> bool: return int(m.act) == 3 and Game.flags.has(m.id)).size()


## After the last page of the epilogue.
func end_story() -> void:
	close_screen()
	Game.set_quest("aeon", 7)
	Game.character.gold += 3000
	Audio.music(level.map.music, level.map.ambience)
	save_game("auto", true)


func answer_throne(prop: Prop, chosen: String) -> void:
	var p: String = prop.data.principle
	close_screen()
	if chosen == p:
		Game.flags["throne_" + p] = true
		prop.silence()
		Audio.play("bell", 0.0)
		level.burst(prop.wpos, Color(1.0, 0.85, 0.45), 30)
		Game.devote(p, 1)
		Game.say("The throne has nothing further to say. (%d of 7)" % Game.thrones_silent(), Color(1.0, 0.85, 0.45))
	else:
		Audio.play("roar", 0.0)
		Game.say("That does not answer it. The throne sends its ministers.", Color(1.0, 0.5, 0.5))
		for side: float in [-1.6, 1.6]:
			var at := level.player.wpos + Vector2(side, 0.6)
			if level.is_clear(at, 0.3):
				level.spawn_minion("archon", at)


func travel(index: int) -> void:
	Audio.play("portal", 0.0)
	close_screen()
	_on_floor_requested(index)


func _on_died() -> void:
	if Game.hardcore:
		SaveManager.delete_character(Game.character.uid)
	get_tree().create_timer(1.4, false).timeout.connect(func() -> void:
		if level != null and level.player.dead:
			show_screen(Screens.death(self)))


func revive() -> void:
	var c := Game.character
	level.save_state()
	Game.floor_state().erase("pos")
	c.gold -= c.gold / 10
	c.corruption = maxf(0.0, c.corruption - 20.0)
	c.restore()
	enter(Game.SANCTUARY, true)


# ------------------------------------------------------------------ saving
func save_game(slot: String, quiet: bool = false) -> void:
	if level == null or level.player.dead:
		return
	level.save_state()
	var ok := SaveManager.write(slot, Game.to_dict())
	if not quiet:
		Game.say("Game saved." if ok else "The save could not be written!", UI.EMERALD if ok else Color.RED)


func load_game(slot: String) -> void:
	var d := SaveManager.read(slot)
	if d.is_empty():
		Game.say("That save cannot be read.")
		return
	Game.from_dict(d)
	enter(Game.floor_index)


func quit_to_title() -> void:
	save_game("auto", true)
	to_title()


# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if screen != null:
		if screen.closable and (event.is_action("pause") or event.is_action("ui_cancel") or _panel_for(event) != ""):
			close_screen()
			get_viewport().set_input_as_handled()
		return
	if level == null or level.player.dead:
		return
	var tab := _panel_for(event)
	if event.is_action("pause"):
		show_screen(Screens.pause(self))
	elif tab != "":
		level.player.stop()
		show_screen(Panels.make(self, tab))
	elif event.is_action("automap"):
		hud.automap = 1 - hud.automap
	elif event.is_action("town_portal"):
		_town_portal()
	else:
		return
	get_viewport().set_input_as_handled()


func _panel_for(event: InputEvent) -> String:
	for t: Array in Panels.TABS:
		if event.is_action(t[0]):
			return t[0]
	return ""


func _town_portal() -> void:
	if level.map.safe:
		return
	if level.nearest_enemy(level.player.wpos, 6.0) != null:
		Game.say("You cannot open the way with foes so near.")
		return
	Audio.play("portal", 0.0)
	_on_floor_requested(Game.SANCTUARY)


func _process(_delta: float) -> void:
	if level == null:
		return
	var amount := clampf((Game.character.corruption - 20.0) / 80.0, 0.0, 1.0)
	_fx.visible = amount > 0.0 and not Settings.reduce_distortion
	(_fx.material as ShaderMaterial).set_shader_parameter("amount", amount)
