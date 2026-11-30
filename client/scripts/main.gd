extends Control
const EngineRules = preload("res://scripts/game.gd")
const Visual = preload("res://scripts/ui_theme.gd")
const MainMenu = preload("res://scenes/main_menu.tscn")
const CharacterCreation = preload("res://scenes/character_creation.tscn")
const CharacterSheet = preload("res://scenes/character_sheet.tscn")
const GOLD = Visual.GOLD
const INK = Visual.TEXT
const MUTED = Visual.MUTED
const TEAL = Visual.GOLD_BRIGHT
const RED = Visual.NEGATIVE
const BASE = Visual.BACKGROUND
const PANEL = Visual.SURFACE
const SETTINGS = "user://altaris_settings.json"
const ATTR_NAMES = {"FOR":"Força","AGI":"Agilidade","CON":"Constituição","DES":"Destreza","INT":"Inteligência","PER":"Percepção","CAR":"Carisma","VON":"Vontade"}
var game = EngineRules.new()
var shell: VBoxContainer
var body: VBoxContainer
var status: Label
var scroll: ScrollContainer
var tab = "journey"
var screen = "home"
var chosen_skill = "strike"
var draft: Dictionary = {}
var identity: Dictionary = {}
var campaign: Dictionary = {}
var draft_remaining = 24
var notice = ""
var editor: Dictionary = {}
var editor_tab = "overview"
var last_page = ""
var settings_path = SETTINGS
var creation_mode = "campaign"
var editing_id = ""
var sheet_tab = 0

func _ready():
	get_viewport().size_changed.connect(_update_layout_scale)
	_update_layout_scale()
	var bg = ColorRect.new()
	bg.color=BASE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin=MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,18)
	add_child(margin)
	shell=VBoxContainer.new()
	shell.add_theme_constant_override("separation",12)
	margin.add_child(shell)
	theme=Visual.build()
	load_settings()
	show_home()

func _update_layout_scale() -> void:
	var window = get_tree().root
	var pixels = window.size
	var reference = Vector2i(1280,720) if pixels.x > pixels.y else Vector2i(720,1280)
	if window.content_scale_size != reference:
		window.content_scale_size = reference

func style(color: Color, border: Color = Color("354550"), radius: int = 9) -> StyleBoxFlat:
	return Visual.panel(color, border, radius)

func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func label(parent: Node, text: String, size: int=17, color: Color=INK) -> Label:
	var l=Label.new()
	l.text=text if not OS.has_feature("web") else text.replace("◇", "*").replace("→", ">")
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

func button(parent: Node, text: String, cb: Callable, disabled: bool=false, accent: bool=false) -> Button:
	var b=Button.new()
	b.text=text
	b.custom_minimum_size=Vector2(0,45)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if parent is HFlowContainer:
		b.custom_minimum_size.x=minf(260.0,maxf(110.0,float(text.length())*8.0+30.0))
	elif parent is HBoxContainer:
		b.size_flags_horizontal=Control.SIZE_FILL
		b.custom_minimum_size.x=minf(170.0,maxf(82.0,float(text.length())*9.0+36.0))
	b.disabled=disabled
	if accent:
		b.add_theme_stylebox_override("normal",style(Color("38274d"),GOLD))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func horizontal(parent: Node) -> HBoxContainer:
	var h=HBoxContainer.new()
	h.add_theme_constant_override("separation",8)
	parent.add_child(h)
	return h

func flow(parent: Node) -> HFlowContainer:
	var h=HFlowContainer.new()
	h.add_theme_constant_override("h_separation",8)
	h.add_theme_constant_override("v_separation",8)
	parent.add_child(h)
	return h

func card(parent: Node, title: String="", description: String="") -> VBoxContainer:
	var p=PanelContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v=VBoxContainer.new()
	v.add_theme_constant_override("separation",10)
	p.add_child(v)
	if title!="": label(v,title,21,GOLD)
	if description!="": label(v,description,16,MUTED)
	return v

func page(title: String, subtitle: String, menu: bool=true) -> void:
	var old_scroll = scroll.scroll_vertical if is_instance_valid(scroll) and last_page==title else 0
	last_page=title
	clear(shell)
	var top=horizontal(shell)
	var names=VBoxContainer.new()
	names.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(names)
	label(names,"A L T A R I S",26,GOLD)
	label(names,subtitle,14,MUTED)
	if menu: button(top,"Menu",show_home)
	var line=HSeparator.new()
	shell.add_child(line)
	if screen=="play":
		status=label(shell,"",15,TEAL)
		update_header()
		var nav=flow(shell)
		for item in [["journey","Jornada"],["map","Mapa"],["hero","Personagem"],["bag","Inventário"],["camp","Acampamento"],["shop","Mercado"],["journal","Diário"]]:
			var id: String=item[0]
			var b=button(nav,item[1],func(): tab=id; render_play(),false,tab==id)
			b.size_flags_horizontal=Control.SIZE_FILL
	scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(scroll)
	scroll.set_deferred("scroll_vertical",old_scroll)
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",12)
	scroll.add_child(body)
	label(body,title,27,INK)
	if notice!="":
		label(body,notice,15,TEAL)
		notice=""
	label(shell,"ALTARIS  /  PROTÓTIPO 0.1  •  Desenvolvimento local",13,MUTED)

func show_home() -> void:
	screen="home"
	clear(shell)
	var menu = MainMenu.instantiate()
	menu.can_continue = not game.list_slots().is_empty()
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		notice = "O navegador não disponibilizou armazenamento persistente. Personagens e campanhas podem não ser salvos."
	menu.message = notice
	notice = ""
	menu.requested.connect(_menu_requested)
	shell.add_child(menu)
	menu.modulate.a = 0.0
	create_tween().tween_property(menu, "modulate:a", 1.0, 0.18)

func _menu_requested(action: String) -> void:
	match action:
		"continue": show_slots()
		"new": start_creation(EngineRules.new().content)
		"characters": show_library()
		"forge": show_forge()
		"settings": show_settings()
		"quit": get_tree().quit()

func show_forge() -> void:
	screen="forge"
	page("Forja de campanhas", "CRIE SUA PRÓPRIA HISTÓRIA")
	var tools=card(body,"Moldar uma campanha", "Personalize localidades, eventos e encontros com o editor local.")
	button(tools,"Abrir editor",open_editor,false,true)
	var custom=game.read_json(EngineRules.CUSTOM)
	button(tools,"Jogar campanha personalizada",func(): start_creation(custom),custom.is_empty())

func open_editor() -> void:
	editor=game.read_json(EngineRules.CUSTOM)
	if editor.is_empty():
		if FileAccess.file_exists(EngineRules.CUSTOM):
			notice="Campanha personalizada inválida ou corrompida. O arquivo foi preservado."; show_forge(); return
		editor=EngineRules.new().content.duplicate(true)
	elif not game.valid_campaign(editor):
		notice="Campanha personalizada inválida: "+game.last_error; show_forge(); return
	editor_tab="overview"
	show_editor()

func load_settings() -> void:
	if not FileAccess.file_exists(settings_path): return
	var data=game.read_json(settings_path)
	if data.has("fullscreen") and data.fullscreen is bool and OS.has_feature("desktop") and not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func show_settings() -> void:
	screen="settings"
	page("Configurações", "PREFERÊNCIAS DE EXIBIÇÃO")
	var p=card(body,"Exibição", "A alteração é salva neste dispositivo.")
	if OS.has_feature("desktop") and not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		var fullscreen=DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		button(p,"Modo de janela" if fullscreen else "Tela cheia",func():
			var value = not fullscreen
			if FileAccess.file_exists(settings_path):
				var current=game.read_json(settings_path)
				if not current.has("fullscreen") or not current.fullscreen is bool:
					notice="Arquivo de configurações inválido; o original foi preservado."; show_settings(); return
			if game.write_json(settings_path,{"fullscreen":value}):
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED)
				notice="Preferência salva."
			else: notice="Não foi possível salvar a preferência: "+game.last_error
			show_settings())
	else:
		label(p,"O modo de janela está disponível na versão para computador.",16,MUTED)
		if OS.has_feature("web"):
			label(p,"Seus dados ficam neste navegador e podem ser removidos pelo navegador ou pelo sistema.",16,MUTED)
			if not OS.is_userfs_persistent(): label(p,"Armazenamento persistente indisponível: os dados podem não ser preservados.",16,RED)
			if JavaScriptBridge.pwa_needs_update():
				label(p,"A atualização reinicia o jogo. Salve fora de combate antes de aplicá-la.",16,MUTED)
				button(p,"Atualizar aplicativo",func():
					var result = JavaScriptBridge.pwa_update()
					if result != OK: notice="Não foi possível aplicar a atualização."; show_settings())

func show_slots() -> void:
	screen="slots"
	page("Campanhas salvas", "JORNADAS INDEPENDENTES")
	var slots = game.list_slots()
	if slots.is_empty(): label(body,"Nenhuma campanha salva encontrada.")
	for slot in slots:
		var id: String = slot.id
		var p=card(body,str(slot.get("name", "Campanha")),str(slot.get("character", ""))+" · Atualizada: "+str(slot.get("updated", "")))
		button(p,"Continuar",func():
			if game.load_game(id):
				if game.last_error != "": notice=game.last_error
				tab="journey"; render_play()
			else:
				notice=game.last_error; show_slots())
		if id != "legacy":
			button(p,"Excluir campanha",func(): confirm_delete_slot(id))

func confirm_delete_slot(id: String) -> void:
	screen="slots"
	page("Excluir campanha?", "CONFIRMAÇÃO")
	label(body,"Esta ação remove o arquivo principal desta campanha.")
	button(body,"Confirmar exclusão",func():
		if not game.delete_slot(id): notice="Não foi possível excluir a campanha."
		show_slots())
	button(body,"Cancelar",show_slots)

func default_identity() -> Dictionary:
	var attrs={}
	for a in EngineRules.ATTRS: attrs[a]=5
	return {"name":"","race":"Humano","class_name":"Guerreiro","background":"","talent":"Nenhum","attrs":attrs}

func start_creation(data: Dictionary, mode: String = "campaign", existing: Dictionary = {}) -> void:
	if not game.valid_campaign(data):
		notice="Campanha inválida: "+game.last_error; show_home(); return
	campaign=data.duplicate(true)
	creation_mode=mode
	editing_id=existing.get("id", "")
	identity=game.characters.defaults(default_identity() if existing.is_empty() else existing)
	if existing.is_empty():
		identity.id=Crypto.new().generate_random_bytes(16).hex_encode()
		identity.appearance_version=1
	draft_remaining=24
	show_creation()

func field(parent: Node, title: String, value: String="", multiline: bool=false) -> Control:
	label(parent,title,14,MUTED)
	if multiline:
		var f=TextEdit.new()
		f.text=value
		f.custom_minimum_size.y=100
		parent.add_child(f)
		return f
	var f=LineEdit.new()
	f.text=value
	f.custom_minimum_size.y=43
	parent.add_child(f)
	return f

func select_field(parent: Node, title: String, options: Array, selected: String="") -> OptionButton:
	label(parent,title,14,MUTED)
	var o=OptionButton.new()
	o.custom_minimum_size.y=43
	for value in options: o.add_item(str(value))
	var index=options.find(selected)
	if index>=0: o.select(index)
	parent.add_child(o)
	return o

func show_creation() -> void:
	screen="creation"
	page("Criação de personagem",campaign.title)
	body.get_child(0).hide()
	shell.get_child(shell.get_child_count()-1).hide()
	var wizard = CharacterCreation.instantiate()
	wizard.game=game
	wizard.campaign=campaign
	wizard.draft=identity
	wizard.editing=creation_mode=="edit"
	wizard.step_changed.connect(func(): scroll.set_deferred("scroll_vertical",0))
	wizard.cancelled.connect(func():
		if creation_mode=="campaign": show_home()
		else: show_library())
	wizard.completed.connect(func(result):
		result.name=result.name.strip_edges()
		if creation_mode=="edit":
			if not game.update_identity(editing_id,result): notice=game.last_error; show_library(); return
			notice="Identidade atualizada."; show_library(); return
		if not game.add_identity(result): notice=game.last_error; show_library(); return
		if creation_mode=="library": notice="Personagem criado."; show_library(); return
		if not game.new_game(result,campaign): notice=game.last_error; show_library(); return
		tab="journey"; render_play())
	body.add_child(wizard)

func show_library() -> void:
	screen="library"
	page("Biblioteca de personagens","IDENTIDADES PERMANENTES")
	var entries=game.library_entries()
	if game.last_error != "": label(body,game.last_error,16,RED)
	if entries.is_empty() and game.last_error == "": label(body,"Ainda não há personagens. Crie um na nova campanha.",17,MUTED)
	button(body,"Criar personagem",func(): start_creation(EngineRules.new().content,"library"),false,true)
	for entry in entries:
		var e: Dictionary=entry
		var p=card(body,(e.portrait if e.portrait != "" else "◇")+"  "+e.name,e.race+" · "+e["class_name"]+" · %d anos" % int(e.age))
		label(p,e.background,16)
		button(p,"Ver ficha",func(): show_identity(e))
		button(p,"Editar identidade",func(): start_creation(EngineRules.new().content,"edit",e))
		button(p,"Duplicar",func():
			if not game.duplicate_identity(e.id): notice=game.last_error
			else: notice="Personagem duplicado."
			show_library())
		button(p,"Excluir",func(): confirm_delete_identity(e))
		var reuse=func():
			campaign=EngineRules.new().content
			if not game.new_game(e,campaign):
				notice=game.last_error; show_library(); return
			tab="journey"; render_play()
		button(p,"Reutilizar na campanha padrão (nível 1)",reuse,false,true)

func show_identity(e: Dictionary) -> void:
	screen="identity"
	page(e.name,"FICHA DE IDENTIDADE")
	var p=card(body,e.portrait+"  "+e.race+" · "+e["class_name"],"Idade: %d · Altura: %d cm · %s" % [int(e.age),int(e.height_cm),e.gender])
	for key in EngineRules.ATTRS: label(p,ATTR_NAMES[key]+": "+str(int(e.attrs[key])),16)
	for pair in [["Origem","origin"],["História","background"],["Personalidade","personality"],["Motivações","motivations"],["Objetivos","goals"],["Medos","fears"],["Observações","notes"],["Aparência","appearance_description"]]:
		if e.get(pair[1],"") != "": label(p,pair[0]+": "+str(e[pair[1]]),16)
	label(p,"Características: "+", ".join(e.traits),16)
	button(body,"Voltar à biblioteca",show_library)

func confirm_delete_identity(e: Dictionary) -> void:
	screen="identity_delete"
	page("Excluir personagem?", "CONFIRMAÇÃO")
	label(body,"Excluir %s da biblioteca? Campanhas existentes não serão alteradas." % e.name,17)
	button(body,"Confirmar exclusão",func():
		if not game.delete_identity(e.id): notice=game.last_error
		else: notice="Personagem excluído da biblioteca."
		show_library())
	button(body,"Cancelar",show_library)

func update_header() -> void:
	var h=game.state.hero
	status.text="%s  ·  Nível %d  ·  HP %d/%d  ·  %d moedas  ·  %s" % [h.name,int(h.level),int(h.hp),int(h.max_hp),int(game.state.gold),game.time_label()]

func refresh(message: String="") -> void:
	if message!="": notice=message
	if game.state.battle.is_empty() and not game.save_game(): notice="Não foi possível salvar: "+game.last_error
	render_play()

func act(ok: bool, fail: String="A ação não pode ser realizada agora.") -> void:
	refresh("" if ok else fail)

func render_play() -> void:
	if game.state.is_empty(): show_home(); return
	screen="play"
	if not game.state.battle.is_empty(): tab="journey"
	if game.state.event=="" and game.state.battle.is_empty() and not game.state.queue.is_empty():
		if game.open_queued_event() and not game.save_game(): notice="Não foi possível salvar: "+game.last_error
	if game.state.event!="": tab="journey"
	var titles={"journey":"Jornada","map":"Mapa do vale","hero":"Ficha de personagem","bag":"Inventário","camp":"Acampamento","shop":"Mercado","journal":"Diário da campanha"}
	page(titles.get(tab,"Jornada"),game.content.title)
	match tab:
		"journey": show_journey()
		"map": show_map()
		"hero": show_hero()
		"bag": show_bag()
		"camp": show_camp()
		"shop": show_shop()
		"journal": show_journal()

func show_journey() -> void:
	if not game.state.battle.is_empty(): show_battle(); return
	if game.state.event!="":
		var event=game.content.events[game.state.event]
		var p=card(body,event.title,"ACONTECIMENTO NARRATIVO")
		label(p,event.text,19)
		for i in range(event.choices.size()):
			var c=event.choices[i]
			var idx=i
			var req=game.requirement_text(c.get("requires",{}))
			var extra="\n"+req if req!="" else ""
			if c.has("test"): extra+="\nD20 · "+c.test.attribute+" · CD "+str(int(c.test.dc))
			button(p,c.label+extra,func(): act(game.choose(idx)),not game.meets(c.get("requires",{})))
		show_recent(body,4)
		return
	var loc=game.content.locations[game.state.location]
	var p=card(body,loc.name,loc.description)
	if game.state.flags.get("finished",false): label(p,"História principal concluída. A exploração continua.",17,TEAL)
	if not game.any_alive(): label(p,"A equipe não tem sobreviventes. Inicie uma nova campanha pelo menu.",17,RED)
	for id in loc.events:
		var event_id: String=id
		var e=game.content.events[id]
		var done=(e.get("once",false) and game.state.visited.get(id,false)) or (id=="finale" and game.state.flags.get("finished",false))
		button(p,e.title+(" · concluído" if done else ""),func(): act(game.open_event(event_id)),done or not game.any_alive())
	var party=card(body,"Companheiros")
	for a in game.allies():
		actor_summary(party,a)
	show_recent(body,5)

func bar(parent: Node, value: float, maximum: float, color: Color=TEAL) -> void:
	var p=ProgressBar.new()
	p.min_value=0
	p.max_value=maxf(1,maximum)
	p.value=value
	p.show_percentage=false
	p.custom_minimum_size.y=9
	var fill=StyleBoxFlat.new()
	fill.bg_color=color
	fill.set_corner_radius_all(4)
	p.add_theme_stylebox_override("fill",fill)
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("0c161e")
	bg.set_corner_radius_all(4)
	p.add_theme_stylebox_override("background",bg)
	parent.add_child(p)

func actor_summary(parent: Node,a: Dictionary) -> void:
	var names={"alive":"Ativo","down":"Incapacitado","stable":"Estabilizado","dead":"Morto"}
	label(parent,"%s  ·  %s  ·  %d/%d HP" % [a.name,names.get(a.status,a.status),int(a.hp),int(a.max_hp)],15,RED if a.status=="dead" else INK)
	bar(parent,float(a.hp),float(a.max_hp),RED if a.side=="enemy" else TEAL)

func show_battle() -> void:
	label(body,"O progresso deste combate não é salvo. Ao fechar o jogo, você retornará ao último salvamento fora de combate.",15,RED)
	var b=game.state.battle
	var a=game.current_actor()
	var p=card(body,game.content.encounters[b.id].name,"RODADA %d   •   TURNO DE %s" % [int(b.round),a.name.to_upper()])
	var order: Array[String]=[]
	for id in b.order:
		var unit=game.find_actor(id)
		order.append(("["+unit.name+"]") if id==a.id else unit.name)
	label(p,"Iniciativa: "+" → ".join(order),14,MUTED)
	var arena=horizontal(p)
	for side in ["ally","enemy"]:
		var side_box=VBoxContainer.new()
		side_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		arena.add_child(side_box)
		label(side_box,"ALIADOS" if side=="ally" else "INIMIGOS",16,TEAL if side=="ally" else RED)
		for row in ["front","back"]:
			var lane=card(side_box,"Frente" if row=="front" else "Retaguarda")
			for unit in game.actors():
				if unit.side==side and unit.row==row: actor_summary(lane,unit)
	if a.id=="hero" and a.status=="alive":
		var controls=card(body,"Sua ação","%d PA disponíveis  ·  %d energia  ·  %d mana" % [int(a.ap),int(a.energy),int(a.mana)])
		bar(controls,float(a.ap),4,GOLD)
		var skill_list=game.state.hero.skills+["potion","stabilize","flee"]
		if not skill_list.has(chosen_skill): chosen_skill="strike"
		var menu=flow(controls)
		for id in skill_list:
			var k: String=id
			var s=EngineRules.SKILLS[k]
			button(menu,s.name+" · "+str(s.ap)+" PA",func(): chosen_skill=k; render_play(),not game.can_use(a,k),chosen_skill==k).size_flags_horizontal=Control.SIZE_FILL
		label(controls,"Alvo · "+EngineRules.SKILLS[chosen_skill].name,16,GOLD)
		var targets=game.valid_targets(a,chosen_skill)
		if targets.is_empty(): label(controls,"Nenhum alvo alcançável. Reposicione-se ou selecione outra ação.",15,MUTED)
		for unit in targets:
			var target_id: String=unit.id
			button(controls,unit.name,func(): act(game.attack_action(chosen_skill,target_id)),not game.can_use(a,chosen_skill),true)
		button(controls,"Encerrar turno",func(): game.next_turn(); refresh())
	else:
		button(body,"Avançar turno · "+a.name,func(): game.auto_turn(); refresh(),false,true)
	show_recent(body,7)

func travel_to(key: String) -> void:
	if game.travel(key):
		tab="journey"
		refresh()
	else:
		refresh("Viagem indisponível: confira a carga e os sobreviventes.")

func show_map() -> void:
	var loc=game.content.locations[game.state.location]
	var map=card(body,"Rotas do vale","Selecione uma localidade conectada. Viagens consomem tempo e podem gerar emboscadas.")
	var graph=preload("res://scripts/map_graph.gd").new()
	graph.locations=game.content.locations
	graph.current=game.state.location
	graph.destination_selected.connect(travel_to)
	map.add_child(graph)
	var grid=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	map.add_child(grid)
	for id in game.content.locations:
		var key: String=id
		var current=id==game.state.location
		var reachable=loc.routes.has(id)
		var target=game.content.locations[id]
		var caption=target.name+"\n"+("Local atual" if current else (str(int(loc.routes[id]))+" h de viagem" if reachable else "Sem rota direta"))
		var go=func(): travel_to(key)
		button(grid,caption,go,not reachable or not game.any_alive(),current)
	label(map,"Rotas a partir de "+loc.name+":",16,GOLD)
	for id in loc.routes: label(map,"→ "+game.content.locations[id].name+" · "+str(int(loc.routes[id]))+"h",15,MUTED)

func show_hero() -> void:
	var sheet = CharacterSheet.instantiate()
	sheet.game = game
	sheet.selected_tab = sheet_tab
	sheet.changed.connect(func(): sheet_tab = sheet.selected_tab; refresh())
	body.add_child(sheet)

func show_bag() -> void:
	var p=card(body,"Inventário pessoal","%.1f / %.1f kg · %d moedas" % [game.weight(),game.capacity(),int(game.state.gold)])
	bar(p,game.weight(),game.capacity(),GOLD)
	label(p,"Arma equipada: "+game.content.items[game.state.hero.weapon].name,16,TEAL)
	for id in game.state.inventory:
		if int(game.state.inventory[id])<=0: continue
		var key: String=id
		var item=game.content.items[id]
		var v=card(p,item.name+" ×"+str(int(game.state.inventory[id])),item.description)
		if id=="potion": button(v,"Utilizar",func(): act(game.consume(key)))
		if item.type=="weapon": button(v,"Equipar",func(): act(game.equip(key),"Requisitos da arma não atendidos."),game.state.hero.weapon==id)
		if game.state.location=="eldoria" and id!=game.state.hero.weapon: button(v,"Vender · "+str(maxi(1,int(game.price(id)*0.5))),func(): act(game.sell(key)))
	var shared=card(body,"Suprimentos coletivos","%.1f / 90 kg" % game.weight(true))
	bar(shared,game.weight(true),90,GOLD)
	for id in game.state.supplies:
		if int(game.state.supplies[id])<=0: continue
		var key: String=id
		var row=horizontal(shared)
		label(row,game.content.items[id].name+" ×"+str(int(game.state.supplies[id])),16)
		if id in ["ration","water"]: button(row,"Consumir",func(): act(game.consume(key)))
		if game.state.location=="eldoria": button(row,"Vender",func(): act(game.sell(key)))

func show_camp() -> void:
	var p=card(body,"Condição da equipe","Cada atividade consome tempo e pode desencadear acontecimentos.")
	for key in ["food","water","rest","morale"]:
		var names={"food":"Saciedade","water":"Hidratação","rest":"Descanso","morale":"Moral"}
		label(p,names[key]+" · "+str(int(game.state.needs[key]))+"%",15)
		bar(p,float(game.state.needs[key]),100)
	button(p,"Descansar 8 horas",func(): act(game.rest()),not game.any_alive())
	button(p,"Comer uma ração",func(): act(game.consume("ration")),game.get_qty("ration")<1)
	button(p,"Beber água",func(): act(game.consume("water")),game.get_qty("water")<1)
	var t=card(body,"Treinamento","Uma sessão por dia, 3 horas, +1 atributo e 10 XP.")
	var opts=flow(t)
	for id in EngineRules.ATTRS:
		var key: String=id
		button(opts,ATTR_NAMES[key],func(): act(game.train(key)),int(game.state.training_day)==game.day() or game.state.hero.status!="alive").size_flags_horizontal=Control.SIZE_FILL
	var al=card(body,"Alquimia e ressurreição","Prática: %d sessões · Receita rara: %s" % [int(game.state.hero.alchemy),"conhecida" if game.state.flags.get("recipe",false) else "desconhecida"])
	button(al,"Praticar alquimia · 1 erva / 2h",func(): act(game.practice_alchemy()))
	button(al,"Fabricar poção · 2 ervas / 2h",func(): act(game.craft("potion"),"São necessárias duas ervas e um personagem ativo."))
	button(al,"Fabricar elixir · 5 ervas + 3 cristais + essência / 24h",func(): act(game.craft("elixir"),"Exige receita, INT 12, 3 práticas e todos os ingredientes."))
	for a in game.allies():
		if a.status=="dead":
			var id: String=a.id
			button(al,"Reviver "+a.name+" com elixir",func(): act(game.revive(id)),game.get_qty("elixir")<1)
			button(al,"Ritual de retorno · "+a.name,func(): act(game.revive(id,true),"Exige ritual conhecido, essência, 2 cristais e conjurador apto com 30 MP."))

func show_shop() -> void:
	if game.state.location!="eldoria":
		label(body,"O mercado de demonstração fica em Eldoria. Viaje até a cidade.",17,MUTED)
		return
	var p=card(body,"Mercador de Eldoria","Estoque limitado · Ameaça regional %d/3 · %s" % [int(game.state.world_stage),"desconto de 10% ativo" if game.state.flags.get("discount",false) else "sem desconto"])
	for id in game.state.stock:
		var key: String=id
		var item=game.content.items[id]
		var v=card(p,item.name,item.description+" · Estoque: "+str(int(game.state.stock[id])))
		button(v,"Comprar · "+str(game.price(id))+" moedas",func(): act(game.buy(key)),int(game.state.stock[id])<1 or int(game.state.gold)<game.price(id))

func show_recent(parent: Node,count: int) -> void:
	var p=card(parent,"Registro de acontecimentos")
	for i in range(maxi(0,game.state.log.size()-count),game.state.log.size()): label(p,str(game.state.log[i]),14,MUTED)

func show_journal() -> void:
	var p=card(body,"Ameaça de Varen","A campanha continua mesmo após um desfecho da história principal.")
	label(p,"Missão: "+("Concluída" if game.state.flags.get("finished",false) else "Investigue e detenha Varen"),17,TEAL)
	label(p,"Informações sobre Varen: "+("obtidas" if game.state.flags.get("intel",false) else "a investigar"),16)
	label(p,"Reputação em Eldoria: "+str(int(game.state.reputation)),16)
	for id in game.state.relations:
		label(p,id.capitalize()+" · confiança "+str(int(game.state.relations[id]))+"/100",15)
		bar(p,float(game.state.relations[id]),100)
	show_recent(body,100)

func show_editor() -> void:
	screen="editor"
	page("Forja de campanhas","EDITOR LOCAL · FORMULÁRIOS")
	var nav=flow(body)
	for pair in [["overview","Geral"],["events","Eventos"],["enemies","Inimigos"],["locations","Locais"],["encounters","Encontros"]]:
		var id: String=pair[0]
		button(nav,pair[1],func(): editor_tab=id; show_editor(),false,editor_tab==id).size_flags_horizontal=Control.SIZE_FILL
	match editor_tab:
		"overview": editor_overview()
		"events": editor_events()
		"enemies": editor_enemies()
		"locations": editor_locations()
		"encounters": editor_encounters()
	var save_editor=func():
		var issues=validate_editor()
		if not issues.is_empty(): notice=issues; show_editor(); return
		if not game.valid_campaign(editor): notice=game.last_error; show_editor(); return
		var ok=game.write_json(EngineRules.CUSTOM,editor)
		notice="Campanha salva. Use o menu para jogar." if ok else "Falha ao salvar."
		show_editor()
	button(body,"Salvar campanha personalizada",save_editor,false,true)
	label(body,"Edite uma cópia da campanha padrão. Salve antes de sair. IDs são identificadores internos; utilize letras, números e _. Não há execução de scripts personalizados.",14,MUTED)

func editor_overview() -> void:
	var p=card(body,"Informações gerais")
	var title=field(p,"Nome",editor.title)
	title.text_changed.connect(func(v): editor.title=v)
	var description=field(p,"Descrição",editor.description,true)
	description.text_changed.connect(func(): editor.description=description.text)
	var start=select_field(p,"Local inicial",editor.locations.keys(),editor.start)
	start.item_selected.connect(func(i): editor.start=start.get_item_text(i))
	var opening=select_field(p,"Evento de abertura",editor.events.keys(),editor.opening)
	opening.item_selected.connect(func(i): editor.opening=opening.get_item_text(i))
	label(p,"%d locais · %d eventos · %d tipos de inimigo · %d encontros" % [editor.locations.size(),editor.events.size(),editor.enemies.size(),editor.encounters.size()],16,TEAL)
	button(p,"Restaurar conteúdo padrão na edição",func(): editor=EngineRules.new().content.duplicate(true); show_editor())

func editor_events() -> void:
	var p=card(body,"Eventos","Cadastre texto, escolhas, requisitos, destinos e testes. Eventos existentes preservam seus efeitos não editados.")
	var ids=editor.events.keys()
	var pick=select_field(p,"Evento existente",ids)
	var edit=VBoxContainer.new()
	p.add_child(edit)
	var load_form=func(): show_event_form(edit,pick.get_item_text(pick.selected))
	pick.item_selected.connect(func(_i): load_form.call())
	load_form.call()
	var new_id=field(p,"ID para novo evento")
	button(p,"Criar evento",func():
		var id=new_id.text.strip_edges()
		if not good_id(id) or editor.events.has(id): notice="ID inválido ou existente."; show_editor(); return
		editor.events[id]={"title":"Novo evento","text":"Descreva o acontecimento.","choices":[{"label":"Continuar","next":""}]}
		show_editor())

func show_event_form(parent: VBoxContainer,id: String) -> void:
	clear(parent)
	var e=editor.events[id]
	var title=field(parent,"Título",e.title)
	title.text_changed.connect(func(v): e.title=v)
	var txt=field(parent,"Texto narrativo",e.text,true)
	txt.text_changed.connect(func(): e.text=txt.text)
	for i in range(e.choices.size()):
		var c: Dictionary=e.choices[i]
		var index=i
		var v=card(parent,"Escolha "+str(i+1))
		var caption=field(v,"Texto do botão",c.label)
		caption.text_changed.connect(func(t): c.label=t)
		var next=field(v,"Próximo evento (ID; vazio retorna ao local)",c.get("next",""))
		next.text_changed.connect(func(t): c.next=t.strip_edges())
		var req=field(v,"Requisito fixo (ex.: CAR:15; vazio mantém/limpa atributo)",str(c.requires.attribute)+":"+str(int(c.requires.min)) if c.get("requires",{}).has("attribute") else "")
		req.text_changed.connect(func(t):
			var r: Dictionary=c.get("requires",{})
			r.erase("attribute"); r.erase("min")
			var parts=t.split(":")
			if parts.size()==2 and EngineRules.ATTRS.has(parts[0]) and parts[1].is_valid_int(): r.attribute=parts[0]; r.min=int(parts[1])
			c.requires=r)
		var test=field(v,"Teste D20 (ex.: CAR:15; vazio desativa)",str(c.test.attribute)+":"+str(int(c.test.dc)) if c.has("test") else "")
		test.text_changed.connect(func(t):
			var parts=t.split(":")
			if parts.size()==2 and EngineRules.ATTRS.has(parts[0]) and parts[1].is_valid_int(): c.test={"attribute":parts[0],"dc":int(parts[1])}
			else: c.erase("test"))
		for k in ["success","failure","encounter","failure_encounter"]:
			var key: String=k
			var f=field(v,{"success":"Evento se sucesso","failure":"Evento se fracasso","encounter":"Encontro direto (ID)","failure_encounter":"Encontro se fracasso (ID)"}[key],c.get(key,""))
			f.text_changed.connect(func(t):
				if t.strip_edges()=="": c.erase(key)
				else: c[key]=t.strip_edges())
		var effects=field(v,"Efeitos JSON (avançado; ex.: [{\"xp\":20}])",JSON.stringify(c.get("effects",[])),true)
		var effect_status=label(v,"Efeitos válidos.",14,TEAL)
		effects.text_changed.connect(func():
			var value=JSON.parse_string(effects.text)
			if value is Array:
				var valid=true
				for x in value:
					if not x is Dictionary: valid=false
				if valid: c.effects=value; effect_status.text="Efeitos válidos."; return
			effect_status.text="JSON inválido; o último valor válido foi preservado.")
		button(v,"Remover escolha",func(): e.choices.remove_at(index); show_event_form(parent,id),e.choices.size()<=1)
	button(parent,"Adicionar escolha",func(): e.choices.append({"label":"Nova escolha","next":""}); show_event_form(parent,id))

func editor_enemies() -> void:
	var p=card(body,"Inimigos e vilões","Crie inimigos ou altere Varen. Vincule os IDs aos encontros.")
	for id in editor.enemies:
		var e=editor.enemies[id]
		var v=card(p,id)
		var name_edit=field(v,"Nome",e.name)
		name_edit.text_changed.connect(func(t): e.name=t)
		for pair in [["hp","Vida"],["attack","Ataque"],["agi","Agilidade"]]:
			var key: String=pair[0]
			var f=field(v,pair[1],str(int(e[key])))
			f.text_changed.connect(func(t):
				if t.is_valid_int(): e[key]=maxi(1,int(t)))
		var row=select_field(v,"Fileira",["front","back"],e.row)
		row.item_selected.connect(func(i): e.row=row.get_item_text(i))
		var behavior=select_field(v,"Comportamento",["aggressive","ranged"],e.get("behavior","aggressive"))
		behavior.item_selected.connect(func(i): e.behavior=behavior.get_item_text(i))
	var new_id=field(p,"ID do novo inimigo")
	button(p,"Adicionar inimigo",func():
		var id=new_id.text.strip_edges()
		if not good_id(id) or editor.enemies.has(id): notice="ID inválido ou existente."; show_editor(); return
		editor.enemies[id]={"name":"Novo inimigo","hp":40,"attack":10,"agi":7,"row":"front","behavior":"aggressive"}; show_editor())

func editor_locations() -> void:
	var p=card(body,"Locais e rotas","Use IDs existentes separados por vírgulas. Rotas podem ser direcionais.")
	for id in editor.locations:
		var l=editor.locations[id]
		var v=card(p,id)
		var n=field(v,"Nome",l.name)
		n.text_changed.connect(func(t): l.name=t)
		var d=field(v,"Descrição",l.description,true)
		d.text_changed.connect(func(): l.description=d.text)
		var e=field(v,"Eventos (IDs separados por vírgulas)",",".join(l.events))
		e.text_changed.connect(func(t): l.events=split_ids(t))
		var bits: Array[String]=[]
		for r in l.routes: bits.append(r+":"+str(int(l.routes[r])))
		var route=field(v,"Rotas destino:horas (ex.: forest:6,ruins:12)",",".join(bits))
		route.text_changed.connect(func(t):
			var routes={}
			for bit in split_ids(t):
				var parts=bit.split(":")
				if parts.size()==2 and parts[1].is_valid_int() and int(parts[1])>0: routes[parts[0].strip_edges()]=int(parts[1])
			l.routes=routes)
	var new_id=field(p,"ID do novo local")
	button(p,"Adicionar local",func():
		var id=new_id.text.strip_edges()
		if not good_id(id) or editor.locations.has(id): notice="ID inválido ou existente."; show_editor(); return
		editor.locations[id]={"name":"Novo local","description":"Descrição do ambiente.","routes":{},"events":[]}; show_editor())

func editor_encounters() -> void:
	var p=card(body,"Encontros","Selecione os inimigos que compõem cada batalha e suas recompensas.")
	for id in editor.encounters:
		var e=editor.encounters[id]
		var v=card(p,id)
		var n=field(v,"Nome",e.name)
		n.text_changed.connect(func(t): e.name=t)
		var enemies=field(v,"Inimigos (IDs separados por vírgulas)",",".join(e.enemies))
		enemies.text_changed.connect(func(t): e.enemies=split_ids(t))
		for k in ["win","lose"]:
			var key: String=k
			var f=field(v,"Evento após "+("vitória" if k=="win" else "derrota"),e.get(k,""))
			f.text_changed.connect(func(t): e[key]=t.strip_edges())
		for k in ["xp","gold"]:
			var key: String=k
			var f=field(v,"Recompensa "+k,str(int(e.reward.get(k,0))))
			f.text_changed.connect(func(t):
				if t.is_valid_int(): e.reward[key]=maxi(0,int(t)))
	var new_id=field(p,"ID do novo encontro")
	button(p,"Adicionar encontro",func():
		var id=new_id.text.strip_edges()
		if not good_id(id) or editor.encounters.has(id): notice="ID inválido ou existente."; show_editor(); return
		editor.encounters[id]={"name":"Novo encontro","enemies":["bandit"],"reward":{"xp":20,"gold":10},"win":"","lose":"defeat"}; show_editor())

func split_ids(text: String) -> Array:
	var out: Array=[]
	for s in text.split(","):
		if s.strip_edges()!="": out.append(s.strip_edges())
	return out

func good_id(text: String) -> bool:
	var regex=RegEx.new()
	regex.compile("^[a-zA-Z0-9_]+$")
	return regex.search(text)!=null

func validate_editor() -> String:
	if editor.title.strip_edges()=="": return "Informe o nome da campanha."
	if not editor.locations.has(editor.start) or not editor.events.has(editor.opening): return "Local inicial ou abertura inválidos."
	for id in editor.locations:
		for route in editor.locations[id].routes:
			if not editor.locations.has(route): return "Rota inválida: "+id+" → "+route
		for e in editor.locations[id].events:
			if not editor.events.has(e): return "Evento inexistente em "+id+": "+e
	for id in editor.events:
		var event=editor.events[id]
		if event.choices.is_empty(): return "Evento sem escolhas: "+id
		for c in event.choices:
			for key in ["next","success","failure"]:
				var to=c.get(key,"")
				if to!="" and not editor.events.has(to): return "Destino inválido em "+id+": "+to
			for key in ["encounter","failure_encounter"]:
				if c.has(key) and not editor.encounters.has(c[key]): return "Encontro inválido em "+id
			for e in c.get("effects",[])+event.get("on_enter",[]):
				if e.has("schedule") and not editor.events.has(e.schedule): return "Evento futuro inválido em "+id
				if e.has("item") and not editor.items.has(e.item): return "Item inválido em "+id
				if e.has("skill") and not EngineRules.SKILLS.has(e.skill): return "Habilidade inválida em "+id
	for id in editor.encounters:
		var e=editor.encounters[id]
		if e.enemies.is_empty(): return "Encontro sem inimigos: "+id
		for enemy in e.enemies:
			if not editor.enemies.has(enemy): return "Inimigo inexistente: "+enemy
		for key in ["win","lose"]:
			if e.get(key,"")!="" and not editor.events.has(e[key]): return "Resultado inválido em "+id
	return ""
