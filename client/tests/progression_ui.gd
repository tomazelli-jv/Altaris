extends SceneTree
var checks = 0
var failures = 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: print("OK: " + message)
	else:
		failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var ui = load("res://main.tscn").instantiate()
	ui.game.persistence_enabled = false
	root.add_child(ui)
	var identity = ui.default_identity()
	identity.name = "Heroína"
	for attr in ui.game.ATTRS: identity.attrs[attr] = 8
	identity.attrs.INT = 12
	identity.attrs.FOR = 5
	identity.attrs.AGI = 7
	check(ui.game.new_game(identity, ui.game.content), "campanha isolada")
	ui.game.choose(0)
	ui.game.open_event("mentor")
	ui.game.choose(0)
	ui.tab = "hero"
	ui.render_play()
	var sheet = ui.body.get_node("CharacterSheet")
	sheet.find_child("SheetTab3", true, false).pressed.emit()
	for i in range(4):
		sheet = ui.body.get_node("CharacterSheet")
		sheet.render()
		var train = sheet.find_child("Train_elemental", true, false)
		check(train != null and not train.disabled, "treino disponível na ficha %d" % (i+1))
		if train != null and not train.disabled: train.pressed.emit()
		if i<3: ui.game.advance(24)
	ui.game.gain_xp(100)
	sheet = ui.body.get_node("CharacterSheet")
	sheet.find_child("SheetTab1", true, false).pressed.emit()
	var learn = sheet.find_child("Learn_fire", true, false)
	check(learn != null and not learn.disabled, "aprendizado disponível na ficha")
	if learn != null and not learn.disabled: learn.pressed.emit()
	check(ui.game.state.hero.skills.has("fire"), "botão ensina magia pelo motor")
	ui.queue_free()
	await process_frame
	print("%d verificações; %d falhas." % [checks, failures])
	quit(1 if failures else 0)
