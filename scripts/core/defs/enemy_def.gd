class_name EnemyDef
extends Resource

@export var id := ""
@export var name := ""
@export var sheet := ""
@export var frame := 80
@export var hp := 30
@export var dmg_min := 3
@export var dmg_max := 6
@export var armor := 0
@export var speed := 2.2
@export var attack_range := 1.3
@export var attack_time := 1.0
@export var aggro := 7.0
@export var xp := 20
## melee, ranged, ambush, phase, boss
@export var behavior := "melee"
## physical, fire, sacred, poison, shadow: 0.5 resists half, -0.5 takes 50% more
@export var resist: Dictionary = {}
@export var damage_type := "physical"
@export_multiline var desc := ""
