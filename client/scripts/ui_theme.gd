extends RefCounted
## Shared native Godot visual language. Game rules never depend on this file.
const BACKGROUND = Color("08111f")
const SECONDARY = Color("111a2e")
const SURFACE = Color("1a1430")
const PURPLE = Color("5b3b8c")
const HIGHLIGHT = Color("7a52b3")
const GOLD = Color("c8a45a")
const GOLD_BRIGHT = Color("e0c27a")
const TEXT = Color("f1e9d8")
const MUTED = Color("cfc4b0")
const NEGATIVE = Color("8a3942")

static func panel(fill: Color, border: Color = Color("655378"), radius: int = 4) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

static func build() -> Theme:
	var t = Theme.new()
	t.default_font_size = 18
	for type in ["Label", "Button", "LineEdit", "TextEdit", "OptionButton", "CheckButton"]:
		t.set_color("font_color", type, TEXT)
	t.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	t.set_color("font_pressed_color", "Button", GOLD_BRIGHT)
	t.set_color("font_disabled_color", "Button", Color("827a86"))
	t.set_stylebox("normal", "Button", panel(Color("211a36"), Color("68537c")))
	t.set_stylebox("hover", "Button", panel(Color("352547"), GOLD))
	t.set_stylebox("pressed", "Button", panel(Color("4b316d"), GOLD_BRIGHT))
	t.set_stylebox("disabled", "Button", panel(Color("171725"), Color("373141")))
	var focus = panel(Color.TRANSPARENT, GOLD_BRIGHT)
	focus.draw_center = false
	focus.set_border_width_all(2)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("panel", "PanelContainer", panel(SURFACE))
	t.set_stylebox("panel", "Window", panel(SECONDARY, GOLD))
	for typ in ["LineEdit", "TextEdit", "OptionButton"]:
		t.set_stylebox("normal", typ, panel(SECONDARY))
		t.set_stylebox("focus", typ, focus)
	t.set_stylebox("background", "ProgressBar", panel(SECONDARY, Color("514262"), 2))
	t.set_stylebox("fill", "ProgressBar", panel(PURPLE, HIGHLIGHT, 2))
	return t
