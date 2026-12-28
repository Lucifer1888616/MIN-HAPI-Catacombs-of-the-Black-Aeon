class_name SkillExecutor
## Turns a SkillDef into effects in the world.


static func cast(p: Player, sk: SkillDef, rank: int, at: Vector2) -> void:
	var c := p.character
	var lv := p.level
	var rank_mult := 1.0 + (rank - 1) * 0.22
	var magic: float = sk.power * rank_mult * (1.0 + c.stat(sk.scaling) / 70.0) * (1.0 + c.stat("spell_power") / 100.0) * (1.0 + c.level * 0.04)
	var dir := p.facing
	match sk.kind:
		"strike":
			Audio.play("swing")
			p.act("attack", c.stat("attack_time"), func() -> void:
				p.shove(dir, 7.0)
				lv.slash(p.wpos, dir, c.stat("attack_range") + 0.2, 1.3, sk.color)
				var hit := lv.enemies_in_arc(p.wpos, dir, c.stat("attack_range") + 0.2, 0.2)
				if not hit.is_empty():
					var roll := p._weapon_roll(sk.power * rank_mult)
					p.rig.hold(0.08)
					lv.spark(hit[0].wpos, true)
					hit[0].hurt(roll.damage, "sacred", p.wpos, roll.crit)
					hit[0].stun(0.9)
					lv.burst(hit[0].wpos, sk.color, 10))
		"arc":
			Audio.play("swing")
			p.act("attack", c.stat("attack_time"), func() -> void:
				lv.ring(p.wpos, sk.radius, sk.color)
				lv.slash(p.wpos, dir, sk.radius, 2.0, sk.color)
				for e in lv.enemies_in_arc(p.wpos, dir, sk.radius, -0.35):
					var roll := p._weapon_roll(sk.power * rank_mult)
					e.hurt(roll.damage, "physical", p.wpos, roll.crit))
		"bolt":
			lv.gather(p.wpos, sk.color)
			Audio.play("spell")
			p.act("cast", 0.4, func() -> void:
				lv.projectile(p.wpos, dir, 10.0, magic, "sacred", false, sk.color))
		"volley":
			Audio.play("arrow")
			p.act("cast", c.stat("attack_time"), func() -> void:
				var n := 3 + rank / 2
				for i in n:
					var a := (i - (n - 1) / 2.0) * 0.17
					var roll := p._weapon_roll(sk.power * (1.0 + (rank - 1) * 0.1))
					lv.projectile(p.wpos, dir.rotated(a), 11.0, roll.damage, "physical", false, sk.color, roll.crit))
		"nova":
			lv.gather(p.wpos, sk.color)
			Audio.play("spell")
			p.act("cast", 0.55, func() -> void:
				lv.ring(p.wpos, sk.radius, sk.color)
				for e in lv.enemies_within(p.wpos, sk.radius):
					e.hurt(magic, "sacred", p.wpos, false)
					lv.burst(e.wpos, sk.color, 6)
				if sk.id == "reaping":
					c.hp = minf(c.stat("max_hp"), c.hp + magic * 0.6))
		"heal":
			lv.gather(p.wpos, sk.color)
			Audio.play("bell", 0.0)
			p.act("cast", 0.5, func() -> void:
				c.hp = minf(c.stat("max_hp"), c.hp + magic)
				p.poison_time = 0.0
				lv.burst(p.wpos, sk.color, 18)
				lv.motes(p.wpos, sk.color))
		"ward":
			lv.gather(p.wpos, sk.color)
			Audio.play("spell")
			p.act("cast", 0.4, func() -> void:
				p.barrier = magic
				p.barrier_time = 10.0
				lv.ring(p.wpos, 1.2, sk.color))
		"dash":
			Audio.play("portal", 0.2)
			var start := p.wpos
			var dist := minf(sk.radius, start.distance_to(at))
			var hit: Dictionary = {}
			p.rig.play("dodge", 0.3, true)
			for i in int(dist / 0.2):
				if p.walk(dir * 0.2) < 0.05:
					break
				if i % 4 == 0:
					lv.afterimage(p)
				for e in lv.enemies_within(p.wpos, 0.9):
					hit[e] = true
			for e: Enemy in hit:
				e.hurt(magic, "sacred", start, false)
			p.invulnerable = 0.3
			lv.burst(start, sk.color, 10)
			lv.burst(p.wpos, sk.color, 10)
			lv.slash(p.wpos, dir, 1.4, 1.4, sk.color)
		"trap":
			Audio.play("trap")
			p.act("use", 0.35, func() -> void:
				lv.burst(p.wpos, sk.color, 8)
				lv.snare(p.wpos, magic, sk.radius, sk.color))
		"summon":
			lv.gather(p.wpos, sk.color)
			Audio.play("spell")
			p.act("cast", 0.6, func() -> void:
				lv.summon(p.wpos + dir, magic, 20.0 + rank * 4.0))
		"reveal":
			lv.gather(p.wpos, sk.color)
			Audio.play("bell", 0.0)
			p.act("cast", 0.4, func() -> void:
				lv.reveal(p.wpos, sk.radius)
				for e in lv.enemies_within(p.wpos, sk.radius):
					e.weaken(6.0 + rank)
				lv.ring(p.wpos, sk.radius, sk.color))
		"meditate":
			lv.gather(p.wpos, sk.color)
			Audio.play("bell", 0.0)
			p.act("cast", 1.2, func() -> void:
				c.spirit = minf(c.stat("max_spirit"), c.spirit + magic)
				c.add_corruption(-12.0 - rank * 4.0)
				lv.burst(p.wpos, sk.color, 14)
				lv.motes(p.wpos, sk.color))
