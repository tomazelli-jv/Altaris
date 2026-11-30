extends SceneTree
var checks = 0
var failures = 0
func check(value: bool, message: String) -> void:
	checks += 1
	if value: print("OK: " + message)
	else:
		failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var path = ProjectSettings.globalize_path("res://tests").path_join("progress_" + Crypto.new().generate_random_bytes(12).hex_encode())
	check(DirAccess.make_dir_absolute(path) == OK, "diretório isolado")
	var game = load("res://scripts/game.gd").new()
	game.storage_root = path
	var attrs = {}
	for id in game.ATTRS: attrs[id] = 8
	attrs.INT = 12
	attrs.FOR = 5
	attrs.AGI = 7
	var identity = {"name":"Teste", "race":"Humano", "class_name":"Guerreiro", "background":"", "attrs":attrs}
	for item in [["Guerreiro","melee"],["Mago","elemental"],["Arqueiro","bow"],["Curandeiro","medicine"]]:
		var probe = load("res://scripts/game.gd").new()
		probe.persistence_enabled = false
		var candidate = identity.duplicate(true)
		candidate.class_name = item[0]
		check(probe.new_game(candidate,probe.content) and probe.state.hero.proficiencies.has(item[1]), "especialização: " + item[0])
	for item in [["Humano","medicine"],["Elfo","elemental"],["Anão","melee"],["Orc","melee"]]:
		var probe = load("res://scripts/game.gd").new()
		probe.persistence_enabled = false
		var candidate = identity.duplicate(true)
		candidate.race = item[0]
		check(probe.new_game(candidate,probe.content) and int(probe.state.hero.proficiencies[item[1]].xp)==25, "aptidão racial: " + item[0])
	var battle_probe = load("res://scripts/game.gd").new()
	battle_probe.persistence_enabled = false
	battle_probe.new_game(identity,battle_probe.content)
	battle_probe.choose(0)
	battle_probe.start_battle("bandits")
	battle_probe.state.battle.index = battle_probe.state.battle.order.find("hero")
	battle_probe.begin_turn()
	var target = battle_probe.valid_targets(battle_probe.state.hero,"strike")[0]
	var rng = RandomNumberGenerator.new()
	var chosen_seed = 0
	for seed_value in range(1000):
		rng.seed = seed_value
		if rng.randi_range(1,20)==9: chosen_seed = seed_value; break
	battle_probe.rng.seed = chosen_seed
	var target_hp = target.hp
	battle_probe.attack_action("strike", target.id)
	var missed = target.hp == target_hp
	battle_probe.state.hero.ap = 4
	battle_probe.state.hero.proficiencies.melee.xp = 100
	battle_probe.rng.seed = chosen_seed
	battle_probe.attack_action("strike", target.id)
	check(missed and target.hp < target_hp, "modificador de proficiência altera acerto real com dado controlado")
	check(game.add_identity(identity) and game.new_game(identity, game.content), "campanha e biblioteca")
	check(game.state.hero.proficiencies.has("melee") and int(game.state.hero.proficiencies.medicine.xp)==25, "aptidões de classe e raça")
	check(not game.state.hero.proficiencies.has("elemental"), "proficiência não aprendida distinta")
	check(game.choose(0) and game.open_event("mentor") and game.choose(0), "descoberta pela mestra")
	check(game.state.hero.known_skills.has("fire") and game.state.hero.proficiencies.has("elemental") and not game.state.hero.skills.has("fire"), "descoberta não concede habilidade")
	check(not game.discover_skill("fire", "arcana") and not game.proficiencies.acquire(game.state.hero,"elemental"), "descoberta e proficiência não duplicam")
	var requirements = game.learning_requirements("fire")
	check(requirements.size()==6 and requirements[0].ok and not requirements[1].ok and not requirements[2].ok, "avaliação individual de requisitos")
	check(not game.can_learn("fire") and not game.learn_skill("fire"), "requisitos bloqueiam aprendizado")
	var xp_before = game.state.hero.proficiencies.elemental.xp
	check(not game.train_proficiency("invalida") and game.state.hero.proficiencies.elemental.xp==xp_before, "treino inválido sem recompensa")
	for i in range(4):
		check(game.train_proficiency("elemental"), "treino arcano %d" % (i+1))
		check(not game.train_proficiency("elemental"), "limite diário %d" % (i+1))
		if i<3: game.advance(24)
	check(game.proficiencies.rank(int(game.state.hero.proficiencies.elemental.xp)).name=="Aprendiz" and game.proficiencies.modifier(game.state.hero,"elemental")==1, "grau e modificador")
	check(game.proficiencies.rank(299).name=="Aprendiz" and game.proficiencies.rank(300).name=="Competente" and game.proficiencies.rank(600).name=="Especialista" and game.proficiencies.rank(1000).name=="Mestre", "limites dos graus")
	check(game.proficiencies.modifier({"proficiencies":{"elemental":{"xp":1000}}},"elemental")==4, "modificador de mestre")
	check(not game.can_learn("fire"), "nível continua obrigatório")
	game.gain_xp(100)
	check(game.can_learn("fire"), "todos os requisitos satisfeitos")
	var gold = game.state.gold
	var clock = game.state.clock
	check(game.learn_skill("fire") and game.state.hero.skills.has("fire") and game.state.gold==gold-30 and game.state.clock==clock+4, "guerreiro aprende magia consumindo recursos e tempo")
	check(not game.learn_skill("fire") and game.state.gold==gold-30, "aprendizado duplicado recusado")
	game.state.hero.proficiencies.medicine.xp = 100
	game.state.hero.hp = 1
	check(game.consume("potion") and game.state.hero.hp==37, "medicina modifica cura de poção")
	check(game.proficiencies.acquire(game.state.hero,"alchemy",100), "aquisição de alquimia")
	game.add_item("herb",1)
	var potions = game.get_qty("potion")
	check(game.craft("potion") and game.get_qty("potion")==potions+1 and game.get_qty("herb")==0, "alquimia reduz custo de fabricação")
	game.advance(24)
	check(game.proficiency_xp("elemental", 1000)==100 and game.proficiency_xp("elemental", 1)==0, "limite diário de XP")
	game.start_battle("bandits")
	game.state.battle.index = game.state.battle.order.find("hero")
	game.begin_turn()
	game.state.hero.mana = game.state.hero.max_mana
	var mana = game.state.hero.mana
	var targets = game.valid_targets(game.state.hero,"fire")
	check(not targets.is_empty() and game.attack_action("fire",targets[0].id) and game.state.hero.mana==mana-15, "magia aprendida funciona no combate")
	if not game.state.battle.is_empty(): game.finish_battle(true)
	if game.state.event!="": game.choose(0)
	var hp = game.state.hero.max_hp
	game.enter_event("prisoner_yes")
	check(game.state.hero.acquired_traits.size()==1 and game.state.hero.max_hp==hp+5, "acontecimento concede característica real")
	check(not game.grant_trait("resgate_corajoso", "duplicate") and game.state.hero.max_hp==hp+5, "característica não duplica")
	check(game.remove_trait("resgate_corajoso", "teste") and game.state.hero.max_hp==hp, "remoção reverte efeito")
	check(game.grant_trait("resgate_corajoso", "teste"), "característica readquirida")
	game.state.event=""
	var history_size = game.state.hero.history.size()
	for i in range(110): game.log_line("mensagem")
	check(game.state.hero.history.size()==history_size and game.state.log.size()==100, "histórico independente do registro geral")
	check(game.save_game(), "salvamento de progresso")
	var corrupted = game.state.duplicate(true)
	corrupted.hero.proficiencies.elemental.xp = 1001
	check(not game.valid_state(corrupted), "save com proficiência inválida recusado")
	var slot = game.active_slot
	var other = load("res://scripts/game.gd").new()
	other.storage_root = path
	check(other.load_game(slot) and other.state.hero.skills.has("fire") and other.state.hero.acquired_traits.size()==1 and other.state.hero.history.size()==history_size and other.state.hero.proficiencies.elemental.xp==225, "progresso persiste após carregar")
	check(not other.library_entries()[0].has("proficiencies"), "biblioteca independente")
	var legacy = other.state.duplicate(true)
	for key in ["progression_version","proficiencies","known_skills","mentors","acquired_traits","history","proficiency_training_day"]: legacy.hero.erase(key)
	var legacy_path = path.path_join("altaris_save.json")
	check(other.write_json(legacy_path, legacy) and other.load_game("legacy") and other.state.hero.proficiencies.is_empty(), "save anterior recebe padrão sem bônus retroativo")
	var dir = DirAccess.open(path)
	for file in dir.get_files(): dir.remove(file)
	DirAccess.remove_absolute(path)
	print("%d verificações; %d falhas." % [checks, failures])
	quit(1 if failures else 0)
