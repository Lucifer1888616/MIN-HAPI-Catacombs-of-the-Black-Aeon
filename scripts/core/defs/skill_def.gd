class_name SkillDef
extends Resource

@export var id := ""
@export var name := ""
@export var class_id := ""
## strike, arc, nova, bolt, volley, heal, ward, dash, trap, summon, reveal, meditate, passive
@export var kind := ""
@export var cost := 0.0
@export var cooldown := 0.5
@export var power := 1.0
@export var radius := 2.5
@export var scaling := "strength"
@export var max_rank := 5
@export var required_level := 1
@export var requires := ""
@export var passive: Dictionary = {}
@export var color := Color.WHITE
@export_multiline var desc := ""
