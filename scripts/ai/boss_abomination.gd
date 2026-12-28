class_name BossAbomination
extends Boss
## Seven limbs that do not agree: they strike round it one after another, and it
## throws its weight where you stand.


func lines() -> Array[String]:
	return ["Something in the cradle wakes and tries to stand on the wrong number of legs.", "It cries out in three voices.",
			"It flails at everything, itself included."]


func enter_phase() -> void:
	summon("hatchling", phase)


func special() -> void:
	var p := level.player
	match randi() % 3:
		0:  # seven limbs, one after another
			var start := randf() * TAU
			swing_in(0.9)
			for i in 7:
				level.telegraph(wpos + Vector2.from_angle(start + TAU * i / 7.0) * 2.4, 1.0, 0.8 + i * 0.12, dmg(1.1), "physical", mlevel)
		1:  # weight
			level.telegraph(p.wpos, 1.9, 1.1, dmg(1.4), "physical", mlevel)
			swing_in(1.1)
		2:  # vat fluid
			var dir := (p.wpos - wpos).normalized()
			for i in 3 + phase:
				level.projectile(wpos, dir.rotated((i - (2 + phase) / 2.0) * 0.28), 4.5, dmg(0.6), "poison", true, Color(0.5, 0.9, 0.3), false, mlevel)
			Audio.play("spell")
