class_name Loot
## Random item generation.

const SETS: Dictionary = {
	"sevenfold": {"name": "Regalia of the Sevenfold Goddess", "two": {"willpower": 8, "discernment": 8}},
	"emerald": {"name": "Armor of the Emerald Paladin", "two": {"max_hp": 40, "block": 8}},
	"osirian": {"name": "Vestments of the Osirian Hierophant", "two": {"spell_power": 20}},
	"hyperborean": {"name": "Hyperborean Guardian Set", "two": {"crit": 8}},
	"pleiadian": {"name": "Relics of the Pleiadian Commonwealth", "two": {"max_spirit": 40}},
	"black_iron": {"name": "Saturnian Black Iron Set", "two": {"damage_pct": 20}},
}
## stat: [min, max]
const AFFIXES: Dictionary = {
	"strength": [2, 6], "dexterity": [2, 6], "vitality": [2, 6], "intellect": [2, 6], "willpower": [2, 6],
	"discernment": [2, 6], "max_hp": [6, 22], "max_spirit": [6, 20], "armor": [2, 8], "damage_pct": [6, 20],
	"spell_power": [6, 18], "crit": [2, 7], "resist_fire": [8, 22], "resist_poison": [8, 22], "resist_shadow": [8, 22],
	"resist_frost": [8, 22], "corruption_resist": [6, 18], "move_speed": [3, 9], "attack_speed": [4, 12],
}
const SUFFIX: Dictionary = {
	"strength": "of the Bull", "dexterity": "of the Ibis", "vitality": "of the Sycamore", "intellect": "of Thoth",
	"willpower": "of the Djed", "discernment": "of the Open Eye", "max_hp": "of Renewal", "max_spirit": "of the Well",
	"armor": "of the Bulwark", "damage_pct": "of Wrath Restrained", "spell_power": "of the Logos", "crit": "of the Hawk",
	"resist_fire": "of Cool Water", "resist_poison": "of Natron", "resist_shadow": "of the Morning", "resist_frost": "of the Hearth",
	"corruption_resist": "of Clarity", "move_speed": "of the Pilgrim Road", "attack_speed": "of Quickening",
}


static func roll_rarity(rng: RandomNumberGenerator, depth: int, bonus: float = 0.0) -> int:
	var r := rng.randf() - bonus - depth * 0.012
	if r < 0.004:
		return 6
	if r < 0.012:
		return 5
	if r < 0.035:
		return 4
	if r < 0.10:
		return 3
	if r < 0.25:
		return 2
	if r < 0.45:
		return 1
	return 0


## Fourth-tier gear and the Dominion's relics stay out of the pool before Act IV:
## dropped earlier they cannot be worn and crowd out usable upgrades.
const DOMINION_LEVEL := 16
const DOMINION_DEPTH := 16


static func roll_equipment(rng: RandomNumberGenerator, depth: int, bonus: float = 0.0) -> ItemInstance:
	var rarity := roll_rarity(rng, depth, bonus)
	var pool: Array[String] = []
	var uniques: Array[String] = []
	var ids: Array = Db.items.keys()
	ids.sort()
	for id: String in ids:
		var d: ItemDef = Db.items[id]
		if not d.slot in ["weapon", "offhand", "body", "head", "amulet", "ring"] or d.level > depth * 2 + 2 or (d.level >= DOMINION_LEVEL and depth < DOMINION_DEPTH):
			continue
		if d.unique_rarity < 0:
			pool.append(id)
		elif d.unique_rarity == rarity:
			uniques.append(id)
	var it: ItemInstance
	if rarity >= 4 and not uniques.is_empty():
		it = ItemInstance.make(uniques[rng.randi() % uniques.size()])
		if rarity >= 4:
			it.identified = false
		return it
	it = ItemInstance.make(pool[rng.randi() % pool.size()])
	# Plain jewellery has no purpose, so it always carries at least one property.
	if it.def().slot in ["amulet", "ring"]:
		rarity = maxi(rarity, 2)
	it.rarity = rarity
	add_affixes(it, rng, [0, 0, 2, 3, 4, 4, 5][rarity] + (1 if rarity == 1 else 0), depth)
	it.identified = rarity < 2
	return it


static func add_affixes(it: ItemInstance, rng: RandomNumberGenerator, n: int, depth: int) -> void:
	var keys: Array = AFFIXES.keys()
	for i in n:
		var k: String = keys[rng.randi() % keys.size()]
		var r: Array = AFFIXES[k]
		var v := rng.randi_range(r[0], r[1]) + int(depth / 3.0)
		it.affixes[k] = int(it.affixes.get(k, 0)) + v


## What a slain monster or opened chest yields.
static func drops(rng: RandomNumberGenerator, depth: int, rich: bool) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if rich:
		out.append(roll_equipment(rng, depth, 0.12))
		out.append(roll_equipment(rng, depth, 0.05))
		out.append(ItemInstance.make("potion_health", 2))
		out.append(ItemInstance.make("emerald_shard"))
		return out
	if rng.randf() < 0.16:
		out.append(roll_equipment(rng, depth))
	if rng.randf() < 0.18:
		out.append(ItemInstance.make("potion_health" if rng.randf() < 0.65 else "potion_spirit"))
	if rng.randf() < 0.04:
		out.append(ItemInstance.make("scroll_identify"))
	if rng.randf() < 0.03:
		out.append(ItemInstance.make("emerald_shard"))
	return out
