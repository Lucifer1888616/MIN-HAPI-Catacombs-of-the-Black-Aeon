class_name BossRegent
extends Boss
## The Regent of the Black Cube uses what the road has taught you to read: ruled
## lines, falling blocks and doubles, then a floor with one place left to stand.

var _spiral := 0
var _spiral_timer := 0.0


func lines() -> Array[String]:
	return ["\"I am that which maintains the heavens.\"", "\"Submission is the only rational response to the uncertainty of existence.\"",
			"\"Unauthorized authority will be extinguished.\""]


## The sixth face is Perpetuity: it will not stay down quietly.
func die() -> void:
	level.floating(position + Vector2(0, -50), "PERPETUITY", Color(1.0, 0.3, 0.5))
	super()


func enter_phase() -> void:
	_doubles(phase - 1)
	summon("archon", phase - 1)
	level.shake(6.0)


func _doubles(n: int) -> void:
	for i in n:
		for attempt in 12:
			var at := level.player.wpos + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 5.0)
			if level.is_clear(at, 0.55):
				level.spawn_phantom("regent", at)
				break


func _strike(p: Player) -> void:
	level.projectile(wpos, (p.wpos - wpos).normalized(), 6.5, dmg(0.7), "shadow", true, Color(0.95, 0.2, 0.5), false, mlevel)
	Audio.play("spell", 0.2)


func tick_boss(delta: float) -> void:
	_spiral_timer -= delta
	if _spiral > 0 and _spiral_timer <= 0.0:
		_spiral -= 1
		_spiral_timer = 0.1
		level.projectile(wpos, Vector2.from_angle(_spiral * 0.53), 4.0, dmg(0.45), "shadow", true, Color(0.95, 0.2, 0.5), false, mlevel)


const FACES: Array[String] = ["AUTHORITY", "HIERARCHY", "CONQUEST", "ASSIMILATION", "SACRIFICE"]


func special() -> void:
	var p := level.player
	var dir := (p.wpos - wpos).normalized()
	var face_index := randi() % (4 if phase < 3 else 5)
	level.floating(position + Vector2(0, -50), FACES[face_index], Color(1.0, 0.3, 0.5))
	match face_index:
		0:  # a ruled cross
			for arm in 4:
				for k in range(0 if arm == 0 else 1, 4):
					level.telegraph(p.wpos + Vector2.from_angle(arm * PI / 2 + PI / 4) * k * 1.2, 0.75, 1.0, dmg(1.1), "shadow", mlevel)
		1:  # decree: a lane straight at you
			for i in range(1, 8):
				level.telegraph(wpos + dir * i * 1.1, 0.85, 0.7 + i * 0.06, dmg(1.2), "shadow", mlevel)
		2:  # falling stone
			for i in 4 + phase:
				level.telegraph(p.wpos + Vector2(randf_range(-2.8, 2.8), randf_range(-2.8, 2.8)) * float(i > 0), 0.9, 1.0 + i * 0.1, dmg(1.0), "physical", mlevel)
		3:
			_spiral = 20 + phase * 8
			Audio.play("spell")
		4:  # nowhere but here
			var safe := p.wpos + Vector2.from_angle(randf() * TAU) * 2.4
			level.ring(safe, 1.0, Color(0.5, 1.0, 0.8))
			for x in range(-3, 4):
				for y in range(-3, 4):
					var at := p.wpos + Vector2(x, y) * 1.5
					if at.distance_to(safe) > 1.6:
						level.telegraph(at, 0.85, 1.8, dmg(1.2), "shadow", mlevel)
