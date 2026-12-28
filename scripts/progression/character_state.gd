class_name CharacterState
extends RefCounted
## Everything persistent about the Pilgrim.

const ATTRIBUTES: Array[String] = ["strength", "dexterity", "vitality", "intellect", "willpower", "discernment"]
const SLOTS: Array[String] = ["weapon", "offhand", "head", "body", "amulet", "ring"]

var uid := ""
var name := "Pilgrim"
var class_id := "knight"
var tint := 0
var level := 1
var xp := 0
var attribute_points := 0
var skill_points := 1
var base: Dictionary = {}
var skill_ranks: Dictionary = {}
var gold := 60
var hp := 1.0
var spirit := 1.0
var stamina := 100.0
var corruption := 0.0
var inventory := Inventory.new()
## The chest in the Sanctuary.
var stash := Inventory.new()
var equipment: Dictionary = {}
var religion := Religion.new()
## Sworn brotherhood ("" for none) and the highest rank ever attained in each.
var brotherhood := ""
var standing: Dictionary = {}
## Distinct places whose shrine has been prayed at, and pilgrimage gifts taken.
var shrines: Array = []
var gifts: Array = []

var _stats: Dictionary = {}


static func create(p_name: String, p_class: String, p_tint: int = 0) -> CharacterState:
	var c := CharacterState.new()
	var cd: ClassDef = Db.class_def(p_class)
	c.uid = "%d-%d" % [Time.get_unix_time_from_system(), randi()]
	c.name = p_name
	c.class_id = p_class
	c.tint = p_tint
	for a: String in ATTRIBUTES:
		c.base[a] = int(cd.attributes.get(a, 10))
	for id: String in cd.start_items:
		var it := ItemInstance.make(id)
		c.equipment[it.def().slot] = it
	c.skill_ranks[cd.skills[0]] = 1
	c.skill_points = 0
	c.inventory.add(ItemInstance.make("potion_health", 4))
	c.inventory.add(ItemInstance.make("potion_spirit", 2))
	c.inventory.add(ItemInstance.make("scroll_identify", 2))
	c.refresh()
	c.restore()
	return c


func class_def() -> ClassDef:
	return Db.class_def(class_id)


func restore() -> void:
	hp = stat("max_hp")
	spirit = stat("max_spirit")
	stamina = 100.0


func stat(k: String) -> float:
	if _stats.is_empty():
		refresh()
	return _stats.get(k, 0.0)


## Recomputes derived statistics from attributes, gear, skills and devotion.
func refresh() -> void:
	var b: Dictionary = {}
	var sets: Dictionary = {}
	for slot: String in equipment:
		var it: ItemInstance = equipment[slot]
		if it == null or it.broken():
			continue
		_merge(b, it.bonuses())
		var sid := it.def().set_id
		if sid != "":
			sets[sid] = int(sets.get(sid, 0)) + 1
	for sid: String in sets:
		if sets[sid] >= 2:
			_merge(b, Loot.SETS[sid].two)
	for id: String in skill_ranks:
		var sk: SkillDef = Db.skill(id)
		if sk != null and sk.kind == "passive":
			for k: String in sk.passive:
				b[k] = b.get(k, 0) + sk.passive[k] * skill_ranks[id]
	_merge(b, religion.bonuses())
	_merge(b, Brotherhoods.bonuses(brotherhood, int(standing.get(brotherhood, 0))))

	var s: Dictionary = {}
	for a: String in ATTRIBUTES:
		s[a] = float(base.get(a, 10)) + float(b.get(a, 0))
	s.max_hp = 30.0 + s.vitality * 3.0 + level * 4.0 + b.get("max_hp", 0)
	s.max_spirit = 15.0 + s.willpower * 1.6 + s.intellect * 0.8 + level * 2.0 + b.get("max_spirit", 0)
	var armor: float = s.dexterity * 0.2 + b.get("armor", 0)
	var dmin := 2.0
	var dmax := 5.0
	var attack_time := 0.55
	var attack_range := 1.3
	var style := "melee"
	for slot: String in equipment:
		var it: ItemInstance = equipment[slot]
		if it == null or it.broken():
			continue
		var d := it.def()
		var q := 1.15 if it.rarity == 1 else 1.0
		armor += d.armor * q
		if slot == "weapon":
			dmin = d.dmg_min * q
			dmax = d.dmg_max * q
			attack_time = d.attack_time
			attack_range = d.attack_range
			style = d.style
	var scale: float = s.dexterity if style == "bow" else s.strength
	if class_id == "ascetic":
		scale = (s.strength + s.dexterity) * 0.62
		if style == "staff":
			dmin += 2.0 + level * 0.6
			dmax += 4.0 + level * 0.9
	var mult: float = (1.0 + scale / 80.0) * (1.0 + b.get("damage_pct", 0) / 100.0)
	s.dmg_min = dmin * mult
	s.dmg_max = dmax * mult
	s.armor = armor * (1.0 + b.get("armor_pct", 0) / 100.0)
	s.attack_time = attack_time / (1.0 + b.get("attack_speed", 0) / 100.0)
	s.attack_range = attack_range
	s.ranged = 1.0 if style == "bow" else 0.0
	s.move_speed = 3.4 * (1.0 + b.get("move_speed", 0) / 100.0)
	s.crit = minf(60.0, 3.0 + s.dexterity * 0.12 + b.get("crit", 0))
	s.block = minf(60.0, b.get("block", 0))
	s.spell_power = float(b.get("spell_power", 0))
	s.resist_physical = 0.0
	s.resist_sacred = 0.0
	s.resist_fire = minf(75.0, b.get("resist_fire", 0))
	s.resist_poison = minf(75.0, b.get("resist_poison", 0) + s.vitality * 0.2)
	s.resist_shadow = minf(75.0, b.get("resist_shadow", 0) + s.discernment * 0.3)
	s.resist_frost = minf(75.0, b.get("resist_frost", 0) + s.vitality * 0.15)
	s.corruption_resist = clampf(s.willpower * 0.4 + b.get("corruption_resist", 0), -50.0, 80.0)
	s.hp_regen = 0.25 + float(b.get("hp_regen", 0))
	s.spirit_regen = 1.0 + s.willpower * 0.03 + b.get("spirit_regen", 0)
	_stats = s
	hp = minf(hp, s.max_hp)
	spirit = minf(spirit, s.max_spirit)


func _merge(into: Dictionary, from: Dictionary) -> void:
	for k: String in from:
		into[k] = into.get(k, 0) + from[k]


## Returns the number of levels gained.
func gain_xp(amount: int) -> int:
	var gained := 0
	xp += amount
	while level < CombatMath.MAX_LEVEL and xp >= CombatMath.xp_for_level(level):
		xp -= CombatMath.xp_for_level(level)
		level += 1
		gained += 1
		attribute_points += 5
		skill_points += 1
		for a: String in class_def().growth:
			base[a] += int(class_def().growth[a])
	if level >= CombatMath.MAX_LEVEL:
		xp = 0
	if gained > 0:
		refresh()
		restore()
	return gained


func spend_attribute(a: String) -> bool:
	if attribute_points <= 0 or not a in ATTRIBUTES:
		return false
	attribute_points -= 1
	base[a] += 1
	refresh()
	return true


## Skills of other classes are open from level 8 at double cost (hybrid builds).
func skill_cost(id: String) -> int:
	return 1 if Db.skill(id).class_id == class_id else 2


func skill_block_reason(id: String) -> String:
	var sk: SkillDef = Db.skill(id)
	var foreign := sk.class_id != class_id
	if int(skill_ranks.get(id, 0)) >= sk.max_rank:
		return "Mastered"
	if level < (maxi(8, sk.required_level + 6) if foreign else sk.required_level):
		return "Requires level %d" % (maxi(8, sk.required_level + 6) if foreign else sk.required_level)
	if sk.requires != "" and int(skill_ranks.get(sk.requires, 0)) < 1:
		return "Requires " + Db.skill(sk.requires).name
	if skill_points < skill_cost(id):
		return "Needs %d skill point(s)" % skill_cost(id)
	return ""


func learn(id: String) -> bool:
	if skill_block_reason(id) != "":
		return false
	skill_points -= skill_cost(id)
	skill_ranks[id] = int(skill_ranks.get(id, 0)) + 1
	refresh()
	return true


func can_learn_any() -> bool:
	return skill_points > 0 and Db.skills.keys().any(func(id: String) -> bool: return skill_block_reason(id) == "")


## The first four learned active skills, own class first.
func hotbar() -> Array[String]:
	var out: Array[String] = []
	var ordered: Array = Array(class_def().skills)
	for id: String in skill_ranks:
		if not id in ordered:
			ordered.append(id)
	for id: String in ordered:
		if int(skill_ranks.get(id, 0)) > 0 and Db.skill(id).kind != "passive" and out.size() < 4:
			out.append(id)
	return out


func equip_block_reason(it: ItemInstance) -> String:
	var d := it.def()
	if not it.is_equipment():
		return "Cannot be worn"
	if not it.identified:
		return "Identify it first"
	if level < d.level:
		return "Requires level %d" % d.level
	if stat("strength") < d.req_str:
		return "Requires %d strength" % d.req_str
	if stat("dexterity") < d.req_dex:
		return "Requires %d dexterity" % d.req_dex
	if stat("intellect") < d.req_int:
		return "Requires %d intellect" % d.req_int
	return ""


## What wearing `it` would change, as "+4 armor" lines. Empty if nothing would.
func compare(it: ItemInstance) -> PackedStringArray:
	var out: PackedStringArray = []
	if not it.is_equipment() or not it.identified:
		return out
	var slot := it.def().slot
	var before := _snapshot()
	var kept := equipment.duplicate()
	equipment[slot] = it
	# A bow and a shield cannot be carried together.
	if slot == "weapon" and it.def().style == "bow":
		equipment.erase("offhand")
	elif slot == "offhand" and equipment.has("weapon") and (equipment.weapon as ItemInstance).def().style == "bow":
		equipment.erase("weapon")
	var held := [hp, spirit]
	refresh()
	var after := _snapshot()
	equipment = kept
	refresh()
	hp = held[0]
	spirit = held[1]
	for key: String in before:
		var delta: float = after[key] - before[key]
		# Regeneration is small, so it was scaled by ten above to survive rounding.
		if key.ends_with("per second"):
			if absf(delta) >= 0.5:
				out.append("%+.1f %s" % [delta / 10.0, key])
		elif absf(delta) >= 0.5:
			out.append("%+d %s" % [roundi(delta), key])
	return out


func _snapshot() -> Dictionary:
	var out := {"damage": (stat("dmg_min") + stat("dmg_max")) / 2.0, "armor": stat("armor"), "health": stat("max_hp"),
			"spirit": stat("max_spirit"), "critical %": stat("crit"), "block %": stat("block"), "spell power %": stat("spell_power"),
			"attacks per 10s": 10.0 / stat("attack_time"), "movement %": stat("move_speed") / 3.4 * 100.0,
			"health regained per second": stat("hp_regen") * 10.0, "spirit regained per second": stat("spirit_regen") * 10.0,
			"fire resistance": stat("resist_fire"), "poison resistance": stat("resist_poison"), "shadow resistance": stat("resist_shadow"),
			"frost resistance": stat("resist_frost"), "corruption resistance": stat("corruption_resist")}
	for a: String in ATTRIBUTES:
		out[a] = stat(a)
	return out


## Swaps an inventory item into its slot. Bows and shields exclude each other.
func equip(index: int) -> bool:
	var it := inventory.slots[index]
	if it == null or equip_block_reason(it) != "":
		return false
	var slot := it.def().slot
	var other := ""
	if slot == "weapon" and it.def().style == "bow" and equipment.get("offhand") != null:
		other = "offhand"
	elif slot == "offhand" and equipment.get("weapon") != null and (equipment.weapon as ItemInstance).def().style == "bow":
		other = "weapon"
	var previous: ItemInstance = equipment.get(slot)
	if other != "" and previous != null and inventory.free_slots() < 1:
		return false
	inventory.slots[index] = previous
	equipment[slot] = it
	if other != "":
		inventory.add(equipment[other])
		equipment.erase(other)
	refresh()
	return true


func unequip(slot: String) -> bool:
	var it: ItemInstance = equipment.get(slot)
	if it == null or not inventory.add(it):
		return false
	equipment.erase(slot)
	refresh()
	return true


func add_corruption(amount: float) -> void:
	if amount > 0.0:
		amount *= 1.0 - stat("corruption_resist") / 100.0
	corruption = clampf(corruption + amount, 0.0, 100.0)


func to_dict() -> Dictionary:
	var eq: Dictionary = {}
	for k: String in equipment:
		eq[k] = (equipment[k] as ItemInstance).to_dict()
	return {"uid": uid, "name": name, "class": class_id, "tint": tint, "level": level, "xp": xp,
			"attribute_points": attribute_points, "skill_points": skill_points, "base": base, "skills": skill_ranks,
			"gold": gold, "hp": hp, "spirit": spirit, "corruption": corruption,
			"inventory": inventory.to_array(), "stash": stash.to_array(), "equipment": eq, "religion": religion.to_dict(),
			"brotherhood": brotherhood, "standing": standing, "shrines": shrines, "gifts": gifts}


static func from_dict(d: Dictionary) -> CharacterState:
	var c := CharacterState.new()
	c.uid = d.get("uid", "legacy")
	c.name = d.get("name", "Pilgrim")
	c.class_id = d.get("class", "knight")
	if not Db.classes.has(c.class_id):
		c.class_id = "knight"
	c.tint = int(d.get("tint", 0))
	c.level = int(d.get("level", 1))
	c.xp = int(d.get("xp", 0))
	c.attribute_points = int(d.get("attribute_points", 0))
	c.skill_points = int(d.get("skill_points", 0))
	for a: String in ATTRIBUTES:
		c.base[a] = int(d.get("base", {}).get(a, c.class_def().attributes.get(a, 10)))
	for k: String in d.get("skills", {}):
		if Db.skills.has(k):
			c.skill_ranks[k] = int(d.skills[k])
	c.gold = int(d.get("gold", 0))
	c.corruption = float(d.get("corruption", 0.0))
	c.inventory.from_array(d.get("inventory", []))
	c.stash.from_array(d.get("stash", []))
	for k: String in d.get("equipment", {}):
		var it := ItemInstance.from_dict(d.equipment[k])
		if it != null:
			c.equipment[k] = it
	c.religion.from_dict(d.get("religion", {}))
	c.brotherhood = d.get("brotherhood", "")
	for k: String in d.get("standing", {}):
		c.standing[k] = int(d.standing[k])
	for place: Variant in d.get("shrines", []):
		c.shrines.append(int(place))
	c.gifts = d.get("gifts", [])
	c.refresh()
	c.hp = clampf(float(d.get("hp", c.stat("max_hp"))), 1.0, c.stat("max_hp"))
	c.spirit = clampf(float(d.get("spirit", c.stat("max_spirit"))), 0.0, c.stat("max_spirit"))
	return c
