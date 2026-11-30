extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks+=1
	if ok: print("OK: "+message)
	else:
		failures+=1
		printerr("FALHA: "+message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var path=ProjectSettings.globalize_path("res://tests").path_join("gender_"+Crypto.new().generate_random_bytes(12).hex_encode())
	check(DirAccess.make_dir_absolute(path)==OK,"diretório isolado")
	var ui=load("res://main.tscn").instantiate()
	ui.game.storage_root=path
	ui.settings_path=path.path_join("settings.json")
	root.add_child(ui)
	ui.start_creation(ui.game.content,"library")
	var wizard=ui.body.get_child(ui.body.get_child_count()-1)
	wizard.draft.name="Nara"
	wizard.draft.origin="Vale"
	for key in ui.game.ATTRS: wizard.draft.attrs[key]=8
	check(not wizard.goto_step(1),"gênero obrigatório em nova identidade")
	var all_ids=[]
	for gender in ["Masculino","Feminino"]:
		for race in ["Humano","Elfo","Anão","Orc"]:
			wizard.find_child("Gender_"+gender,true,false).pressed.emit()
			wizard.find_child("Race_"+race,true,false).pressed.emit()
			var options=ui.game.characters.portrait_options(race,gender)
			var display=wizard.find_child("SelectedRacePortrait",true,false)
			var valid=options.size()==1 and display!=null and display.texture!=null
			if valid:
				valid=display.texture.resource_path==options[0].image and wizard.draft.gender==gender and wizard.draft.race==race
				all_ids.append(options[0].id)
			check(valid,"combinação e apresentação: "+race+" / "+gender)
	check(all_ids.size()==8 and all_ids.duplicate().reduce(func(a,v):
		if not a.has(v): a.append(v)
		return a,[]).size()==8,"oito identificadores distintos")
	check(wizard.goto_step(1),"entrada na aparência")
	var chosen=ui.game.characters.portrait_options(wizard.draft.race,wizard.draft.gender)[0].id
	check(wizard.find_child("Portrait_orc_male",true,false)==null,"apenas retratos compatíveis aparecem")
	wizard.find_child("Portrait_"+chosen,true,false).pressed.emit()
	check(wizard.draft.portrait==chosen,"retrato compatível selecionado")
	check(wizard.goto_step(0),"retorno à identidade")
	wizard.find_child("Gender_Masculino",true,false).pressed.emit()
	check(wizard.draft.portrait=="" and wizard.draft.name=="Nara" and wizard.draft.origin=="Vale","gênero invalida retrato e preserva outros campos")
	var selected=ui.game.characters.portrait_options(wizard.draft.race,wizard.draft.gender)[0].id
	wizard.draft.portrait=selected
	wizard.find_child("Race_Humano",true,false).pressed.emit()
	check(wizard.draft.gender=="Masculino" and wizard.draft.portrait=="", "raça preserva gênero e invalida retrato")
	wizard.draft.portrait=ui.game.characters.portrait_options("Humano","Masculino")[0].id
	var identity=wizard.draft.duplicate(true)
	check(ui.game.valid_identity(identity,ui.game.content),"motor aceita combinação válida")
	var invalid=identity.duplicate(true)
	invalid.gender="Inválido"
	check(not ui.game.valid_identity(invalid,ui.game.content),"motor rejeita gênero inválido")
	invalid=identity.duplicate(true)
	invalid.portrait="elf_female"
	check(not ui.game.valid_identity(invalid,ui.game.content),"motor rejeita retrato incompatível")
	check(ui.game.add_identity(identity) and ui.game.new_game(identity,ui.game.content),"identidade e campanha gravadas")
	var id=ui.game.active_slot
	var other=load("res://scripts/game.gd").new()
	other.storage_root=path
	check(other.library_entries()[0].gender=="Masculino" and other.library_entries()[0].portrait=="human_male","gênero e retrato persistem na biblioteca")
	check(other.load_game(id) and other.state.hero.identity.portrait=="human_male", "gênero e retrato persistem na campanha")
	var edited=other.library_entries()[0].duplicate(true)
	edited.gender="Feminino"
	edited.portrait="human_female"
	check(other.update_identity(edited.id,edited) and other.state.hero.identity.gender=="Masculino" and other.state.hero.identity.portrait=="human_male","alteração na biblioteca não modifica campanha")
	var legacy=identity.duplicate(true)
	legacy.erase("appearance_version")
	legacy.gender="Valor legado"
	legacy.portrait="✦"
	check(other.valid_identity(legacy,other.content) and legacy.gender=="Valor legado" and legacy.portrait=="✦", "valores legados preservados")
	ui.queue_free()
	await process_frame
	var directory=DirAccess.open(path)
	for file in directory.get_files(): directory.remove(file)
	DirAccess.remove_absolute(path)
	print("%d verificações; %d falhas." % [checks,failures])
	quit(1 if failures else 0)
