class_name CombatMath
## Pure combat and progression formulae (covered by tests).

const MAX_LEVEL := 99


## XP needed to go from `level` to the next one.
static func xp_for_level(level: int) -> int:
	return int(90.0 * pow(level, 1.6)) + 30


## Armour gives diminishing returns and never makes a target immune.
static func after_armor(damage: float, armor: float, attacker_level: int) -> float:
	var reduction := armor / (armor + 40.0 + attacker_level * 6.0)
	return damage * (1.0 - clampf(reduction, 0.0, 0.8))


## resist: 0.5 halves, 1.0 immune, -0.5 takes half again.
static func after_resist(damage: float, resist: float) -> float:
	return damage * (1.0 - clampf(resist, -1.0, 1.0))


static func final_damage(raw: float, type: String, armor: float, resist: float, attacker_level: int) -> int:
	var d := raw
	if type == "physical":
		d = after_armor(d, armor, attacker_level)
	d = after_resist(d, resist)
	if d <= 0.0:
		return 0
	return maxi(1, roundi(d))


static func difficulty_scale(difficulty: int) -> Dictionary:
	return [
		{"hp": 0.75, "damage": 0.65, "xp": 1.0},
		{"hp": 1.0, "damage": 1.0, "xp": 1.0},
		{"hp": 1.45, "damage": 1.35, "xp": 1.25},
	][clampi(difficulty, 0, 2)]
