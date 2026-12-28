class_name ItemInstance
extends RefCounted
## One concrete object: a definition plus rolled rarity, affixes and wear.

const RARITIES: Array[String] = ["Common", "Superior", "Enchanted", "Rare", "Sacred", "Legendary", "Aeonic"]
const COLORS: Array[Color] = [Color(0.86, 0.84, 0.8), Color(0.7, 0.9, 1.0), Color(0.45, 0.65, 1.0), Color(1.0, 0.88, 0.35),
		Color(0.4, 1.0, 0.65), Color(1.0, 0.55, 0.2), Color(0.85, 0.5, 1.0)]

var def_id := ""
var rarity := 0
var affixes: Dictionary = {}
var identified := true
var durability := 0
var qty := 1


static func make(id: String, count: int = 1) -> ItemInstance:
	var it := ItemInstance.new()
	var d: ItemDef = Db.item(id)
	it.def_id = id
	it.qty = count
	it.durability = d.durability
	if d.unique_rarity >= 0:
		it.rarity = d.unique_rarity
	return it


func def() -> ItemDef:
	return Db.item(def_id)


func stackable() -> bool:
	return def().slot in ["potion", "scroll", "material", "key"]


func is_equipment() -> bool:
	return def().slot in ["weapon", "offhand", "body", "head", "amulet", "ring"]


func broken() -> bool:
	return def().durability > 0 and durability <= 0


## Every stat bonus this item grants while worn.
func bonuses() -> Dictionary:
	var out: Dictionary = def().bonuses.duplicate()
	if identified:
		for k: String in affixes:
			out[k] = out.get(k, 0) + affixes[k]
	return out


func display_name() -> String:
	var d := def()
	if not identified:
		return "Unidentified " + d.name
	var n := d.name
	if d.unique_rarity < 0 and rarity >= 1 and not affixes.is_empty():
		var first: String = affixes.keys()[0]
		n = "%s %s" % [d.name, Loot.SUFFIX.get(first, "of the Pilgrim")]
	elif d.unique_rarity < 0 and rarity == 1:
		n = "Fine " + n
	if qty > 1:
		n += " x%d" % qty
	return n


func color() -> Color:
	return COLORS[rarity]


func value() -> int:
	return int(def().price * (1.0 + rarity * 0.8)) * qty


func describe() -> String:
	var d := def()
	var lines: PackedStringArray = [display_name()]
	if is_equipment():
		lines.append("%s %s" % [RARITIES[rarity], d.slot])
	if d.dmg_max > 0:
		var bonus := 1.15 if rarity == 1 else 1.0
		lines.append("Damage %d-%d" % [roundi(d.dmg_min * bonus), roundi(d.dmg_max * bonus)])
	if d.armor > 0:
		lines.append("Armour %d" % (roundi(d.armor * (1.15 if rarity == 1 else 1.0))))
	if d.durability > 0:
		lines.append("Durability %d/%d%s" % [durability, d.durability, "  BROKEN" if broken() else ""])
	var req: PackedStringArray = []
	if d.req_str > 0:
		req.append("Str %d" % d.req_str)
	if d.req_dex > 0:
		req.append("Dex %d" % d.req_dex)
	if d.req_int > 0:
		req.append("Int %d" % d.req_int)
	if d.level > 1:
		req.append("Level %d" % d.level)
	if not req.is_empty():
		lines.append("Requires " + ", ".join(req))
	if identified:
		var b := bonuses()
		for k: String in b:
			lines.append("%+d %s" % [b[k], k.replace("_", " ")])
		if d.set_id != "":
			lines.append("Set: " + Loot.SETS[d.set_id].name)
	if d.desc != "":
		lines.append(d.desc)
	lines.append("Value %d gold" % value())
	return "\n".join(lines)


func to_dict() -> Dictionary:
	return {"id": def_id, "rarity": rarity, "affixes": affixes, "identified": identified, "durability": durability, "qty": qty}


static func from_dict(d: Dictionary) -> ItemInstance:
	if not Db.items.has(d.get("id", "")):
		return null
	var it := make(d.id, int(d.get("qty", 1)))
	it.rarity = int(d.get("rarity", it.rarity))
	for k: String in d.get("affixes", {}):
		it.affixes[k] = int(d.affixes[k])
	it.identified = bool(d.get("identified", true))
	it.durability = int(d.get("durability", it.durability))
	return it
