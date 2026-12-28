extends Node
## Persistent options and the input map. Bindings are built in code so they can be remapped.

const PATH := "user://settings.cfg"
const ACTIONS: Array = [
	# action, label, keys, mouse buttons, joy buttons
	["move_up", "Move up", [KEY_W, KEY_UP], [], []],
	["move_down", "Move down", [KEY_S, KEY_DOWN], [], []],
	["move_left", "Move left", [KEY_A, KEY_LEFT], [], []],
	["move_right", "Move right", [KEY_D, KEY_RIGHT], [], []],
	["attack", "Move / attack", [], [MOUSE_BUTTON_LEFT], [JOY_BUTTON_A]],
	["secondary", "Use first skill at cursor", [], [MOUSE_BUTTON_RIGHT], []],
	["skill1", "Skill 1", [KEY_1], [], [JOY_BUTTON_X]],
	["skill2", "Skill 2", [KEY_2], [], [JOY_BUTTON_Y]],
	["skill3", "Skill 3", [KEY_3], [], [JOY_BUTTON_RIGHT_SHOULDER]],
	["skill4", "Skill 4", [KEY_4], [], [JOY_BUTTON_RIGHT_STICK]],
	["potion_health", "Drink health vial", [KEY_Q], [], [JOY_BUTTON_DPAD_UP]],
	["potion_spirit", "Drink spirit vial", [KEY_E], [], [JOY_BUTTON_DPAD_RIGHT]],
	["potion_purify", "Use natron", [KEY_R], [], [JOY_BUTTON_DPAD_DOWN]],
	["dodge", "Dodge", [KEY_SPACE], [], [JOY_BUTTON_B]],
	["block", "Block (hold)", [KEY_SHIFT], [], [JOY_BUTTON_LEFT_SHOULDER]],
	["interact", "Interact", [KEY_F], [], []],
	["town_portal", "Sanctuary portal", [KEY_T], [], [JOY_BUTTON_DPAD_LEFT]],
	["inventory", "Inventory", [KEY_I], [], [JOY_BUTTON_BACK]],
	["character", "Character", [KEY_C], [], []],
	["skills", "Skills", [KEY_K], [], []],
	["journal", "Journal", [KEY_J], [], []],
	["religion", "Sevenfold paths", [KEY_P], [], []],
	["library", "Manuscripts", [KEY_L], [], []],
	["archive", "Pleiadian Archive", [KEY_N], [], []],
	["bestiary", "Bestiary", [KEY_B], [], []],
	["worldmap", "World map", [KEY_M], [], []],
	["automap", "Automap", [KEY_TAB], [], [JOY_BUTTON_LEFT_STICK]],
	["pause", "Menu", [KEY_ESCAPE], [], [JOY_BUTTON_START]],
]

var music := 0.7
var effects := 0.8
var ambience := 0.6
var fullscreen := false
var integer_scaling := true
var fog := true
var screen_shake := true
var reduce_distortion := false
var key_overrides: Dictionary = {}
## Set once the How to Play page has been shown.
var seen_help := false
var pad_overrides: Dictionary = {}


func _ready() -> void:
	_load()
	build_input()
	apply()


func build_input() -> void:
	for a: Array in ACTIONS:
		var id: String = a[0]
		if InputMap.has_action(id):
			InputMap.erase_action(id)
		InputMap.add_action(id, 0.25)
		var keys: Array = [key_overrides[id]] if key_overrides.has(id) else a[2]
		for k: int in keys:
			if k == KEY_NONE:
				continue
			var e := InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(id, e)
		for b: int in a[3]:
			var m := InputEventMouseButton.new()
			m.button_index = b as MouseButton
			InputMap.action_add_event(id, m)
		var pads: Array = [pad_overrides[id]] if pad_overrides.has(id) else a[4]
		for j: int in pads:
			if j < 0:
				continue
			var p := InputEventJoypadButton.new()
			p.button_index = j as JoyButton
			p.device = -1
			InputMap.action_add_event(id, p)
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
			"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0]}
	for id: String in axes:
		var m := InputEventJoypadMotion.new()
		m.axis = axes[id][0]
		m.axis_value = axes[id][1]
		m.device = -1
		InputMap.action_add_event(id, m)


func rebind(action: String, keycode: int) -> void:
	# One key, one deed: whoever held it gives it up, keeping any second key.
	for a: Array in ACTIONS:
		var other: String = a[0]
		if other == action:
			continue
		var keys: Array = [key_overrides[other]] if key_overrides.has(other) else a[2]
		if keycode in keys:
			var rest := keys.filter(func(k: int) -> bool: return k != keycode and k != KEY_NONE)
			key_overrides[other] = rest[0] if not rest.is_empty() else KEY_NONE
	key_overrides[action] = keycode
	build_input()
	save()


func rebind_pad(action: String, button: int) -> void:
	# One button, one deed: whoever held it gives it up.
	for a: Array in ACTIONS:
		var other: String = a[0]
		if other != action and pad_button(other) == button:
			pad_overrides[other] = -1
	pad_overrides[action] = button
	build_input()
	save()


func pad_button(action: String) -> int:
	if pad_overrides.has(action):
		return int(pad_overrides[action])
	for a: Array in ACTIONS:
		if a[0] == action and not (a[4] as Array).is_empty():
			return a[4][0]
	return -1


func pad_label(action: String) -> String:
	var b := pad_button(action)
	var names: Array = ["A", "B", "X", "Y", "Back", "Guide", "Start", "LStick", "RStick", "LB", "RB", "Up", "Down", "Left", "Right"]
	return "-" if b < 0 else (names[b] if b < names.size() else "Btn %d" % b)


func reset_bindings() -> void:
	key_overrides.clear()
	pad_overrides.clear()
	build_input()
	save()


func key_label(action: String) -> String:
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey:
			return OS.get_keycode_string((e as InputEventKey).physical_keycode)
		if e is InputEventMouseButton:
			return "LMB" if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT else "RMB"
	return "-"


func apply() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if integer_scaling else Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func save() -> void:
	var c := ConfigFile.new()
	for k: String in ["music", "effects", "ambience", "fullscreen", "integer_scaling", "fog", "screen_shake", "reduce_distortion", "key_overrides", "pad_overrides", "seen_help"]:
		c.set_value("options", k, get(k))
	c.save(PATH)


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	for k: String in c.get_section_keys("options"):
		set(k, c.get_value("options", k, get(k)))
