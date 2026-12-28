class_name UI
## Shared look: fonts, theme and small widget helpers.

const GOLD := Color(0.93, 0.76, 0.36)
const PARCH := Color(0.88, 0.84, 0.74)
const EMERALD := Color(0.42, 0.95, 0.68)
const DIM := Color(0.62, 0.58, 0.56)

static var body_font: Font = preload("res://assets/fonts/jersey-10-latin-400-normal.woff2")
static var title_font: Font = preload("res://assets/fonts/jacquard-12-latin-400-normal.woff2")
static var _theme: Theme


static func box(name: String, margin: int = 4) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/interface/%s.png" % name)
	var edge := 10.0 if name == "panel" else 3.0
	s.set_texture_margin_all(edge)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.set_content_margin_all(margin)
	return s


## Below this size the body font draws 9 exactly like 8.
const MIN_SIZE := 11


static func fit(size: int) -> int:
	return maxi(MIN_SIZE, size)


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 12
	t.set_stylebox("panel", "PanelContainer", box("panel", 10))
	t.set_stylebox("panel", "TooltipPanel", box("panel", 6))
	for cls: String in ["Button", "CheckBox", "OptionButton"]:
		t.set_stylebox("normal", cls, box("button", 3))
		t.set_stylebox("hover", cls, box("button_hover", 3))
		t.set_stylebox("pressed", cls, box("button_press", 3))
		t.set_stylebox("hover_pressed", cls, box("button_press", 3))
		t.set_stylebox("disabled", cls, box("slot", 3))
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = EMERALD
		focus.set_border_width_all(1)
		t.set_stylebox("focus", cls, focus)
		t.set_color("font_color", cls, PARCH)
		t.set_color("font_hover_color", cls, Color(1.0, 0.92, 0.66))
		t.set_color("font_focus_color", cls, Color(1.0, 0.92, 0.66))
		t.set_color("font_pressed_color", cls, EMERALD)
		t.set_color("font_disabled_color", cls, Color(0.5, 0.47, 0.45))
	t.set_stylebox("normal", "LineEdit", box("slot", 4))
	t.set_color("font_color", "Label", PARCH)
	_theme = t
	return t


static func label(text: String, color: Color = PARCH, size: int = 10, wrap_width: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", fit(size + 2))
	if wrap_width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap_width
	return l


static func title(text: String, size: int = 20, color: Color = GOLD) -> Label:
	var l := label(text, color, size - 2)
	l.add_theme_font_override("font", title_font)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func button(text: String, action: Callable, width: int = 0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.x = width
	b.pressed.connect(func() -> void:
		Audio.play("step", 0.0)
		action.call())
	return b


static func hbox(sep: int = 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 3) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func scroll(width: int, height: int) -> Array:
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(width, height)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	var v := vbox()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(v)
	return [s, v]
