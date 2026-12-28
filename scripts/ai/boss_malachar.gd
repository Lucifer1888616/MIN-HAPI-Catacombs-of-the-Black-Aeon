class_name BossMalachar
extends Boss
## Archon Malachar: falling blocks of certainty, doubles of himself that only
## discernment or a blow can tell apart, and a floor with one safe place.


func lines() -> Array[String]:
	return ["\"Sit down. You are tired of not knowing. I can end that.\"", "\"Which of me do you believe in?\"",
			"\"THERE IS NO OUTSIDE.\""]


func enter_phase() -> void:
	_doubles(phase)
	summon("cube_guard", phase - 1)


func _doubles(n: int) -> void:
	for i in n:
		for attempt in 12:
			var at := level.player.wpos + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 5.0)
			if level.is_clear(at, 0.55):
				level.spawn_phantom("malachar", at)
				break


func _strike(p: Player) -> void:
	level.projectile(wpos, (p.wpos - wpos).normalized(), 6.0, dmg(0.7), "shadow", true, Color(0.9, 0.2, 0.55), false, mlevel)
	Audio.play("spell", 0.2)


func special() -> void:
	var p := level.player
	match randi() % (3 if phase < 3 else 4):
		0:  # blocks fall in a square around you, one after another
			for x in range(-1, 2):
				for y in range(-1, 2):
					level.telegraph(p.wpos + Vector2(x, y) * 1.6, 0.8, 0.9 + absi(x + y) * 0.35, dmg(1.1), "shadow", mlevel)
		1:  # a slow ring of shards
			for i in 8 + phase * 2:
				level.projectile(wpos, Vector2.from_angle(TAU * i / (8.0 + phase * 2)), 3.8, dmg(0.6), "shadow", true, Color(0.9, 0.2, 0.55), false, mlevel)
			Audio.play("spell")
		2:  # he changes places with a doubt
			var at := p.wpos + Vector2.from_angle(randf() * TAU) * 4.5
			if level.is_clear(at, 0.55):
				level.burst(wpos, Color(0.9, 0.2, 0.55), 14)
				blink(at)
				_doubles(1)
		3:  # everything falls except where he says
			var safe := p.wpos + Vector2.from_angle(randf() * TAU) * 2.4
			level.ring(safe, 1.0, Color(0.5, 1.0, 0.8))
			for x in range(-3, 4):
				for y in range(-3, 4):
					var at := p.wpos + Vector2(x, y) * 1.5
					if at.distance_to(safe) > 1.6:
						level.telegraph(at, 0.85, 1.8, dmg(1.3), "shadow", mlevel)
