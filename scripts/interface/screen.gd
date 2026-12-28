class_name Screen
extends Control
## A modal, self-rebuilding window. `builder` fills `body`; call refresh() after any change.

var body: VBoxContainer
var builder: Callable
var closable := true
var dim := 0.55


func _init(p_builder: Callable, p_closable: bool = true) -> void:
	builder = p_builder
	closable = p_closable
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.01, 0.04, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	body = UI.vbox(4)
	panel.add_child(body)
	refresh()


func refresh() -> void:
	var owner_index := -1
	var focused := get_viewport().gui_get_focus_owner()
	var controls := _focusables(body)
	if focused != null:
		owner_index = controls.find(focused)
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	builder.call(self)
	controls = _focusables(body)
	if not controls.is_empty():
		_focus.call_deferred(controls[clampi(owner_index, 0, controls.size() - 1)])


func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree():
		c.grab_focus()


func _focusables(n: Node) -> Array[Control]:
	var out: Array[Control] = []
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is BaseButton and not (c as BaseButton).disabled or c is LineEdit or c is Slider:
			out.append(c)
		out.append_array(_focusables(c))
	return out
