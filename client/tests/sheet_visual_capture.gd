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
	if not ui.game.new_game(identity, ui.game.content): quit(1); return
	ui.game.state.event = ""
	ui.tab = "hero"
	ui.render_play()
	var sheet = ui.body.get_node("CharacterSheet")
	for dim in [Vector2i(720,1280), Vector2i(1080,1920), Vector2i(1080,2400), Vector2i(1280,720), Vector2i(1920,1080)]:
		DisplayServer.window_set_size(dim)
		for i in range(6):
			sheet.selected_tab = i
			sheet.render()
			ui.scroll.scroll_vertical = 0
			for frame in range(4): await process_frame
			var filename = "aba_%d_%dx%d.png" % [i, dim.x, dim.y]
			if root.get_texture().get_image().save_png(args[0].path_join(filename)) != OK: quit(1); return
	print("30 capturas em " + args[0])
	quit()
