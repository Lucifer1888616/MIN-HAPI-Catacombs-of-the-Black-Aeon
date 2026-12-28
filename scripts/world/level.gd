class_name Level
extends Node2D
## Builds a MapData into a playable scene and owns the rules of the world.

signal interaction(kind: String, thing: Node)
signal floor_requested(index: int)
signal died
signal victory(boss: String)

var map: MapData
var depth := 0
var player: Player
var enemies: Array[Enemy] = []
var props: Array[Prop] = []
var drops: Array[LootDrop] = []
var frozen := false
var explored: Dictionary = {}

var _floor_root := Node2D.new()
var _sorted := Node2D.new()
var _camera := Camera2D.new()
var _astar := AStarGrid2D.new()
var _solid: Dictionary = {}
var _walls: Dictionary = {}
var _faded: Array[Sprite2D] = []
var _light_tex: Texture2D = preload("res://assets/environments/light.png")
var _player_light := PointLight2D.new()
var _fog := Parallax2D.new()
var _shake := 0.0
var _seen_timer := 0.0
var _illusion_timer := 6.0
var _rng := RandomNumberGenerator.new()


func build(p_map: MapData, p_depth: int, c: CharacterState) -> void:
	map = p_map
	depth = p_depth
	_rng.randomize()
	var dark := CanvasModulate.new()
	dark.color = map.tint
	add_child(dark)
	add_child(_floor_root)
	_sorted.y_sort_enabled = true
	add_child(_sorted)

	var floor_tex: Texture2D = load("res://assets/environments/floor_%s.png" % map.floor_style)
	for cy in range(0, map.height, 6):
		for cx in range(0, map.width, 6):
			var chunk := FloorChunk.new()
			chunk.map = map
			chunk.area = Rect2i(cx, cy, mini(6, map.width - cx), mini(6, map.height - cy))
			chunk.texture = floor_tex
			_floor_root.add_child(chunk)

	var wall_tex: Texture2D = load("res://assets/environments/wall_%s.png" % map.wall_style)
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			if map.get_cell(cell) != MapData.WALL:
				continue
			var holder := Node2D.new()
			holder.position = Iso.to_screen(Vector2(x + 0.5, y + 0.5))
			var s := Sprite2D.new()
			s.texture = wall_tex
			s.centered = false
			s.offset = Vector2(-32, 16 - wall_tex.get_height())
			holder.add_child(s)
			_sorted.add_child(holder)
			_walls[cell] = s

	_astar.region = Rect2i(0, 0, map.width, map.height)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for y in map.height:
		for x in map.width:
			if map.get_cell(Vector2i(x, y)) != MapData.FLOOR:
				_astar.set_point_solid(Vector2i(x, y), true)

	var state := Game.floor_state(depth)
	var gone: Array = state.gone
	var lights := 0
	for e in map.entities:
		if e.id in gone and e.type in ["enemy", "boss", "key", "manuscript", "door", "secret", "relic"]:
			continue
		match e.type:
			"enemy", "boss":
				_spawn(e)
				continue
			"manuscript":
				if Game.flags.has(e.manuscript):
					continue
			"npc":
				_spawn_npc(e)
				continue
		var prop := Prop.new()
		_sorted.add_child(prop)
		prop.setup(e, map.wall_style)
		props.append(prop)
		if map.solid_entity(e):
			_set_solid(e.cell, true)
		if e.id in gone and e.type == "chest":
			prop.open_chest()
		if e.id in gone and e.type == "shrine":
			prop.purify()
		if e.id in gone and e.type == "cage":
			prop.empty_cage()
		if e.id in gone and e.type == "vat":
			prop.empty_vat()
		if e.type == "throne" and Game.flags.has("throne_" + str(e.principle)):
			prop.silence()
		if e.type == "rift" and Game.flags.has(Game.THREADS[int(e.world) - 1]):
			prop.verb = ""
			prop.label = "A world you have seen"
		if e.type == "seal" and Game.flags.has("seal_fate"):
			prop.verb = ""
		if e.type in ["brazier", "candles", "portal", "shrine", "statue", "monolith", "seal", "agartha_crystal", "lens", "vat", "pylon", "rift", "throne"] and lights < 40:
			lights += 1
			var col := Color(1.0, 0.66, 0.34)
			if e.type == "rift":
				col = Color(0.75, 0.55, 1.0)
			elif e.type == "throne":
				col = Color(1.0, 0.75, 0.35)
			elif e.type == "vat":
				col = Color(0.4, 1.0, 0.6)
			elif e.type == "pylon":
				col = Color(1.0, 0.3, 0.5)
			elif e.type == "agartha_crystal":
				col = Color(0.65, 0.5, 1.0)
			elif e.type == "lens":
				col = {"emerald": Color(0.3, 1.0, 0.6), "gold": Color(1.0, 0.8, 0.3), "violet": Color(0.7, 0.45, 1.0)}[e.colour]
			elif e.type == "portal" or e.type == "statue" or (e.type == "shrine" and not e.get("corrupt", false)):
				col = Color(0.35, 1.0, 0.7)
			elif e.type in ["monolith", "shrine", "seal"]:
				col = Color(0.85, 0.2, 0.55)
			_light(prop, col, 1.1 if e.type != "candles" else 0.7, 0.85 if not map.safe else 0.5, Vector2(0, -20))

	player = Player.new()
	_sorted.add_child(player)
	player.setup(self, c)
	var saved: Array = state.get("pos", [])
	player.place(Vector2(saved[0], saved[1]) if saved.size() == 2 else Vector2(map.start) + Vector2(0.5, 0.5))
	if not is_clear(player.wpos, player.radius):
		player.place(Vector2(map.start) + Vector2(0.5, 0.5))
	_light(player, Color(1.0, 0.86, 0.66), 2.2, 0.75 if not map.safe else 0.3, Vector2(0, -16), _player_light)

	for d: Array in state.drops:
		var item: ItemInstance = ItemInstance.from_dict(d[2]) if d[2] is Dictionary else null
		_drop_at(Vector2(d[0], d[1]), item, 0 if item != null else int(d[2]))
	for cell: Array in state.seen:
		explored[Vector2i(int(cell[0]), int(cell[1]))] = true

	if Game.mode != Game.Mode.ENDLESS:
		_post_warden()
		if depth == UNNAMED_FLOOR:
			_place_unnamed()
		_place_recording()
	_show_lenses()
	_show_pylons()

	# A beaten arena keeps its way down.
	var boss := Stages.arena_of(depth, Game.mode == Game.Mode.ENDLESS)
	if boss != "" and _has_stairs_after(boss):
		_add_prop({"type": "stairs", "cell": map.exit, "id": "boss_stairs"})

	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 12.0
	player.add_child(_camera)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	_camera.reset_smoothing()
	_build_fog()
	_update_explored()


func _has_stairs_after(boss: String) -> bool:
	if Game.mode == Game.Mode.ENDLESS:
		return Game.floor_state(depth).gone.any(func(id: String) -> bool: return id.begins_with("boss_"))
	return not boss in Stages.ACT_ENDS and Game.flags.has(boss + "_fate")


func open_stairs() -> void:
	if not props.any(func(p: Prop) -> bool: return p.type == "stairs"):
		_add_prop({"type": "stairs", "cell": map.exit, "id": "boss_stairs"})


## The five Terran Wardens: floor -> [name, health multiple].
const WARDENS: Dictionary = {16: ["MORPHON", 2.6], 22: ["CUSTOS", 2.6], 26: ["ONEIRON", 2.6], 27: ["VIGIL-9", 2.6], 29: ["MANDATOR", 3.0]}
const UNNAMED_FLOOR := 16


## The creature farthest from the way in answers to a Warden. It is chosen from the
## map, not from who is left, so a defeated Warden is not replaced.
func _post_warden() -> void:
	if not WARDENS.has(depth):
		return
	var far: Dictionary = {}
	var best := -1.0
	for e in map.entities:
		if e.type == "enemy" and not e.get("phantom", false) and Vector2(e.cell).distance_to(Vector2(map.start)) > best:
			best = Vector2(e.cell).distance_to(Vector2(map.start))
			far = e
	for foe in enemies:
		if foe.eid == far.get("id", ""):
			foe.appoint(WARDENS[depth][0], WARDENS[depth][1])


## An open cell (all eight neighbours free, nothing close by) about `wanted` steps in.
func _open_cell(wanted: float) -> Vector2i:
	var cells: Array = map.reachable(map.start).keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := absf(Vector2(a - map.start).length() - wanted)
		var db := absf(Vector2(b - map.start).length() - wanted)
		return da < db if da != db else (a.y < b.y if a.y != b.y else a.x < b.x))
	for c: Vector2i in cells:
		var open := c != map.start and c != map.exit
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				open = open and not blocked(c + Vector2i(dx, dy))
		if open and props.all(func(p: Prop) -> bool: return p.wpos.distance_to(Vector2(c) + Vector2(0.5, 0.5)) > 1.6):
			return c
	return Vector2i(-1, -1)


## A side encounter a few steps from the way in.
func _place_unnamed() -> void:
	var c := _open_cell(3.0)
	if c.x >= 0:
		_spawn_npc({"type": "npc", "cell": c, "id": "npc_unnamed", "npc": "unnamed"})


## Voices from the war, one to a floor on certain floors.
func _place_recording() -> void:
	for rec: Dictionary in Game.recordings():
		if int(rec.floor) != depth:
			continue
		var c := _open_cell(8.0)
		if c.x < 0:
			return
		_add_prop({"type": "record", "cell": c, "id": rec.id, "record": rec.id})
		_set_solid(c, true)
		_light(props.back(), Color(0.5, 0.8, 1.0), 0.7, 0.8, Vector2(0, -16))


func _light(parent: Node2D, color: Color, size: float, energy: float, offset: Vector2, light: PointLight2D = null) -> void:
	var l := light if light != null else PointLight2D.new()
	l.texture = _light_tex
	l.color = color
	l.texture_scale = size
	l.energy = energy
	l.position = offset
	parent.add_child(l)


func _build_fog() -> void:
	_fog.repeat_size = Vector2(1024, 1024)
	_fog.repeat_times = 3
	_fog.autoscroll = Vector2(7, 2)
	var s := Sprite2D.new()
	s.texture = load("res://assets/environments/fog.png")
	s.scale = Vector2(4, 4)
	s.centered = false
	s.modulate = Color(0.55, 0.65, 0.7, map.fog)
	_fog.add_child(s)
	_fog.z_index = 5
	_fog.visible = Settings.fog
	add_child(_fog)


func _spawn_npc(e: Dictionary) -> void:
	var npc := Prop.new()
	_sorted.add_child(npc)
	npc.setup(e, map.wall_style)
	npc.label = {"moshe": "Prophet Moshe Reed", "chandler": "Neferu the Chandler", "jacob": "King Sir Jacob", "sean": "King Master Sean", "architect": "The Silent Architect",
			"unnamed": "One who was not registered", "abbess": "Mother Iset", "master_hand": "Brother Anselm", "master_watch": "Captain Ysabet", "master_lamp": "Brother Teodor",
			"echo_burned": "An old man in the ashes", "echo_crowned": "A contented citizen", "echo_silent": "Yourself"}[e.npc]
	npc.verb = "Speak"
	var rig := SpriteRig.new()
	var sheets: Dictionary = {"moshe": "characters/npc_prophet", "chandler": "characters/npc_merchant", "jacob": "characters/npc_king",
			"sean": "characters/npc_sean", "architect": "characters/npc_architect", "unnamed": ["characters/body_ascetic", "characters/head_shaved"],
			"echo_burned": "characters/npc_prophet",
			"echo_crowned": "characters/npc_merchant", "echo_silent": "enemies/hollow",
			"abbess": ["characters/body_robe_white", "characters/head_hood_green", "equipment/weapon_staff"],
			"master_hand": ["characters/body_robe_dark", "characters/head_shaved"],
			"master_watch": ["characters/body_plate", "characters/head_bare", "equipment/shield_kite", "equipment/weapon_sword"],
			"master_lamp": ["characters/body_robe_grey", "characters/head_hood_grey", "equipment/weapon_staff"]}
	var layers: PackedStringArray = []
	var look: Variant = sheets[e.npc]
	for part: String in (look if look is Array else [look]):
		layers.append("res://assets/%s.png" % part)
	rig.set_layers(layers)
	if str(e.npc).begins_with("echo"):
		rig.modulate = Color(0.85, 0.8, 1.0, 0.82)
	rig.direction = 1 if e.npc == "moshe" else 3
	npc.add_child(rig)
	npc.figure = rig
	var shadow := Sprite2D.new()
	shadow.texture = load("res://assets/environments/shadow.png")
	npc.add_child(shadow)
	npc.move_child(shadow, 0)
	_light(npc, Color(1.0, 0.8, 0.5), 0.7, 0.4, Vector2(0, -20))
	props.append(npc)
	_set_solid(e.cell, true)


func _spawn(e: Dictionary) -> Enemy:
	var foe: Enemy = Enemy.new()
	if e.type == "boss":
		foe = {"abbot": BossAbbot, "paladin": BossPaladin, "inquisitor": BossInquisitor, "serpent": BossSerpent, "malachar": BossMalachar,
				"regent": BossRegent, "abomination": BossAbomination, "sethkhar": BossSethKhar, "hierophant": BossHierophant, "machine_god": BossMachineGod, "guardian": BossGuardian}[e.enemy].new()
	_sorted.add_child(foe)
	foe.setup(self, e.enemy, e.id, maxi(1, depth), e.get("elite", ""))
	foe.place(Vector2(e.cell) + Vector2(0.5, 0.5))
	if e.get("phantom", false):
		foe.illusion = true
		foe.convincing = true
		foe.rig.modulate = foe.base_modulate()
	enemies.append(foe)
	return foe


func spawn_minion(id: String, at: Vector2) -> void:
	var foe := Enemy.new()
	_sorted.add_child(foe)
	foe.setup(self, id, "minion", maxi(1, depth))
	foe.place(at)
	foe.wake()
	foe.appear()
	enemies.append(foe)
	burst(at, Color(0.9, 0.5, 0.2), 14)


# ------------------------------------------------------------------ geometry
func _set_solid(cell: Vector2i, on: bool) -> void:
	if on:
		_solid[cell] = true
	else:
		_solid.erase(cell)
	_astar.set_point_solid(cell, on or map.get_cell(cell) != MapData.FLOOR)


func blocked(cell: Vector2i) -> bool:
	return map.get_cell(cell) != MapData.FLOOR or _solid.has(cell)


func is_clear(w: Vector2, r: float) -> bool:
	for dy in [-r, r]:
		for dx in [-r, r]:
			if blocked(Vector2i((w + Vector2(dx, dy)).floor())):
				return false
	return true


func blocks_shot(w: Vector2) -> bool:
	return map.get_cell(Vector2i(w.floor())) != MapData.FLOOR


## True if a shot can travel from a to b. It is checked finely and with a little
## width: a coarser test let archers "see" past corners that their arrows struck.
func line_clear(a: Vector2, b: Vector2) -> bool:
	var side := (b - a).normalized().orthogonal() * 0.12
	var n := ceili(a.distance_to(b) / 0.1)
	for i in range(1, n):
		var at := a.lerp(b, float(i) / n)
		if blocks_shot(at) or blocks_shot(at + side) or blocks_shot(at - side):
			return false
	return true


func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Vector2i(from.floor())
	var b := Vector2i(to.floor())
	if not map.inside(a) or not map.inside(b):
		return PackedVector2Array()
	var cells: Array[Vector2i] = _astar.get_id_path(a, b, true)
	var out := PackedVector2Array()
	for i in range(1, cells.size()):
		out.append(Vector2(cells[i]) + Vector2(0.5, 0.5))
	if not out.is_empty() and Vector2i(out[out.size() - 1].floor()) == b and is_clear(to, 0.28):
		out[out.size() - 1] = to
	elif cells.size() <= 1 and a == b and is_clear(to, 0.28):
		out.append(to)
	return out


func mouse_world() -> Vector2:
	return Iso.to_world(get_global_mouse_position())


# ------------------------------------------------------------------ queries
func nearest_enemy(w: Vector2, within: float) -> Enemy:
	var best: Enemy = null
	var dist := within
	for e in enemies:
		if not e.dead and e.wpos.distance_to(w) < dist:
			dist = e.wpos.distance_to(w)
			best = e
	return best


func enemies_within(w: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		if not e.dead and e.wpos.distance_to(w) <= r + e.radius:
			out.append(e)
	return out


## Enemies in front, nearest first. min_dot of -1 means all around.
func enemies_in_arc(w: Vector2, dir: Vector2, r: float, min_dot: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies_within(w, r):
		var to := e.wpos - w
		if to.length() < 0.5 or to.normalized().dot(dir) >= min_dot:
			out.append(e)
	out.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.wpos.distance_squared_to(w) < b.wpos.distance_squared_to(w))
	return out


func enemy_under_mouse() -> Enemy:
	var m := get_global_mouse_position()
	var best: Enemy = null
	var dist := 22.0
	for e in enemies:
		if e.dead or e.state == Enemy.State.DORMANT and e.wpos.distance_to(player.wpos) > 8.0:
			continue
		var tall := 36.0 if e.def.frame == 128 else 24.0
		var d := Vector2((m.x - e.position.x) * 1.4, maxf(0.0, absf(m.y - (e.position.y - tall)) - tall * 0.6)).length()
		if d < dist:
			dist = d
			best = e
	return best


func interactable_under_mouse() -> Node:
	var m := get_global_mouse_position()
	var best: Node = null
	var dist := 24.0
	for d in drops:
		var dd := m.distance_to(d.position + Vector2(0, -8))
		if dd < dist:
			dist = dd
			best = d
	for p in props:
		if p.verb == "" or (p.type == "secret" and not p.data.get("found", false)):
			continue
		var tall := 60.0 if p.type == "statue" else 16.0
		var dd := Vector2(m.x - p.position.x, maxf(0.0, absf(m.y - (p.position.y - tall)) - tall)).length()
		if dd < dist:
			dist = dd
			best = p
	return best


func nearest_interactable(w: Vector2, within: float) -> Node:
	var best: Node = null
	var dist := within
	for d in drops:
		if d.wpos.distance_to(w) < dist:
			dist = d.wpos.distance_to(w)
			best = d
	for p in props:
		if p.verb != "" and p.wpos.distance_to(w) < dist:
			dist = p.wpos.distance_to(w)
			best = p
	return best


# ------------------------------------------------------------------ actions
func interact(thing: Node) -> void:
	if thing is LootDrop:
		_pick_up(thing)
		return
	var p := thing as Prop
	player.face(p.wpos - player.wpos)
	if not p.type in ["portal", "stairs", "waymark", "rift"]:
		player.use_pose()
	if p.figure != null:  # whoever is spoken to turns and answers
		p.figure.direction = Iso.direction(player.wpos - p.wpos, p.figure.direction)
		p.figure.play("use", 0.6, true)
	if p.type in ["chest", "cage", "door", "secret", "relic", "key", "manuscript"]:
		burst(p.wpos, Color(1.0, 0.85, 0.45), 14)
	match p.type:
		"chest":
			_open_chest(p)
		"door":
			if player.character.inventory.consume("iron_key"):
				_remove_prop(p)
				Audio.play("chain")
				Game.say("The vault door grinds open.")
			else:
				Audio.play("locked")
				Game.say("Locked. A crypt key must lie somewhere on this level.")
		"secret":
			if p.data.get("found", false) or player.character.stat("discernment") >= 22 or player.character.religion.rank("discernment") >= 1:
				_remove_prop(p)
				Audio.play("chest")
				Game.say("A false wall. Behind it, a chamber.", Color(0.6, 0.9, 1.0))
				Game.devote("discernment", 2)
			else:
				Game.say("The stones sound hollow, but you cannot tell where. (Discernment 22, or a revealing art)")
		"manuscript":
			Game.found_manuscript(p.data.manuscript)
			interaction.emit("manuscript", p)
			_remove_prop(p)
		"key":
			if player.character.inventory.add(ItemInstance.make("iron_key")):
				Audio.play("coin")
				_remove_prop(p)
				Game.say("You take a crypt key.")
			else:
				Game.say("Your pack is full.")
		"stairs":
			if Game.mode != Game.Mode.ENDLESS and depth >= Stages.LAST:
				return
			if props.any(func(x: Prop) -> bool: return x.type == "lens") and not Game.flags.has("lenses_lit"):
				Audio.play("locked")
				Game.say("A field of starlight bars the stair. The three lenses are dark.", Color(0.6, 0.7, 1.0))
				return
			if props.any(func(x: Prop) -> bool: return x.type == "pylon") and not Game.flags.has("pylons_dark"):
				Audio.play("locked")
				Game.say("A humming field bars the stair. The pylons still feed it.", Color(1.0, 0.5, 0.6))
				return
			if props.any(func(x: Prop) -> bool: return x.type == "rift") and Game.threads() < 3:
				Audio.play("locked")
				Game.say("The stair doubles and trebles. You hold %d of 3 true threads." % Game.threads(), Color(0.75, 0.6, 1.0))
				return
			if props.any(func(x: Prop) -> bool: return x.type == "throne") and Game.thrones_silent() < 7:
				Audio.play("locked")
				Game.say("The way is ruled. %d of 7 thrones are silent." % Game.thrones_silent(), Color(1.0, 0.7, 0.4))
				return
			floor_requested.emit(depth + 1)
		"record":
			interaction.emit("record", p)
		"stash":
			Audio.play("chest")
			interaction.emit("stash", p)
		"waymark":
			Audio.play("step", 0.0)
			floor_requested.emit(Stages.MONASTERY)
		"rift":
			Audio.play("portal", 0.0)
			floor_requested.emit(Stages.POCKET + int(p.data.world))
		"throne":
			interaction.emit("throne", p)
		"pylon":
			_throw_pylon(p)
		"vat":
			p.empty_vat()
			Game.floor_state(depth).gone.append(p.data.id)
			Audio.play("portal", 0.1)
			burst(p.wpos, Color(0.5, 1.0, 0.7), 30)
			Game.flags["vats"] = int(Game.flags.get("vats", 0)) + 1
			Game.say("The green fluid drains. Something that was held for a very long time is not held.", Color(0.6, 1.0, 0.8))
			Game.devote("liberation", 1)
			if Game.quest_stage("vats") == 0 and int(Game.flags.vats) >= 4:
				Game.set_quest("vats", 1)
		"lens":
			_wake_lens(p)
		"stele":
			interaction.emit("stele", p)
		"portal":
			# The way out of a false world goes straight back, not to the travel list.
			if p.data.to == "labyrinth":
				Audio.play("portal", 0.0)
				floor_requested.emit(27)
				return
			if p.data.to != "sanctuary" and Game.mode != Game.Mode.ENDLESS and Game.portal_floor > 1:
				interaction.emit("travel", p)
				return
			Audio.play("portal", 0.0)
			floor_requested.emit(Game.SANCTUARY if p.data.to == "sanctuary" else Game.portal_floor)
		"relic":
			Game.flags[p.data.relic] = true
			Audio.play("pickup")
			Game.say({"paladin_head": "You lift the Paladin's head from the dust. Its lips are still moving.",
					"sun_stone": "The Sun Stone is warm, and grows warmer toward the temple."}[p.data.relic], Color(0.5, 1.0, 0.7))
			_remove_prop(p)
		"cage":
			p.empty_cage()
			Game.floor_state(depth).gone.append(p.data.id)
			Audio.play("chain")
			Game.flags["freed"] = int(Game.flags.get("freed", 0)) + 1
			Game.say(["\"Is it morning? Truly?\"", "\"I never said it. I never did.\"", "\"Tell the King there were more of us.\""][mini(int(Game.flags.freed), 3) - 1], Color(0.9, 0.85, 0.7))
			Game.devote("liberation", 1)
			if Game.quest_stage("captives") == 0 and int(Game.flags.freed) >= 3:
				Game.set_quest("captives", 1)
		"monolith":
			player.character.add_corruption(15.0)
			Game.say("It returns no light. Something on the other side notices you.", Color(0.9, 0.4, 0.7))
		_:
			interaction.emit(p.type if p.type != "npc" else p.data.npc, p)


func _wake_lens(p: Prop) -> void:
	if Game.flags.has("lenses_lit"):
		return
	var order := Game.lens_order()
	var progress := int(Game.flags.get("lens_progress", 0))
	if order.find(p.data.colour) < progress:
		Game.say("This lens is already awake.")
		return
	if p.data.colour != order[progress]:
		Game.flags["lens_progress"] = 0
		Audio.play("locked")
		Game.say("The light stutters and every lens goes dark. The order was wrong.", Color(1.0, 0.6, 0.5))
	else:
		progress += 1
		Game.flags["lens_progress"] = progress
		Audio.play("bell", 0.0)
		burst(p.wpos, Color(0.8, 0.9, 1.0), 20)
		if progress < order.size():
			Game.say("The lens wakes. %d of 3." % progress, Color(0.6, 0.9, 1.0))
		else:
			Game.flags["lenses_lit"] = true
			Game.say("Three lights cross. The way down stands open.", Color(1.0, 0.85, 0.45))
			Game.devote("discernment", 2)
			Game.devote("wisdom", 1)
			Game.set_quest("frontier", 4)
	_show_lenses()


func _show_lenses() -> void:
	var order := Game.lens_order()
	var progress := 3 if Game.flags.has("lenses_lit") else int(Game.flags.get("lens_progress", 0))
	for p in props:
		if p.type == "lens":
			p.sprite.modulate = Color(1.5, 1.5, 1.5) if order.find(p.data.colour) < progress else Color(0.5, 0.5, 0.6)


## Each pylon flips itself and both neighbours in the ring. All must go dark.
func _throw_pylon(p: Prop) -> void:
	if Game.flags.has("pylons_dark"):
		return
	var mask: int = Game.pylon_mask()
	var i := int(p.data.index)
	for n in [i - 1, i, i + 1]:
		mask ^= 1 << posmod(n, 4)
	Game.flags["pylons"] = mask
	Audio.play("chain")
	burst(p.wpos, Color(1.0, 0.4, 0.6), 14)
	if mask == 0:
		Game.flags["pylons_dark"] = true
		Game.say("The last lamp dies. The field over the stair collapses.", Color(1.0, 0.85, 0.45))
		Game.devote("discernment", 2)
	else:
		var lit := 0
		for k in 4:
			lit += (mask >> k) & 1
		Game.say("%d of 4 pylons burn." % lit, Color(1.0, 0.6, 0.7))
	_show_pylons()


func _show_pylons() -> void:
	var mask: int = 0 if Game.flags.has("pylons_dark") else Game.pylon_mask()
	for p in props:
		if p.type == "pylon":
			p.show_lit((mask >> int(p.data.index)) & 1 == 1)


func _remove_prop(p: Prop) -> void:
	Game.floor_state(depth).gone.append(p.data.id)
	if map.solid_entity(p.data):
		_set_solid(p.data.cell, false)
	props.erase(p)
	p.queue_free()


func _open_chest(p: Prop) -> void:
	p.open_chest()
	Game.floor_state(depth).gone.append(p.data.id)
	Audio.play("chest")
	var rich: bool = p.data.get("rich", false)
	for it in Loot.drops(_rng, maxi(1, depth), true) if rich else [Loot.roll_equipment(_rng, maxi(1, depth), 0.05), ItemInstance.make("potion_health")]:
		spawn_drop(p.wpos, it, 0)
	spawn_drop(p.wpos, null, _rng.randi_range(20, 50) * maxi(1, depth) * (2 if rich else 1))


func spawn_drop(at: Vector2, item: ItemInstance, gold: int) -> LootDrop:
	for i in 24:
		var p := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.6, 1.4)
		if is_clear(p, 0.2) and drops.all(func(d: LootDrop) -> bool: return d.wpos.distance_to(p) > 0.55):
			return _drop_at(p, item, gold)
	return _drop_at(player.wpos, item, gold)


func _drop_at(at: Vector2, item: ItemInstance, gold: int) -> LootDrop:
	var d := LootDrop.new()
	_sorted.add_child(d)
	d.setup(at, item, gold)
	drops.append(d)
	return d


func _pick_up(d: LootDrop) -> void:
	player.use_pose(0.25)
	spark(d.wpos, false)
	if d.false_gold:
		Game.say("Your hand closes on nothing. There was never any gold.", Color(0.75, 0.55, 1.0))
		Game.devote("discernment", 1)
	elif d.item == null:
		player.character.gold += d.gold
		Audio.play("coin")
	elif player.character.inventory.add(d.item):
		Audio.play("pickup")
		Game.say("Picked up " + d.item.display_name(), d.item.color())
	else:
		Game.say("Your pack is full.")
		return
	drops.erase(d)
	d.queue_free()


## A false double of a boss. It cannot wound, and vanishes when struck or unveiled.
func spawn_phantom(id: String, at: Vector2) -> void:
	var foe := Enemy.new()
	_sorted.add_child(foe)
	foe.setup(self, id, "minion", maxi(1, depth))
	foe.illusion = true
	foe.convincing = true
	foe.rig.modulate = foe.base_modulate()
	foe.place(at)
	foe.wake()
	foe.appear()
	enemies.append(foe)


func enemy_died(e: Enemy) -> void:
	if e.eid != "minion":
		Game.floor_state(depth).gone.append(e.eid)
	Game.flags["seen_" + e.def.id] = true
	Game.flags["slain_" + e.def.id] = int(Game.flags.get("slain_" + e.def.id, 0)) + 1
	if e.warden != "":
		Game.flags["warden_" + e.warden] = true
		Game.flags["warden_any"] = true
		Game.say("%s was never a god. Its post is empty." % e.warden, Color(1.0, 0.85, 0.45))
		spawn_drop(e.wpos, Loot.roll_equipment(_rng, maxi(1, depth), 0.2), 0)
	if e.elite != "" or e.def.behavior == "boss":
		Game.flags["great_slain"] = int(Game.flags.get("great_slain", 0)) + 1
		Game.check_brotherhood()
	var diff := CombatMath.difficulty_scale(Game.difficulty)
	var xp := int(e.def.xp * 1.6 * float(diff.xp) * (1.0 + 0.2 * (maxi(1, depth) - 1)) * (3.0 if e.elite != "" else 1.0))
	if player.character.gain_xp(xp) > 0:
		Audio.play("levelup", 0.0)
		Game.say("You reach level %d. Spend your points (C and K)." % player.character.level, Color(1.0, 0.85, 0.4))
		motes(player.wpos, Color(1.0, 0.85, 0.4))
		ring(player.wpos, 2.0, Color(1.0, 0.85, 0.4))
		burst(player.wpos, Color(1.0, 0.85, 0.4), 30)
		Game.changed.emit()
	for it in Loot.drops(_rng, maxi(1, depth), e.elite != "" or e.def.behavior == "boss"):
		spawn_drop(e.wpos, it, 0)
	if _rng.randf() < 0.45 or e.elite != "":
		spawn_drop(e.wpos, null, _rng.randi_range(3, 12) * maxi(1, depth))


func boss_died(e: Enemy) -> void:
	for other in enemies.duplicate():
		if other.illusion:
			dispel(other)
		elif not other.dead:
			other.die()
	Audio.music(map.music, map.ambience)
	shake(8.0)
	if Game.mode == Game.Mode.ENDLESS:
		open_stairs()
		return
	victory.emit(e.def.id)


func _add_prop(e: Dictionary) -> void:
	var prop := Prop.new()
	_sorted.add_child(prop)
	prop.setup(e, map.wall_style)
	props.append(prop)


func projectile(from: Vector2, dir: Vector2, speed: float, damage: float, type: String, hostile: bool, color: Color, crit: bool = false, attacker_level: int = 1) -> void:
	var p := Projectile.new()
	p.level = self
	p.wpos = from + dir * 0.4
	p.velocity = dir * speed
	p.damage = damage
	p.type = type
	p.hostile = hostile
	p.color = color
	p.crit = crit
	p.attacker_level = attacker_level
	p.position = Iso.to_screen(p.wpos)
	_sorted.add_child(p)


func _effect(kind: String, at: Vector2, color: Color, life: float) -> Effect:
	var e := Effect.new()
	e.level = self
	e.kind = kind
	e.color = color
	e.life = life
	e.wpos = at
	e.position = Iso.to_screen(at)
	return e


func burst(at: Vector2, color: Color, n: int) -> void:
	var e := _effect("burst", at, color, 0.55)
	e.init_burst(n)
	_sorted.add_child(e)


func ring(at: Vector2, radius: float, color: Color) -> void:
	var e := _effect("ring", at, color, 0.35)
	e.radius = radius
	e.z_index = 1
	_sorted.add_child(e)


## The bright path of a weapon. `spread` is the half-angle swept, in radians.
func slash(at: Vector2, dir: Vector2, reach: float, spread: float, color: Color) -> void:
	var e := _effect("slash", at, color, 0.16)
	e.radius = reach
	e.damage = spread
	e.dir = dir
	e.z_index = 1
	_sorted.add_child(e)


func spark(at: Vector2, big: bool) -> void:
	var e := _effect("spark", at, Color(1.0, 0.85, 0.4) if big else Color(1.0, 0.97, 0.85), 0.14)
	e.radius = 1.6 if big else 1.0
	e.z_index = 2
	_sorted.add_child(e)


## Motes drawn in to a caster's hands before the release.
func gather(at: Vector2, color: Color) -> void:
	var e := _effect("gather", at, color, 0.25)
	e.z_index = 1
	_sorted.add_child(e)


## A fading copy of a figure, left behind by a quick step.
func afterimage(who: Actor) -> void:
	var e := _effect("ghost", who.wpos, Color(0.55, 0.8, 1.0), 0.22)
	for s in who.rig.snapshot():
		e.add_child(s)
	e.modulate = Color(e.color, 0.5)
	_sorted.add_child(e)


## Lights rising about a figure: a draught, a healing, a rank attained.
func motes(at: Vector2, color: Color) -> void:
	var e := _effect("motes", at, color, 0.8)
	e.z_index = 1
	_sorted.add_child(e)


func floating(screen_pos: Vector2, text: String, color: Color) -> void:
	var e := _effect("text", Vector2.ZERO, color, 0.8)
	e.position = screen_pos + Vector2(randf_range(-8, 8), 0)
	e.text = text
	e.z_index = 20
	add_child(e)


func telegraph(at: Vector2, radius: float, delay: float, damage: float, type: String, attacker_level: int) -> void:
	var e := _effect("telegraph", at, Color(1.0, 0.4, 0.1), delay)
	e.radius = radius
	e.damage = damage
	e.type = type
	e.attacker_level = attacker_level
	_floor_root.add_child(e)


func snare(at: Vector2, damage: float, radius: float, color: Color) -> void:
	var e := _effect("snare", at, color, 30.0)
	e.damage = damage
	e.radius = radius
	_floor_root.add_child(e)


func summon(at: Vector2, damage: float, life: float) -> void:
	for child in _sorted.get_children():
		if child is Ally:
			child.queue_free()
	var a := Ally.new()
	_sorted.add_child(a)
	a.setup(self, damage, life)
	a.place(at)
	a.appear()
	burst(at, Color(0.6, 1.0, 0.8), 14)


func shake(amount: float) -> void:
	if Settings.screen_shake and not Settings.reduce_distortion:
		_shake = maxf(_shake, amount)


func dispel(e: Enemy) -> void:
	if e.eid != "minion":
		Game.floor_state(depth).gone.append(e.eid)
	burst(e.wpos, Color(0.75, 0.55, 1.0), 14)
	floating(e.position, "illusion", Color(0.75, 0.55, 1.0))
	enemies.erase(e)
	e.queue_free()


func reveal(at: Vector2, r: float) -> void:
	for p in props:
		if p.type == "secret" and p.wpos.distance_to(at) <= r and not p.data.get("found", false):
			p.data["found"] = true
			p.sprite.modulate = Color(0.55, 1.4, 1.2)
			Game.say("A hidden door shows itself.", Color(0.6, 0.9, 1.0))
	for e in enemies.duplicate():
		if e.illusion and e.wpos.distance_to(at) <= r:
			dispel(e)
	for d in drops.duplicate():
		if d.false_gold and d.wpos.distance_to(at) <= r:
			drops.erase(d)
			d.queue_free()


## Corruption conjures phantoms and phantom treasure. Neither can harm the body.
func _tick_illusions(delta: float) -> void:
	if map.safe or player.character.corruption < 35.0:
		return
	_illusion_timer -= delta
	if _illusion_timer > 0.0:
		return
	_illusion_timer = lerpf(14.0, 6.0, (player.character.corruption - 35.0) / 65.0)
	var at := player.wpos + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 5.0)
	if not is_clear(at, 0.3):
		return
	if randf() < 0.3:
		_drop_at(at, null, randi_range(200, 900)).false_gold = true
		return
	var foe := Enemy.new()
	_sorted.add_child(foe)
	foe.setup(self, ["skeleton", "shade", "amphibinoid"][randi() % 3], "minion", maxi(1, depth))
	foe.illusion = true
	foe.place(at)
	foe.wake()
	enemies.append(foe)


func player_died() -> void:
	died.emit()


func save_state() -> void:
	var st := Game.floor_state(depth)
	st.drops = drops.filter(func(d: LootDrop) -> bool: return not d.false_gold).map(func(d: LootDrop) -> Array: return d.to_array())
	st["pos"] = [player.wpos.x, player.wpos.y]
	st.seen = explored.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y])


func _update_explored() -> void:
	var c := Vector2i(player.wpos.floor())
	for dy in range(-7, 8):
		for dx in range(-7, 8):
			if dx * dx + dy * dy <= 52 and map.get_cell(c + Vector2i(dx, dy)) != MapData.VOID:
				explored[c + Vector2i(dx, dy)] = true


func _check_traps() -> void:
	for p in props:
		if not p.type in ["trap", "pool", "grate", "frost"] or Vector2i(p.wpos.floor()) != Vector2i(player.wpos.floor()) or player.invulnerable > 0.0:
			continue
		if p.type == "trap" and p.trap_time <= 0.0:
			burst(p.wpos, Color(0.8, 0.8, 0.85), 12)
			p.spring()
			Audio.play("trap")
			player.hurt(8.0 + 4.0 * depth, "physical", p.wpos, depth * 2)
		elif p.type == "grate" and p.lit and p.trap_time <= 0.0:
			burst(p.wpos, Color(1.0, 0.5, 0.15), 12)
			p.trap_time = 0.8
			player.hurt(6.0 + 2.0 * depth, "fire", p.wpos, depth * 2)
		elif p.type == "pool" and p.trap_time <= 0.0:
			burst(p.wpos, Color(0.5, 0.95, 0.25), 12)
			p.trap_time = 0.9
			player.hurt(3.0 + depth, "poison", p.wpos, depth * 2)
		elif p.type == "frost" and p.trap_time <= 0.0:
			burst(p.wpos, Color(0.8, 0.95, 1.0), 12)
			p.trap_time = 1.2
			player.hurt(3.0 + depth, "frost", p.wpos, depth * 2)


## Walls standing between the camera and the Pilgrim become translucent.
func _fade_walls() -> void:
	for s in _faded:
		s.modulate.a = 1.0
	_faded.clear()
	var c := Vector2i(player.wpos.floor())
	for dy in range(0, 4):
		for dx in range(0, 4):
			var cell := c + Vector2i(dx, dy)
			if (dx > 0 or dy > 0) and absi(dx - dy) <= 2 and _walls.has(cell):
				var s: Sprite2D = _walls[cell]
				s.modulate.a = 0.34
				_faded.append(s)


func _process(delta: float) -> void:
	if player == null:
		return
	_fade_walls()
	_shake = maxf(0.0, _shake - delta * 20.0)
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	_player_light.energy = (0.75 if not map.safe else 0.3) + sin(Time.get_ticks_msec() * 0.009) * 0.03
	_fog.visible = Settings.fog
	if frozen or player.dead:
		return
	Game.play_time += delta
	_seen_timer -= delta
	if _seen_timer <= 0.0:
		_seen_timer = 0.25
		_update_explored()
		for e in enemies:
			if e.wpos.distance_to(player.wpos) < 6.0:
				Game.flags["seen_" + e.def.id] = true
	_check_traps()
	_tick_illusions(delta)
	for d in drops.duplicate():
		if d.item == null and not d.false_gold and d.wpos.distance_to(player.wpos) < 0.7:
			_pick_up(d)
