class_name Inventory
extends RefCounted
## A fixed grid of slots (one object per cell; consumables stack).

const COLS := 8
const ROWS := 5
const MAX_STACK := 20

var slots: Array[ItemInstance] = []


func _init() -> void:
	slots.resize(COLS * ROWS)


## Adds the item, merging stacks. Returns false (and changes nothing) if it cannot all fit.
func add(it: ItemInstance) -> bool:
	if it.stackable():
		var room := 0
		for s in slots:
			if s == null:
				room += MAX_STACK
			elif s.def_id == it.def_id:
				room += MAX_STACK - s.qty
		if room < it.qty:
			return false
		var left := it.qty
		for s in slots:
			if s != null and s.def_id == it.def_id and left > 0:
				var take := mini(MAX_STACK - s.qty, left)
				s.qty += take
				left -= take
		for i in slots.size():
			if slots[i] == null and left > 0:
				var n := ItemInstance.make(it.def_id, mini(MAX_STACK, left))
				slots[i] = n
				left -= n.qty
		return true
	for i in slots.size():
		if slots[i] == null:
			slots[i] = it
			return true
	return false


func count(def_id: String) -> int:
	var n := 0
	for s in slots:
		if s != null and s.def_id == def_id:
			n += s.qty
	return n


## Removes n of a stackable item. Returns false if there are not enough.
func consume(def_id: String, n: int = 1) -> bool:
	if count(def_id) < n:
		return false
	for i in range(slots.size() - 1, -1, -1):
		var s := slots[i]
		if s == null or s.def_id != def_id or n <= 0:
			continue
		var take := mini(s.qty, n)
		s.qty -= take
		n -= take
		if s.qty <= 0:
			slots[i] = null
	return true


func remove_at(i: int) -> ItemInstance:
	var it := slots[i]
	slots[i] = null
	return it


func free_slots() -> int:
	var n := 0
	for s in slots:
		if s == null:
			n += 1
	return n


func to_array() -> Array:
	var out: Array = []
	for s in slots:
		out.append(null if s == null else s.to_dict())
	return out


func from_array(a: Array) -> void:
	for i in slots.size():
		slots[i] = ItemInstance.from_dict(a[i]) if i < a.size() and a[i] != null else null
