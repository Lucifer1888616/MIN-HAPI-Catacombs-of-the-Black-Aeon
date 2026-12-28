extends Node
## Skill tree, monastery and option views:  -- <output folder>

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
	main.show_creation()
	await shot("01_creation")
	main.begin("Sefu", "knight", 0, 1, false, 2, 321)
	var p: Player = main.level.player
	p.place(Vector2(5.5, 13.5))
	await shot("02_sanctuary", 60)
	p.character.gain_xp(9000)
	for i in 3:
		p.character.learn("sweeping_arms")
		p.character.learn("iron_faith")
	p.character.learn("consecrated_arm")
	main.show_screen(Panels.make(main, "skills"))
	await shot("03_tree")
	main.close_screen()
	main.enter(Stages.MONASTERY)
	main.level.player.place(Vector2(10.5, 6.5))
	await shot("04_monastery", 60)
	main.show_screen(Screens.monastic(main, "master_watch"))
	await shot("05_watch")
	main.show_screen(Screens.monastic(main, "abbess"))
	await shot("06_abbess")
	main.close_screen()
	main.show_screen(Screens.settings(main, main.close_screen))
	await shot("07_options")
	for b: Node in main.screen.body.get_children():
		if b is Button and (b as Button).text.begins_with("Controls"):
			(b as Button).pressed.emit()
	await shot("08_controls")
	get_tree().quit()


func shot(name: String, wait: int = 20) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
