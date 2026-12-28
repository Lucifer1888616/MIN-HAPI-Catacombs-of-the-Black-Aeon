class_name Boss
extends Enemy
## Shared boss rules: an opening line, three health phases and a special-attack clock.
## Every heavy attack is telegraphed on the floor.

var phase := 1
var _cooldown := 2.5
var _started := false


func _process(delta: float) -> void:
	if dead or level.frozen or level.player.dead:
		tick_visual(delta)
		return
	super(delta)
	if state == State.IDLE:
		return
	if not _started:
		_started = true
		Audio.music("music_boss", level.map.ambience)
		Audio.play("roar", 0.0)
		say(0)
	var fraction := hp / max_hp
	if (phase == 1 and fraction < 0.66) or (phase == 2 and fraction < 0.33):
		phase += 1
		Audio.play("roar", 0.0)
		say(phase - 1)
		enter_phase()
	_cooldown -= delta
	if _cooldown <= 0.0:
		_cooldown = [3.6, 3.0, 2.3][phase - 1]
		state = State.RECOVER
		_timer = 1.0
		rig.play("cast", 1.0, true)
		special()
	tick_boss(delta)


func say(i: int) -> void:
	Game.say(lines()[i], Color(1.0, 0.55, 0.3))


func lines() -> Array[String]:
	return ["", "", ""]


func enter_phase() -> void:
	pass


func special() -> void:
	pass


func tick_boss(_delta: float) -> void:
	pass


func dmg(mult: float) -> float:
	return def.dmg_max * damage_scale * mult


func summon(id: String, n: int) -> void:
	for i in n:
		var at := wpos + Vector2.from_angle(TAU * i / n) * 2.2
		if level.is_clear(at, 0.3):
			level.spawn_minion(id, at)


func die() -> void:
	super()
	level.boss_died(self)
