class_name BossPaladin
extends Boss
## The Headless Paladin: a charge along a marked lane, a great cleave, and rings
## of failing consecration.

var _charge_delay := -1.0
var _charge_to := Vector2.ZERO
var _charging := 0.0


func lines() -> Array[String]:
	return ["A voice from somewhere else in the castle: \"The chair is kept. Stand back from the chair.\"",
			"\"My lord has not released me!\"", "\"Where is he? WHERE IS MY KING?\""]


func enter_phase() -> void:
	summon("black_knight", phase - 1)
	level.shake(5.0)


func tick_boss(delta: float) -> void:
	if _charge_delay >= 0.0:
		_charge_delay -= delta
		state = State.RECOVER
		_timer = 0.3
		if _charge_delay < 0.0:
			_charging = 0.5
	if _charging > 0.0:
		_charging -= delta
		var to := _charge_to - wpos
		if to.length() > 0.2:
			face(to)
			walk(to.normalized() * minf(12.0 * delta, to.length()))
			rig.play("walk", 0.0, true)
		if _charging <= 0.0:  # the rush ends in a blow
			strike_pose()


func special() -> void:
	var p := level.player
	var dir := (p.wpos - wpos).normalized()
	var choice := randi() % (2 if phase == 1 else 3)
	if choice == 0:  # charge: the lane lights up, then he runs it
		var reach := minf(wpos.distance_to(p.wpos) + 1.5, 8.0)
		for i in range(1, int(reach / 1.2) + 1):
			level.telegraph(wpos + dir * i * 1.2, 0.9, 0.9, dmg(1.2), "physical", mlevel)
		_charge_to = wpos + dir * reach
		_charge_delay = 0.9
	elif choice == 1:  # cleave
		level.telegraph(wpos + dir * 1.8, 1.9, 0.85, dmg(1.5), "physical", mlevel)
		swing_in(0.85)
	else:  # consecration gone wrong: a ring with a safe centre
		for i in 10:
			level.telegraph(wpos + Vector2.from_angle(TAU * i / 10.0) * 3.2, 1.1, 1.2, dmg(1.1), "shadow", mlevel)
		if phase == 3:
			level.telegraph(p.wpos, 1.3, 1.0, dmg(1.0), "shadow", mlevel)
