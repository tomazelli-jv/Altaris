extends SceneTree
var checks = 0
var failures = 0
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FALHA: " + message)
	else: print("OK: " + message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var ui = load("res://main.tscn").instantiate()
	ui.game.persistence_enabled = false
	root.add_child(ui)
	var identity = ui.default_identity()
	identity.name = "Ariadne"
	for key in ui.game.ATTRS: identity.attrs[key] = 8
	check(ui.game.new_game(identity, ui.game.content), "campanha isolada")
	ui.game.state.event = ""
	ui.tab = "hero"
	ui.render_play()
	var sheet = ui.body.get_node("CharacterSheet")
	check(sheet != null, "cena de ficha aberta")
	for i in range(6):
		var tab = sheet.find_child("SheetTab" + str(i), true, false)
		check(tab != null, "aba encontrada: " + str(i))
		if tab != null:
			tab.pressed.emit()
			check(sheet.selected_tab == i, "navegação para aba: " + str(i))
	ui.game.gain_xp(350)
	check(ui.game.state.hero.level == 3 and ui.game.state.hero.points == 6, "múltiplos níveis e pontos")
	ui.game.gain_xp(-100)
	check(ui.game.state.hero.xp == 50, "experiência negativa recusada")
	var old_for = ui.game.state.hero.attrs.FOR
	check(not ui.game.improve("INVALIDO") and ui.game.state.hero.points == 6, "gasto inválido recusado")
	check(ui.game.improve("FOR") and ui.game.state.hero.attrs.FOR == old_for + 1 and ui.game.state.hero.points == 5, "distribuição de ponto")
	ui.queue_free()
	await process_frame
	print("%d verificações; %d falhas." % [checks, failures])
	quit(1 if failures else 0)
