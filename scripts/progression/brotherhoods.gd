class_name Brotherhoods
## Knightly brotherhoods and the pilgrimage. Rank is earned by deeds, never bought.

const ALL: Dictionary = {
	"hand": {"name": "Order of the Open Hand", "words": "\"We open what is shut: cages, glass, dimmed shrines. We ask no thanks and keep no count of who deserved it.\"",
			"charge": "Free captives, open continuity vats and purify shrines.", "steps": [2, 5, 9], "titles": ["Postulant of the Hand", "Sworn of the Hand", "Warden of the Hand"],
			"bonus": {"max_hp": 20, "hp_regen": 1}},
	"watch": {"name": "Knights of the Seventh Watch", "words": "\"Someone must stand awake against what is stronger than the village. Stand calmly. Anger tires the arm.\"",
			"charge": "Put down champions and tyrants (named monsters and bosses).", "steps": [3, 9, 18], "titles": ["Watch Squire", "Knight of the Watch", "Captain of the Watch"],
			"bonus": {"damage_pct": 5, "armor": 6}},
	"lamp": {"name": "Brethren of the Unbroken Lamp", "words": "\"Every page saved is a condition for someone's understanding. We copy, we compare, we mark what we are unsure of.\"",
			"charge": "Recover sacred manuscripts.", "steps": [3, 7, 12], "titles": ["Copyist", "Keeper of the Lamp", "Master of Leaves"],
			"bonus": {"spell_power": 6, "max_spirit": 14}},
}
## [distinct shrines, gift]
const PILGRIMAGE: Array = [[7, "pilgrim_badge"], [18, "pilgrim_ring"]]


static func deeds(id: String) -> int:
	match id:
		"hand":
			return int(Game.flags.get("freed", 0)) + int(Game.flags.get("vats", 0)) + int(Game.flags.get("purified", 0))
		"watch":
			return int(Game.flags.get("great_slain", 0))
		"lamp":
			return Db.manuscripts.filter(func(m: Dictionary) -> bool: return Game.flags.has(m.id)).size()
	return 0


static func earned(id: String) -> int:
	var n := deeds(id)
	return (ALL[id].steps as Array).filter(func(step: int) -> bool: return n >= step).size()


static func bonuses(id: String, rank: int) -> Dictionary:
	var out: Dictionary = {}
	if ALL.has(id) and rank > 0:
		for k: String in ALL[id].bonus:
			out[k] = ALL[id].bonus[k] * rank
	return out
