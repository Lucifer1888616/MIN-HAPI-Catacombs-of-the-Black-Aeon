class_name Stages
## Which place each floor number is. Story floors are fixed; Endless cycles on.
## Theme numbers index DungeonGenerator.THEMES.

const STORY: Dictionary = {
	1: {"act": 1, "theme": 0, "name": "The Forgotten Cemetery"},
	2: {"act": 1, "theme": 1, "name": "Cathedral Undercroft"},
	3: {"act": 1, "arena": "abbot", "name": "The Royal Catacombs"},
	4: {"act": 2, "theme": 3, "name": "Forest of Mourning"},
	5: {"act": 2, "theme": 4, "name": "Castle of the Fallen King"},
	6: {"act": 2, "arena": "paladin", "name": "The Usurped Throne"},
	7: {"act": 2, "theme": 5, "name": "Plague Monastery"},
	8: {"act": 2, "arena": "inquisitor", "name": "Crimson Inquisition Chambers"},
	9: {"act": 2, "theme": 6, "name": "Underground Necropolis"},
	10: {"act": 3, "theme": 7, "name": "Frozen Mountain Pass"},
	11: {"act": 3, "theme": 8, "name": "Hyperborean Citadel"},
	12: {"act": 3, "arena": "serpent", "name": "Temple of the Emerald Sun"},
	13: {"act": 3, "theme": 9, "name": "Pleiadian Observatory"},
	14: {"act": 3, "theme": 10, "name": "Caverns of Agartha"},
	15: {"act": 3, "arena": "malachar", "name": "The Heart of Certainty"},
	16: {"act": 4, "theme": 11, "name": "Reptilian Breeding Vaults"},
	17: {"act": 4, "arena": "abomination", "name": "The Seventh Cradle"},
	18: {"act": 4, "theme": 12, "name": "Amphibinoid Fortress"},
	19: {"act": 4, "arena": "sethkhar", "name": "Command Hall"},
	20: {"act": 4, "theme": 13, "name": "Martian Reliquary"},
	21: {"act": 4, "arena": "hierophant", "name": "Sanctum of Ares"},
	22: {"act": 4, "theme": 14, "name": "Machine Cathedral"},
	23: {"act": 4, "arena": "machine_god", "name": "Choir of Gears"},
	24: {"act": 4, "theme": 15, "name": "Mantid Research Chambers"},
	25: {"act": 4, "arena": "guardian", "name": "The Plan Room"},
	26: {"act": 5, "theme": 16, "name": "Prison of Perception"},
	27: {"act": 5, "theme": 17, "name": "Labyrinth of False Worlds"},
	28: {"act": 5, "hall": "thrones", "name": "The Computational Thrones"},
	29: {"act": 5, "theme": 18, "name": "Cathedral of the Black Cube"},
	30: {"act": 5, "arena": "regent", "name": "Heart of the Enclosure"},
}
const LAST := 30
## Floors above this are side worlds reached through rifts; they are not progress.
const POCKET := 100
const MONASTERY := 104
const ROMAN: Array[String] = ["", "I", "II", "III", "IV", "V"]
const ENDLESS_BOSSES: Array[String] = ["abbot", "paladin", "inquisitor", "serpent", "malachar",
		"abomination", "sethkhar", "hierophant", "machine_god", "guardian", "regent"]
## Arenas with no stair beyond: each ends an Act, and the next one is opened by a person.
const ACT_ENDS: Array[String] = ["abbot", "malachar", "guardian", "regent"]


static func arena_of(index: int, endless: bool) -> String:
	if endless:
		return ENDLESS_BOSSES[(index / 3 - 1) % ENDLESS_BOSSES.size()] if index % 3 == 0 else ""
	return STORY.get(index, {}).get("arena", "")


static func name_of(index: int, endless: bool) -> String:
	if index == 0:
		return "Sanctuary of Min-Hapi"
	if index == MONASTERY:
		return "Monastery of the Quiet Arm"
	if index > POCKET:
		return "A false world"
	if endless:
		return "Endless depth %d" % index
	return STORY[index].name


static func map_for(run_seed: int, index: int, endless: bool) -> MapData:
	if index == 0:
		return Handcrafted.sanctuary()
	if index == MONASTERY:
		return Handcrafted.monastery()
	if index > POCKET:
		return Handcrafted.pocket(index - POCKET)
	if not endless and STORY[index].has("hall"):
		return Handcrafted.thrones()
	var boss := arena_of(index, endless)
	if boss != "":
		return Handcrafted.arena(index, boss)
	return DungeonGenerator.generate(run_seed, index, -1 if endless else int(STORY[index].theme))
