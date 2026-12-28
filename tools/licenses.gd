extends SceneTree
## Writes the engine's own licence and third-party notices for distribution.


func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("GODOT ENGINE\n\n" + Engine.get_license_text() + "\n\nTHIRD-PARTY COMPONENTS WITHIN THE ENGINE\n\n")
	for c: Dictionary in Engine.get_copyright_info():
		f.store_string(c.name + "\n")
		for part: Dictionary in c.parts:
			for who: String in part.copyright:
				f.store_string("  (c) " + who + "\n")
			f.store_string("  Licence: " + part.license + "\n")
		f.store_string("\n")
	var texts := Engine.get_license_info()
	for name: String in texts:
		f.store_string("=== %s ===\n%s\n\n" % [name, texts[name]])
	quit()
