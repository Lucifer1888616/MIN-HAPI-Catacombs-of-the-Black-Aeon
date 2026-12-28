extends Node
## Act II views:  godot --path . res://tests/screenshots_act2.tscn -- <output folder>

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
	Game.quests = {"ashes": 3, "blackened": 0}
	Game.flags = {"abbot_dead": true, "abbot_fate": "released"}
	main.enter(0)
	main.level.player.place(Vector2(13.5, 9.5))
	await shot("01_king", 60)
	main.show_screen(Screens.dialogue(main, "jacob"))
	await shot("02_jacob")
	main.dialogue_action("accept_act2")
	Game.portal_floor = 9
	main.show_screen(Screens.travel(main))
	await shot("03_travel")
	main.close_screen()
	var names := {4: "04_forest", 5: "05_castle", 7: "07_monastery", 9: "09_necropolis"}
	for depth in [4, 5, 6, 7, 8, 9]:
		main.enter(depth)
		var p: Player = main.level.player
		p.character.gain_xp(3000)
		p.invulnerable = 9999.0
		if depth == 6 or depth == 8:
			p.place(Vector2(13.5, 7.5))
		else:
			# Stand beside the feature that marks the place.
			var want: String = {4: "enemy", 5: "relic", 7: "cage", 9: "seal"}[depth]
			if want == "enemy":
				var foe: Enemy = main.level.enemies[0]
				_stand_near(foe.wpos, 2.5)
				foe.wake()
			else:
				var thing: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == want)[0]
				_stand_near(thing.wpos, 2.2)
		main.level._camera.reset_smoothing()
		await shot(names.get(depth, "06_paladin" if depth == 6 else "08_inquisitor"), 100 if depth in [6, 8] else 30)
	main.show_screen(Screens.choice(main, "inquisitor"))
	await shot("10_choice")
	main.show_screen(Panels.make(main, "worldmap"))
	await shot("11_map")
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
