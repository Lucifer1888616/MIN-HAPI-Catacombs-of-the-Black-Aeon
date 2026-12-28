class_name SkillTree
extends Control
## One class's arts as a tree: roots across the top, what grows from them below.

const CELL := Vector2(72, 72)
const NODE := 30.0

var _links: Array = []  # [from, to, lit]


func _init(class_id: String, chosen: String, on_pick: Callable) -> void:
	var c := Game.character
	var ids: Array = Array(Db.class_def(class_id).skills)
	var children: Dictionary = {}
	var roots: Array = []
	for id: String in ids:
		var parent: String = Db.skill(id).requires
		if parent == "":
			roots.append(id)
		else:
			children[parent] = children.get(parent, []) + [id]
	var at: Dictionary = {}
	var x := 0.0
	for id: String in roots:
		x += _place(id, x, 0, children, at)
	custom_minimum_size = Vector2(maxf(362.0, x * CELL.x), 3 * CELL.y)
	for id: String in ids:
		var sk: SkillDef = Db.skill(id)
		var rank := int(c.skill_ranks.get(id, 0))
		var b := Button.new()
		b.position = at[id]
		b.size = Vector2(NODE, NODE)
		b.text = "%d/%d" % [rank, sk.max_rank]
		b.add_theme_font_size_override("font_size", UI.MIN_SIZE)
		b.tooltip_text = sk.name
		var fill := StyleBoxFlat.new()
		fill.bg_color = sk.color.darkened(0.5) if rank > 0 else Color(0.11, 0.09, 0.13)
		if sk.kind == "passive" and rank > 0:
			fill.bg_color = Color(0.45, 0.33, 0.12)
		fill.border_color = UI.EMERALD if id == chosen else (UI.GOLD if c.skill_block_reason(id) == "" else Color(0.4, 0.33, 0.25))
		fill.set_border_width_all(2 if id == chosen else 1)
		fill.set_corner_radius_all(0 if sk.kind != "passive" else 15)
		b.add_theme_stylebox_override("normal", fill)
		b.add_theme_stylebox_override("hover", fill)
		b.add_theme_stylebox_override("pressed", fill)
		b.pressed.connect(func() -> void: on_pick.call(id))
		add_child(b)
		var name_label := UI.label(sk.name, UI.PARCH if rank > 0 else UI.DIM, 7, int(CELL.x) - 2)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.position = at[id] + Vector2((NODE - CELL.x) / 2.0 + 1.0, NODE)
		name_label.add_theme_constant_override("line_spacing", -3)
		add_child(name_label)
		if sk.requires != "":
			_links.append([at[sk.requires] + Vector2(NODE / 2, NODE + 26), at[id] + Vector2(NODE / 2, 0),
					int(c.skill_ranks.get(sk.requires, 0)) > 0])


## Returns the number of columns this branch occupies.
func _place(id: String, left: float, depth: int, children: Dictionary, at: Dictionary) -> float:
	var width := 0.0
	for child: String in children.get(id, []):
		width += _place(child, left + width, depth + 1, children, at)
	width = maxf(1.0, width)
	at[id] = Vector2((left + width / 2.0) * CELL.x - NODE / 2.0, depth * CELL.y + 2.0)
	return width


func _draw() -> void:
	for link: Array in _links:
		var a: Vector2 = link[0]
		var b: Vector2 = link[1]
		var mid := (a.y + b.y) / 2.0
		var colour := UI.GOLD if link[2] else Color(0.35, 0.3, 0.28)
		draw_polyline(PackedVector2Array([a, Vector2(a.x, mid), Vector2(b.x, mid), b]), colour, 1.0)
