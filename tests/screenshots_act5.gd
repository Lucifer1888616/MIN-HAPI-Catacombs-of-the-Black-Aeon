extends Node
## Act V views:  godot --path . res://tests/screenshots_act5.tscn -- <output folder>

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
	Game.quests = {"ashes": 3, "blackened": 7, "frontier": 7, "dominion": 11, "aeon": 1}
	Game.flags = {"abbot_fate": "released", "paladin_fate": "restored", "sethkhar_fate": "relieved", "serpent_fate": "healed"}
	Game.portal_floor = 30
	for pair: Array in [[26, "01_prison", "enemy"], [27, "02_labyrinth", "rift"], [101, "03_burned", "npc"], [102, "04_crowned", "npc"],
			[103, "05_silent", "npc"], [28, "06_thrones", "throne"], [29, "07_cube", "enemy"], [30, "08_regent", ""]]:
		main.enter(pair[0], true)
		var p: Player = main.level.player
		p.character.gain_xp(60000)
		p.invulnerable = 9999.0
		if pair[2] == "":
			p.place(Vector2(13.5, 8.0))
		elif pair[2] == "enemy":
			var foe: Enemy = main.level.enemies[0]
			_stand_near(foe.wpos, 2.5)
			foe.wake()
		else:
			var thing: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == pair[2])[0]
			_stand_near(thing.wpos, 2.0)
		main.level._camera.reset_smoothing()
		await shot(pair[1], 100 if pair[2] == "" else 30)
		if pair[1] == "06_thrones":
			var throne: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "throne")[2]
			main.show_screen(Screens.throne(main, throne))
			await shot("09_throne")
			main.close_screen()
		if pair[1] == "03_burned":
			main.show_screen(Screens.dialogue(main, "echo_burned"))
			await shot("10_echo")
			main.close_screen()
	Game.flags["regent_fate"] = "shared"
	main.enter(0)
	main.show_screen(Screens.story(main))
	await shot("11_epilogue")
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
