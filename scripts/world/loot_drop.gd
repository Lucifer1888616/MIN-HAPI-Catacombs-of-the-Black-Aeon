class_name LootDrop
extends Node2D
## An item or coin pile lying on the floor.

var wpos := Vector2.ZERO
var item: ItemInstance
var gold := 0
var false_gold := false
var label := ""
var verb := "Take"
var _sprite := Sprite2D.new()


func setup(at: Vector2, p_item: ItemInstance, p_gold: int = 0) -> void:
	wpos = at
	position = Iso.to_screen(at)
	item = p_item
	gold = p_gold
	_sprite.texture = load("res://assets/interface/icon_%s.png" % ("gold" if item == null else item.def().icon))
	_sprite.scale = Vector2(0.75, 0.75)
	_sprite.offset = Vector2(0, -6)
	add_child(_sprite)
	label = "%d gold" % gold if item == null else item.display_name()
	z_index = -1
	ready.connect(func() -> void:  # it hops as it lands
		var hop := create_tween()
		hop.tween_property(_sprite, "offset:y", -20.0, 0.12).set_ease(Tween.EASE_OUT)
		hop.tween_property(_sprite, "offset:y", -6.0, 0.18).set_ease(Tween.EASE_IN), CONNECT_ONE_SHOT)


func _draw() -> void:
	var c := Color(1.0, 0.85, 0.35) if item == null else item.color()
	draw_string_outline(UI.body_font, Vector2(-60, -16), label, HORIZONTAL_ALIGNMENT_CENTER, 120, UI.MIN_SIZE, 3, Color(0, 0, 0, 0.9))
	draw_string(UI.body_font, Vector2(-60, -16), label, HORIZONTAL_ALIGNMENT_CENTER, 120, UI.MIN_SIZE, c)


func approach_point(_from: Vector2) -> Vector2:
	return wpos


func to_array() -> Array:
	return [wpos.x, wpos.y, gold if item == null else item.to_dict()]
