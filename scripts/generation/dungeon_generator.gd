class_name DungeonGenerator
## Deterministic seed-based floors: rooms joined by a spanning tree plus loops.
## Vaults and secret rooms are dead ends added afterwards, so they never block the route.

const SIZE := 46
const THEMES: Array = [
	{"title": "The Forgotten Cemetery", "floor": "crypt", "wall": "crypt", "props": ["grave", "grave", "bones", "tomb"], "foes": ["skeleton", "skeleton", "skeleton", "ghoul", "monk"]},
	{"title": "Cathedral of the Sevenfold Light: Undercroft", "floor": "cathedral", "wall": "cathedral", "props": ["pillar", "candles", "tomb", "bones"], "foes": ["skeleton", "monk", "monk", "gargoyle", "shade", "ghoul"]},
	{"title": "The Royal Catacombs", "floor": "ash", "wall": "ash", "props": ["tomb", "bones", "candles", "pillar"], "foes": ["skeleton", "shade", "gargoyle", "amphibinoid", "monk", "ghoul"]},
	{"title": "The Forest of Mourning", "floor": "forest", "wall": "forest", "props": ["dead_tree", "dead_tree", "stump", "grave", "bones"],
			"foes": ["wolf", "wolf", "wolf", "skeleton", "ghoul", "shade"], "manuscript": "ms_road", "tint": Color(0.36, 0.42, 0.52), "fog": 0.26, "ambience": "amb_forest"},
	{"title": "Castle of the Fallen King", "floor": "castle", "wall": "castle", "props": ["pillar", "armor_stand", "armor_stand", "candles", "bones"],
			"foes": ["black_knight", "black_knight", "skeleton", "gargoyle", "wolf", "monk"], "manuscript": "ms_oath", "relic": "paladin_head"},
	{"title": "The Plague Monastery", "floor": "monastery", "wall": "monastery", "props": ["candles", "tomb", "urn", "bones", "stump"],
			"foes": ["plague_friar", "plague_friar", "ghoul", "zealot", "zealot", "monk"], "manuscript": "ms_names", "hazard": "pool", "cages": 2, "tint": Color(0.44, 0.44, 0.34)},
	{"title": "The Underground Necropolis", "floor": "necro", "wall": "necro", "props": ["tomb", "tomb", "urn", "bones", "candles"],
			"foes": ["skeleton", "shade", "black_knight", "gargoyle", "amphibinoid", "zealot"], "goal": "seal", "hazard": "grate", "tint": Color(0.34, 0.42, 0.50)},
	{"title": "The Frozen Mountain Pass", "floor": "snow", "wall": "snow", "props": ["ice_crystal", "stump", "bones", "grave"],
			"foes": ["rime_wolf", "rime_wolf", "rime_wolf", "frost_revenant", "frost_revenant", "shade"], "manuscript": "ms_pass", "hazard": "frost",
			"tint": Color(0.46, 0.52, 0.70), "fog": 0.22, "ambience": "amb_snow"},
	{"title": "The Hyperborean Citadel", "floor": "citadel", "wall": "citadel", "props": ["pillar", "armor_stand", "ice_crystal", "tomb"],
			"foes": ["frost_revenant", "frost_revenant", "sentinel", "sentinel", "black_knight", "rime_wolf"], "manuscript": "ms_citadel",
			"relic": "sun_stone", "tint": Color(0.44, 0.48, 0.64), "ambience": "amb_snow"},
	{"title": "The Forgotten Pleiadian Observatory", "floor": "observatory", "wall": "observatory", "props": ["pillar", "agartha_crystal", "candles", "urn"],
			"foes": ["sentinel", "mantid", "mantid", "parasite", "parasite", "shade"], "puzzle": true, "npc": "architect", "tint": Color(0.38, 0.40, 0.66)},
	{"title": "The Caverns of Agartha", "floor": "agartha", "wall": "agartha", "props": ["agartha_crystal", "agartha_crystal", "bones", "urn"],
			"foes": ["mantid", "parasite", "parasite", "cube_guard", "cube_guard", "amphibinoid", "shade"], "manuscript": "ms_agartha", "hazard": "grate",
			"tint": Color(0.42, 0.36, 0.60), "fog": 0.18},
	{"title": "The Reptilian Breeding Vaults", "floor": "vault", "wall": "vault", "props": ["eggs", "eggs", "bones", "tank"],
			"foes": ["hatchling", "hatchling", "hatchling", "brood_guard", "amphibinoid", "parasite"], "manuscript": "ms_vault", "hazard": "pool",
			"vats": 2, "tint": Color(0.36, 0.48, 0.36), "fog": 0.20},
	{"title": "The Amphibinoid Fortress", "floor": "fortress", "wall": "fortress", "props": ["pillar", "armor_stand", "obelisk", "candles"],
			"foes": ["amphibinoid", "amphibinoid", "brood_guard", "brood_guard", "hatchling", "martian_priest"], "manuscript": "ms_orders", "vats": 2,
			"tint": Color(0.50, 0.38, 0.36)},
	{"title": "The Martian Reliquary", "floor": "reliquary", "wall": "reliquary", "props": ["obelisk", "obelisk", "urn", "tomb"],
			"foes": ["martian_priest", "martian_priest", "brood_guard", "amphibinoid", "cube_guard", "sentinel"], "manuscript": "ms_mars", "hazard": "grate",
			"tint": Color(0.56, 0.40, 0.34), "fog": 0.14},
	{"title": "The Saturnian Machine Cathedral", "floor": "machine", "wall": "machine", "props": ["gearstack", "gearstack", "tank", "pillar"],
			"foes": ["automaton", "automaton", "automaton", "gear_drone", "gear_drone", "cube_guard"], "manuscript": "", "hazard": "grate",
			"pylons": true, "tint": Color(0.40, 0.38, 0.48), "ambience": "amb_machine"},
	{"title": "The Mantid Research Chambers", "floor": "lab", "wall": "lab", "props": ["tank", "tank", "agartha_crystal", "urn"],
			"foes": ["mantid", "mantid", "mantid", "automaton", "gear_drone", "parasite"], "manuscript": "", "npc": "architect",
			"tint": Color(0.44, 0.50, 0.58), "ambience": "amb_machine"},
	{"title": "The Prison of Perception", "floor": "prison", "wall": "prison", "props": ["mirror", "mirror", "chains", "bones"],
			"foes": ["hollow", "hollow", "watcher", "shade", "parasite", "archon"], "manuscript": "ms_prison", "phantoms": 9,
			"tint": Color(0.46, 0.45, 0.56), "fog": 0.24},
	{"title": "The Labyrinth of False Worlds", "floor": "labyrinth", "wall": "labyrinth", "props": ["mirror", "agartha_crystal", "pillar", "urn"],
			"foes": ["archon", "hollow", "hollow", "cube_guard", "watcher", "mantid"], "manuscript": "ms_labyrinth", "rifts": true,
			"tint": Color(0.42, 0.34, 0.62), "fog": 0.18},
	{"title": "The Cathedral of the Black Cube", "floor": "cube", "wall": "cube", "props": ["chains", "obelisk", "pillar", "candles"],
			"foes": ["archon", "hollow", "hollow", "cube_guard", "automaton", "watcher"], "manuscript": "ms_cube", "hazard": "grate",
			"tint": Color(0.40, 0.32, 0.50), "ambience": "amb_machine"},
]
const PREFIXES: Array[String] = ["Grievous", "Unburied", "Hollow", "Saturnine", "Iron-Sworn", "Ember"]


## theme < 0 cycles through the first three (Endless Catacombs).
static func generate(run_seed: int, depth: int, theme: int = -1) -> MapData:
	for attempt in 40:
		var m := _attempt(run_seed, depth, attempt, theme if theme >= 0 else (depth - 1) % 3)
		if m != null and m.validate().is_empty():
			return m
	push_error("Dungeon generation failed for seed %d depth %d" % [run_seed, depth])
	return Handcrafted.fallback(depth)


static func _attempt(run_seed: int, depth: int, attempt: int, theme_index: int) -> MapData:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, depth, attempt])
	var theme: Dictionary = THEMES[theme_index]
	var m := MapData.new(SIZE, SIZE)
	m.title = theme.title
	m.floor_style = theme.floor
	m.wall_style = theme.wall
	m.tint = theme.get("tint", m.tint)
	m.fog = theme.get("fog", m.fog)
	m.ambience = theme.get("ambience", m.ambience)
	if theme_index >= 3:
		m.music = "music_aeon" if theme_index >= 16 else "music_dominion" if theme_index >= 11 else ("music_frontier" if theme_index >= 7 else "music_blackened")

	var rooms: Array[Rect2i] = []
	for i in 200:
		var r := Rect2i(rng.randi_range(2, SIZE - 12), rng.randi_range(2, SIZE - 12), rng.randi_range(5, 9), rng.randi_range(5, 9))
		if rooms.all(func(o: Rect2i) -> bool: return not o.grow(2).intersects(r)):
			rooms.append(r)
		if rooms.size() >= 10:
			break
	if rooms.size() < 7:
		return null
	for r in rooms:
		_carve(m, r)

	# Prim's spanning tree, then two extra loops.
	var linked: Array[int] = [0]
	while linked.size() < rooms.size():
		var best := Vector2i(-1, -1)
		var dist := 1e9
		for a in linked:
			for b in rooms.size():
				if b in linked:
					continue
				var d := Vector2(rooms[a].get_center()).distance_to(Vector2(rooms[b].get_center()))
				if d < dist:
					dist = d
					best = Vector2i(a, b)
		_corridor(m, rooms[best.x].get_center(), rooms[best.y].get_center(), rng)
		linked.append(best.y)
	for i in 2:
		_corridor(m, rooms[rng.randi() % rooms.size()].get_center(), rooms[rng.randi() % rooms.size()].get_center(), rng)

	m.start = rooms[0].get_center()
	var dist_map := m.reachable(m.start)
	var far := 1
	for i in range(1, rooms.size()):
		if dist_map.get(rooms[i].get_center(), 0) > dist_map.get(rooms[far].get_center(), 0):
			far = i
	m.exit = rooms[far].get_center()
	m.add(theme.get("goal", "stairs"), m.exit)

	var vault := _dead_end(m, rng, "door")
	var secret := _dead_end(m, rng, "secret")
	if vault.x < 0 or secret.x < 0:
		return null

	var middle: Array[int] = []
	for i in range(1, rooms.size()):
		if i != far:
			middle.append(i)
	_shuffle(middle, rng)

	m.add("portal", _spot(m, rooms[0], rng), {"to": "sanctuary"})
	m.add("key", _spot(m, rooms[middle[0]], rng))
	var page: String = theme.get("manuscript", Db.manuscripts[(depth - 1) % 3].id)
	if theme.get("goal", "") != "seal" and not theme.has("puzzle"):
		if page != "":
			m.add("manuscript", _spot(m, rooms[middle[1]], rng), {"manuscript": page})
	m.add("shrine", _spot(m, rooms[middle[2]], rng), {"corrupt": true})
	m.add("shrine", _spot(m, rooms[middle[3]], rng), {"corrupt": false})
	m.add("chest", _spot(m, rooms[middle[4 % middle.size()]], rng))

	for i in range(rooms.size()):
		var r := rooms[i]
		m.add("brazier", r.position + Vector2i(0, 0))
		if r.size.x > 6:
			m.add("brazier", r.position + Vector2i(r.size.x - 1, 0))
		for k in rng.randi_range(2, 5):
			var c := _spot(m, r, rng)
			if c.x >= 0:
				var prop: String = theme.props[rng.randi() % theme.props.size()]
				m.add(prop, c)
		if i == 0:
			continue
		var count := rng.randi_range(2, 4) + mini(3, depth / 3)
		for k in count:
			var c := _spot(m, r, rng)
			if c.x >= 0 and Vector2(c).distance_to(Vector2(m.start)) > 9.0:
				var foe: String = theme.foes[rng.randi() % theme.foes.size()]
				m.add("enemy", c, {"enemy": foe})
		if i == far or i == middle[4 % middle.size()]:
			var c := _spot(m, r, rng)
			if c.x >= 0 and Vector2(c).distance_to(Vector2(m.start)) > 9.0:
				var foe: String = theme.foes[rng.randi() % theme.foes.size()]
				m.add("enemy", c, {"enemy": foe, "elite": PREFIXES[rng.randi() % PREFIXES.size()]})

	# Small or crowded layouts are topped up so no floor feels deserted. Cells are
	# drawn from the whole open route, so corridors can hold wanderers too.
	var open_cells: Array = m.reachable(m.start).keys()
	var foes := m.entities.filter(func(e: Dictionary) -> bool: return e.type == "enemy").size()
	for i in 600:
		if foes >= 12:
			break
		var c: Vector2i = open_cells[rng.randi() % open_cells.size()]
		if Vector2(c).distance_to(Vector2(m.start)) > 9.0 and c != m.exit \
				and m.entities.all(func(e: Dictionary) -> bool: return (e.cell as Vector2i).distance_squared_to(c) >= 3):
			m.add("enemy", c, {"enemy": theme.foes[rng.randi() % theme.foes.size()]})
			foes += 1

	for i in 6 + depth:
		var r := rooms[1 + rng.randi() % (rooms.size() - 1)]
		var c := _spot(m, r, rng)
		if c.x >= 0:
			m.add(theme.get("hazard", "trap"), c)
	# Story objects are placed last so earlier floors keep their exact layouts.
	if theme.has("relic") and not _place_anywhere(m, rng, "relic", {"relic": theme.relic}):
		return null
	for i in int(theme.get("cages", 0)):
		if not _place_anywhere(m, rng, "cage", {}):
			return null
	if theme.has("npc") and not _place_anywhere(m, rng, "npc", {"npc": theme.npc}):
		return null
	if theme.has("puzzle"):
		for colour: String in ["emerald", "gold", "violet"]:
			if not _place_anywhere(m, rng, "lens", {"colour": colour}):
				return null
		if not _place_anywhere(m, rng, "stele", {}):
			return null
	for i in int(theme.get("vats", 0)):
		if not _place_anywhere(m, rng, "vat", {}):
			return null
	if theme.has("pylons"):
		for i in 4:
			if not _place_anywhere(m, rng, "pylon", {"index": i}):
				return null
		if not _place_anywhere(m, rng, "stele", {}):
			return null
	# Phantoms: shapes among the real ones that cannot wound.
	if theme.has("phantoms"):
		var open_floor: Array = m.reachable(m.start).keys()
		var made := 0
		for i in 600:
			if made >= int(theme.phantoms):
				break
			var c: Vector2i = open_floor[rng.randi() % open_floor.size()]
			if Vector2(c).distance_to(Vector2(m.start)) > 8.0 and c != m.exit \
					and m.entities.all(func(e: Dictionary) -> bool: return (e.cell as Vector2i).distance_squared_to(c) >= 3):
				m.add("enemy", c, {"enemy": theme.foes[rng.randi() % theme.foes.size()], "phantom": true})
				made += 1
	if theme.has("rifts"):
		for i in 3:
			if not _place_anywhere(m, rng, "rift", {"world": i + 1}):
				return null
	m.build_walls()
	return m


## A solid or quest object in open ground: all eight neighbours must be floor.
static func _place_anywhere(m: MapData, rng: RandomNumberGenerator, type: String, extra: Dictionary) -> bool:
	var cells: Array = m.reachable(m.start).keys()
	for i in 400:
		var c: Vector2i = cells[rng.randi() % cells.size()]
		if Vector2(c).distance_to(Vector2(m.start)) < 8.0:
			continue
		var open := true
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				open = open and m.get_cell(c + Vector2i(dx, dy)) == MapData.FLOOR
		if open and m.entities.all(func(e: Dictionary) -> bool: return (e.cell as Vector2i).distance_squared_to(c) >= 4):
			m.add(type, c, extra)
			return true
	return false


static func _carve(m: MapData, r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			m.set_cell(Vector2i(x, y), MapData.FLOOR)


static func _corridor(m: MapData, a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	var corner := Vector2i(b.x, a.y) if rng.randf() < 0.5 else Vector2i(a.x, b.y)
	for seg: Array in [[a, corner], [corner, b]]:
		var p: Vector2i = seg[0]
		var q: Vector2i = seg[1]
		var step := Vector2i(signi(q.x - p.x), signi(q.y - p.y))
		while true:
			_carve(m, Rect2i(p, Vector2i(2, 2)))
			if p == q:
				break
			p += step


## A 4x4 chamber reached by a one-cell passage blocked by a door of `kind`.
static func _dead_end(m: MapData, rng: RandomNumberGenerator, kind: String) -> Vector2i:
	var dirs: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	for i in 600:
		var from := Vector2i(rng.randi_range(3, SIZE - 4), rng.randi_range(3, SIZE - 4))
		var d: Vector2i = dirs[rng.randi() % 4]
		var side := Vector2i(d.y, d.x)
		if m.get_cell(from) != MapData.FLOOR:
			continue
		var centre := from + d * 5
		var room := Rect2i(centre - Vector2i(2, 2), Vector2i(4, 4))
		var free := true
		var area := room.grow(1)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				if x < 1 or y < 1 or x >= SIZE - 1 or y >= SIZE - 1 or m.get_cell(Vector2i(x, y)) != MapData.VOID:
					free = false
		for k in range(1, 3):
			for s in [-1, 0, 1]:
				if m.get_cell(from + d * k + side * s) != MapData.VOID:
					free = false
		if not free:
			continue
		_carve(m, room)
		var p := from + d
		while m.get_cell(p) != MapData.FLOOR:
			m.set_cell(p, MapData.FLOOR)
			p += d
		m.add(kind, from + d)
		m.add("chest", centre, {"rich": true, "hidden_room": true})
		return centre
	return Vector2i(-1, -1)


## A free floor cell inside a room, away from walls and other objects.
static func _spot(m: MapData, r: Rect2i, rng: RandomNumberGenerator) -> Vector2i:
	for i in 40:
		var c := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 1, r.end.y - 2))
		if c == m.start or c == m.exit:
			continue
		if m.entities.all(func(e: Dictionary) -> bool: return (e.cell as Vector2i).distance_squared_to(c) >= 3):
			return c
	return Vector2i(-1, -1)


static func _shuffle(a: Array[int], rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := a[i]
		a[i] = a[j]
		a[j] = t
