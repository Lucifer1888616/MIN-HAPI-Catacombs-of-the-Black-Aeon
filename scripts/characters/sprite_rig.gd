class_name SpriteRig
extends Node2D
## Layered 8-direction animation. Every sheet shares the same 42-column layout.

const COLS := 42
## How far through a swing or a cast the blow lands. The drawn frames agree:
## attack frame 4 of 8 and cast frame 3 of 6 are the moment of contact and release.
const IMPACT := 0.55
const ANIMS: Dictionary = {"idle": [0, 4, 3.0, true], "walk": [4, 8, 11.0, true], "attack": [12, 8, 14.0, false],
		"cast": [20, 6, 11.0, false], "hit": [26, 3, 16.0, false], "death": [29, 8, 11.0, false], "block": [37, 1, 1.0, false],
		"dodge": [38, 4, 16.0, false], "use": [20, 6, 16.0, false]}

var anim := "idle"
var direction := 2
var _time := 0.0
var _length := 0.0
var _hold := 0.0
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
	# A timed gesture is seen through: standing or walking does not cut it off.
	if not restart and (name == "idle" or name == "walk") and busy():
		return
	anim = name
	_time = 0.0
	_hold = 0.0
	_length = duration
	_apply()


## Freezes the current frame for a moment, so that a blow is felt to connect.
func hold(seconds: float) -> void:
	_hold = seconds


## The sprites as they look now, for after-images.
func snapshot() -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	for s in _layers:
		out.append(s.duplicate())
	return out


## True while a timed, one-shot gesture is still playing.
func busy() -> bool:
	return not ANIMS[anim][3] and _length > 0.0 and _time < _length * 0.9


func advance(delta: float) -> void:
	if _hold > 0.0:
		_hold -= delta
		return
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
