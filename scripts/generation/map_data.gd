class_name MapData
extends RefCounted
## A level layout: a cell grid plus the things standing on it.

const VOID := 0
const FLOOR := 1
const WALL := 2

var width := 0
var height := 0
var cells := PackedByteArray()
var start := Vector2i.ZERO
var exit := Vector2i(-1, -1)
var title := ""
var floor_style := "crypt"
var wall_style := "crypt"
var safe := false
var tint := Color(0.40, 0.37, 0.50)
var fog := 0.11
var music := "music_dungeon"
var ambience := "amb_dungeon"
## {"type": String, "cell": Vector2i, "id": String, ...}
var entities: Array[Dictionary] = []


func _init(w: int = 0, h: int = 0) -> void:
	width = w
	height = h
	cells.resize(w * h)


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


func get_cell(c: Vector2i) -> int:
	return cells[c.y * width + c.x] if inside(c) else VOID


func set_cell(c: Vector2i, v: int) -> void:
	if inside(c):
		cells[c.y * width + c.x] = v


func add(type: String, cell: Vector2i, extra: Dictionary = {}) -> Dictionary:
	var e := {"type": type, "cell": cell, "id": "%s_%d_%d" % [type, cell.x, cell.y]}
	e.merge(extra, true)
	entities.append(e)
	return e


## Surround every floor cell with walls.
func build_walls() -> void:
	for y in height:
		for x in width:
			var c := Vector2i(x, y)
			if get_cell(c) != VOID:
				continue
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if get_cell(c + Vector2i(dx, dy)) == FLOOR:
						set_cell(c, WALL)


func solid_entity(e: Dictionary) -> bool:
	return e.type in ["pillar", "tomb", "grave", "statue", "monolith", "shrine", "chest", "door", "secret", "brazier", "npc", "lectern", "portal", "cage", "seal", "dead_tree", "armor_stand", "urn", "stump", "lens", "stele", "ice_crystal", "agartha_crystal", "vat", "pylon", "eggs", "obelisk", "gearstack", "tank", "mirror", "chains", "throne", "rift", "waymark", "stash"]


## Cells a walker can reach from `from`. Solid props block; locked and secret doors optionally open.
func reachable(from: Vector2i, open_doors: bool = false) -> Dictionary:
	var blocked: Dictionary = {}
	for e in entities:
		if solid_entity(e) and not (open_doors and e.type in ["door", "secret"]):
			blocked[e.cell] = true
	var seen: Dictionary = {from: 0}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n := c + d
			if not seen.has(n) and get_cell(n) == FLOOR and not blocked.has(n):
				seen[n] = seen[c] + 1
				queue.append(n)
	return seen


## Every interactive thing must be reachable (solid ones from a neighbouring cell).
func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	var closed := reachable(start)
	var opened := reachable(start, true)
	# A solid goal on the exit cell (the Black Seal) is checked by its neighbours below.
	var solid_goal := entities.any(func(e: Dictionary) -> bool: return e.cell == exit and solid_entity(e))
	if exit.x >= 0 and not solid_goal and not closed.has(exit):
		problems.append("exit unreachable")
	for e in entities:
		if not e.type in ["chest", "shrine", "door", "secret", "manuscript", "key", "stairs", "portal", "npc", "lectern", "boss", "enemy", "relic", "cage", "seal", "lens", "stele", "vat", "pylon", "throne", "rift", "waymark", "stash"]:
			continue
		var need_open: bool = e.get("hidden_room", false)
		var reach := opened if need_open else closed
		var ok := reach.has(e.cell)
		if solid_entity(e):
			for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				ok = ok or reach.has(e.cell + d)
		if not ok:
			problems.append("%s unreachable at %s" % [e.type, e.cell])
	return problems
