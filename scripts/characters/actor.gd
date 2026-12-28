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
var _marks := StatusMarks.new()


## Signs over a figure for what is acting on it, so no effect goes unseen.
class StatusMarks extends Node2D:
	var shown: PackedStringArray = []
	var age := 0.0

	func _draw() -> void:
		for mark in shown:
			match mark:
				"ward":
					var pulse := 1.0 + sin(age * 6.0) * 0.06
					var ring := PackedVector2Array()
					for i in 25:
						ring.append(Vector2(cos(i * TAU / 24.0) * 15.0, sin(i * TAU / 24.0) * 24.0) * pulse + Vector2(0, -20))
					draw_colored_polygon(ring.slice(0, 24), Color(0.4, 0.75, 1.0, 0.13))
					draw_polyline(ring, Color(0.65, 0.9, 1.0, 0.75), 1.0)
				"poison":
					for i in 4:
						var f := fmod(age * 0.9 + i * 0.27, 1.0)
						var at := Vector2(sin(i * 2.4 + age) * 11.0, -8.0 - f * 36.0)
						draw_circle(at, 3.2 * (1.0 - f) + 1.6, Color(0.05, 0.15, 0.0, 1.0 - f * 0.6))
						draw_circle(at, 2.4 * (1.0 - f) + 0.9, Color(0.55, 1.0, 0.2, 1.0 - f * 0.6))
				"frost":
					for i in 5:
						var x := (i - 2) * 6.0
						var h := 5.0 + (i % 2) * 4.0
						draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 0), Vector2(x, -h), Vector2(x + 2, 0)]), Color(0.75, 0.93, 1.0, 0.9))
				"stun":
					for i in 3:
						var at := Vector2(cos(age * 7.0 + i * TAU / 3.0) * 10.0, -48.0 + sin(age * 7.0 + i * TAU / 3.0) * 4.0)
						draw_line(at - Vector2(2.5, 0), at + Vector2(2.5, 0), Color(1.0, 0.9, 0.35), 1.0)
						draw_line(at - Vector2(0, 2.5), at + Vector2(0, 2.5), Color(1.0, 0.9, 0.35), 1.0)
				"weak":
					for i in 3:
						var f := fmod(age * 1.3 + i * 0.33, 1.0)
						var at := Vector2((i - 1) * 9.0, -40.0 + f * 16.0)
						draw_polyline(PackedVector2Array([at + Vector2(-3, -3), at, at + Vector2(3, -3)]), Color(0.8, 0.5, 1.0, 1.0 - f), 1.0)


## Names of the conditions to mark; see StatusMarks.
func status() -> PackedStringArray:
	return PackedStringArray()


## Rises out of nothing: summoned, spawned or arrived from elsewhere.
func appear() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _init() -> void:
	_shadow.texture = preload("res://assets/environments/shadow.png")
	add_child(_shadow)
	add_child(rig)
	add_child(_marks)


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
	var now := status()
	if not now.is_empty() or not _marks.shown.is_empty():
		_marks.age += delta
		_marks.shown = now
		_marks.queue_redraw()
	if _flash > 0.0:
		_flash -= delta
		rig.modulate = Color(2.2, 1.3, 1.3) if _flash > 0.0 else base_modulate()


func base_modulate() -> Color:
	return Color.WHITE
