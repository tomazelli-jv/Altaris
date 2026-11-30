extends SceneTree
const Rules = preload("res://scripts/game.gd")
var checks := 0
var failures := 0
func check(value: bool, message: String) -> void:
	checks += 1
	if value: print("OK: " + message)
	else:
		failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var root_path = ProjectSettings.globalize_path("res://tests")
	var dir_path = root_path.path_join("isolated_" + Crypto.new().generate_random_bytes(12).hex_encode())
	check(DirAccess.make_dir_absolute(dir_path) == OK, "criação de diretório isolado")
	var g = Rules.new()
	g.storage_root = dir_path
	var identity = {"name":"Teste", "race":"Humano", "class_name":"Guerreiro", "background":"", "attrs":{"FOR":12,"AGI":8,"CON":8,"DES":8,"INT":8,"PER":5,"CAR":10,"VON":5}}
	var original = identity.duplicate(true)
	check(g.valid_identity(identity,g.content), "identidade válida")
	var invalid = identity.duplicate(true)
	invalid.attrs.FOR = 16
	check(not g.valid_identity(invalid,g.content), "atributo fora do limite")
	invalid = identity.duplicate(true)
	invalid.attrs.FOR = 11
	check(not g.valid_identity(invalid,g.content), "total incorreto")
	check(g.add_identity(identity), "biblioteca gravada")
	check(g.new_game(identity,g.content), "primeiro slot gravado")
	var first_id = g.active_slot
	g.state.hero.attrs.FOR = 13
	g.state.inventory.potion = 2
	g.state.relations.helena = 71
	g.state.clock = 22.0
	g.state.pending.append({"event":"prisoner_lost", "at":23.0})
	check(g.save_game(), "estado atualizado gravado")
	check(g.library()[0] == JSON.parse_string(JSON.stringify(original)), "identidade da biblioteca independente")
	var expected = JSON.parse_string(JSON.stringify(g.state))
	var other = Rules.new()
	other.storage_root = dir_path
	check(other.load_game(first_id), "carregamento em nova instância")
	check(other.state == expected, "estado completo preservado")
	other.advance(1)
	check(other.state.queue.has("prisoner_lost"), "consequência agendada continua")
	check(other.new_game(identity,other.content), "segundo slot gravado")
	check(other.active_slot != first_id and other.list_slots().size() == 2, "slots independentes")
	check(other.load_game(first_id) and other.state.hero.attrs.FOR == 13, "primeiro slot preservado")
	other.state.battle = {"unsafe":true}
	check(not other.save_game(), "gravação em combate recusada")
	check(g.load_game(first_id), "última gravação preservada após recusa")
	var broken = FileAccess.open(dir_path.path_join("altaris_save.json"), FileAccess.WRITE)
	broken.store_string("{corrompido")
	broken.close()
	check(not g.load_game("legacy"), "arquivo corrompido recusado")
	check(g.write_json(dir_path.path_join("altaris_save.json"), g.state), "criação de save antigo para teste")
	check(other.load_game("legacy"), "save versão 1 carregado")
	check(other.save_game() and FileAccess.file_exists(dir_path.path_join("altaris_save.json")), "migração preserva original")
	check(not g.write_json(dir_path.path_join("inexistente/subdir.json"), {}), "falha de gravação reportada")
	check(g.load_game(first_id), "campanha intacta após falha")
	check(g.add_identity(identity), "criação de backup da biblioteca")
	var lib_path = dir_path.path_join("altaris_library.json")
	var corrupt = FileAccess.open(lib_path, FileAccess.WRITE)
	corrupt.store_string("inválido")
	corrupt.close()
	check(g.library().size() == 1 and g.last_error != "", "biblioteca corrompida recuperada de backup")
	var slot_file = g.slot_path(first_id)
	check(not g.storage.backups(slot_file).is_empty(), "backup do slot disponível")
	check(DirAccess.remove_absolute(slot_file) == OK, "interrupção simulada após remover principal")
	var abandoned = FileAccess.open(slot_file + ".tmp.interrompido", FileAccess.WRITE)
	abandoned.store_string("{")
	abandoned.close()
	check(g.load_game(first_id) and g.last_error != "", "recuperação de backup ignora temporário incompleto")
	check(g.list_slots().any(func(x): return x.id == first_id), "slot recuperável aparece na lista")
	check(g.delete_slot(first_id), "exclusão registra marca")
	check(not g.load_game(first_id) and not g.list_slots().any(func(x): return x.id == first_id), "backup de slot excluído não é restaurado")
	var bad_state = g.state.duplicate(true)
	bad_state.inventory["item_inexistente"] = 1
	check(not g.valid_state(bad_state), "referência inválida no inventário recusada")
	bad_state = g.state.duplicate(true)
	bad_state.pending = [{"event":"inexistente", "at":5}]
	check(not g.valid_state(bad_state), "evento agendado inexistente recusado")
	var bounded_path = dir_path.path_join("bounded.json")
	g.storage.backup_limit = 2
	var writes_ok = true
	for i in range(6):
		writes_ok = g.write_json(bounded_path, {"value":i}) and writes_ok
	check(writes_ok and g.storage.backups(bounded_path).size() == 2, "limite configurável de backups")
	var invalid_lib_path = dir_path.path_join("altaris_library.json")
	for backup in g.storage.backups(invalid_lib_path): DirAccess.remove_absolute(backup)
	check(g.library().is_empty() and g.last_error != "", "biblioteca corrompida sem backup gera erro")
	check(not g.add_identity(identity) and FileAccess.get_file_as_string(invalid_lib_path) == "inválido", "biblioteca corrompida não é sobrescrita")
	var directory = DirAccess.open(dir_path)
	for file in directory.get_files(): directory.remove(file)
	DirAccess.remove_absolute(dir_path)
	print("%d verificações; %d falhas." % [checks, failures])
	quit(1 if failures else 0)
