extends SceneTree
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: print("OK: " + message)
	else:
		failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var path = ProjectSettings.globalize_path("res://tests").path_join("menu_"+Crypto.new().generate_random_bytes(12).hex_encode())
	check(DirAccess.make_dir_absolute(path) == OK, "diretório isolado")
	var ui = load("res://main.tscn").instantiate()
	ui.game.storage_root = path
	ui.settings_path = path.path_join("settings.json")
	root.add_child(ui)
	await process_frame
	var menu = ui.shell.get_child(0)
	check(ui.screen == "home" and menu.buttons.size() == 7, "menu inicial com sete opções")
	check(menu.buttons.continue.disabled and menu.buttons.multiplayer.disabled, "continuar e multiplayer desabilitados")
	menu.buttons.characters.pressed.emit()
	check(ui.screen == "library", "navegação para biblioteca")
	ui.show_home()
	ui.shell.get_child(0).buttons.forge.pressed.emit()
	check(ui.screen == "forge", "navegação para forja")
	ui.show_home()
	ui.shell.get_child(0).buttons.settings.pressed.emit()
	check(ui.screen == "settings", "navegação para configurações")
	ui.show_home()
	ui.shell.get_child(0).buttons.new.pressed.emit()
	check(ui.screen == "creation", "navegação para criação")
	var identity = {"name":"Teste", "race":"Humano", "class_name":"Guerreiro", "background":"", "attrs":{"FOR":12,"AGI":8,"CON":8,"DES":8,"INT":8,"PER":5,"CAR":10,"VON":5}}
	check(ui.game.new_game(identity,ui.game.content), "campanha de teste salva")
	ui.show_home()
	menu = ui.shell.get_child(0)
	check(not menu.buttons.continue.disabled, "continuar habilitado com slot válido")
	menu.buttons.continue.pressed.emit()
	check(ui.screen == "slots", "navegação para slots")
	ui.queue_free()
	await process_frame
	var dir = DirAccess.open(path)
	for file in dir.get_files(): dir.remove(file)
	DirAccess.remove_absolute(path)
	print("%d verificações; %d falhas." % [checks, failures])
	quit(1 if failures else 0)
