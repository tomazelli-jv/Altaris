extends VBoxContainer

signal changed
const Visual = preload("res://scripts/ui_theme.gd")
const Rules = preload("res://scripts/game.gd")
const NAMES = {"FOR":"Força","AGI":"Agilidade","CON":"Constituição","DES":"Destreza","INT":"Inteligência","PER":"Percepção","CAR":"Carisma","VON":"Vontade"}
const TABS = ["Atributos", "Habilidades", "Equipamentos", "Proficiências", "Talentos", "Histórico"]
const SKILL_DETAILS = {
	"strike":"Ataque com a arma equipada; alcance conforme a arma.",
	"heavy":"Ataque com a arma equipada; adiciona 10 ao dano base.",
	"fire":"Chama de alcance livre; dano base 25 mais metade da Inteligência.",
	"aim":"Ataque com a arma equipada; +7 de dano e +3 de acerto, alcance livre.",
	"heal":"Recupera 24 pontos de vida de um aliado vivo, mais o bônus de Medicina.",
	"guard":"Assume postura defensiva, reduzindo pela metade o dano recebido.",
	"move":"Alterna entre a frente e a retaguarda."
}
var game
var selected_tab := 0
var details: VBoxContainer

func _ready() -> void:
	add_theme_constant_override("separation", 16)
	render()

func text(parent: Node, value: String, size := 16, color := Visual.TEXT) -> Label:
	var item = Label.new()
	item.text = value if not OS.has_feature("web") else value.replace("✓", "OK").replace("○", "-").replace("✦", "*")
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(item)
	return item

func panel(parent: Node) -> VBoxContainer:
	var frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Visual.panel(Visual.SURFACE, Color("554268"), 8))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(frame)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	frame.add_child(box)
	return box

func meter(parent: Node, label_text: String, value: int, maximum: int, tint: Color) -> void:
	text(parent, "%s   %d / %d" % [label_text, value, maximum], 14, Visual.TEXT)
	var bar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = maxi(1, maximum)
	bar.value = value
	bar.custom_minimum_size.y = 9
	var fill = StyleBoxFlat.new()
	fill.bg_color = tint
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	var bg = StyleBoxFlat.new()
	bg.bg_color = Visual.BACKGROUND
	bg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	parent.add_child(bar)

func render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var hero: Dictionary = game.state.hero
	var head = panel(self)
	var line = HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	head.add_child(line)
	var identity: Dictionary = hero.get("identity", {})
	var path = game.characters.portrait_path(str(hero.get("race", "")), str(identity.get("gender", "")), str(identity.get("portrait", "")))
	if path != "" and ResourceLoader.exists(path):
		var portrait = TextureRect.new()
		portrait.texture = load(path)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.custom_minimum_size = Vector2(145, 190)
		portrait.clip_contents = true
		line.add_child(portrait)
	var heading = VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(heading)
	text(heading, "F I C H A  D O  H E R Ó I", 13, Visual.GOLD)
	text(heading, str(hero.name), 29, Visual.GOLD_BRIGHT)
	text(heading, "%s  ·  %s" % [hero.get("race", ""), hero.get("class_name", "")], 17)
	text(heading, "NÍVEL %d" % int(hero.level), 17, Visual.GOLD)
	meter(heading, "Experiência", int(hero.xp), int(hero.level)*100, Visual.GOLD)
	var resources = HFlowContainer.new()
	resources.add_theme_constant_override("h_separation", 18)
	head.add_child(resources)
	for stat in [["Vida", "hp", "max_hp", Color("aa5960")], ["Mana", "mana", "max_mana", Color("8574be")], ["Energia", "energy", "max_energy", Color("bb9d56")]]:
		var column = VBoxContainer.new()
		column.custom_minimum_size.x = 155
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resources.add_child(column)
		meter(column, stat[0], int(hero.get(stat[1], 0)), int(hero.get(stat[2], 0)), stat[3])
	var nav = HFlowContainer.new()
	nav.add_theme_constant_override("h_separation", 6)
	nav.add_theme_constant_override("v_separation", 6)
	add_child(nav)
	for i in range(TABS.size()):
		var index = i
		var b = Button.new()
		b.name = "SheetTab" + str(i)
		b.text = TABS[i]
		b.custom_minimum_size = Vector2(125, 44)
		if i == selected_tab: b.add_theme_stylebox_override("normal", Visual.panel(Color("38274d"), Visual.GOLD, 4))
		b.pressed.connect(func(): selected_tab=index; render())
		nav.add_child(b)
	details = panel(self)
	match selected_tab:
		0: attributes()
		1: skills()
		2: equipment()
		3: proficiencies()
		4: talents()
		5: history()

func attributes() -> void:
	var h: Dictionary = game.state.hero
	text(details, "Atributos", 24, Visual.GOLD_BRIGHT)
	text(details, "%d pontos disponíveis" % int(h.points), 15, Visual.MUTED)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 7)
	details.add_child(grid)
	for attr in Rules.ATTRS:
		var key: String = attr
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(row)
		text(row, "%s  %d   (%+d)" % [NAMES[key], int(h.attrs[key]), game.modifier(int(h.attrs[key]))], 16)
		var b = Button.new()
		b.text = "+"
		b.custom_minimum_size = Vector2(40, 38)
		b.disabled = int(h.points) <= 0
		b.pressed.connect(func(): if game.improve(key): changed.emit())
		row.add_child(b)
	text(details, "Capacidade de carga: %.0f kg · Iniciativa base: %d" % [game.capacity(), int(h.attrs.AGI)+int(h.attrs.PER)], 15, Visual.MUTED)
	var statuses = {"alive":"Ativo", "down":"Incapacitado", "stable":"Estabilizado", "dead":"Morto"}
	text(details, "Condição: " + str(statuses.get(h.status, h.status)), 15)
	text(details, "Saciedade %d%% · Hidratação %d%% · Descanso %d%% · Moral %d%%" % [int(game.state.needs.food), int(game.state.needs.water), int(game.state.needs.rest), int(game.state.needs.morale)], 15, Visual.MUTED)

func skills() -> void:
	text(details, "Habilidades aprendidas", 24, Visual.GOLD_BRIGHT)
	for id in game.state.hero.skills:
		var s: Dictionary = Rules.SKILLS[id]
		text(details, s.name, 18, Visual.GOLD)
		text(details, SKILL_DETAILS.get(id, ""), 15, Visual.MUTED)
		text(details, "%d PA · %d energia · %d mana" % [int(s.ap), int(s.energy), int(s.mana)], 15)
	for id in game.state.hero.get("known_skills", []):
		if game.state.hero.skills.has(id) or not game.proficiencies.data.skills.has(id): continue
		var key: String = id
		var def: Dictionary = game.proficiencies.data.skills[id]
		text(details, str(def.name) + ("  ·  Disponível" if game.can_learn(id) else "  ·  Bloqueada"), 18, Visual.GOLD)
		for req in game.learning_requirements(id):
			text(details, ("✓  " if req.ok else "○  ") + str(req.label), 15, Visual.TEXT if req.ok else Visual.MUTED)
		var learn_button = Button.new()
		learn_button.name = "Learn_" + key
		learn_button.text = "Aprender · %d moedas · %d horas" % [int(def.get("gold",0)), int(def.get("hours",0))]
		learn_button.disabled = not game.can_learn(id)
		learn_button.pressed.connect(func(): if game.learn_skill(key): changed.emit())
		details.add_child(learn_button)

func equipment() -> void:
	text(details, "Equipamento", 24, Visual.GOLD_BRIGHT)
	var item: Dictionary = game.content.items[game.state.hero.weapon]
	text(details, "ARMA EQUIPADA  ·  " + str(item.name), 18, Visual.GOLD)
	text(details, str(item.get("description", "")), 16)
	text(details, "Dano base %d · %s · Atributo %s" % [int(item.get("damage", 0)), "À distância" if item.get("range", "") == "ranged" else "Corpo a corpo", item.get("attribute", "")], 15)
	text(details, "O equipamento pode ser alterado no inventário.", 15, Visual.MUTED)

func proficiencies() -> void:
	text(details, "Proficiências", 24, Visual.GOLD_BRIGHT)
	for id in game.proficiencies.data.proficiencies:
		var key: String = id
		var info: Dictionary = game.proficiencies.data.proficiencies[id]
		var entry: Dictionary = game.state.hero.get("proficiencies", {}).get(id, {})
		text(details, str(info.name) + "  ·  " + str(info.category), 18, Visual.GOLD)
		if entry.is_empty():
			text(details, "Não aprendida", 15, Visual.MUTED)
			continue
		var rank: Dictionary = game.proficiencies.rank(int(entry.xp))
		var next = -1
		for grade in game.proficiencies.data.ranks:
			if int(grade.xp) > int(entry.xp): next = int(grade.xp); break
		text(details, "%s  ·  %d XP%s" % [rank.name, int(entry.xp), (" / %d" % next) if next >= 0 else " · grau máximo"], 15)
		text(details, str(info.benefit) + ("" if id == "alchemy" else "  +%d" % int(rank.modifier)), 15, Visual.MUTED)
		if next >= 0: meter(details, "Próximo grau", int(entry.xp), next, Visual.GOLD)
		var train_button = Button.new()
		train_button.name = "Train_" + key
		train_button.text = "Treinar · 3 horas"
		train_button.disabled = int(game.state.hero.proficiency_training_day) == game.day() or int(entry.xp)>=int(game.proficiencies.data.ranks[-1].xp) or (int(entry.daily_day)==game.day() and int(entry.daily_xp)>=int(game.proficiencies.data.daily_xp_limit)) or game.state.hero.status != "alive"
		train_button.pressed.connect(func(): if game.train_proficiency(key): changed.emit())
		details.add_child(train_button)

func talents() -> void:
	text(details, "Características", 24, Visual.GOLD_BRIGHT)
	var traits: Array = game.state.hero.get("traits", [])
	if traits.is_empty(): text(details, "Nenhuma característica inicial selecionada.", 16, Visual.MUTED)
	for id in traits:
		if game.characters.options.traits.has(id):
			var feature: Dictionary = game.characters.options.traits[id]
			text(details, str(feature.name) + "  ·  Inicial", 18, Visual.GOLD)
			text(details, str(feature.description), 15)
	for acquired in game.state.hero.get("acquired_traits", []):
		if game.proficiencies.data.traits.has(acquired.id):
			var info: Dictionary = game.proficiencies.data.traits[acquired.id]
			text(details, str(info.name) + "  ·  Adquirida", 18, Visual.GOLD)
			var origin = str(game.content.events.get(acquired.source, {}).get("title", acquired.source))
			text(details, str(acquired.description) + "  ·  Vida máxima %+d  ·  %s · Dia %d" % [int(acquired.effect.max_hp), origin, int(floor(float(acquired.clock)/24.0))+1], 15)
	var old_talent = str(game.state.hero.get("talent", "Nenhum"))
	if old_talent != "Nenhum" and old_talent != "": text(details, old_talent + "  ·  Narrativo", 16)
	var background = str(game.state.hero.get("background", ""))
	if background != "": text(details, background, 16, Visual.MUTED)

func history() -> void:
	text(details, "Histórico da jornada", 24, Visual.GOLD_BRIGHT)
	var entries: Array = game.state.hero.get("history", [])
	if entries.is_empty(): text(details, "A jornada ainda está começando.", 16, Visual.MUTED)
	for entry in entries:
		text(details, "✦  Dia %d · %s" % [int(floor(float(entry.clock)/24.0))+1, str(entry.description)], 16)
