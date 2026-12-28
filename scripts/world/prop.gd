class_name Prop
extends Node2D
## Any placed object. Interactive ones have a non-empty `verb`.

const TEXTURES: Dictionary = {
	"pillar": ["environments/pillar", 1, Vector2(24, 72)],
	"tomb": ["environments/tomb", 1, Vector2(28, 34)],
	"grave": ["environments/grave", 1, Vector2(16, 28)],
	"bones": ["environments/bones", 1, Vector2(20, 18)],
	"monolith": ["environments/monolith", 1, Vector2(36, 88)],
	"statue": ["religious/statue", 1, Vector2(64, 136)],
	"brazier": ["environments/brazier", 6, Vector2(16, 48)],
	"candles": ["environments/candles", 4, Vector2(12, 25)],
	"chest": ["environments/chest_closed", 1, Vector2(20, 28)],
	"shrine": ["religious/shrine", 1, Vector2(24, 44)],
	"manuscript": ["religious/manuscript", 1, Vector2(12, 13)],
	"lectern": ["religious/manuscript", 1, Vector2(12, 24)],
	"portal": ["environments/portal", 8, Vector2(24, 60)],
	"stairs": ["environments/stairs", 1, Vector2(32, 30)],
	"trap": ["environments/trap_idle", 1, Vector2(28, 24)],
	"key": ["interface/icon_key", 1, Vector2(12, 18)],
	"dead_tree": ["environments/dead_tree", 1, Vector2(24, 62)],
	"stump": ["environments/stump", 1, Vector2(16, 20)],
	"armor_stand": ["environments/armor_stand", 1, Vector2(20, 44)],
	"urn": ["environments/urn", 1, Vector2(12, 25)],
	"cage": ["environments/cage", 1, Vector2(24, 46)],
	"seal": ["environments/seal", 1, Vector2(32, 64)],
	"relic": ["religious/paladin_head", 1, Vector2(12, 19)],
	"pool": ["environments/pool", 4, Vector2(28, 15)],
	"frost": ["environments/frost", 1, Vector2(28, 15)],
	"ice_crystal": ["environments/ice_crystal", 1, Vector2(20, 40)],
	"agartha_crystal": ["environments/agartha_crystal", 1, Vector2(20, 40)],
	"lens": ["environments/lens_emerald", 1, Vector2(14, 42)],
	"stele": ["environments/stele", 1, Vector2(16, 40)],
	"eggs": ["environments/eggs", 1, Vector2(20, 30)],
	"vat": ["environments/vat", 1, Vector2(20, 46)],
	"obelisk": ["environments/obelisk", 1, Vector2(16, 54)],
	"gearstack": ["environments/gearstack", 1, Vector2(16, 46)],
	"pylon": ["environments/pylon_off", 1, Vector2(16, 46)],
	"tank": ["environments/tank", 1, Vector2(20, 30)],
	"waymark": ["environments/waymark", 1, Vector2(16, 40)],
	"stash": ["environments/chest_closed", 1, Vector2(20, 28)],
	"record": ["environments/record", 1, Vector2(16, 30)],
	"mirror": ["environments/mirror", 1, Vector2(16, 46)],
	"chains": ["environments/chains", 1, Vector2(12, 46)],
	"rift": ["environments/rift", 6, Vector2(24, 60)],
	"throne": ["environments/throne_speaking", 1, Vector2(20, 52)],
	"grate": ["environments/grate_idle", 1, Vector2(28, 36)],
}
const VERBS: Dictionary = {"chest": "Open", "shrine": "Pray", "manuscript": "Take", "lectern": "Read", "portal": "Enter",
		"stairs": "Descend", "statue": "Behold", "key": "Take", "door": "Unlock", "npc": "Speak", "monolith": "Examine", "secret": "Search", "relic": "Take", "cage": "Free", "seal": "Confront", "lens": "Wake", "stele": "Read", "vat": "Open", "pylon": "Throw", "rift": "Step through", "throne": "Answer", "waymark": "Walk", "stash": "Open", "record": "Listen"}
const NAMES: Dictionary = {"chest": "Chest", "shrine": "Shrine of Min-Hapi", "manuscript": "Manuscript", "lectern": "Sacred Library",
		"portal": "Portal", "stairs": "Stair to the depths", "statue": "Min-Hapi of the Seven Arms", "key": "Crypt Key",
		"door": "Vault Door", "monolith": "The Black Monolith", "secret": "Loose stonework", "relic": "A Knight's Head", "cage": "Caged captive", "seal": "The Black Seal", "lens": "Star lens", "stele": "Carved stele", "vat": "Continuity vat", "pylon": "Power pylon", "rift": "A rift", "throne": "Archonic throne", "waymark": "Road to the Monastery", "stash": "Your chest", "record": "Resonance recording"}

var type := ""
var data: Dictionary = {}
var wpos := Vector2.ZERO
var verb := ""
var label := ""
var sprite := Sprite2D.new()
var _frames := 1
var _time := 0.0
var trap_time := 0.0
## The drawn person, for those who are people.
var figure: SpriteRig
## Fire grates cycle on their own.
var lit := false


func setup(e: Dictionary, wall_style: String) -> void:
	type = e.type
	data = e
	wpos = Vector2(e.cell) + Vector2(0.5, 0.5)
	position = Iso.to_screen(wpos)
	verb = VERBS.get(type, "")
	label = NAMES.get(type, "")
	sprite.centered = false
	add_child(sprite)
	if type == "door" or type == "secret":
		sprite.texture = load("res://assets/environments/wall_%s.png" % wall_style)
		sprite.offset = Vector2(-32, 16 - sprite.texture.get_height())
		sprite.modulate = Color(1.35, 1.0, 0.6) if type == "door" else Color(1, 1, 1)
		return
	if type == "glass":
		_hang("res://assets/religious/stained_glass.png", Vector2(0, -40))
		return
	if type == "banner":
		_hang("res://assets/religious/banner.png", Vector2(0, -30))
		return
	if not TEXTURES.has(type):
		return
	var t: Array = TEXTURES[type]
	_set_texture(t[0])
	_frames = t[1]
	sprite.hframes = _frames
	sprite.offset = -(t[2] as Vector2)
	_time = randf() * 4.0
	if type == "throne":
		label = "The Throne " + Screens.THRONES[data.principle][0]
	if type == "stash":
		sprite.modulate = Color(0.75, 1.1, 0.9)
	if type == "lens":
		_set_texture("environments/lens_" + str(data.colour))
		label = str(data.colour).capitalize() + " lens"
	if type == "relic" and data.relic == "sun_stone":
		_set_texture("religious/sun_stone")
		label = "The Sun Stone"
	if type == "shrine" and data.get("corrupt", false):
		_set_texture("religious/shrine_corrupt")
		label = "Corrupted Shrine"
		verb = "Purify"
	if type in ["trap", "bones", "pool", "grate", "frost"]:
		z_index = -1
	if type == "key":
		sprite.scale = Vector2(0.75, 0.75)


## Skews flat art so that it lies on a wall face.
func _hang(path: String, at: Vector2) -> void:
	var tex: Texture2D = load(path)
	sprite.texture = tex
	var on_left_wall: bool = data.cell.x == 0
	var size := tex.get_size()
	var slope := -0.5 if on_left_wall else 0.5
	var face := Vector2(16, 8) if on_left_wall else Vector2(-16, 8)
	if not on_left_wall:
		face = Vector2(-16, 8)
	sprite.transform = Transform2D(Vector2(1, slope), Vector2(0, 1), Vector2.ZERO)
	sprite.scale = Vector2.ONE
	sprite.transform.origin = face + at - Vector2(size.x / 2.0, size.y / 2.0 + slope * size.x / 2.0)
	z_index = 1


func _set_texture(name: String) -> void:
	sprite.texture = load("res://assets/%s.png" % name)


func open_chest() -> void:
	_set_texture("environments/chest_open")
	verb = ""


func empty_cage() -> void:
	_set_texture("environments/cage_open")
	verb = ""
	label = "Empty cage"


func silence() -> void:
	_set_texture("environments/throne_silent")
	verb = ""
	label = "A silent throne"


func empty_vat() -> void:
	_set_texture("environments/vat_open")
	verb = ""
	label = "Empty vat"


func show_lit(on: bool) -> void:
	_set_texture("environments/pylon_on" if on else "environments/pylon_off")
	label = "Power pylon (burning)" if on else "Power pylon (dark)"


func purify() -> void:
	data["corrupt"] = false
	_set_texture("religious/shrine")
	label = NAMES.shrine
	verb = "Pray"


func spring() -> void:
	trap_time = 1.6
	_set_texture("environments/trap_up")


func approach_point(from: Vector2) -> Vector2:
	var cell := Vector2i(wpos.floor())
	var best := wpos
	var dist := 1e9
	for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var p := Vector2(cell + d) + Vector2(0.5, 0.5)
		if (get_parent().get_parent() as Level).is_clear(p, 0.25) and p.distance_to(from) < dist:
			dist = p.distance_to(from)
			best = p
	return best


func _process(delta: float) -> void:
	if figure != null:
		figure.advance(delta)
		if figure.anim != "idle" and not figure.busy():
			figure.play("idle")
	if _frames > 1:
		_time += delta
		sprite.frame = int(_time * 9.0) % _frames
	if type == "grate":
		_time += delta
		var now := fmod(_time, 3.4) > 2.2
		if now != lit:
			lit = now
			_set_texture("environments/grate_up" if lit else "environments/grate_idle")
	if trap_time > 0.0:
		trap_time -= delta
		if trap_time <= 0.0 and type == "trap":
			_set_texture("environments/trap_idle")
