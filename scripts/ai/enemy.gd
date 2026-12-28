class_name Enemy
extends Actor
## Finite-state monster AI.

enum State { DORMANT, IDLE, CHASE, WINDUP, RECOVER, STUNNED, DEAD }

var def: EnemyDef
var eid := ""
var elite := ""
## Set when this creature answers to one of the five Wardens.
var warden := ""
var _name_plate: Label
var illusion := false
## A boss's double looks almost real.
var convincing := false
## Pilgrimage mode: restless, but harms no one who leaves it alone.
var peaceful := false
var state: State = State.IDLE
var hp := 10.0
var max_hp := 10.0
var damage_scale := 1.0
var mlevel := 1
var _timer := 0.0
var _path := PackedVector2Array()
var _repath := 0.0
var _weak := 0.0
var _home := Vector2.ZERO
var _strafe := 1.0


func setup(p_level: Level, id: String, p_eid: String, depth: int, p_elite: String = "") -> void:
	level = p_level
	def = Db.enemy(id)
	eid = p_eid
	elite = p_elite
	mlevel = maxi(1, depth * 2 - 1)
	var diff := CombatMath.difficulty_scale(Game.difficulty)
	# Past Act II monsters grow a little more slowly, or deep fights drag.
	var steps := depth - 1.0 if depth <= 9 else 8.0 + (mini(depth, 15) - 9) * 0.9 + maxi(0, depth - 15) * 0.4
	max_hp = def.hp * float(diff.hp) * (1.0 + 0.22 * steps)
	damage_scale = float(diff.damage) * (1.0 + 0.14 * steps)
	if Game.ng_plus > 0:
		# A finished Pilgrim would walk over early monsters however they were
		# multiplied, so on the road again everything is at least as strong as
		# the things met at its end, and each further return adds to that.
		var again := 1.0 + 0.5 * (Game.ng_plus - 1)
		var boss := def.behavior == "boss"
		max_hp = maxf(max_hp * 1.5, (9000.0 if boss else 900.0) * float(diff.hp)) * again
		damage_scale = maxf(damage_scale * 1.3, 190.0 * float(diff.damage) / def.dmg_max) * again
		mlevel = maxi(mlevel, 60)
	if Game.mode == Game.Mode.PILGRIMAGE:
		max_hp *= 0.6
		damage_scale *= 0.4 if def.behavior != "boss" else 0.5
		peaceful = def.behavior != "boss"
	if elite != "":
		max_hp *= 2.4
		damage_scale *= 1.3
		scale = Vector2(1.15, 1.15)
	hp = max_hp
	if def.frame == 128:
		rig.set_layers(["res://assets/enemies/%s.png" % def.sheet], 128, Vector2(64, 108))
		radius = 0.55
	else:
		rig.set_layers(["res://assets/enemies/%s.png" % def.sheet])
	rig.modulate = base_modulate()
	rig.direction = randi() % 8
	state = State.DORMANT if def.behavior == "ambush" else State.IDLE
	_strafe = 1.0 if randf() < 0.5 else -1.0


func base_modulate() -> Color:
	if state == State.DORMANT:
		return Color(0.62, 0.62, 0.68)
	if illusion:
		return Color(0.94, 0.92, 1.04, 0.93) if convincing else Color(0.8, 0.7, 1.2, 0.72)
	if def.behavior == "phase":
		return Color(1, 1, 1, 0.82)
	if elite != "":
		return Color(1.35, 1.05, 0.65)
	return Color.WHITE


func appoint(title: String, strength: float) -> void:
	warden = title
	if elite == "":
		damage_scale *= 1.2
		scale = Vector2(1.22, 1.22)
	else:
		max_hp /= 2.4
	elite = "Warden"
	max_hp *= strength
	hp = max_hp
	rig.modulate = base_modulate()
	# A Warden is named where it stands; a tint alone is lost on a dark body.
	_name_plate = UI.label(title, Color(1.0, 0.45, 0.6), 8)
	_name_plate.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.05))
	_name_plate.add_theme_constant_override("outline_size", 3)
	_name_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_plate.custom_minimum_size.x = 80
	_name_plate.position = Vector2(-40, -68)
	add_child(_name_plate)


func display_name() -> String:
	if warden != "":
		return "%s, Warden (%s)" % [warden, def.name]
	return def.name if elite == "" else "%s %s" % [elite, def.name]


func place(w: Vector2) -> void:
	super(w)
	_home = w


func status() -> PackedStringArray:
	var out: PackedStringArray = []
	if dead:
		return out
	if state == State.STUNNED:
		out.append("stun")
	if _weak > 0.0:
		out.append("weak")
	return out


## Gone from here and arrived there, with something left to see at both ends.
func blink(to: Vector2) -> void:
	level.afterimage(self)
	place(to)
	appear()


func stun(t: float) -> void:
	if state == State.DEAD or def.behavior == "boss":
		return
	state = State.STUNNED
	_timer = t
	rig.play("hit", 0.0, true)


func weaken(t: float) -> void:
	_weak = t


func hurt(raw: float, type: String, from: Vector2, crit: bool = false) -> void:
	if dead:
		return
	if illusion:
		level.dispel(self)
		return
	var armor := float(def.armor) * (0.4 if _weak > 0.0 else 1.0)
	var dmg := CombatMath.final_damage(raw * (1.25 if _weak > 0.0 else 1.0), type, armor, float(def.resist.get(type, 0.0)), Game.character.level)
	if dmg <= 0:
		level.floating(position, "immune", Color(0.7, 0.7, 0.75))
		return
	hp -= dmg
	flash()
	if def.behavior != "boss":
		shove(wpos - from, 8.0 if crit else 5.0)
	else:
		shove(wpos - from, 2.0)
	Audio.play("hit", 0.15)
	level.floating(position, str(dmg) + ("!" if crit else ""), Color(1.0, 0.9, 0.4) if crit else Color(0.95, 0.95, 0.95))
	level.burst(wpos, Color(0.55, 0.05, 0.08) if def.sheet != "shade" else Color(0.4, 0.2, 0.7), 4)
	if state in [State.DORMANT, State.IDLE]:
		wake()
	# A flinch, unless it is committed to a blow (the recoil shows then).
	if hp > 0.0 and def.behavior != "boss" and state != State.WINDUP and not rig.busy():
		rig.play("hit", 0.2, true)
	if hp <= 0.0:
		die()
	elif crit and elite == "" and def.behavior != "boss":
		stun(0.35)


func wake() -> void:
	var was_stone := state == State.DORMANT
	if was_stone:
		Audio.play("roar", 0.3)
		level.burst(wpos, Color(0.5, 0.5, 0.55), 12)
	state = State.CHASE
	if was_stone:  # it stretches before it comes
		rig.play("cast", 0.45, true)
		state = State.RECOVER
		_timer = 0.4
	rig.modulate = base_modulate()


func die() -> void:
	dead = true
	state = State.DEAD
	if _name_plate != null:
		_name_plate.visible = false
	rig.play("death", 0.7, true)
	z_index = -1
	Audio.play("die", 0.25)
	level.enemy_died(self)


func _process(delta: float) -> void:
	tick_visual(delta)
	if dead or level.frozen:
		return
	var p := level.player
	_weak = maxf(0.0, _weak - delta)
	var d := wpos.distance_to(p.wpos)
	match state:
		State.DORMANT:
			if d < def.aggro and not peaceful:
				wake()
			else:
				rig.play("idle")
		State.IDLE:
			rig.play("idle")
			if not peaceful and not p.dead and d < def.aggro and level.line_clear(wpos, p.wpos):
				wake()
		State.CHASE:
			_chase(delta, p, d)
		State.WINDUP:
			_timer -= delta
			if _timer <= 0.0:
				_strike(p)
				state = State.RECOVER
				_timer = def.attack_time * 0.55
		State.RECOVER, State.STUNNED:
			_timer -= delta
			if _timer <= 0.0:
				state = State.CHASE


func _chase(delta: float, p: Player, d: float) -> void:
	if p.dead or d > def.aggro * 2.6:
		state = State.IDLE
		return
	var sees := level.line_clear(wpos, p.wpos)
	var ranged := def.behavior == "ranged"
	if d <= def.attack_range and sees:
		if ranged and d < 2.6:
			# Back away from melee, strafing when cornered.
			var away := (wpos - p.wpos).normalized()
			if walk(away * def.speed * delta) < 0.001:
				walk(away.orthogonal() * _strafe * def.speed * delta)
			else:
				face(p.wpos - wpos)
				rig.play("walk")
				return
		face(p.wpos - wpos)
		state = State.WINDUP
		_timer = def.attack_time * 0.45
		rig.play("cast" if ranged else "attack", def.attack_time * 0.9, true)
		if ranged:
			level.gather(wpos, Color(1.0, 0.45, 0.15))
		return
	_repath -= delta
	if sees and d < 3.0:
		_path = PackedVector2Array([p.wpos])
	elif _repath <= 0.0:
		_repath = 0.4 + randf() * 0.3
		_path = level.find_path(wpos, p.wpos)
	if _path.is_empty():
		rig.play("idle")
		return
	var to := _path[0] - wpos
	if to.length() < 0.15:
		_path.remove_at(0)
		return
	var dir := to.normalized()
	for other in level.enemies:
		if other != self and not other.dead and other.wpos.distance_squared_to(wpos) < 0.36:
			dir += (wpos - other.wpos).normalized() * 0.7
	face(dir)
	walk(dir.normalized() * def.speed * delta)
	rig.play("walk")


func _strike(p: Player) -> void:
	if illusion:
		return
	var raw := randf_range(def.dmg_min, def.dmg_max) * damage_scale
	if def.behavior == "ranged":
		level.projectile(wpos, (p.wpos - wpos).normalized(), 6.0, raw, def.damage_type, true, Color(1.0, 0.45, 0.15), false, mlevel)
		Audio.play("spell", 0.2)
		return
	var toward := (p.wpos - wpos).normalized()
	shove(toward, 7.0)
	level.slash(wpos, toward, def.attack_range, 0.9, Color(1.0, 0.55, 0.4))
	if wpos.distance_to(p.wpos) <= def.attack_range + 0.35:
		p.hurt(raw, def.damage_type, wpos, mlevel)
	else:
		Audio.play("swing")
