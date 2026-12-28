class_name ClassDef
extends Resource

@export var id := ""
@export var name := ""
@export var attributes: Dictionary = {}
@export var growth: Dictionary = {}
@export var start_items: PackedStringArray = []
@export var skills: PackedStringArray = []
## Appearance when no body armour or helm is worn.
@export var body_layer := "leather"
@export var head_layer := "bare"
@export_multiline var desc := ""
