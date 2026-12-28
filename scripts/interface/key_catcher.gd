class_name KeyCatcher
extends Node
## Captures the next key press while the controls page is waiting for one.

var state: Dictionary
var screen: Screen


func _input(event: InputEvent) -> void:
	if state.waiting == "":
		return
	var waiting: String = state.waiting
	if waiting.begins_with("pad:"):
		if event is InputEventJoypadButton and event.pressed:
			state.waiting = ""
			Settings.rebind_pad(waiting.trim_prefix("pad:"), (event as InputEventJoypadButton).button_index)
		elif event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			state.waiting = ""
		else:
			return
		get_viewport().set_input_as_handled()
		screen.refresh()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var id: String = state.waiting
	state.waiting = ""
	if (event as InputEventKey).physical_keycode != KEY_ESCAPE:
		Settings.rebind(id, (event as InputEventKey).physical_keycode)
	get_viewport().set_input_as_handled()
	screen.refresh()
