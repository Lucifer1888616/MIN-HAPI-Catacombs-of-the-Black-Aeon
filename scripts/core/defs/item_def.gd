class_name ItemDef
extends Resource

@export var id := ""
@export var name := ""
## weapon, offhand, body, head, amulet, ring, potion, scroll, material, key
@export var slot := ""
@export var icon := ""
## Paperdoll layer file name (without extension), empty if not drawn.
@export var layer := ""
## melee, bow or staff
@export var style := "melee"
@export var dmg_min := 0
@export var dmg_max := 0
@export var armor := 0
@export var durability := 0
@export var req_str := 0
@export var req_dex := 0
@export var req_int := 0
@export var price := 10
@export var level := 1
@export var attack_time := 0.6
@export var attack_range := 1.35
## Fixed rarity for named items (-1 means random).
@export var unique_rarity := -1
@export var set_id := ""
@export var bonuses: Dictionary = {}
@export_multiline var desc := ""
