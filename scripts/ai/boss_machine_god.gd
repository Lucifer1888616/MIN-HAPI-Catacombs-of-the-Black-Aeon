class_name BossMachineGod
extends Boss
## The Machine God barely moves. It works the whole floor: marching rows, a
## piston grid, and a spiral from the core.

var _spiral := 0
var _spiral_timer := 0.0


func lines() -> Array[String]:
	return ["THERE IS NO OTHER WAY FOR THINGS TO BE.", "ADDITIONAL CHOIR ENGAGED.", "THERE IS NO OTHER WAY. THERE IS NO OTHER WAY."]


func enter_phase() -> void:
	summon("gear_drone", phase)
	level.shake(6.0)


func _strike(p: Player) -> void:
	level.projectile(wpos, (p.wpos - wpos).normalized(), 6.5, dmg(0.7), "shadow", true, Color(1.0, 0.3, 0.5), false, mlevel)
	Audio.play("spell", 0.2)


func tick_boss(delta: float) -> void:
	_spiral_timer -= delta
	if _spiral > 0 and _spiral_timer <= 0.0:
		_spiral -= 1
		_spiral_timer = 0.09
		level.projectile(wpos, Vector2.from_angle(_spiral * 0.47), 4.2, dmg(0.5), "shadow", true, Color(1.0, 0.3, 0.5), false, mlevel)


func special() -> void:
	var p := level.player
	match randi() % 3:
		0:  # rows marching toward you
			var dir := (p.wpos - wpos).normalized()
			for row in range(1, 6):
				for k in range(-3, 4):
					if (k + row) % 4 != 0:  # one gap in each row
						level.telegraph(wpos + dir * row * 1.5 + dir.orthogonal() * k * 1.2, 0.6, 0.7 + row * 0.25, dmg(1.0), "physical", mlevel)
		1:  # pistons: every other square, then the rest
			var at := p.wpos
			for x in range(-2, 3):
				for y in range(-2, 3):
					var odd := (x + y) % 2 != 0
					level.telegraph(at + Vector2(x, y) * 1.4, 0.65, 1.8 if odd else 0.9, dmg(1.0), "physical", mlevel)
		2:
			_spiral = 24 + phase * 8
			Audio.play("spell")
