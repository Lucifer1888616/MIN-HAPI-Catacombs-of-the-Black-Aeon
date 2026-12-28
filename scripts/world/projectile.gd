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
	for i in 4:
		var c := color
		c.a = 1.0 - i * 0.22
		draw_circle(up + back * i * 4.0, 3.0 - i * 0.5, c)
	draw_circle(up, 1.2, Color.WHITE)
