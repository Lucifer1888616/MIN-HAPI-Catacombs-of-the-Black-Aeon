class_name BossAbbot
extends Boss
## The Abbot of Ashes: censers, ash pillars, and a burning floor at the last.

var _hazard := 4.0


func lines() -> Array[String]:
	return ["\"Who opens my chapter house? The hours are not finished!\"", "\"Rise, brothers. Sing with me.\"",
			"\"Burn it all. Burn what remembers!\""]


func enter_phase() -> void:
	summon("skeleton", 3 if phase == 2 else 2)
	if phase == 3:
		level.shake(6.0)


func tick_boss(delta: float) -> void:
	if phase < 3:
		return
	_hazard -= delta
	if _hazard <= 0.0:
		_hazard = 1.1
		var at := level.player.wpos + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))
		level.telegraph(at, 1.1, 1.1, dmg(0.8), "fire", mlevel)


func special() -> void:
	var p := level.player
	match randi() % 3:
		0:  # ash pillar under the Pilgrim
			level.telegraph(p.wpos, 1.7, 1.0, dmg(1.4), "fire", mlevel)
		1:  # ring of censers around the Abbot
			level.telegraph(wpos, 2.8, 1.1, dmg(1.2), "fire", mlevel)
		2:  # fan of embers
			var dir := (p.wpos - wpos).normalized()
			var n := 3 + phase * 2
			for i in n:
				level.projectile(wpos, dir.rotated((i - (n - 1) / 2.0) * 0.22), 5.0, dmg(0.7), "fire", true, Color(1.0, 0.5, 0.1), false, mlevel)
			Audio.play("spell")
