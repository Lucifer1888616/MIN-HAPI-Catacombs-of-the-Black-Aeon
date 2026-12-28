class_name BossSerpent
extends Boss
## The Serpent of the Frozen Temple: frost breath that widens as it travels, a
## coil slam, and a dive under the floor. The ground falls as ice at the last.

var _burrow := -1.0
var _surface := Vector2.ZERO
var _hail := 3.0


func lines() -> Array[String]:
	return ["The temple floor cracks. Something vast and in pain lifts its head.", "The Serpent screams and clutches at its own crest.",
			"Ice falls from the vault. It no longer knows where it is."]


func enter_phase() -> void:
	summon("rime_wolf", phase - 1)
	level.shake(6.0)


func hurt(raw: float, type: String, from: Vector2, crit: bool = false) -> void:
	if _burrow < 0.0:
		super(raw, type, from, crit)


func tick_boss(delta: float) -> void:
	if _burrow >= 0.0:
		_burrow -= delta
		state = State.RECOVER
		_timer = 0.4
		if _burrow < 0.0:
			place(_surface)
			visible = true
			rig.scale = Vector2(1.0, 0.15)
			create_tween().tween_property(rig, "scale", Vector2.ONE, 0.25)
			strike_pose()
			level.burst(wpos, Color(0.8, 0.95, 1.0), 24)
	if phase == 3:
		_hail -= delta
		if _hail <= 0.0:
			_hail = 1.0
			level.telegraph(level.player.wpos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), 1.0, 1.1, dmg(0.7), "frost", mlevel)


func special() -> void:
	var p := level.player
	var dir := (p.wpos - wpos).normalized()
	match randi() % 3:
		0:  # breath: rows that widen with distance
			for row in range(1, 6):
				var spread := row / 2
				for k in range(-spread, spread + 1):
					level.telegraph(wpos + dir * row * 1.25 + dir.orthogonal() * k * 1.0, 0.7, 0.7 + row * 0.1, dmg(1.1), "frost", mlevel)
		1:  # coil slam
			level.telegraph(wpos, 2.6, 1.2, dmg(1.1), "physical", mlevel)
			swing_in(1.2)
		2:  # dive, and surface where you are standing
			if level.is_clear(p.wpos, 0.55):
				_surface = p.wpos
				_burrow = 1.3
				rig.play("attack", 0.3, true)
				var dive := create_tween()
				dive.tween_property(rig, "scale", Vector2(1.0, 0.1), 0.3)
				dive.tween_callback(func() -> void: visible = _burrow < 0.0)
				level.burst(wpos, Color(0.8, 0.95, 1.0), 16)
				level.telegraph(_surface, 1.8, 1.3, dmg(1.3), "physical", mlevel)
