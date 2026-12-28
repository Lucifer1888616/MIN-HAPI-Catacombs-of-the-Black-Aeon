class_name Projectile
extends Node2D

var level: Level
var wpos := Vector2.ZERO
var velocity := Vector2.ZERO
var damage := 1.0
var type := "physical"
var hostile := false
var color := Color.WHITE
var crit := false
var attacker_level := 1
var life := 1.6


func _process(delta: float) -> void:
	if level.frozen:
		return
	life -= delta
	var steps := maxi(1, ceili(velocity.length() * delta / 0.25))
	for i in steps:
		wpos += velocity * delta / steps
		if life <= 0.0 or level.blocks_shot(wpos):
			level.burst(wpos, color, 4)
			queue_free()
			return
		if hostile:
			if not level.player.dead and level.player.wpos.distance_to(wpos) < 0.45:
				level.player.hurt(damage, type, wpos - velocity, attacker_level)
				queue_free()
				return
		else:
			for e in level.enemies:
				if not e.dead and e.wpos.distance_to(wpos) < e.radius + 0.2:
					e.hurt(damage, type, wpos - velocity, crit)
					queue_free()
					return
	position = Iso.to_screen(wpos)
	queue_redraw()


func _draw() -> void:
	var back := -Iso.to_screen(velocity).normalized()
	var up := Vector2(0, -22)
	if type == "physical":  # an arrow, not a mote of light
		draw_line(up, up + back * 13.0, Color(0.55, 0.38, 0.2), 1.0)
		draw_colored_polygon(PackedVector2Array([up - back * 4.0, up + back.orthogonal() * 2.0, up - back.orthogonal() * 2.0]), Color(0.85, 0.88, 0.95))
		for side: float in [-1.0, 1.0]:
			draw_line(up + back * 13.0, up + back * 16.0 + back.orthogonal() * 3.0 * side, color, 1.0)
		return
	for i in 4:
		var c := color
		c.a = 1.0 - i * 0.22
		draw_circle(up + back * i * 4.0, 3.0 - i * 0.5, c)
	draw_circle(up, 1.2, Color.WHITE)
