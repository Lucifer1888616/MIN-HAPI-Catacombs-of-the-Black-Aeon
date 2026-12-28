extends Node
## Help, comparison, chest and bulk sale:  -- <output folder>

var main: Node
var out := "user://shots"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.get_cmdline_user_args().is_empty():
		out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	SaveManager.dir = "user://shot_saves"
	Settings.seen_help = false
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	await shot("01_title")
	main.begin("Sefu", "knight", 0, 0, false, 0, 321)
	await shot("02_help")
	main.close_screen()
	var c := Game.character
	c.gain_xp(20000)
	for id: String in ["plate", "war_sword", "hunting_bow", "mace", "linen_robe", "iron_helm"]:
		c.inventory.add(ItemInstance.make(id))
	c.stash.add(ItemInstance.make("axe"))
	c.stash.add(ItemInstance.make("potion_health", 9))
	main.show_screen(Panels.make(main, "inventory"))
	await get_tree().process_frame
	await get_tree().process_frame
	var buttons: Array = main.screen.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.icon != null)
	for b: Button in buttons:
		if "Gothic Plate" in b.tooltip_text:
			b.grab_focus()
	await shot("03_compare")
	main.close_screen()
	var chest: Prop = main.level.props.filter(func(x: Prop) -> bool: return x.type == "stash")[0]
	main.level.player.place(chest.approach_point(main.level.player.wpos))
	main.level._camera.reset_smoothing()
	await shot("04_chest_world", 40)
	main.level.interact(chest)
	await shot("05_stash")
	main.close_screen()
	main.show_screen(Shop.make(main))
	await get_tree().process_frame
	for b: Button in main.screen.find_children("*", "Button", true, false):
		if b.text == "Sell":
			b.pressed.emit()
			break
	await shot("06_sell")
	get_tree().quit()


func shot(name: String, wait: int = 20) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
