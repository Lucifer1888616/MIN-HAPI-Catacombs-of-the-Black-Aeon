extends Node
## Act III views:  godot --path . res://tests/screenshots_act3.tscn -- <output folder>

var main: Node
var out := "user://shots"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.get_cmdline_user_args().is_empty():
		out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	SaveManager.dir = "user://shot_saves"
	Settings.seen_help = true
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	main.begin("Sefu", "knight", 0, 0, false, 0, 321)
	Game.quests = {"ashes": 3, "blackened": 7, "frontier": 0}
	Game.flags = {"abbot_dead": true, "abbot_fate": "released"}
	main.enter(0)
	main.level.player.place(Vector2(11.5, 10.5))
	await shot("01_sean", 60)
	main.dialogue_action("accept_act3")
	Game.portal_floor = 15
	for pair: Array in [[10, "02_pass", "enemy"], [11, "03_citadel", "relic"], [12, "04_serpent", ""], [13, "05_observatory", "lens"],
			[13, "06_architect", "npc"], [14, "07_agartha", "enemy"], [15, "08_malachar", ""]]:
		main.enter(pair[0], true)
		var p: Player = main.level.player
		p.character.gain_xp(20000)
		p.invulnerable = 9999.0
		if pair[2] == "":
			p.place(Vector2(13.5, 7.5))
		elif pair[2] == "enemy":
			var foe: Enemy = main.level.enemies[0]
			_stand_near(foe.wpos, 2.5)
			foe.wake()
		else:
			var thing: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == pair[2])[0]
			_stand_near(thing.wpos, 2.0)
		main.level._camera.reset_smoothing()
		await shot(pair[1], 110 if pair[2] == "" else 30)
		if pair[1] == "05_observatory":
			main.show_screen(Screens.stele(main))
			await shot("09_stele")
			main.close_screen()
		if pair[1] == "06_architect":
			main.show_screen(Screens.dialogue(main, "architect"))
			await shot("10_dialogue")
			main.close_screen()
	for boss: BossMalachar in main.level.enemies.filter(func(e: Enemy) -> bool: return e is BossMalachar):
		boss.hp = boss.max_hp * 0.3
	await shot("11_doubles", 40)
	main.show_screen(Panels.make(main, "worldmap"))
	await shot("12_map")
	get_tree().quit()


func _stand_near(at: Vector2, distance: float) -> void:
	for a in 16:
		var w := at + Vector2.from_angle(0.8 + TAU * a / 16.0) * distance
		if main.level.is_clear(w, 0.3):
			main.level.player.place(w)
			return


func shot(name: String, wait: int = 20) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
