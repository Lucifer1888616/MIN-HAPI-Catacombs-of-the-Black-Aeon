extends Node
## Captures the main screens for visual review:
##   godot --path . res://tests/screenshots.tscn -- <output folder>

var main: Node
var out := "user://shots"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.get_cmdline_user_args().is_empty():
		out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	SaveManager.dir = "user://shot_saves"
	Settings.integer_scaling = true
	Settings.seen_help = true
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	await shot("01_title")
	main.show_creation()
	await shot("02_creation")
	main.begin("Sefu", "knight", 0, 1, false, 0, 99)
	await shot("03_sanctuary", 60)
	var p: Player = main.level.player
	p.place(Vector2(11.5, 5.5))
	await shot("04_shrine_area", 60)
	main.show_screen(Screens.dialogue(main, "moshe"))
	await shot("05_dialogue")
	main.show_screen(Screens.statue(main))
	await shot("06_statue")
	main.dialogue_action("accept")
	main.show_screen(Panels.make(main, "inventory"))
	await shot("07_inventory")
	main.show_screen(Panels.make(main, "skills"))
	await shot("08_skills")
	main.show_screen(Shop.make(main))
	await shot("09_shop")
	main.close_screen()
	main.enter(1)
	await shot("10_floor1", 40)
	p = main.level.player
	var foe: Enemy = main.level.enemies[0]
	for dy: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		if main.level.is_clear(foe.wpos + dy, 0.3):
			p.place(foe.wpos + dy)
			break
	main.level._camera.reset_smoothing()
	foe.wake()
	await shot("11_combat", 45)
	main.hud.automap = 1
	await shot("12_automap", 10)
	main.enter(2)
	p = main.level.player
	await shot("13_floor2", 40)
	main.enter(3)
	p = main.level.player
	p.character.gain_xp(20000)
	p.place(Vector2(14.5, 7.5))
	main.level._camera.reset_smoothing()
	await shot("14_boss", 170)
	get_tree().quit()


func shot(name: String, wait: int = 20) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
