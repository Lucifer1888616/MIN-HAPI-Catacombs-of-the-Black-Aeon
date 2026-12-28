extends Node
## A recording, its screen, the archive list and the drawn bow:  -- <output folder>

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
	main.begin("Sefu", "ranger", 0, 0, false, 0, 321)
	Game.portal_floor = 30
	main.enter(2)
	var p: Player = main.level.player
	p.invulnerable = 9999.0
	var crystal: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "record")[0]
	p.place(crystal.approach_point(p.wpos))
	main.level._camera.reset_smoothing()
	await shot("01_crystal", 40)
	main.level.interact(crystal)
	await shot("02_voices")
	main.close_screen()
	main.show_screen(Panels.make(main, "archive"))
	await shot("03_archive")
	main.close_screen()
	Game.character.equipment.weapon.durability = 0
	Game.character.refresh()
	await shot("04_broken", 20)
	Game.character.equipment.weapon.durability = 30
	Game.character.refresh()
	p.melee_toward(p.wpos + Vector2(1, 0.4))
	await shot("05_draw", 14)
	get_tree().quit()


func shot(name: String, wait: int = 20) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
