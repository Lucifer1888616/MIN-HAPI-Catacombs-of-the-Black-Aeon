class_name Player
extends Actor
## The Pilgrim: input, movement, attacks, skills and defence.

const TINTS: Array[Color] = [Color.WHITE, Color(1.0, 0.9, 0.8), Color(0.84, 0.9, 1.0), Color(0.9, 1.0, 0.86), Color(1.0, 0.86, 0.95)]

var character: CharacterState
var path := PackedVector2Array()
var target: Actor
var interact_target: Node
var busy := 0.0
var attack_cd := 0.0
var cooldowns: Dictionary = {}
var invulnerable := 0.0
var blocking := false
var barrier := 0.0
var barrier_time := 0.0
var poison_time := 0.0
var poison_dps := 0.0
var slow_time := 0.0
## After a floor blast, briefly ignore other blasts: overlapping circles are one hit.
var blast_grace := 0.0
var _impact := -1.0
var _impact_fn := Callable()
var _dodge_dir := Vector2.ZERO
var _dodge_time := 0.0
var _ghost_timer := 0.0
var _step := 0.0
var _hold_move := false
var _potion_cd := 0.0


func setup(p_level: Level, c: CharacterState) -> void:
	level = p_level
	character = c
	refresh_look()
	Game.changed.connect(refresh_look)


func refresh_look() -> void:
	var cd := character.class_def()
	var body := "body_" + cd.body_layer
	var head := "head_" + cd.head_layer
	var shield := ""
	var weapon := ""
	for slot: String in character.equipment:
		var it: ItemInstance = character.equipment[slot]
		var layer: String = it.def().layer
		if layer == "":
			continue
		if slot == "body":
			body = layer
		elif slot == "head":
			head = layer
		elif slot == "offhand":
			shield = layer
		elif slot == "weapon":
			weapon = layer
	var layers: PackedStringArray = ["res://assets/characters/%s.png" % body, "res://assets/characters/%s.png" % head]
	for l in [shield, weapon]:
		if l != "":
			layers.append("res://assets/equipment/%s.png" % l)
	rig.set_layers(layers)
	rig.modulate = base_modulate()


func base_modulate() -> Color:
	return TINTS[character.tint % TINTS.size()]


func status() -> PackedStringArray:
	var out: PackedStringArray = []
	if dead:
		return out
	if barrier > 0.0:
		out.append("ward")
	if poison_time > 0.0:
		out.append("poison")
	if slow_time > 0.0:
		out.append("frost")
	return out


## Reaching for something: a lever, a lid, a flask.
func use_pose(seconds: float = 0.35) -> void:
	if not dead and busy <= 0.0:
		rig.play("use", seconds, true)


func stop() -> void:
	path = PackedVector2Array()
	target = null
	interact_target = null
	_hold_move = false


func move_to(w: Vector2) -> void:
	path = level.find_path(wpos, w)


func _unhandled_input(event: InputEvent) -> void:
	if dead or level.frozen:
		return
	if event.is_action_pressed("attack") and event is InputEventMouseButton:
		_click(level.mouse_world())
	elif event.is_action_released("attack"):
		_hold_move = false
	elif event.is_action_pressed("attack"):  # controller
		var near := level.nearest_interactable(wpos, 1.8)
		if near != null:
			level.interact(near)
		else:
			melee_toward(_auto_aim())
	elif event.is_action_pressed("secondary"):
		use_skill(0, level.mouse_world())
	elif event.is_action_pressed("dodge"):
		dodge()
	elif event.is_action_pressed("interact"):
		var near := level.nearest_interactable(wpos, 1.8)
		if near != null:
			level.interact(near)
	elif event.is_action_pressed("potion_health"):
		drink("potion_health")
	elif event.is_action_pressed("potion_spirit"):
		drink("potion_spirit")
	elif event.is_action_pressed("potion_purify"):
		drink("potion_purify")
	else:
		for i in 4:
			if event.is_action_pressed("skill%d" % (i + 1)):
				use_skill(i, level.mouse_world() if event is InputEventKey else _auto_aim())


func _click(at: Vector2) -> void:
	stop()
	var enemy := level.enemy_under_mouse()
	if enemy != null:
		target = enemy
		return
	var thing := level.interactable_under_mouse()
	if thing != null:
		interact_target = thing
		move_to(thing.call("approach_point", wpos))
		return
	_hold_move = true
	move_to(at)


func _auto_aim() -> Vector2:
	var e := level.nearest_enemy(wpos, 8.0)
	return e.wpos if e != null else wpos + facing * 3.0


func drink(id: String) -> void:
	if _potion_cd > 0.0:
		return
	if not character.inventory.consume(id):
		Game.say("You have none left.")
		return
	_potion_cd = 0.6
	use_pose(0.3)
	level.motes(wpos, {"potion_health": Color(1.0, 0.35, 0.35), "potion_spirit": Color(0.35, 1.0, 0.7), "potion_purify": Color(0.9, 0.95, 1.0)}[id])
	match id:
		"potion_health":
			character.hp = minf(character.stat("max_hp"), character.hp + character.stat("max_hp") * 0.45)
			poison_time = 0.0
		"potion_spirit":
			character.spirit = minf(character.stat("max_spirit"), character.spirit + character.stat("max_spirit") * 0.5)
		"potion_purify":
			character.add_corruption(-50.0)
	Audio.play("potion")


func dodge() -> void:
	if character.stamina < 30.0 or _dodge_time > 0.0:
		return
	var input := _input_dir()
	_dodge_dir = input if input != Vector2.ZERO else facing
	character.stamina -= 30.0
	_dodge_time = 0.25
	_ghost_timer = 0.0
	invulnerable = 0.35
	busy = 0.0
	_impact = -1.0
	stop()
	face(_dodge_dir)
	rig.play("dodge", 0.28, true)
	Audio.play("swing")


func melee_toward(at: Vector2) -> void:
	if busy > 0.0 or attack_cd > 0.0 or _dodge_time > 0.0:
		return
	face(at - wpos)
	var dur := character.stat("attack_time")
	attack_cd = dur
	busy = dur * 0.9
	var ranged := character.stat("ranged") > 0.0
	rig.play("cast" if ranged else "attack", dur, true)
	Audio.play("arrow" if ranged else "swing")
	_impact = dur * SpriteRig.IMPACT
	var dir := facing
	_impact_fn = func() -> void:
		var roll := _weapon_roll()
		if ranged:
			level.projectile(wpos, dir, 11.0, roll.damage, "physical", false, Color(0.85, 0.8, 0.65), roll.crit)
			_wear("weapon")
			return
		shove(dir, 5.0)
		level.slash(wpos, dir, character.stat("attack_range"), 1.1, Color(0.9, 0.95, 1.0))
		var hit := level.enemies_in_arc(wpos, dir, character.stat("attack_range"), 0.35)
		if hit.is_empty():
			return
		rig.hold(0.07 if roll.crit else 0.045)
		level.spark(hit[0].wpos, roll.crit)
		hit[0].hurt(roll.damage, "physical", wpos, roll.crit)
		_wear("weapon")


func _weapon_roll(mult: float = 1.0) -> Dictionary:
	var d := randf_range(character.stat("dmg_min"), character.stat("dmg_max")) * mult
	var crit := randf() * 100.0 < character.stat("crit")
	return {"damage": d * (1.8 if crit else 1.0), "crit": crit}


func _wear(slot: String) -> void:
	var it: ItemInstance = character.equipment.get(slot)
	if it == null or it.def().durability <= 0 or it.durability <= 0 or randf() > 0.08:
		return
	it.durability -= 1
	if it.durability == 0:
		Game.say(it.display_name() + " has broken! The chandler can repair it.", Color(1, 0.4, 0.3))
		character.refresh()


func use_skill(index: int, at: Vector2) -> void:
	var bar := character.hotbar()
	if index >= bar.size() or _dodge_time > 0.0 or busy > 0.0:
		return
	var sk: SkillDef = Db.skill(bar[index])
	if cooldowns.get(sk.id, 0.0) > 0.0:
		return
	if character.spirit < sk.cost:
		Game.say("Not enough spiritual energy.", Color(0.5, 0.9, 0.8))
		return
	character.spirit -= sk.cost
	cooldowns[sk.id] = sk.cooldown
	stop()
	face(at - wpos)
	SkillExecutor.cast(self, sk, int(character.skill_ranks[sk.id]), at)


## Animation plus a delayed effect, used by skills.
func act(anim: String, duration: float, effect: Callable) -> void:
	rig.play(anim, duration, true)
	busy = duration * 0.9
	_impact = duration * SpriteRig.IMPACT
	_impact_fn = effect


func hurt(raw: float, type: String, from: Vector2, attacker_level: int) -> void:
	if dead or invulnerable > 0.0:
		return
	var incoming := raw
	var front := (from - wpos).normalized().dot(facing) > 0.2
	if (blocking and front) or randf() * 100.0 < character.stat("block") * 0.5:
		var has_shield := character.equipment.get("offhand") != null
		incoming *= 0.25 if has_shield else 0.5
		if type == "physical":
			Audio.play("block")
			_wear("offhand")
			level.floating(position, "block", Color(0.8, 0.85, 1.0))
			level.spark(wpos + facing * 0.5, false)
			if busy <= 0.0:
				rig.play("block", 0.22, true)
			shove(wpos - from, 3.0)
	var dmg := CombatMath.final_damage(incoming, type, character.stat("armor"), character.stat("resist_" + type) / 100.0, attacker_level)
	if barrier > 0.0:
		var soaked := minf(barrier, dmg)
		barrier -= soaked
		dmg -= int(soaked)
	if type == "poison" and dmg > 0:
		poison_time = 4.0
		poison_dps = maxf(poison_dps, dmg * 0.15)
	if type == "frost" and dmg > 0:
		slow_time = 2.0
	if type == "shadow":
		character.add_corruption(9.0)
	if type == "fire":
		character.add_corruption(2.0)
	if dmg <= 0:
		return
	character.hp -= dmg
	shove(wpos - from, 4.0)
	# Flinch, unless in the middle of doing something that must be seen.
	if busy <= 0.0 and _dodge_time <= 0.0 and not blocking and rig.anim != "block":
		rig.play("hit", 0.2, true)
	_wear("body" if randf() < 0.7 else "head")
	flash()
	level.floating(position, str(dmg), Color(1.0, 0.4, 0.35))
	level.shake(2.0)
	Audio.play("hurt")
	if character.hp <= 0.0:
		die()


func die() -> void:
	character.hp = 0.0
	dead = true
	stop()
	rig.play("death", 0.9, true)
	Audio.play("die")
	level.player_died()


func _input_dir() -> Vector2:
	var s := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if s.length() < 0.2:
		return Vector2.ZERO
	return Iso.to_world(Vector2(s.x, s.y * 0.5)).normalized()


func _process(delta: float) -> void:
	tick_visual(delta)
	if dead or level.frozen:
		return
	_tick_resources(delta)
	if dead:
		return
	for k: String in cooldowns:
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	_potion_cd = maxf(0.0, _potion_cd - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	if _impact >= 0.0:
		_impact -= delta
		if _impact < 0.0 and _impact_fn.is_valid():
			_impact_fn.call()
	if _dodge_time > 0.0:
		_dodge_time -= delta
		walk(_dodge_dir * 9.0 * delta)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.06
			level.afterimage(self)
		return
	blocking = Input.is_action_pressed("block")
	if busy > 0.0:
		busy -= delta
		return
	if blocking:
		face(level.mouse_world() - wpos)
		rig.play("block")
		return
	var moved := _move(delta)
	if moved > 0.001:
		rig.play("walk")
		_step += moved
		if _step > 0.9:
			_step = 0.0
			Audio.play("step", 0.2)
	else:
		rig.play("idle")


func _move(delta: float) -> float:
	var speed := character.stat("move_speed") * (0.6 if slow_time > 0.0 else 1.0)
	var input := _input_dir()
	if input != Vector2.ZERO:
		stop()
		face(input)
		return walk(input * speed * delta)
	if target != null:
		if not is_instance_valid(target) or target.dead:
			target = null
		else:
			var reach := character.stat("attack_range")
			if wpos.distance_to(target.wpos) <= reach and level.line_clear(wpos, target.wpos):
				path = PackedVector2Array()
				face(target.wpos - wpos)
				if attack_cd <= 0.0:
					melee_toward(target.wpos)
					if not Input.is_action_pressed("attack"):
						target = null
				return 0.0
			if path.is_empty() or path[path.size() - 1].distance_to(target.wpos) > 0.8:
				move_to(target.wpos)
	elif _hold_move and Input.is_action_pressed("attack"):
		if wpos.distance_to(level.mouse_world()) > 0.6:
			move_to(level.mouse_world())
	if interact_target != null and is_instance_valid(interact_target):
		if wpos.distance_to(interact_target.get("wpos")) <= 1.7:
			var t := interact_target
			stop()
			level.interact(t)
			return 0.0
	return _follow(speed * delta)


func _follow(budget: float) -> float:
	var total := 0.0
	while not path.is_empty() and budget > 0.001:
		var to := path[0] - wpos
		var d := to.length()
		if d < 0.08:
			path.remove_at(0)
			continue
		face(to)
		var got := walk(to / d * minf(d, budget))
		total += got
		budget -= got
		if got < 0.001:
			path.remove_at(0)
			break
	return total


func _tick_resources(delta: float) -> void:
	var c := character
	c.hp = minf(c.stat("max_hp"), c.hp + c.stat("hp_regen") * delta)
	c.spirit = minf(c.stat("max_spirit"), c.spirit + c.stat("spirit_regen") * delta)
	c.stamina = minf(100.0, c.stamina + (8.0 if blocking else 28.0) * delta)
	slow_time = maxf(0.0, slow_time - delta)
	blast_grace = maxf(0.0, blast_grace - delta)
	if barrier_time > 0.0:
		barrier_time -= delta
		if barrier_time <= 0.0:
			barrier = 0.0
	if poison_time > 0.0:
		poison_time -= delta
		c.hp -= poison_dps * delta
		if c.hp <= 0.0:
			die()
	else:
		poison_dps = 0.0
