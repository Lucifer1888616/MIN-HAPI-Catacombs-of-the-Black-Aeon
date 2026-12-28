class_name Effect
extends Node2D
## Short-lived drawn effects: particle bursts, expanding rings, floating text,
## telegraphed blasts and player snares.

var level: Level
var kind := "burst"
var color := Color.WHITE
var age := 0.0
var life := 0.5
var radius := 1.0
var text := ""
var damage := 0.0
var type := "fire"
var attacker_level := 1
var wpos := Vector2.ZERO
## Which way a slash faces, on the grid.
var dir := Vector2.RIGHT
var _parts: Array[Vector4] = []


func init_burst(n: int) -> void:
	for i in n:
		_parts.append(Vector4(randf_range(-40, 40), randf_range(-70, -10), randf_range(1.0, 2.6), randf_range(-6, 6)))


func _process(delta: float) -> void:
	if level.frozen:
		return
	age += delta
	if kind == "snare":
		for e in level.enemies:
			if age > 0.3 and not e.dead and e.wpos.distance_to(wpos) < 0.8:
				level.ring(wpos, radius, color)
				for other in level.enemies_within(wpos, radius):
					other.hurt(damage, "physical", wpos)
					other.stun(1.2)
				Audio.play("trap")
				queue_free()
				return
	if age >= life:
		if kind == "telegraph":
			level.ring(wpos, radius, Color(1.0, 0.5, 0.15))
			level.burst(wpos, Color(1.0, 0.45, 0.1), 16)
			level.shake(3.0)
			Audio.play("hit", 0.3)
			var p := level.player
			if not p.dead and p.blast_grace <= 0.0 and p.wpos.distance_to(wpos) <= radius + 0.15:
				p.blast_grace = 0.35
				p.hurt(damage, type, wpos, attacker_level)
		queue_free()
		return
	if kind == "ghost":
		modulate.a = 0.5 * (1.0 - age / life)
	queue_redraw()


func _draw() -> void:
	var t := age / life
	match kind:
		"slash":
			# A crescent that sweeps from the right side to the left, thick at its head.
			var spread := damage
			var head := dir.angle() + spread - minf(1.0, t * 1.7) * spread * 2.0
			var tail := dir.angle() + spread - clampf(t * 1.7 - 0.6, 0.0, 1.0) * spread * 2.0
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 11:
				var f := i / 10.0
				var a := lerpf(tail, head, f)
				var lift := Vector2(0, -20)
				outer.append(Iso.to_screen(Vector2.from_angle(a) * radius) + lift)
				inner.append(Iso.to_screen(Vector2.from_angle(a) * radius * (1.0 - 0.34 * f)) + lift)
			if absf(head - tail) > 0.05:
				for i in 10:
					var c := Color(color, (1.0 - t) * 0.75 * (i + 1) / 10.0)
					draw_primitive([outer[i], outer[i + 1], inner[i + 1]], [c, c, c], [])
					draw_primitive([outer[i], inner[i + 1], inner[i]], [c, c, c], [])
				draw_polyline(outer, Color(1, 1, 1, 1.0 - t), 1.0)
		"spark":
			var mid := Vector2(0, -24)
			for i in 6:
				var ray := Vector2.from_angle(i * TAU / 6.0 + 0.4) * radius
				draw_line(mid + ray * (3.0 + 8.0 * t), mid + ray * (8.0 + 9.0 * t), Color(color, 1.0 - t), 2.0 if i % 2 == 0 else 1.0)
			draw_circle(mid, 3.0 * radius * (1.0 - t), Color(1, 1, 1, 1.0 - t))
		"motes":
			for i in 10:
				var f := fmod(t + i * 0.1, 1.0)
				var at := Vector2(sin(i * 1.9) * 16.0, -4.0 - f * 46.0)
				var fade := (1.0 - f * 0.7) * (1.0 - t * 0.5)
				var arm := 3.0 + (i % 2)
				draw_line(at - Vector2(0, arm), at + Vector2(0, arm), Color(color, fade), 2.0)
				draw_line(at - Vector2(arm, 0), at + Vector2(arm, 0), Color(color, fade), 2.0)
				draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, fade))
		"gather":
			var mid := Vector2(0, -30)
			for i in 9:
				var far := 20.0 * (1.0 - t) + 2.0
				draw_rect(Rect2(mid + Vector2.from_angle(i * TAU / 9.0 + age * 7.0) * Vector2(far, far * 0.7) - Vector2.ONE, Vector2(2, 2)), Color(color, 0.4 + 0.6 * t))
		"burst":
			for p in _parts:
				var pos := Vector2(p.w + p.x * age, -20 + p.y * age + 90.0 * age * age)
				var c := color
				c.a = 1.0 - t
				draw_rect(Rect2(pos, Vector2(p.z, p.z)), c)
		"ring":
			var c := color
			c.a = 1.0 - t
			_ellipse(radius * (0.3 + 0.7 * t), c, false)
		"telegraph":
			_ellipse(radius, Color(1.0, 0.25, 0.05, 0.20), true)
			_ellipse(radius * t, Color(1.0, 0.4, 0.1, 0.32), true)
			_ellipse(radius, Color(1.0, 0.75, 0.2, 0.9), false)
		"snare":
			_ellipse(0.35, Color(color, 0.8), false)
			for i in 6:
				var a := TAU * i / 6.0
				draw_rect(Rect2(Vector2(cos(a) * 11, sin(a) * 5.5), Vector2(2, 2)), color)
		"text":
			var c := color
			c.a = clampf(2.0 - t * 2.0, 0.0, 1.0)
			var font: Font = UI.body_font
			var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var at := Vector2(-size.x / 2.0, -52 - age * 22.0)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, c.a))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)


func _ellipse(r: float, c: Color, filled: bool) -> void:
	if r <= 0.05:
		return
	var pts := PackedVector2Array()
	for i in 37:
		pts.append(Iso.to_screen(Vector2.from_angle(TAU * i / 36.0) * r))
	if filled:
		pts.remove_at(36)
		draw_colored_polygon(pts, c)
	else:
		draw_polyline(pts, c, 2.0)
