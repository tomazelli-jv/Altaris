extends SceneTree
## Captures isolated sample characters without accessing user saves.
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var args = OS.get_cmdline_user_args()
	if args.is_empty(): quit(1); return
	var path=args[0]
	var ui=load("res://main.tscn").instantiate()
	ui.game.storage_root=path
	ui.settings_path=path.path_join("settings.json")
	root.add_child(ui)
	ui.start_creation(ui.game.content,"library")
	var wizard=ui.body.get_child(ui.body.get_child_count()-1)
	wizard.draft.name="Aria de Eldoria"
	wizard.draft.gender="Feminino"
	wizard.draft.origin="Vale de Eldoria"
	for key in ui.game.ATTRS: wizard.draft.attrs[key]=8
	for dimensions in [Vector2i(720,1280),Vector2i(1080,1920),Vector2i(1080,2400),Vector2i(1280,720),Vector2i(1920,1080)]:
		DisplayServer.window_set_size(dimensions)
		for index in range(6):
			wizard.step=index
			wizard.render()
			ui.scroll.scroll_vertical=0
			await process_frame
			await process_frame
			var image = root.get_texture().get_image()
			if image.save_png(path.path_join("etapa_%d_%dx%d.png" % [index+1,dimensions.x,dimensions.y])) != OK: quit(1); return
	ui.game.add_identity(wizard.draft)
	ui.show_library()
	for dimensions in [Vector2i(720,1280),Vector2i(1080,1920),Vector2i(1080,2400),Vector2i(1280,720),Vector2i(1920,1080)]:
		DisplayServer.window_set_size(dimensions)
		await process_frame
		await process_frame
		if root.get_texture().get_image().save_png(path.path_join("biblioteca_%dx%d.png" % [dimensions.x,dimensions.y])) != OK: quit(1); return
	print("35 capturas gráficas gravadas em "+path)
	quit()
