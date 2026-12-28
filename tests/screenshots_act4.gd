extends Node
## Act IV views:  godot --path . res://tests/screenshots_act4.tscn -- <output folder>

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
	Game.quests = {"ashes": 3, "blackened": 7, "frontier": 7, "dominion": 0}
	Game.flags = {"abbot_dead": true, "abbot_fate": "released"}
	main.enter(0)
	main.show_screen(Screens.dialogue(main, "moshe"))
	await shot("01_moshe")
	main.dialogue_action("accept_act4")
	Game.portal_floor = 25
	for pair: Array in [[16, "02_vaults", "vat"], [17, "03_abomination", ""], [18, "04_fortress", "enemy"], [19, "05_sethkhar", ""],
			[20, "06_reliquary", "enemy"], [21, "07_hierophant", ""], [22, "08_cathedral", "pylon"], [23, "09_machine_god", ""],
			[24, "10_lab", "npc"], [25, "11_guardian", ""]]:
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
	main.show_screen(Screens.choice(main, "sethkhar"))
	await shot("12_choice")
	main.show_screen(Panels.make(main, "worldmap"))
	await shot("13_map")
	main.show_screen(Screens.travel(main))
	await shot("14_travel")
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
