extends Node
## Twenty in-game scenes for the box and the README:  -- <output folder>
## Staged: the script picks each hero and keeps them alive for the shot.

var main: Node
var out := ""

const KIT: Dictionary = {
	"knight": ["plate", "great_helm", "war_sword", "kite_shield"],
	"hierophant": ["osirian_vestment", "hood", "ankh_staff"],
	"seer": ["linen_robe", "hood", "crystal_staff"],
	"ranger": ["leather", "hood", "war_bow"],
	"necromancer": ["choir_robe", "hood", "aeon_staff"],
	"ascetic": ["linen_robe"],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	SaveManager.dir = "user://gallery_saves"
	Settings.integer_scaling = true
	Settings.seen_help = true
	seed(1995)
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)

	hero("knight", 1)
	main.enter(Game.SANCTUARY)
	main.level.player.place(Vector2(11.5, 8.5))
	await shot("01_sanctuary", 90)
	await fight("02_cemetery", "knight", 6, 1)
	await fight("03_undercroft", "hierophant", 9, 2)
	await boss("04_abbot_of_ashes", "knight", 10, 3, 150)
	await fight("05_forest_of_mourning", "ranger", 14, 4)
	await fight("06_castle", "ascetic", 17, 5)
	await boss("07_inquisitor", "seer", 24, 8, 130)
	await fight("08_frozen_pass", "seer", 28, 10)
	await boss("09_emerald_serpent", "knight", 34, 12, 140)
	await fight("10_agartha", "necromancer", 38, 14)
	await boss("11_malachar", "hierophant", 42, 15, 190)
	await fight("12_breeding_vaults", "ranger", 46, 16)
	await fight("13_machine_cathedral", "knight", 56, 22)
	await boss("14_machine_god", "ascetic", 58, 23, 150)
	await fight("15_cathedral_of_the_cube", "necromancer", 68, 29)
	await boss("16_regent", "knight", 72, 30, 170)

	hero("knight", 40)
	for id: String in ["resonance_blade", "emerald_plate", "sevenfold_collar", "potion_health", "emerald_shard", "khopesh", "war_bow"]:
		var it := ItemInstance.make(id)
		it.identified = true
		Game.character.inventory.add(it)
	main.enter(Game.SANCTUARY)
	await frames(30)
	main.show_screen(Panels.make(main, "inventory"))
	await shot("17_pack", 20)
	main.show_screen(Panels.make(main, "skills"))
	await shot("18_arts", 20)
	main.show_screen(Screens.dialogue(main, "moshe"))
	await shot("19_prophet", 20)
	main.show_screen(Screens.statue(main))
	await shot("20_min_hapi", 20)
	get_tree().quit()


func hero(class_id: String, level: int) -> void:
	main.begin({"knight": "Sefu", "hierophant": "Meret", "seer": "Ankhet", "ranger": "Tovan", "necromancer": "Iru", "ascetic": "Nia"}[class_id], class_id, 0, 1, false, 0, 1995)
	var c := Game.character
	while c.level < level:
		c.gain_xp(CombatMath.xp_for_level(c.level))
	for a: String in CharacterState.ATTRIBUTES:
		c.base[a] = maxi(c.base[a], 14 + level)
	for id: String in KIT[class_id]:
		var it := ItemInstance.make(id)
		it.identified = true
		c.equipment[it.def().slot] = it
	for id: String in c.class_def().skills:
		c.skill_ranks[id] = 2
	c.attribute_points = 0
	c.skill_points = 0
	c.gold = level * 37 + 61
	c.refresh()
	c.restore()


## Puts the hero among the thickest knot of creatures, lets them close in and strikes.
func fight(name: String, class_id: String, level: int, floor_index: int) -> void:
	hero(class_id, level)
	main.enter(floor_index)
	var lv: Level = main.level
	var best: Enemy = null
	var most := -1
	for e in lv.enemies:
		var n := lv.enemies.filter(func(o: Enemy) -> bool: return o.wpos.distance_to(e.wpos) < 6.0).size()
		if n > most:
			most = n
			best = e
	if best != null:
		stand_near(best.wpos, 2.6)
	for e in lv.enemies:
		if e.wpos.distance_to(lv.player.wpos) < 8.0:
			e.wake()
	await play(75)
	await action_shot(name, false)


func boss(name: String, class_id: String, level: int, floor_index: int, wait: int) -> void:
	hero(class_id, level)
	main.enter(floor_index)
	var lv: Level = main.level
	var who: Array = lv.enemies.filter(func(e: Enemy) -> bool: return e is Boss)
	if not who.is_empty():
		var b: Enemy = who[0]
		stand_near(b.wpos, 2.2)
		b.wake()
	await play(wait)
	await action_shot(name, true)


## Attacks, and takes the picture while something is happening: a trail or a
## bolt, and for the great ones their marked circles too.
func action_shot(name: String, want_circles: bool) -> void:
	var lv: Level = main.level
	var p: Player = lv.player
	for attempt in 600:
		p.invulnerable = 1.0
		var foe := lv.nearest_enemy(p.wpos, 9.0)
		if foe != null and p.busy <= 0.0:
			p.cooldowns.clear()
			p.character.spirit = p.character.stat("max_spirit")
			if attempt % 2 == 0:
				p.use_skill(attempt % maxi(1, p.character.hotbar().size()), foe.wpos)
			else:
				p.attack_cd = 0.0
				p.melee_toward(foe.wpos)
		await get_tree().process_frame
		var live := 0
		var circles := 0
		for root: Node in [lv._sorted, lv._floor_root]:
			for c in root.get_children():
				if c is Projectile or (c is Effect and c.kind in ["slash", "spark", "ring"] and c.age < 0.08):
					live += 1
				elif c is Effect and c.kind == "telegraph":
					circles += 1
		if live > 0 and (not want_circles or circles >= 3 or attempt > 450):
			break
	await shot(name, 2)


func stand_near(at: Vector2, distance: float) -> void:
	var lv: Level = main.level
	for d: float in [distance, distance - 1.0, distance + 1.0, 1.4]:
		for turn: float in [PI * 0.75, PI * 0.25, PI, PI * 0.5, 0.0, PI * 1.25, PI * 1.5, PI * 1.75]:
			var spot := at + Vector2.from_angle(turn) * d
			if lv.is_clear(spot, 0.3) and lv.line_clear(spot, at):
				lv.player.place(spot)
				lv.player.face(at - spot)
				lv._camera.reset_smoothing()
				lv._update_explored()
				return


func play(n: int) -> void:
	for i in n:
		main.level.player.invulnerable = 1.0
		await get_tree().process_frame


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func shot(name: String, wait: int) -> void:
	await frames(wait)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
