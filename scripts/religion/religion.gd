class_name Religion
extends RefCounted
## The seven paths. Devotion comes from deeds, never from combat experience.

const PRINCIPLES: Array[String] = ["wisdom", "compassion", "discernment", "regeneration", "liberation", "interdependence", "equanimity"]
const INFO: Dictionary = {
	"wisdom": {"name": "Wisdom", "deed": "Recover and study manuscripts.", "bonus": {"spell_power": 4}},
	"compassion": {"name": "Compassion", "deed": "Choose mercy; offer alms.", "bonus": {"max_hp": 8}},
	"discernment": {"name": "Discernment", "deed": "Expose illusions; find what is hidden.", "bonus": {"discernment": 3}},
	"regeneration": {"name": "Regeneration", "deed": "Purify corrupted shrines.", "bonus": {"hp_regen": 0.4}},
	"liberation": {"name": "Liberation", "deed": "Release imprisoned spirits.", "bonus": {"corruption_resist": 6}},
	"interdependence": {"name": "Interdependence", "deed": "Complete requests for others.", "bonus": {"max_spirit": 8}},
	"equanimity": {"name": "Equanimity", "deed": "Meditate, especially when troubled.", "bonus": {"armor": 3}},
}
const PER_RANK := 3
const MAX_RANK := 7

var devotion: Dictionary = {}
var pledge := ""


func rank(p: String) -> int:
	return mini(MAX_RANK, int(devotion.get(p, 0)) / PER_RANK)


## Returns the number of ranks gained. A pledged path grows faster.
func gain(p: String, amount: int) -> int:
	var before := rank(p)
	if p == pledge:
		amount += 1
	devotion[p] = int(devotion.get(p, 0)) + amount
	return rank(p) - before


func bonuses() -> Dictionary:
	var out: Dictionary = {}
	for p: String in PRINCIPLES:
		var r := rank(p)
		if r <= 0:
			continue
		var b: Dictionary = INFO[p].bonus
		for k: String in b:
			out[k] = out.get(k, 0) + b[k] * r
	return out


func to_dict() -> Dictionary:
	return {"devotion": devotion, "pledge": pledge}


func from_dict(d: Dictionary) -> void:
	devotion = {}
	for k: String in d.get("devotion", {}):
		devotion[k] = int(d.devotion[k])
	pledge = d.get("pledge", "")
