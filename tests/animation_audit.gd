extends Node
## Every attack, defence, art and condition must show something: a gesture, an effect or a mark.

var main: Node
var total := 0
var failed := 0


func check(ok: bool, what: String) -> void:
	total += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func effects(kind: String = "") -> int:
	var n := 0
	for root: Node in [main.level._sorted, main.level._floor_root]:
		for c in root.get_children():
			if c is Effect and not c.is_queued_for_deletion() and (kind == "" or c.kind == kind):
				n += 1
	return n


func clear_effects() -> void:
	for root: Node in [main.level._sorted, main.level._floor_root]:
		for c in root.get_children():
			if c is Effect or c is Projectile:
				root.remove_child(c)
				c.queue_free()


func ready_player() -> Player:
	var p: Player = main.level.player
	p.stop()
	p.busy = 0.0
	p.attack_cd = 0.0
	p._dodge_time = 0.0
	p.invulnerable = 0.0
	p._potion_cd = 0.0
	p.cooldowns.clear()
	p.character.stamina = 100.0
	p.character.restore()
	p.rig.play("idle", 0.0, true)
	clear_effects()
	return p


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.dir = "user://animation_saves"
	Settings.seen_help = true
	seed(3)
	main = preload("res://scripts/core/main.gd").new()
	add_child(main)
	main.begin("Audit", "knight", 0, 1, false, 0, 11)
	main.enter(1)
	await frames(3)
	for e: Enemy in main.level.enemies.duplicate():
		main.level.enemies.erase(e)
		e.queue_free()

	await arts()
	await defences()
	await monsters()
	await people()
	print("%d animation checks, %d failures" % [total, failed])
	get_tree().quit(1 if failed else 0)


func arts() -> void:
	var expected := {"strike": "attack", "arc": "attack", "bolt": "cast", "volley": "cast", "nova": "cast", "heal": "cast",
			"ward": "cast", "dash": "dodge", "trap": "use", "summon": "cast", "reveal": "cast", "meditate": "cast"}
	for id: String in Db.skills:
		var sk: SkillDef = Db.skill(id)
		if sk.kind == "passive":
			continue
		var p := ready_player()
		p.character.level = 50
		SkillExecutor.cast(p, sk, 1, p.wpos + p.facing * 2.0)
		check(p.rig.anim == expected[sk.kind], "%s plays %s, shows '%s'" % [id, expected[sk.kind], p.rig.anim])
		var seen := effects()
		var shots := 0
		for i in 80:
			await get_tree().process_frame
			seen = maxi(seen, effects())
			shots = maxi(shots, main.level._sorted.get_children().filter(func(c: Node) -> bool: return c is Projectile or c is Ally).size())
		check(seen + shots > 0, "%s leaves something to see" % id)


func defences() -> void:
	var p := ready_player()
	p.melee_toward(p.wpos + p.facing)
	check(p.rig.anim == "attack", "a plain blow swings")
	var trailed := false
	for i in 40:
		await get_tree().process_frame
		trailed = trailed or effects("slash") > 0
	check(trailed, "and leaves a trail where it lands")

	p = ready_player()
	p.dodge()
	check(p.rig.anim == "dodge", "dodging has its own movement")
	await frames(3)
	check(effects("ghost") > 0, "and leaves after-images")

	p = ready_player()
	Input.action_press("block")
	await frames(3)
	check(p.rig.anim == "block", "holding block raises the guard")
	p.hurt(5.0, "physical", p.wpos + p.facing, 1)
	check(effects("spark") > 0, "a blocked blow sparks")
	Input.action_release("block")
	await frames(30)

	p = ready_player()
	var worn := p.character.stat("block")
	p.character._stats["block"] = 200.0
	p.hurt(5.0, "physical", p.wpos - p.facing, 1)
	check(p.rig.anim == "block", "a lucky parry shows the guard, shows '%s'" % p.rig.anim)
	p.character._stats["block"] = 0.0
	p = ready_player()
	p.character._stats["block"] = 0.0
	p.hurt(30.0, "physical", p.wpos - p.facing, 1)
	check(p.rig.anim == "hit", "a wound makes the Pilgrim flinch, shows '%s'" % p.rig.anim)
	p.character._stats["block"] = worn

	for potion: String in ["potion_health", "potion_spirit", "potion_purify"]:
		p = ready_player()
		p.character.inventory.add(ItemInstance.make(potion))
		p.drink(potion)
		check(p.rig.anim == "use" and effects("motes") > 0, "%s is seen to be drunk" % potion)

	p = ready_player()
	p.barrier = 20.0
	p.barrier_time = 5.0
	p.poison_time = 3.0
	p.slow_time = 3.0
	await frames(2)
	var marks := p._marks.shown
	check("ward" in marks and "poison" in marks and "frost" in marks, "ward, poison and frost are marked: %s" % [marks])
	p.barrier = 0.0
	p.poison_time = 0.0
	p.slow_time = 0.0
	await frames(2)
	check(p._marks.shown.is_empty(), "and the marks go when they end")


func monsters() -> void:
	var p := ready_player()
	for id: String in Db.enemies:
		var def: EnemyDef = Db.enemy(id)
		var boss := def.behavior == "boss"
		var e: Enemy
		if boss:
			e = main.level._spawn({"type": "boss", "enemy": id, "id": "audit_" + id, "cell": Vector2i(p.wpos.floor())})
		else:
			main.level.spawn_minion(id, p.wpos)
			e = main.level.enemies.back()
		e.place(p.wpos + Vector2(0.9, 0.0))
		p.invulnerable = 99.0
		# Attack: wait for it to wind up of its own accord.
		var struck := false
		var walked_or_waited := false
		for i in 200:
			await get_tree().process_frame
			p.invulnerable = 99.0
			if e.state == Enemy.State.WINDUP and e.rig.anim in ["attack", "cast"]:
				struck = true
				break
		check(struck, "%s is seen to attack (state %d, showing %s)" % [id, e.state, e.rig.anim])
		if boss:
			var b := e as Boss
			e.state = Enemy.State.CHASE
			b._cooldown = 0.0
			await frames(2)
			check(e.rig.anim == "cast" and b._release > 0.0, "%s gestures before its great attack" % id)
			await frames(45)
			check(b._release < 0.0, "%s then releases it" % id)
		clear_effects()
		e.state = Enemy.State.CHASE
		e.rig.play("idle", 0.0, true)
		var before := e.rig.position
		e.hurt(2.0, "sacred", p.wpos)
		if e.dead or e.illusion:
			pass
		elif boss:
			await frames(1)
			check(e.rig.position != before, "%s recoils when struck" % id)
		else:
			check(e.rig.anim == "hit", "%s flinches, shows %s" % [id, e.rig.anim])
			e.weaken(3.0)
			e.stun(2.0)
			await frames(2)
			check("stun" in e._marks.shown and "weak" in e._marks.shown, "%s shows stun and weakness: %s" % [id, e._marks.shown])
		e.die()
		check(e.rig.anim == "death", "%s is seen to die" % id)
		await frames(3)
		for other: Enemy in main.level.enemies.duplicate():
			main.level.enemies.erase(other)
			other.queue_free()
		clear_effects()
		# A boss's death opens menus and quests; put those away.
		main.close_screen()
		Game.flags.clear()
		await frames(2)


func people() -> void:
	main.enter(Game.SANCTUARY)
	await frames(5)
	var folk: Array = main.level.props.filter(func(x: Prop) -> bool: return x.figure != null)
	check(not folk.is_empty(), "there are people in the Sanctuary")
	for npc: Prop in folk:
		var seen: Dictionary = {}
		for i in 90:
			await get_tree().process_frame
			seen[npc.figure._layers[0].frame] = true
		check(seen.size() > 1, "%s breathes" % npc.label)
		main.level.interact(npc)
		check(npc.figure.anim == "use", "%s answers when spoken to" % npc.label)
		await frames(2)
		main.close_screen()
