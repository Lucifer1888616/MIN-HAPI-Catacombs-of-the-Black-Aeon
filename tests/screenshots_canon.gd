extends Node
## Archive, thrones, a Warden and the unnamed one:  -- <output folder>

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
	Game.portal_floor = 30
	Game.flags["warden_any"] = true
	for page: String in ["cube", "samael"]:
		var screen: Screen = Panels.make(main, "archive")
		main.show_screen(screen)
		await get_tree().process_frame
		_press(screen, "Samael" if page == "samael" else "Khar'Zul, the Black Cube of Mars")
		await shot("01_" + page if page == "cube" else "02_" + page)
		main.close_screen()
	main.enter(28)
	var throne: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "throne" and x.data.principle == "equanimity")[0]
	main.level.player.place(throne.wpos + Vector2(1.2, 1.2))
	main.level._camera.reset_smoothing()
	await shot("03_thrones", 40)
	main.show_screen(Screens.throne(main, throne))
	await shot("04_nullthrone")
	main.close_screen()
	main.enter(26, true)
	var p: Player = main.level.player
	p.invulnerable = 9999.0
	var w: Enemy = main.level.enemies.filter(func(e: Enemy) -> bool: return e.warden != "")[0]
	for d: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
		if main.level.is_clear(w.wpos + d, 0.3):
			p.place(w.wpos + d)
			break
	main.level._camera.reset_smoothing()
	w.wake()
	w.hurt(5.0, "sacred", p.wpos)
	await shot("05_warden", 20)
	main.enter(16, true)
	var who: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.data.get("npc", "") == "unnamed")[0]
	main.level.player.place(who.approach_point(main.level.player.wpos))
	main.level.player.invulnerable = 9999.0
	main.level._camera.reset_smoothing()
	await shot("06_unnamed", 30)
	get_tree().quit()


func _press(n: Node, text: String) -> void:
	for c in n.get_children():
		if c is Button and (c as Button).text == text:
			(c as Button).pressed.emit()
			return
		_press(c, text)


func shot(name: String, wait: int = 20) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
