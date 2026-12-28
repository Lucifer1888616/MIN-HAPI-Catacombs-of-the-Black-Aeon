class_name BossInquisitor
extends Boss
## The Crimson Inquisitor: lines of pyre-fire, accusations that follow you, and
## she will not stand where you can easily reach her.


func lines() -> Array[String]:
	return ["\"State your name. State what you doubt.\"", "\"The witnesses will now be heard.\"",
			"\"There is only one answer. SAY IT.\""]


func enter_phase() -> void:
	summon("zealot", phase)


func _strike(p: Player) -> void:
	level.projectile(wpos, (p.wpos - wpos).normalized(), 6.5, dmg(0.7), "fire", true, Color(1.0, 0.3, 0.2), false, mlevel)
	Audio.play("spell", 0.2)


func special() -> void:
	var p := level.player
	match randi() % 3:
		0:  # a cross of pyres through where you stand
			for i in range(-3, 4):
				level.telegraph(p.wpos + Vector2(i * 1.1, 0), 0.75, 1.1, dmg(1.3), "fire", mlevel)
				if i != 0:
					level.telegraph(p.wpos + Vector2(0, i * 1.1), 0.75, 1.1, dmg(1.3), "fire", mlevel)
		1:  # three accusations, one after another
			for i in 3:
				level.telegraph(p.wpos, 1.2, 0.8 + i * 0.45, dmg(0.8), "shadow", mlevel)
		2:  # she withdraws to the far side of you
			if wpos.distance_to(p.wpos) < 3.5:
				for i in 12:
					var at := p.wpos + Vector2.from_angle(randf() * TAU) * randf_range(4.0, 6.0)
					if level.is_clear(at, 0.5) and level.line_clear(at, p.wpos):
						level.burst(wpos, Color(0.9, 0.2, 0.2), 14)
						place(at)
						level.burst(wpos, Color(0.9, 0.2, 0.2), 14)
						break
			else:
				for i in 2 + phase:
					level.projectile(wpos, (p.wpos - wpos).normalized().rotated((i - (1 + phase) / 2.0) * 0.3), 5.5, dmg(0.7), "fire", true, Color(1.0, 0.3, 0.2), false, mlevel)
