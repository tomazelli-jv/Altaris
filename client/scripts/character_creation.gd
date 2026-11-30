extends VBoxContainer
signal completed(identity: Dictionary)
signal cancelled
signal step_changed
const Visual = preload("res://scripts/ui_theme.gd")
const CharacterArt = preload("res://scripts/character_art.gd")
const AttributeEmblem = preload("res://scripts/attribute_emblem.gd")
const GenderIcon = preload("res://scripts/gender_icon.gd")
const ATTR_NAMES = {"FOR":"Força","AGI":"Agilidade","CON":"Constituição","DES":"Destreza","INT":"Inteligência","PER":"Percepção","CAR":"Carisma","VON":"Vontade"}
var game
var campaign: Dictionary
var draft: Dictionary
var step := 0
var error := ""
var editing := false
var display_font: SystemFont
const TITLES = ["Identidade e raça","Aparência","Classe inicial","Atributos","Características","História e confirmação"]

func _ready() -> void:
	display_font = SystemFont.new()
	display_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "serif"])
	add_theme_constant_override("separation",12)
	render()

func clear_form() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func text(parent: Node, value: String, font_size: int = 17, color: Color = Visual.TEXT) -> Label:
	var l = Label.new()
	l.text = value
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	if font_size >= 21: l.add_theme_font_override("font",display_font)
	parent.add_child(l)
	return l

func box(title: String, description: String = "") -> VBoxContainer:
	var panel = PanelContainer.new()
	var surface=Visual.panel(Color("17182a"),Color.TRANSPARENT,2)
	surface.set_border_width_all(0)
	panel.add_theme_stylebox_override("panel",surface)
	add_child(panel)
	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation",9)
	panel.add_child(content)
	text(content,title,21,Visual.GOLD_BRIGHT)
	if description != "": text(content,description,15,Visual.MUTED)
	return content

func button(parent: Node, label_text: String, callback: Callable, disabled: bool = false, selected: bool = false) -> Button:
	var b = Button.new()
	b.text = label_text
	b.custom_minimum_size.y = 48
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = disabled
	if selected:
		for state in ["normal","hover","pressed"]: b.add_theme_stylebox_override(state,Visual.panel(Color("55402f"),Visual.GOLD_BRIGHT))
		b.add_theme_color_override("font_color",Color("fff1cf"))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func field(parent: Node, label_text: String, key: String, multiline: bool = false) -> Control:
	text(parent,label_text,15,Visual.MUTED)
	if multiline:
		var input = TextEdit.new()
		input.custom_minimum_size.y = 78
		input.add_theme_stylebox_override("normal",Visual.panel(Color("101422"),Color.TRANSPARENT,1))
		input.text = str(draft.get(key,""))
		parent.add_child(input)
		input.text_changed.connect(func(): draft[key] = input.text)
		return input
	else:
		var input = LineEdit.new()
		input.text = str(draft.get(key,""))
		input.custom_minimum_size.y = 44
		input.add_theme_stylebox_override("normal",Visual.panel(Color("101422"),Color.TRANSPARENT,1))
		parent.add_child(input)
		input.text_changed.connect(func(value): draft[key] = value)
		return input

func number_field(parent: Node, label_text: String, key: String, min_value: int, max_value: int) -> void:
	text(parent,label_text,15,Visual.MUTED)
	var input = SpinBox.new()
	input.min_value = min_value
	input.max_value = max_value
	input.step = 1
	input.value = draft[key]
	parent.add_child(input)
	input.value_changed.connect(func(value): draft[key] = int(value))

func remaining() -> int:
	var total = 0
	for key in game.ATTRS: total += int(draft.attrs[key])-5
	return 24-total

func goto_step(target: int) -> bool:
	if target > step and not validate_step(step): render(); return false
	step = clampi(target,0,5)
	error = ""
	render()
	step_changed.emit()
	return true

func toggle_trait(key: String) -> void:
	if draft.traits.has(key):
		draft.traits.erase(key)
		error = ""
	else:
		var candidate = draft.traits.duplicate()
		candidate.append(key)
		var negatives = 0
		for id in candidate:
			if int(game.characters.options.traits[id].cost)<0: negatives += 1
			for incompatible in game.characters.options.traits[id].incompatible:
				if candidate.has(incompatible): error="Características incompatíveis."; render(); return
		if negatives > int(game.characters.options.creation_rules.max_disadvantages): error="Limite de desvantagens atingido."; render(); return
		draft.traits = candidate
		error = ""
	render()

func validate_step(index: int) -> bool:
	if index == 0 and draft.name.strip_edges().is_empty(): error="Informe o nome do personagem."; return false
	if index == 0 and draft.has("appearance_version") and not draft.gender in ["Masculino","Feminino"]: error="Selecione o gênero do personagem."; return false
	if index == 3 and remaining() != 0: error="Distribua exatamente os 24 pontos."; return false
	if index == 4 and not game.characters.valid_traits(draft.traits): error="Verifique os pontos e incompatibilidades das características."; return false
	return true

func render() -> void:
	clear_form()
	text(self,"JORNADA   /   %02d — 06" % (step+1),13,Visual.GOLD)
	var progress = ProgressBar.new()
	progress.max_value=6
	progress.value=step+1
	progress.show_percentage=false
	progress.custom_minimum_size.y=4
	add_child(progress)
	if error != "": text(self,error,16,Color("e7a2a2"))
	match step:
		0: identity_step()
		1: appearance_step()
		2: class_step()
		3: attributes_step()
		4: traits_step()
		5: history_step()
	var nav = HFlowContainer.new()
	nav.add_theme_constant_override("h_separation",8)
	add_child(nav)
	button(nav,"Cancelar",func(): cancelled.emit())
	if step > 0: button(nav,"Voltar",func(): goto_step(step-1))
	if step < 5: button(nav,"Continuar",func(): goto_step(step+1),false,true)
	else:
		button(nav,"Salvar identidade" if editing else "Confirmar personagem",func():
			if not game.valid_identity(draft,campaign): error="Confira nome, atributos, classe, raça e características."; render(); return
			completed.emit(draft.duplicate(true)),false,true)

func identity_step() -> void:
	var p = box("Quem é você?", "Toda lenda começa com um nome.")
	field(p,"Nome", "name")
	number_field(p,"Idade", "age",1,300)
	text(p,"Gênero",18,Visual.GOLD_BRIGHT)
	var genders=HBoxContainer.new()
	genders.add_theme_constant_override("separation",8)
	p.add_child(genders)
	for option in ["Masculino","Feminino"]:
		var gender: String=option
		var b=button(genders,gender,func(): game.characters.update_appearance(draft,draft.race,gender); render(),false,draft.gender==gender)
		b.name="Gender_"+gender
		var symbol=GenderIcon.new()
		symbol.gender=gender
		symbol.position=Vector2(12,8)
		symbol.size=Vector2(30,30)
		b.add_child(symbol)
	text(p,"Povos de Altaris",21,Visual.GOLD_BRIGHT)
	var choices=GridContainer.new()
	choices.columns=4
	choices.add_theme_constant_override("h_separation",8)
	choices.add_theme_constant_override("v_separation",8)
	p.add_child(choices)
	for race in game.characters.options.races:
		var id: String = race
		var b=button(choices,"",func(): game.characters.update_appearance(draft,id,draft.gender); render(),false,draft.race==id)
		b.name="Race_"+id
		b.custom_minimum_size=Vector2(100,124)
		b.clip_contents=true
		var contents=VBoxContainer.new()
		contents.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		contents.offset_left=5
		contents.offset_top=5
		contents.offset_right=-5
		contents.offset_bottom=-5
		contents.mouse_filter=Control.MOUSE_FILTER_IGNORE
		contents.add_theme_constant_override("separation",3)
		b.add_child(contents)
		var thumbnail=race_portrait(id,true)
		thumbnail.size_flags_vertical=Control.SIZE_EXPAND_FILL
		thumbnail.custom_minimum_size=Vector2(0,80)
		contents.add_child(thumbnail)
		var caption=text(contents,id,16,Visual.GOLD_BRIGHT if draft.race==id else Visual.TEXT)
		caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var race_info = game.characters.options.races.get(draft.race,{})
	if race_info.is_empty(): text(p,"Raça antiga indisponível: selecione uma raça válida para editar.",15,Color("e7a2a2"))
	else:
		if game.characters.portrait_path(draft.race,draft.gender) == "":
			var placeholder=text(p,"Selecione um gênero para conhecer este povo.",20,Visual.MUTED)
			placeholder.custom_minimum_size.y=120
			placeholder.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			placeholder.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		else:
			var center=CenterContainer.new()
			p.add_child(center)
			var portrait=race_portrait(draft.race)
			portrait.name="SelectedRacePortrait"
			portrait.custom_minimum_size=Vector2(320,320)
			center.add_child(portrait)
		var race_title=text(p,draft.race,26,Visual.GOLD_BRIGHT)
		race_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		text(p,race_info.description,17,Visual.TEXT)
		var race_prof = str(game.proficiencies.data.race_start.get(draft.race, ""))
		if race_prof != "": text(p,"Aptidão inicial: %s (+%d XP) · atributos inalterados" % [game.proficiencies.data.proficiencies[race_prof].name, int(game.proficiencies.data.race_xp)],14,Visual.MUTED)

func race_portrait(race: String, thumbnail: bool = false, portrait_id: String = "") -> TextureRect:
	var image=TextureRect.new()
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED if thumbnail else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var path=game.characters.portrait_path(race,draft.gender,portrait_id)
	if path != "" and ResourceLoader.exists(path): image.texture=load(path)
	return image

func appearance_step() -> void:
	var p = box("O rosto da jornada", "Escolha um retrato para representar sua identidade.")
	var choices=game.characters.portrait_options(draft.race,draft.gender)
	if choices.is_empty():
		text(p,"Selecione gênero e raça na etapa anterior para ver retratos compatíveis.",16,Visual.MUTED)
	else:
		var center=CenterContainer.new()
		p.add_child(center)
		var portrait=race_portrait(draft.race,false,draft.portrait if game.characters.portrait_path(draft.race,draft.gender,draft.portrait) != "" else "")
		portrait.name="AppearancePortrait"
		portrait.custom_minimum_size=Vector2(280,280)
		center.add_child(portrait)
		for item in choices:
			var value: String=item.id
			var b=button(p,"Selecionar retrato",func(): game.characters.update_appearance(draft,draft.race,draft.gender); draft.portrait=value; render(),false,draft.portrait==value)
			b.name="Portrait_"+value
	number_field(p,"Altura (cm)","height_cm",1,300)
	field(p,"Constituição física","build")
	field(p,"Cor dos olhos","eye_color")
	field(p,"Cor do cabelo","hair_color")
	field(p,"Características físicas","physical_features",true)
	field(p,"Descrição personalizada","appearance_description",true)

func class_step() -> void:
	text(self,"Escolha seu caminho",32,Visual.GOLD_BRIGHT)
	text(self,"Toda jornada começa com uma escolha — nenhuma define seu destino para sempre.",16,Visual.MUTED)
	var layout: BoxContainer
	if get_viewport_rect().size.x > get_viewport_rect().size.y:
		layout=HBoxContainer.new()
	else:
		layout=VBoxContainer.new()
	layout.add_theme_constant_override("separation",18)
	add_child(layout)
	var art=CharacterArt.new()
	art.subject=draft["class_name"]
	art.custom_minimum_size=Vector2(240,300) if layout is HBoxContainer else Vector2(0,270)
	art.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	layout.add_child(art)
	var p=VBoxContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.add_theme_constant_override("separation",12)
	layout.add_child(p)
	var info = campaign.classes[draft["class_name"]]
	text(p,"CAMINHO INICIAL",13,Visual.GOLD)
	text(p,draft["class_name"],30,Visual.GOLD_BRIGHT)
	text(p,info.description,18,Visual.TEXT)
	text(p,"ESCOLHA UMA CLASSE",13,Visual.MUTED)
	var choices=HFlowContainer.new()
	choices.add_theme_constant_override("h_separation",8)
	choices.add_theme_constant_override("v_separation",8)
	p.add_child(choices)
	for cls in campaign.classes:
		var id: String=cls
		var b=button(choices,id,func(): draft["class_name"]=id; render(),false,draft["class_name"]==id)
		b.custom_minimum_size=Vector2(150,52)
		add_choice_art(b,id)
	var skill_names = []
	for id in info.skills: skill_names.append(game.SKILLS[id].name)
	text(p,"HABILIDADES INICIAIS",13,Visual.GOLD)
	text(p,", ".join(skill_names),16,Visual.TEXT)
	text(p,"Arma inicial: "+campaign.items[info.weapon].name+" · atributo: "+campaign.items[info.weapon].attribute,15,Visual.MUTED)
	text(p,"Alcance da arma: "+("distância" if campaign.items[info.weapon].range=="ranged" else "corpo a corpo")+". As habilidades consomem os recursos indicados durante o combate.",15,Visual.MUTED)
	text(p,"Aprenda outras técnicas ao longo da campanha, quando atender aos requisitos.",15,Visual.MUTED)

func add_choice_art(b: Button, subject: String) -> void:
	var icon=CharacterArt.new()
	icon.subject=subject
	icon.compact=true
	icon.position=Vector2(5,6)
	icon.size=Vector2(36,40)
	b.add_child(icon)
	b.add_theme_constant_override("h_separation",8)
	b.alignment=HORIZONTAL_ALIGNMENT_RIGHT

func attributes_step() -> void:
	var p=box("Atributos", "Base 5 · máximo inicial 15 · pontos disponíveis: %d. Raça e classe não aplicam modificadores." % remaining())
	button(p,"Distribuição equilibrada",func():
		for key in game.ATTRS: draft.attrs[key]=8
		render())
	for attr in game.ATTRS:
		var key: String=attr
		var row=HBoxContainer.new()
		row.alignment=BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation",8)
		p.add_child(row)
		var emblem=AttributeEmblem.new()
		emblem.index=game.ATTRS.find(key)
		row.add_child(emblem)
		var name_label=text(row,ATTR_NAMES[key]+"  ·  "+key,16)
		name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var minus=button(row,"−",func(): draft.attrs[key]-=1; render(),int(draft.attrs[key])<=5)
		minus.size_flags_horizontal=Control.SIZE_FILL
		minus.custom_minimum_size.x=54
		var amount=text(row,"%d  (+%d)" % [int(draft.attrs[key]),int(draft.attrs[key])-5],16,Visual.GOLD_BRIGHT)
		amount.autowrap_mode=TextServer.AUTOWRAP_OFF
		amount.custom_minimum_size.x=75
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var plus=button(row,"+",func(): draft.attrs[key]+=1; render(),remaining()<=0 or int(draft.attrs[key])>=15)
		plus.size_flags_horizontal=Control.SIZE_FILL
		plus.custom_minimum_size.x=54
	var derived=game.characters.derived(draft.attrs,draft.traits)
	text(p,"Vida %d  ·  Mana %d  ·  Energia %d" % [derived.hp,derived.mana,derived.energy],17,Visual.GOLD_BRIGHT)

func traits_step() -> void:
	var p=box("Vantagens e desvantagens", "Saldo: %d. Uma desvantagem concede 1 ponto; máximo de uma. Os efeitos mostrados são aplicados à vida." % -game.characters.trait_cost(draft.traits))
	text(p,"Traço pessoal (apenas narrativo)",15,Visual.MUTED)
	var narrative=OptionButton.new()
	var options=["Nenhum","Afinidade arcana","Liderança natural","Ambidestro","Constituição frágil"]
	for option in options: narrative.add_item(option)
	var selected=options.find(draft.get("talent","Nenhum"))
	narrative.select(maxi(0,selected))
	p.add_child(narrative)
	narrative.item_selected.connect(func(index): draft.talent=options[index])
	var grid=GridContainer.new()
	grid.columns=2 if get_viewport_rect().size.x > get_viewport_rect().size.y else 1
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	p.add_child(grid)
	for id in game.characters.options.traits:
		var key: String=id
		var feature=game.characters.options.traits[key]
		var b=button(grid,feature.name+"  /  "+("VANTAGEM" if int(feature.cost)>0 else "DESVANTAGEM")+"\n"+feature.description,func(): toggle_trait(key),false,draft.traits.has(key))
		if int(feature.cost)<0 and not draft.traits.has(key):
			b.add_theme_stylebox_override("normal",Visual.panel(Color("2a1c2b"),Color("704550"),2))

func history_step() -> void:
	var p=box("Diário do aventureiro", "Nenhum destino começa em uma página vazia.")
	var fields={}
	var columns: Array = [p]
	if get_viewport_rect().size.x > get_viewport_rect().size.y:
		var spread=HBoxContainer.new()
		spread.add_theme_constant_override("separation",18)
		p.add_child(spread)
		columns=[]
		for i in range(2):
			var column=VBoxContainer.new()
			column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			spread.add_child(column)
			columns.append(column)
	var pairs=[["Origem","origin"],["História pessoal","background"],["Personalidade","personality"],["Motivações","motivations"],["Objetivos","goals"],["Medos","fears"],["Observações","notes"]]
	for i in range(pairs.size()):
		var pair=pairs[i]
		fields[pair[1]]=field(columns[mini(int(i/4),columns.size()-1)],pair[0],pair[1],true)
	var summary=box("Ficha resumida", "%s  ·  %s  ·  %s  ·  %d anos" % [draft.name,draft.race,draft["class_name"],draft.age])
	var illustration=CharacterArt.new()
	illustration.subject=draft["class_name"]
	illustration.custom_minimum_size=Vector2(0,180)
	summary.add_child(illustration)
	var legacy_portraits={"✦":"Aurora","◈":"Véu","☾":"Crepúsculo","♜":"Fortaleza","":"Não selecionado"}
	var portrait_label=legacy_portraits.get(draft.portrait,"Selecionado")
	text(summary,"Gênero: %s · Retrato: %s · Altura: %d cm" % [draft.gender,portrait_label,draft.height_cm],16)
	text(summary,"Constituição: %s · Olhos: %s · Cabelo: %s" % [draft.build,draft.eye_color,draft.hair_color],16,Visual.MUTED)
	text(summary,"Marcas: %s · Aparência: %s" % [draft.physical_features,draft.appearance_description],16,Visual.MUTED)
	text(summary,"Características: "+", ".join(draft.traits),16)
	for key in game.ATTRS: text(summary,"%s  %d" % [ATTR_NAMES[key],int(draft.attrs[key])],15,Visual.MUTED)
	for pair in [["Origem","origin"],["História","background"],["Personalidade","personality"],["Motivações","motivations"],["Objetivos","goals"],["Medos","fears"],["Observações","notes"]]:
		var key: String=pair[1]
		var heading: String=pair[0]
		var line=text(summary,heading+": "+str(draft[key]),15,Visual.MUTED)
		var input: TextEdit=fields[key]
		input.text_changed.connect(func(): line.text=heading+": "+input.text)
