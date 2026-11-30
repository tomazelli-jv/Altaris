extends SceneTree
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var args = OS.get_cmdline_user_args()
	if args.is_empty(): quit(1); return
	var ui = load("res://main.tscn").instantiate()
	ui.game.persistence_enabled = false
	ui.settings_path = args[0].path_join("settings.json")
	root.add_child(ui)
	var identity = ui.default_identity()
	identity.name = "Aria de Eldoria"
	identity.gender = "Feminino"
	identity.portrait = "human_female"
	for key in ui.game.ATTRS: identity.attrs[key] = 8
	identity.attrs.INT = 12
	identity.attrs.FOR = 5
	identity.attrs.AGI = 7
	if not ui.game.new_game(identity, ui.game.content): quit(1); return
	ui.game.choose(0)
	ui.game.open_event("mentor")
	ui.game.choose(0)
	ui.game.train_proficiency("elemental")
	ui.game.enter_event("prisoner_yes")
	ui.game.choose(0)
	ui.tab = "hero"
	ui.render_play()
	var sheet = ui.body.get_node("CharacterSheet")
	DisplayServer.window_set_size(Vector2i(720,1280))
	for i in [1,3,4,5]:
		sheet.selected_tab = i
		sheet.render()
		for frame in range(4): await process_frame
		ui.scroll.scroll_vertical = 360
		for frame in range(3): await process_frame
		if root.get_texture().get_image().save_png(args[0].path_join("aba_%d.png" % i)) != OK: quit(1); return
	print("4 capturas em " + args[0])
	quit()
