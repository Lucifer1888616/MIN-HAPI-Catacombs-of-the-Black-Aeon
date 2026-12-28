class_name HUD
extends Control
## Globes, hotbar, messages, objective, boss bar and automap, all drawn in one pass.

var main: Node
var automap := 0  # 0 off, 1 overlay
var _log: Array = []  # [text, color, time left]
var _tex: Dictionary = {}


func _init(p_main: Node) -> void:
	main = p_main
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: String in ["globe_health", "globe_spirit", "globe_empty", "globe_ring", "slot", "icon_potion_health", "icon_potion_spirit", "icon_potion_purify"]:
		_tex[n] = load("res://assets/interface/%s.png" % n)


func _ready() -> void:
	Game.message.connect(_on_message)


func _on_message(text: String, color: Color) -> void:
	_log.append([text, color, 5.0])
	if _log.size() > 5:
		_log.pop_front()


func _process(delta: float) -> void:
	if not get_tree().paused:
		for m: Array in _log:
			m[2] -= delta
		_log = _log.filter(func(m: Array) -> bool: return m[2] > 0.0)
	queue_redraw()


func _text(at: Vector2, text: String, color: Color = UI.PARCH, size: int = 10, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	size = UI.fit(size + 2)
	draw_string_outline(UI.body_font, at, text, align, width, size, 3, Color(0, 0, 0, 0.9 * color.a))
	draw_string(UI.body_font, at, text, align, width, size, color)


func _globe(at: Vector2, tex: String, fraction: float, value: float) -> void:
	draw_texture(_tex.globe_empty, at)
	var f := clampf(fraction, 0.0, 1.0)
	var top := 7.0 + 58.0 * (1.0 - f)
	draw_texture_rect_region(_tex[tex], Rect2(at + Vector2(0, top), Vector2(72, 72 - top)), Rect2(0, top, 72, 72 - top))
	draw_texture(_tex.globe_ring, at)
	_text(at + Vector2(0, 40), str(int(ceilf(value))), Color(1, 1, 1, 0.9), 10, 72, HORIZONTAL_ALIGNMENT_CENTER)


func _bar(rect: Rect2, fraction: float, color: Color) -> void:
	draw_rect(rect.grow(1), Color(0.05, 0.02, 0.05, 0.9))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(fraction, 0.0, 1.0), rect.size.y)), color)


func _draw() -> void:
	var level: Level = main.get("level")
	if level == null or level.player == null:
		return
	var p := level.player
	var c := p.character
	if automap > 0:
		_draw_automap(level)

	_globe(Vector2(2, 286), "globe_health", c.hp / c.stat("max_hp"), c.hp)
	_globe(Vector2(566, 286), "globe_spirit", c.spirit / c.stat("max_spirit"), c.spirit)
	if p.barrier > 0.0:
		_text(Vector2(2, 284), "warded %d" % p.barrier, Color(0.6, 0.9, 1.0), 8)
	for slot: String in c.equipment:
		var worn: ItemInstance = c.equipment[slot]
		if worn != null and worn.broken():
			_text(Vector2(0, 300), "Your %s is broken. The chandler can repair it." % worn.def().name, Color(1.0, 0.45, 0.35), 9, 640, HORIZONTAL_ALIGNMENT_CENTER)
			break
	if p.poison_time > 0.0:
		_text(Vector2(50, 284), "poisoned", Color(0.6, 0.9, 0.3), 8)

	var bar := c.hotbar()
	for i in 4:
		var at := Vector2(214 + i * 30, 328)
		draw_texture_rect(_tex.slot, Rect2(at, Vector2(28, 28)), false)
		if i < bar.size():
			var sk: SkillDef = Db.skill(bar[i])
			var afford := c.spirit >= sk.cost
			draw_circle(at + Vector2(14, 14), 11, Color(sk.color.darkened(0.45), 1.0 if afford else 0.35))
			_text(at + Vector2(0, 18), sk.name.substr(0, 2), Color.WHITE if afford else UI.DIM, 10, 28, HORIZONTAL_ALIGNMENT_CENTER)
			var cd: float = p.cooldowns.get(sk.id, 0.0)
			if cd > 0.0:
				draw_rect(Rect2(at, Vector2(28, 28.0 * clampf(cd / sk.cooldown, 0.0, 1.0))), Color(0, 0, 0, 0.7))
		_text(at + Vector2(2, 8), str(i + 1), UI.GOLD, 8)
	var potions: Array = [["potion_health", "potion_health"], ["potion_spirit", "potion_spirit"], ["potion_purify", "potion_purify"]]
	for i in 3:
		var at := Vector2(340 + i * 30, 328)
		draw_texture_rect(_tex.slot, Rect2(at, Vector2(28, 28)), false)
		var n := c.inventory.count(potions[i][0])
		draw_texture(_tex["icon_" + potions[i][1]], at + Vector2(2, 2), Color.WHITE if n > 0 else Color(1, 1, 1, 0.25))
		_text(at + Vector2(2, 8), ["Q", "E", "R"][i], UI.GOLD, 8)
		_text(at + Vector2(0, 26), str(n), UI.PARCH, 8, 26, HORIZONTAL_ALIGNMENT_RIGHT)

	_bar(Rect2(214, 322, 216, 2), c.stamina / 100.0, Color(0.85, 0.7, 0.3))
	_bar(Rect2(214, 357, 216, 2), float(c.xp) / CombatMath.xp_for_level(c.level), Color(0.55, 0.4, 0.95))
	_text(Vector2(80, 354), "Lv %d%s" % [c.level, " +%d" % Game.ng_plus if Game.ng_plus > 0 else ""], UI.GOLD, 10)
	_text(Vector2(478, 354), "%d gold" % c.gold, UI.GOLD, 10, 80, HORIZONTAL_ALIGNMENT_RIGHT)
	if c.corruption >= 1.0:
		_text(Vector2(478, 336), "Corruption", Color(0.8, 0.55, 1.0), 8)
		_bar(Rect2(478, 339, 80, 3), c.corruption / 100.0, Color(0.6, 0.25, 0.85))
	if c.attribute_points > 0 or c.can_learn_any():
		_text(Vector2(80, 340), "Points! C / K", UI.EMERALD, 9)

	_text(Vector2(0, 12), level.map.title, UI.GOLD, 10, 640, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 12.0
	var active := "ashes"
	for q: String in ["blackened", "frontier", "dominion", "aeon"]:
		if Game.quest_stage(q) >= 0:
			active = q
	if Game.quest_stage(active) >= 0 and not Game.quest_done(active):
		var lines := _wrap(Db.quests[active].stages[Game.quest_stage(active)], 32)
		for line in lines:
			_text(Vector2(6, y), line, UI.PARCH, 8)
			y += 10.0
	y = 232.0
	for m: Array in _log:
		var col: Color = m[1]
		col.a = clampf(m[2], 0.0, 1.0)
		_text(Vector2(8, y), m[0], col, 9)
		y += 10.0

	var hover := level.enemy_under_mouse()
	var boss: Enemy = null
	for e in level.enemies:
		if e.def.behavior == "boss" and not e.dead and not e.illusion and e.state != Enemy.State.IDLE:
			boss = e
	if boss != null:
		_text(Vector2(0, 26), boss.def.name, Color(1.0, 0.6, 0.3), 10, 640, HORIZONTAL_ALIGNMENT_CENTER)
		_bar(Rect2(170, 30, 300, 6), boss.hp / boss.max_hp, Color(0.75, 0.2, 0.1))
	elif hover != null:
		_text(Vector2(0, 26), hover.display_name(), Color(1.0, 0.75, 0.4) if hover.elite != "" else UI.PARCH, 10, 640, HORIZONTAL_ALIGNMENT_CENTER)
		_bar(Rect2(250, 30, 140, 4), hover.hp / hover.max_hp, Color(0.75, 0.15, 0.15))
	var near := level.nearest_interactable(p.wpos, 1.8)
	if near != null:
		_text(Vector2(0, 312), "[F] %s %s" % [near.get("verb"), near.get("label")], UI.EMERALD, 9, 640, HORIZONTAL_ALIGNMENT_CENTER)


func _wrap(text: String, chars: int) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for w in text.split(" "):
		if line.length() + w.length() > chars and line != "":
			out.append(line)
			line = w
		else:
			line = w if line == "" else line + " " + w
	out.append(line)
	return out


func _draw_automap(level: Level) -> void:
	var origin := Vector2(320, 170) - Iso.to_screen(level.player.wpos) / 5.0
	for cell: Vector2i in level.explored:
		var kind := level.map.get_cell(cell)
		var at := origin + Iso.to_screen(Vector2(cell) + Vector2(0.5, 0.5)) / 5.0
		if kind == MapData.WALL:
			draw_rect(Rect2(at - Vector2(5, 1.5), Vector2(10, 3)), Color(0.95, 0.8, 0.45, 0.8))
		elif kind == MapData.FLOOR:
			draw_rect(Rect2(at - Vector2(4, 2), Vector2(8, 4)), Color(0.6, 0.55, 0.7, 0.22))
	var marks := {"stairs": Color(1, 0.4, 0.3), "portal": Color(0.4, 1.0, 0.8), "shrine": Color(0.4, 1.0, 0.4), "chest": Color(1.0, 0.9, 0.3), "door": Color(1.0, 0.6, 0.2), "seal": Color(1.0, 0.3, 0.6), "cage": Color(0.9, 0.9, 0.9), "relic": Color(0.3, 1.0, 0.6), "lens": Color(0.6, 0.8, 1.0), "stele": Color(0.8, 0.8, 1.0), "vat": Color(0.5, 1.0, 0.7), "rift": Color(0.8, 0.6, 1.0), "throne": Color(1.0, 0.8, 0.3), "waymark": Color(0.8, 0.9, 1.0), "stash": Color(0.6, 1.0, 0.8), "record": Color(0.5, 0.8, 1.0), "pylon": Color(1.0, 0.4, 0.6), "npc": Color(0.6, 0.8, 1.0)}
	for prop in level.props:
		# Pilgrims are shown where the shrines and leaves are before they find them.
		var sought: bool = Game.mode == Game.Mode.PILGRIMAGE and prop.type in ["shrine", "manuscript"]
		if prop.type == "manuscript" and (sought or level.explored.has(Vector2i(prop.wpos.floor()))):
			draw_rect(Rect2(origin + prop.position / 5.0 - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.95, 0.7))
		if marks.has(prop.type) and (sought or level.explored.has(Vector2i(prop.wpos.floor()))):
			draw_rect(Rect2(origin + prop.position / 5.0 - Vector2(2, 2), Vector2(4, 4)), marks[prop.type])
	draw_circle(origin + level.player.position / 5.0, 2.5, Color.WHITE)
