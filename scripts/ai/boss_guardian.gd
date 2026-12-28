class_name BossGuardian
extends Boss
## The Architect's Guardian moves as the builders do: it is never where it was,
## and it rules straight lines across the room.


func lines() -> Array[String]:
	return ["(No words. A measurement is taken of you.)", "(Additional hands are called to the work.)", "(It has concluded that you will not stop.)"]


func enter_phase() -> void:
	summon("mantid", phase - 1)


func special() -> void:
	var p := level.player
	match randi() % 3:
		0:  # ruled lines: a grid with you at a crossing
			var turn := 0.0 if randf() < 0.5 else PI / 4
			for arm in 4:
				for k in range(0 if arm == 0 else 1, 5):
					level.telegraph(p.wpos + Vector2.from_angle(turn + arm * PI / 2) * k * 1.15, 0.7, 0.95, dmg(1.2), "sacred", mlevel)
		1:  # step through, and strike where it arrives
			var at := p.wpos - p.facing * 1.6
			if level.is_clear(at, 0.55):
				level.burst(wpos, Color(0.5, 1.0, 0.9), 18)
				blink(at)
				swing_in(0.9)
				level.burst(wpos, Color(0.5, 1.0, 0.9), 18)
				level.telegraph(wpos, 2.3, 0.9, dmg(1.3), "physical", mlevel)
		2:  # fan of blades
			var dir := (p.wpos - wpos).normalized()
			for i in 5 + phase * 2:
				level.projectile(wpos, dir.rotated((i - (4 + phase * 2) / 2.0) * 0.2), 6.0, dmg(0.6), "sacred", true, Color(0.5, 1.0, 0.9), false, mlevel)
			Audio.play("arrow")
