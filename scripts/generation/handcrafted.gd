class_name Handcrafted
## Story locations drawn by hand.
## # wall  . floor  @ start  S statue  M Moshe  N chandler  H shrine  L lectern  O portal
## B brazier  P pillar  C candles  T tomb  A boss  K monolith  X chest
## R armour stand  G fire grate  J cage

const SANCTUARY: Array[String] = [
	"########################",
	"#B....C....S....C.....B#",
	"#......................#",
	"#..P................P..#",
	"#.............H........#",
	"#...L..............N...#",
	"#..P................P..#",
	"#......M...............#",
	"#......................#",
	"#..P................P..#",
	"#..................O...#",
	"#.........B...B........#",
	"#..P................P..#",
	"#...........@..........#",
	"#B...C............C...B#",
	"########################",
]

const ARENA: Array[String] = [
	"#########################",
	"#####B.....C.K.C.....B###",
	"#####.................###",
	"#####..P.....A.....P..###",
	"#####.................###",
	"#####B...............B###",
	"#####..P...........P..###",
	"#####.................###",
	"#####..P...........P..###",
	"#####.................###",
	"#####B.......H.......B###",
	"###########...###########",
	"###########...###########",
	"#########B.....B#########",
	"#########...@...#########",
	"#########.......#########",
	"#########################",
]

const THRONE: Array[String] = [
	"###########################",
	"####B.R...C.....C...R.B####",
	"####...................####",
	"####..P.....A.......P..####",
	"####...................####",
	"####R.................R####",
	"####..P.............P..####",
	"####...................####",
	"####..P.............P..####",
	"####...................####",
	"####B........H........B####",
	"############...############",
	"############...############",
	"##########B.....B##########",
	"##########...@...##########",
	"##########.......##########",
	"###########################",
]

const TRIBUNAL: Array[String] = [
	"###########################",
	"####B...C.........C...B####",
	"####.J.................####",
	"####...G.....A.....G...####",
	"####...................####",
	"####......G.....G......####",
	"####..P.............P..####",
	"####...G...........G...####",
	"####..P...G.....G...P..####",
	"####...................####",
	"####B........H........B####",
	"############...############",
	"############...############",
	"##########B.....B##########",
	"##########...@...##########",
	"##########.......##########",
	"###########################",
]

const TEMPLE: Array[String] = [
	"###########################",
	"####B.....C..S..C.....B####",
	"####...................####",
	"####..P.....A.......P..####",
	"####...................####",
	"####S.................S####",
	"####..P.............P..####",
	"####...................####",
	"####..P.............P..####",
	"####...................####",
	"####B........H........B####",
	"############...############",
	"############...############",
	"##########B.....B##########",
	"##########...@...##########",
	"##########.......##########",
	"###########################",
]

const HEART: Array[String] = [
	"###########################",
	"####B....C...K...C....B####",
	"####...................####",
	"####..V.....A.......V..####",
	"####...................####",
	"####V......G...G......V####",
	"####...................####",
	"####..V...G.....G...V..####",
	"####...................####",
	"####V.................V####",
	"####B........H........B####",
	"############...############",
	"############...############",
	"##########B.....B##########",
	"##########...@...##########",
	"##########.......##########",
	"###########################",
]

## The halls of the Dominion share a shape; "d" is replaced by each one's furnishing.
const HALL: Array[String] = [
	"###########################",
	"####B.....C.....C.....B####",
	"####...................####",
	"####..d.....A.......d..####",
	"####...................####",
	"####d.................d####",
	"####..d.............d..####",
	"####...................####",
	"####..d.............d..####",
	"####d.................d####",
	"####B........H........B####",
	"############...############",
	"############...############",
	"##########B.....B##########",
	"##########...@...##########",
	"##########.......##########",
	"###########################",
]

## The Seven Archonic Thrones. 1-7 are thrones; nothing here attacks unprovoked.
const THRONES: Array[String] = [
	"###########################",
	"####B.....C.....C.....B####",
	"####.........4.........####",
	"####....3.........5....####",
	"####...................####",
	"####..2.............6..####",
	"####...................####",
	"####..1.............7..####",
	"####...................####",
	"####...................####",
	"####B........H........B####",
	"############...############",
	"############...############",
	"##########B.....B##########",
	"##########...@...##########",
	"##########.......##########",
	"###########################",
]

## Three other Aethyras, reached through the rifts. e is the one who speaks.
const POCKETS: Array = [
	["The Sanctuary That Burned", "ash", [
		"#################",
		"#b..C.......C..b#",
		"#...T...e...T...#",
		"#..b.........b..#",
		"#.P...........P.#",
		"#....b.....b....#",
		"#.P.....@.....P.#",
		"#.......O.......#",
		"#...............#",
		"#...............#",
		"#################"]],
	["The Kingdom of One Voice", "cube", [
		"#################",
		"#Q..B.....B...Q.#",
		"#.......e.......#",
		"#..Q.........Q..#",
		"#...............#",
		"#..Q.........Q..#",
		"#.......@.......#",
		"#.......O.......#",
		"#...............#",
		"#...............#",
		"#################"]],
	["The Pilgrim Who Stayed", "prison", [
		"#################",
		"#m..C.......C..m#",
		"#.......e.......#",
		"#..m.........m..#",
		"#...............#",
		"#..m.........m..#",
		"#.......@.......#",
		"#.......O.......#",
		"#...............#",
		"#...............#",
		"#################"]],
]

const LEGEND: Dictionary = {"b": "bones", "h": "chains", "m": "mirror", "Q": "obelisk", "E": "eggs", "Y": "gearstack", "U": "tank", "V": "agartha_crystal", "R": "armor_stand", "G": "grate", "J": "cage", "S": "statue", "H": "shrine", "L": "lectern", "B": "brazier", "P": "pillar", "C": "candles", "T": "tomb", "K": "monolith", "X": "chest", "O": "portal"}


static func _parse(rows: Array[String]) -> MapData:
	var m := MapData.new(rows[0].length(), rows.size())
	for y in rows.size():
		for x in rows[y].length():
			var ch := rows[y][x]
			var c := Vector2i(x, y)
			if ch == "#":
				m.set_cell(c, MapData.WALL)
				continue
			m.set_cell(c, MapData.FLOOR)
			if ch == "@":
				m.start = c
			elif ch == "M":
				m.add("npc", c, {"npc": "moshe"})
			elif ch == "N":
				m.add("npc", c, {"npc": "chandler"})
			elif ch == "A":
				m.add("boss", c, {"enemy": "abbot"})
			elif LEGEND.has(ch):
				m.add(LEGEND[ch], c)
	return m


static func thrones() -> MapData:
	var m := _parse(THRONES)
	for y in THRONES.size():
		for x in THRONES[y].length():
			if THRONES[y][x] in "1234567":
				m.set_cell(Vector2i(x, y), MapData.FLOOR)
				m.add("throne", Vector2i(x, y), {"principle": Religion.PRINCIPLES[int(THRONES[y][x]) - 1]})
	m.title = "The Seven Computational Thrones"
	m.floor_style = "thrones"
	m.wall_style = "thrones"
	m.music = "music_aeon"
	m.tint = Color(0.50, 0.44, 0.50)
	m.exit = Vector2i(13, 1)
	m.add("stairs", m.exit)
	m.add("portal", Vector2i(11, 15), {"to": "sanctuary"})
	return m


static func pocket(world: int) -> MapData:
	var spec: Array = POCKETS[world - 1]
	var rows: Array[String] = []
	rows.assign(spec[2])
	var m := _parse(rows)
	for y in rows.size():
		var x := rows[y].find("e")
		if x >= 0:
			m.add("npc", Vector2i(x, y), {"npc": ["echo_burned", "echo_crowned", "echo_silent"][world - 1]})
	for e in m.entities:
		if e.type == "portal":
			e["to"] = "labyrinth"
	m.title = spec[0]
	m.floor_style = spec[1]
	m.wall_style = spec[1]
	m.safe = true
	m.music = "music_aeon"
	m.ambience = "amb_dungeon"
	m.tint = [Color(0.55, 0.40, 0.38), Color(0.62, 0.56, 0.70), Color(0.60, 0.60, 0.68)][world - 1]
	m.fog = 0.2
	return m


## A house of the religion, a walk from the Sanctuary. a abbess, h/w/l the masters.
const CLOISTER: Array[String] = [
	"#####################",
	"#B...C....H....C...B#",
	"#.P......a........P.#",
	"#...................#",
	"#.P.h...........w.P.#",
	"#...................#",
	"#.P......l........P.#",
	"#...L...........C...#",
	"#.P.......@.......P.#",
	"#.........O.........#",
	"#...................#",
	"#...................#",
	"#####################",
]


static func monastery() -> MapData:
	var m := _parse(CLOISTER)
	var who := {"a": "abbess", "h": "master_hand", "w": "master_watch", "l": "master_lamp"}
	for y in CLOISTER.size():
		for x in CLOISTER[y].length():
			if who.has(CLOISTER[y][x]):
				m.add("npc", Vector2i(x, y), {"npc": who[CLOISTER[y][x]]})
	for e in m.entities:
		if e.type == "portal":
			e["to"] = "sanctuary"
	m.title = "Monastery of the Quiet Arm"
	m.floor_style = "marble"
	m.wall_style = "marble"
	m.safe = true
	m.music = "music_sanctuary"
	m.ambience = "amb_sanctuary"
	m.tint = Color(0.74, 0.72, 0.84)
	m.fog = 0.05
	return m


static func sanctuary() -> MapData:
	var m := _parse(SANCTUARY)
	m.music = "music_sanctuary"
	m.ambience = "amb_sanctuary"
	m.tint = Color(0.78, 0.74, 0.82)
	m.fog = 0.04
	m.add("waymark", Vector2i(3, 13))
	m.add("stash", Vector2i(17, 5))
	# Once the first road is closed, the King arrives and the Sanctuary changes.
	if Game.quest_done("ashes"):
		m.add("npc", Vector2i(15, 7), {"npc": "jacob"})
		m.add("banner", Vector2i(0, 6))
	if Game.quest_done("blackened"):
		m.add("npc", Vector2i(8, 9), {"npc": "sean"})
	m.title = "Sanctuary of Min-Hapi"
	m.floor_style = "marble"
	m.wall_style = "marble"
	m.safe = true
	for e in m.entities:
		if e.type == "portal":
			e["to"] = "dungeon"
	# Stained glass and banners hang along the two far walls.
	for x in [3, 7, 16, 20]:
		m.add("glass", Vector2i(x, 0))
	for y in [3, 8, 12]:
		m.add("banner", Vector2i(0, y))
	return m


static func arena(depth: int, boss: String = "abbot") -> MapData:
	var rows: Array[String] = []
	var furnishing: String = {"abomination": "E", "sethkhar": "R", "hierophant": "Q", "machine_god": "Y", "guardian": "U"}.get(boss, "")
	if boss == "regent":
		furnishing = "h"
	if furnishing != "":
		for row in HALL:
			rows.append(row.replace("d", furnishing))
	else:
		rows = {"abbot": ARENA, "paladin": THRONE, "inquisitor": TRIBUNAL, "serpent": TEMPLE, "malachar": HEART}[boss]
	var m := _parse(rows)
	for e in m.entities:
		if e.type == "boss":
			e["enemy"] = boss
	if boss == "abbot":
		m.title = "The Royal Catacombs: Chapter House of Ashes"
		m.floor_style = "ash"
		m.wall_style = "ash"
		m.exit = Vector2i(15, 2)
		m.add("portal", Vector2i(10, 15), {"to": "sanctuary"})
		if depth == 3:
			m.add("manuscript", Vector2i(19, 9), {"manuscript": "ms_sky"})
	else:
		var look: Array = {
			"paladin": ["Castle of the Fallen King: The Usurped Throne", "castle", "music_blackened"],
			"inquisitor": ["The Crimson Inquisition: Tribunal", "inquisition", "music_blackened"],
			"serpent": ["The Temple of the Emerald Sun", "temple", "music_frontier"],
			"malachar": ["Agartha: The Heart of Certainty", "agartha", "music_frontier"],
			"abomination": ["The Breeding Vaults: The Seventh Cradle", "vault", "music_dominion"],
			"sethkhar": ["The Amphibinoid Fortress: Command Hall", "fortress", "music_dominion"],
			"hierophant": ["The Martian Reliquary: Sanctum of Ares", "reliquary", "music_dominion"],
			"machine_god": ["The Saturnian Machine Cathedral: Choir of Gears", "machine", "music_dominion"],
			"guardian": ["The Mantid Chambers: The Plan Room", "lab", "music_dominion"],
			"regent": ["The Heart of the Saturnian Enclosure", "heart", "music_aeon"],
		}[boss]
		m.title = look[0]
		m.floor_style = look[1]
		m.wall_style = look[1]
		m.music = look[2]
		m.exit = Vector2i(13, 1)
		m.add("portal", Vector2i(11, 15), {"to": "sanctuary"})
	if depth > 3 and Game.mode == Game.Mode.ENDLESS:
		m.title = "The Endless Catacombs: Ashen Court %d" % depth
	return m


## Only used if generation ever fails: a plain hall with a way down.
static func fallback(depth: int) -> MapData:
	var rows: Array[String] = ["##########", "#...@....#", "#........#", "#........#", "##########"]
	var m := _parse(rows)
	m.title = "Collapsed Passage %d" % depth
	m.exit = Vector2i(7, 3)
	m.add("stairs", m.exit)
	return m
