class_name Turntable
extends SpriteRig
## The creation-screen preview, slowly turning.

var _spin := 0.0


func _process(delta: float) -> void:
	_spin += delta
	direction = (2 + int(_spin / 0.7)) % 8
	play("walk")
	advance(delta * 0.8)
