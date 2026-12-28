class_name Ally
extends Actor
## A liberated spirit summoned by the Necromancer. It cannot be harmed and fades in time.

var damage := 8.0
var life := 20.0
var _cd := 0.0
## Seconds until the swing in progress connects, and whom it was aimed at.
var _strike_in := -1.0
var _struck: Enemy


func setup(p_level: Level, p_damage: float, p_life: float) -> void:
	level = p_level
	damage = p_damage
	life = p_life
	rig.set_layers(["res://assets/enemies/shade.png"])
	rig.modulate = Color(1.6, 2.2, 1.6, 0.6)


func base_modulate() -> Color:
	return Color(1.6, 2.2, 1.6, 0.6)


func _process(delta: float) -> void:
	tick_visual(delta)
	if level.frozen:
		return
	life -= delta
	_cd -= delta
	if life <= 0.0:
		level.burst(wpos, Color(0.7, 1.0, 0.8), 10)
		queue_free()
		return
	if _strike_in >= 0.0:
		_strike_in -= delta
		if _strike_in < 0.0 and is_instance_valid(_struck) and not _struck.dead:
			level.slash(wpos, (_struck.wpos - wpos).normalized(), 1.2, 0.9, Color(0.7, 1.0, 0.8))
			level.spark(_struck.wpos, false)
			_struck.hurt(damage, "sacred", wpos)
	var foe := level.nearest_enemy(wpos, 6.0)
	var goal: Vector2 = foe.wpos if foe != null else level.player.wpos
	var d := wpos.distance_to(goal)
	if foe != null and d < 1.3:
		face(goal - wpos)
		if _cd <= 0.0:
			_cd = 1.0
			rig.play("attack", 0.6, true)
			_struck = foe
			_strike_in = 0.6 * SpriteRig.IMPACT
	elif d > 1.4:
		face(goal - wpos)
		# Spirits pass through walls.
		place(wpos + (goal - wpos).normalized() * 3.2 * delta)
		rig.play("walk")
	else:
		rig.play("idle")
