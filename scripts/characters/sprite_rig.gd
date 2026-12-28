class_name SpriteRig
extends Node2D
## Layered 8-direction animation. Every sheet shares the same 29-column layout.

const COLS := 29
const ANIMS: Dictionary = {"idle": [0, 4, 3.0, true], "walk": [4, 8, 11.0, true], "attack": [12, 6, 10.0, false],
		"cast": [18, 4, 8.0, false], "hit": [22, 1, 5.0, false], "death": [23, 6, 8.0, false]}

var anim := "idle"
var direction := 2
var _time := 0.0
var _length := 0.0
var _layers: Array[Sprite2D] = []


func set_layers(paths: PackedStringArray, frame_size: int = 80, foot: Vector2 = Vector2(40, 66)) -> void:
	for s in _layers:
		s.queue_free()
	_layers.clear()
	for p in paths:
		var s := Sprite2D.new()
		s.texture = load(p)
		s.hframes = COLS
		s.vframes = 8
		s.centered = false
		s.offset = -foot
		add_child(s)
		_layers.append(s)
	_apply()


## duration > 0 stretches a one-shot animation to that many seconds.
func play(name: String, duration: float = 0.0, restart: bool = false) -> void:
	if name == anim and not restart:
		return
	anim = name
	_time = 0.0
	_length = duration
	_apply()


func advance(delta: float) -> void:
	_time += delta
	_apply()


func _apply() -> void:
	var a: Array = ANIMS[anim]
	var n: int = a[1]
	var i: int
	if a[3]:
		i = int(_time * a[2]) % n
	elif _length > 0.0:
		i = mini(n - 1, int(_time / _length * n))
	else:
		i = mini(n - 1, int(_time * a[2]))
	var frame: int = direction * COLS + int(a[0]) + i
	for s in _layers:
		s.frame = frame
