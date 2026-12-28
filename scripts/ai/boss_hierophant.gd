class_name BossHierophant
extends Boss
## The Martian Hierophant draws sigils: spokes of red fire that turn, rings, and
## slow embers that fill the sanctum.


func lines() -> Array[String]:
	return ["\"Softly. The dead are being still.\"", "\"Brothers of the red world, attend.\"", "\"BE STILL. BE STILL. BE STILL.\""]


func enter_phase() -> void:
	summon("martian_priest", phase - 1)


func _strike(p: Player) -> void:
	level.projectile(wpos, (p.wpos - wpos).normalized(), 6.0, dmg(0.7), "fire", true, Color(1.0, 0.4, 0.2), false, mlevel)
	Audio.play("spell", 0.2)


func special() -> void:
	var p := level.player
	match randi() % 3:
		0:  # turning sigil: five spokes, each a beat behind the last
			var start := (p.wpos - wpos).angle()
			for spoke in 5:
				for k in range(1, 5):
					level.telegraph(wpos + Vector2.from_angle(start + TAU * spoke / 5.0) * k * 1.3, 0.65, 0.9 + spoke * 0.22, dmg(1.0), "fire", mlevel)
		1:  # twin rings closing on you
			for i in 8:
				level.telegraph(p.wpos + Vector2.from_angle(TAU * i / 8.0) * 2.2, 0.85, 0.9, dmg(1.0), "fire", mlevel)
			level.telegraph(p.wpos, 1.2, 1.7, dmg(1.2), "shadow", mlevel)
		2:  # embers
			for i in 10 + phase * 2:
				level.projectile(wpos, Vector2.from_angle(TAU * i / (10.0 + phase * 2) + randf()), 3.4, dmg(0.6), "fire", true, Color(1.0, 0.45, 0.15), false, mlevel)
			Audio.play("spell")
