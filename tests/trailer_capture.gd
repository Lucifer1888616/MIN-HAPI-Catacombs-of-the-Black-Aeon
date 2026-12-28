extends Node
## Plays staged scenes (with extra monsters) by bot while Godot's movie writer records them:
##   godot --path . --write-movie <out>.png --fixed-fps 30 res://tests/trailer_capture.tscn
## Prints "CLIP <name> <first frame> <last frame>" for tools/trailer.py to cut.

var main: Node
var _first := 0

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
	SaveManager.dir = "user://trailer_saves"
	Settings.integer_scaling = true
	Settings.seen_help = true
	Settings.music = 0.0
	Settings.ambience = 0.5
	Settings.effects = 0.9
	Audio.apply_volumes()
	seed(1995)
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)

	hero("knight", 3)
	main.enter(Game.SANCTUARY)
	var p: Player = main.level.player
	p.place(Vector2(12.5, 7.5))
	main.level._camera.reset_smoothing()
	await frames(8)
	begin()
	p.move_to(Vector2(11.5, 5.5))
	await frames(60)
	cut("sanctuary")

	await fight("cemetery", "knight", 12, 1, ["skeleton", "ghoul"])
	await fight("undercroft", "hierophant", 16, 2, ["skeleton", "monk", "gargoyle"])
	await fight("forest", "ranger", 20, 4, ["wolf", "skeleton"])
	await fight("castle", "ascetic", 24, 5, ["black_knight", "zealot"])
	await fight("frozen", "seer", 32, 10, ["rime_wolf", "frost_revenant"])
	await fight("vaults", "necromancer", 50, 16, ["hatchling", "brood_guard"])
	await fight("machine", "knight", 60, 22, ["automaton", "gear_drone"])
	await fight("cube", "hierophant", 70, 29, ["hollow", "archon", "watcher"])
	await boss("abbot", "knight", 15, 3, 110)
	await boss("serpent", "ascetic", 38, 12, 110)
	await boss("malachar", "seer", 46, 15, 140)
	await boss("machine_god", "knight", 64, 23, 140)
	await boss("regent", "knight", 78, 30, 180)
	get_tree().quit()


func hero(class_id: String, level: int) -> void:
	main.begin("Sefu", class_id, 0, 1, false, 0, 1995)
	var c := Game.character
	while c.level < level:
		c.gain_xp(CombatMath.xp_for_level(c.level))
	for a: String in CharacterState.ATTRIBUTES:
		c.base[a] = maxi(c.base[a], 12 + level)
	for id: String in KIT[class_id]:
		var it := ItemInstance.make(id)
		it.identified = true
		c.equipment[it.def().slot] = it
	for id: String in c.class_def().skills:
		c.skill_ranks[id] = 3
	c.attribute_points = 0
	c.skill_points = 0
	c.gold = level * 37 + 61
	c.refresh()
	c.restore()


## A room packed for the camera: extra monsters in a ring around the hero.
func fight(name: String, class_id: String, level: int, floor_index: int, horde: Array) -> void:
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
		stand_near(best.wpos, 3.0)
	var placed := 0
	for i in 60:
		var at := lv.player.wpos + Vector2.from_angle(i * 2.4) * (1.6 + (i % 5) * 0.55)
		if placed < 11 and lv.is_clear(at, 0.3) and lv.line_clear(lv.player.wpos, at):
			lv.spawn_minion(horde[placed % horde.size()], at)
			placed += 1
	for e in lv.enemies:
		if e.wpos.distance_to(lv.player.wpos) < 8.0:
			e.wake()
			e.max_hp *= 0.7
			e.hp = e.max_hp
	await frames(6)
	begin()
	await play(100, false)
	cut(name)


func boss(name: String, class_id: String, level: int, floor_index: int, length: int) -> void:
	hero(class_id, level)
	main.enter(floor_index)
	var lv: Level = main.level
	var who: Array = lv.enemies.filter(func(e: Enemy) -> bool: return e is Boss)
	if not who.is_empty():
		var b: Enemy = who[0]
		stand_near(b.wpos, 4.5)
		b.wake()
	await frames(30)
	begin()
	await play(length, true)
	cut(name)


## The bot: go for the nearest foe, use arts in turn, and circle a boss.
func play(n: int, circling: bool) -> void:
	var p: Player = main.level.player
	var turn := 0
	for i in n:
		p.invulnerable = 1.0
		p.character.spirit = p.character.stat("max_spirit")
		var foe: Enemy = main.level.nearest_enemy(p.wpos, 11.0)
		if foe != null:
			if i % 41 == 30 and p.busy <= 0.0:
				p.character.stamina = 100.0
				p.dodge()
				p.invulnerable = 1.0
			elif i % 13 == 3:
				p.cooldowns.clear()
				p.use_skill(turn % p.character.hotbar().size(), foe.wpos)
				turn += 1
			elif circling and i % 50 < 22:
				if i % 50 == 0:
					var side := (p.wpos - foe.wpos).rotated(1.1).normalized() * 3.0
					p.target = null
					p.move_to(foe.wpos + side)
			elif p.busy <= 0.0:
				p.target = foe
		await get_tree().process_frame


func stand_near(at: Vector2, distance: float) -> void:
	var lv: Level = main.level
	for d: float in [distance, distance - 1.0, distance + 1.0, 2.0, 1.4]:
		for turn: float in [PI * 0.75, PI * 0.25, PI, PI * 0.5, 0.0, PI * 1.25, PI * 1.5, PI * 1.75]:
			var spot := at + Vector2.from_angle(turn) * d
			if lv.is_clear(spot, 0.3) and lv.line_clear(spot, at):
				lv.player.place(spot)
				lv.player.face(at - spot)
				lv._camera.reset_smoothing()
				lv._update_explored()
				return


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func begin() -> void:
	main.hud.visible = false
	_first = Engine.get_process_frames()


func cut(name: String) -> void:
	print("CLIP %s %d %d" % [name, _first, Engine.get_process_frames()])
