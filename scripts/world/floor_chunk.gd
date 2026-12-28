class_name FloorChunk
extends Node2D
## Floor tiles are drawn in small chunks so each receives only its nearby lights.

var map: MapData
var area: Rect2i
var texture: Texture2D


func _draw() -> void:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if map.get_cell(Vector2i(x, y)) != MapData.FLOOR:
				continue
			var variant := (x * 7 + y * 13 + x * y) % 4
			var p := Iso.to_screen(Vector2(x, y)) - Vector2(32, 0)
			draw_texture_rect_region(texture, Rect2(p, Vector2(64, 32)), Rect2(variant * 64, 0, 64, 32))
