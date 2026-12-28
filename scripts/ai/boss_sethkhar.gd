class_name BossSethKhar
extends Boss
## Commander Seth-Khar fights like a soldier: sweeps, a rush down a lane, and
## volleys from the gallery as his guard closes in.

var _charge_delay := -1.0
var _charge_to := Vector2.ZERO
var _charging := 0.0


func lines() -> Array[String]:
	return ["\"Halt. This is a military post. State your authority.\"", "\"Guard! To me!\"", "\"I will not be the one who abandoned it!\""]


func enter_phase() -> void:
	summon("brood_guard", phase - 1)
	level.shake(4.0)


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
			walk(to.normalized() * minf(13.0 * delta, to.length()))
			rig.play("walk", 0.0, true)
		if _charging <= 0.0:  # the rush ends in a blow
			strike_pose()


func special() -> void:
	var p := level.player
	var dir := (p.wpos - wpos).normalized()
	match randi() % 3:
		0:  # glaive sweep, left to right
			swing_in(1.0)
			for i in range(-3, 4):
				level.telegraph(wpos + dir.rotated(i * 0.4) * 2.4, 0.8, 0.8 + (i + 3) * 0.07, dmg(1.2), "physical", mlevel)
		1:  # rush
			var reach := minf(wpos.distance_to(p.wpos) + 1.5, 8.0)
			for i in range(1, int(reach / 1.2) + 1):
				level.telegraph(wpos + dir * i * 1.2, 0.9, 0.85, dmg(1.2), "physical", mlevel)
			_charge_to = wpos + dir * reach
			_charge_delay = 0.85
		2:  # gallery volley
			for i in 3 + phase * 2:
				level.telegraph(p.wpos + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5)) * float(i > 0), 0.85, 1.0 + i * 0.08, dmg(0.8), "physical", mlevel)
