extends Control
## Native placeholder artwork and menu; emits intentions to the application shell.
signal requested(action: String)
const Visual = preload("res://scripts/ui_theme.gd")
@export var background_texture: Texture2D
var can_continue := false
var message := ""
var buttons := {}

func _ready() -> void:
	clip_contents = true
	var scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var margin = MarginContainer.new()
	for edge in ["left", "right"]: margin.add_theme_constant_override("margin_" + edge, 24)
	for edge in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + edge, 22)
	center.add_child(margin)
	var column = VBoxContainer.new()
	column.custom_minimum_size.x = 340
	column.add_theme_constant_override("separation", 7)
	margin.add_child(column)
	var crest = _label("✦  ─────  ✧  ─────  ✦", 17, Visual.GOLD)
	column.add_child(crest)
	var logo = _label("A L T A R I S", 42, Visual.GOLD_BRIGHT)
	logo.add_theme_constant_override("outline_size", 3)
	logo.add_theme_color_override("font_outline_color", Color("100e22"))
	column.add_child(logo)
	column.add_child(_label("UMA JORNADA ALÉM DO DESTINO", 13, Visual.MUTED))
	var ornament = _label("────────  ◇  ────────", 16, Visual.GOLD)
	column.add_child(ornament)
	if message != "":
		var msg = _label(message, 15, Visual.GOLD_BRIGHT)
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(msg)
	for item in [["continue", "Continuar jornada"], ["new", "Nova campanha"], ["multiplayer", "Multiplayer  ·  em desenvolvimento"], ["characters", "Meus personagens"], ["forge", "Criar campanha"], ["settings", "Configurações"], ["quit", "Sair"]]:
		var action: String = item[0]
		if action == "quit" and OS.has_feature("web"): continue
		var b = Button.new()
		b.text = item[1]
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = action == "multiplayer" or (action == "continue" and not can_continue)
		if action == "continue" and can_continue:
			b.add_theme_stylebox_override("normal", Visual.panel(Color("38274d"), Visual.GOLD))
		b.pressed.connect(func(): requested.emit(action))
		column.add_child(b)
		buttons[action] = b
	column.add_child(_label("✧   PROTÓTIPO 0.1   ✧", 13, Visual.MUTED))

func _label(text: String, font_size: int, color: Color) -> Label:
	var l = Label.new()
	l.text = text if not OS.has_feature("web") else text.replace("✦", "").replace("✧", "").replace("◇", "").replace("─", "")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

func _draw() -> void:
	# The composition is deliberately code-drawn so a future illustration can replace it.
	draw_rect(Rect2(Vector2.ZERO, size), Visual.BACKGROUND)
	if background_texture != null:
		draw_texture_rect(background_texture, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.55))
	var center = Vector2(size.x * 0.5, size.y * 0.22)
	var radius = maxf(size.x, size.y) * 0.72
	for i in range(12, 0, -1):
		var alpha = 0.012 + (12-i) * 0.002
		draw_circle(center, radius * float(i) / 12.0, Color(0.35, 0.20, 0.49, alpha))
	var frame = Rect2(10, 10, maxf(0,size.x-20), maxf(0,size.y-20))
	draw_rect(frame, Color(0.78, 0.64, 0.35, 0.22), false, 1.0)
	draw_arc(center, minf(size.x * 0.36, 210.0), 0, TAU, 72, Color(0.78, 0.64, 0.35, 0.13), 1.0)
