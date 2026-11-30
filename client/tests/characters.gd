extends SceneTree
const Rules = preload("res://scripts/game.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: print("OK: "+message)
	else:
		failures += 1
		printerr("FALHA: "+message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var path = ProjectSettings.globalize_path("res://tests").path_join("characters_"+Crypto.new().generate_random_bytes(12).hex_encode())
	check(DirAccess.make_dir_absolute(path)==OK,"diretório isolado")
	var game=Rules.new()
	game.storage_root=path
	var legacy={"name":"Teste","race":"Humano","class_name":"Guerreiro","background":"","attrs":{"FOR":12,"AGI":8,"CON":8,"DES":8,"INT":8,"PER":5,"CAR":10,"VON":5}}
	check(game.valid_identity(legacy,game.content),"identidade antiga válida")
	check(game.add_identity(legacy),"biblioteca antiga gravada")
	var entries=game.library_entries()
	check(entries.size()==1 and game.valid_slot_id(entries[0].id) and entries[0].age==18,"identificador e padrões para legado")
	var identity=game.characters.defaults(legacy)
	identity.id=Crypto.new().generate_random_bytes(16).hex_encode()
	identity.name="Lira"
	identity.traits=["fragil","vigoroso"]
	identity.origin="Montanhas"
	check(game.valid_identity(identity,game.content),"identidade nova válida")
	var invalid=identity.duplicate(true)
	invalid.race="Inexistente"
	check(not game.valid_identity(invalid,game.content),"raça inválida")
	invalid=identity.duplicate(true)
	invalid.class_name="Inexistente"
	check(not game.valid_identity(invalid,game.content),"classe inválida")
	invalid=identity.duplicate(true)
	invalid.name="  "
	check(not game.valid_identity(invalid,game.content),"nome obrigatório")
	invalid=identity.duplicate(true)
	invalid.attrs.FOR=16
	check(not game.valid_identity(invalid,game.content),"limite de atributo")
	invalid=identity.duplicate(true)
	invalid.traits=["fragil","resiliente"]
	check(not game.valid_identity(invalid,game.content),"características incompatíveis")
	invalid.traits=["fragil","fragil"]
	check(not game.valid_identity(invalid,game.content),"características duplicadas")
	invalid.traits=["vigoroso"]
	check(not game.valid_identity(invalid,game.content),"custo de característica")
	invalid=identity.duplicate(true)
	invalid.id="inválido"
	check(not game.valid_identity(invalid,game.content),"identificador inválido")
	check(game.characters.derived(identity.attrs,["fragil"]).hp==85 and game.characters.derived(identity.attrs,["vigoroso"]).hp==95,"efeitos positivos e negativos calculados")
	var restricted=game.content.duplicate(true)
	restricted.allowed_traits=[]
	check(not game.valid_identity(identity,restricted),"restrições de características da campanha")
	check(game.add_identity(identity) and not game.add_identity(identity),"inclusão e ID duplicado recusado")
	check(game.new_game(identity,game.content),"campanha criada")
	check(game.state.hero.max_hp==90 and game.state.hero.identity.origin=="Montanhas", "efeitos e identidade na campanha")
	game.state.hero.points=1
	check(game.improve("CON") and game.state.hero.max_hp==95,"efeitos preservados na progressão")
	check(game.duplicate_identity(identity.id),"duplicação")
	entries=game.library_entries()
	check(entries.size()==3 and entries[2].id!=identity.id,"cópia com novo identificador")
	var edited=entries[1].duplicate(true)
	edited.name="Nova Lira"
	check(game.update_identity(identity.id,edited),"edição da identidade")
	check(game.state.hero.name=="Lira" and game.state.hero.level==1,"campanha independente da edição")
	var other=Rules.new()
	other.storage_root=path
	check(other.library_entries()[1].origin=="Montanhas" and other.library_entries()[1].name=="Nova Lira","campos persistem em nova instância")
	check(game.delete_identity(identity.id) and game.state.hero.name=="Lira","exclusão não altera campanha")
	var ui=load("res://main.tscn").instantiate()
	ui.game.storage_root=path
	ui.settings_path=path.path_join("settings.json")
	root.add_child(ui)
	ui.start_creation(ui.game.content,"library")
	var wizard=ui.body.get_child(ui.body.get_child_count()-1)
	check(not wizard.goto_step(1) and wizard.step==0,"etapa exige nome")
	wizard.draft.name="Viajante"
	wizard.find_child("Gender_Feminino",true,false).pressed.emit()
	var races_ok=true
	for race in ["Humano","Elfo","Anão","Orc"]:
		var race_button=wizard.find_child("Race_"+race,true,false)
		if race_button == null:
			races_ok=false
			continue
		race_button.pressed.emit()
		var selected=wizard.find_child("SelectedRacePortrait",true,false)
		if wizard.draft.race!=race or selected == null or selected.texture == null or selected.texture.resource_path != game.characters.portrait_path(race,"Feminino") or wizard.draft.name!="Viajante": races_ok=false
	check(races_ok,"cartões trocam o retrato e preservam o rascunho")
	check(wizard.goto_step(1),"avanço da etapa inicial")
	wizard.draft.origin="Vale"
	check(wizard.goto_step(2) and wizard.goto_step(1) and wizard.draft.origin=="Vale","dados preservados ao voltar")
	check(wizard.goto_step(2) and wizard.goto_step(3) and not wizard.goto_step(4),"distribuição incompleta bloqueia avanço")
	for key in game.ATTRS: wizard.draft.attrs[key]=8
	check(wizard.goto_step(4),"distribuição válida permite avançar")
	wizard.toggle_trait("fragil")
	wizard.toggle_trait("resiliente")
	check(wizard.draft.traits==["fragil"],"interface rejeita características incompatíveis")
	wizard.toggle_trait("vigoroso")
	check(wizard.goto_step(5) and wizard.draft.origin=="Vale", "sexta etapa preserva dados")
	wizard.cancelled.emit()
	check(ui.screen=="library" and game.library_entries().size()==2,"cancelamento não salva")
	ui.queue_free()
	await process_frame
	var dir=DirAccess.open(path)
	for file in dir.get_files(): dir.remove(file)
	DirAccess.remove_absolute(path)
	print("%d verificações; %d falhas." % [checks,failures])
	quit(1 if failures else 0)
