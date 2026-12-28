class_name Actor
extends Node2D
## Anything that walks and can be hurt. `wpos` is in grid units.

var level: Level
var wpos := Vector2.ZERO
var radius := 0.28
var dead := false
var rig := SpriteRig.new()
var facing := Vector2(1, 1)
var _flash := 0.0
## A passing shove of the drawn figure only; where it stands is unchanged.
var _shove := Vector2.ZERO
var _shadow := Sprite2D.new()


func _init() -> void:
	_shadow.texture = preload("res://assets/environments/shadow.png")
	add_child(_shadow)
	add_child(rig)


func place(w: Vector2) -> void:
	wpos = w
	position = Iso.to_screen(wpos)


func face(dir: Vector2) -> void:
	if dir.length_squared() > 0.0001:
		facing = dir.normalized()
		rig.direction = Iso.direction(facing, rig.direction)


## Moves with wall sliding. Returns the distance actually covered.
func walk(motion: Vector2) -> float:
	var before := wpos
	# Sub-steps keep dashes and slow frames from tunnelling through walls.
	var steps := maxi(1, ceili(motion.length() / 0.2))
	var step := motion / steps
	for i in steps:
		if level.is_clear(wpos + Vector2(step.x, 0), radius):
			wpos.x += step.x
		if level.is_clear(wpos + Vector2(0, step.y), radius):
			wpos.y += step.y
	position = Iso.to_screen(wpos)
	return before.distance_to(wpos)


## Knocks the figure back from (or throws it toward) a direction on the grid.
func shove(dir: Vector2, pixels: float) -> void:
	_shove = Iso.to_screen(dir).normalized() * pixels


func flash() -> void:
	_flash = 0.12


func tick_visual(delta: float) -> void:
	rig.advance(delta)
	_shove = _shove.lerp(Vector2.ZERO, minf(1.0, delta * 14.0))
	rig.position = _shove.round()
	if _flash > 0.0:
		_flash -= delta
		rig.modulate = Color(2.2, 1.3, 1.3) if _flash > 0.0 else base_modulate()


func base_modulate() -> Color:
	return Color.WHITE
