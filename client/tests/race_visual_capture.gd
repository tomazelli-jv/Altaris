extends SceneTree
## Creates screenshots with an isolated, unsaved draft.
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var args=OS.get_cmdline_user_args()
	if args.is_empty(): quit(1); return
	var ui=load("res://main.tscn").instantiate()
	ui.game.storage_root=args[0]
	ui.settings_path=args[0].path_join("settings.json")
	root.add_child(ui)
	ui.start_creation(ui.game.content,"library")
	var wizard=ui.body.get_child(ui.body.get_child_count()-1)
	wizard.draft.name="Aria de Eldoria"
	for dim in [Vector2i(720,1280),Vector2i(1280,720)]:
		DisplayServer.window_set_size(dim)
		for gender in ["Masculino","Feminino"]:
			for item in [["Humano","humano"],["Elfo","elfo"],["Anão","anao"],["Orc","orc"]]:
				wizard.step=0
				ui.game.characters.update_appearance(wizard.draft,item[0],gender)
				wizard.render()
				ui.scroll.scroll_vertical=0
				for frame in range(4): await process_frame
				var filename="%s_%s_%dx%d.png" % [item[1],gender.to_lower(),dim.x,dim.y]
				if root.get_texture().get_image().save_png(args[0].path_join(filename)) != OK: quit(1); return
		wizard.step=1
		wizard.render()
		ui.scroll.scroll_vertical=0
		for frame in range(4): await process_frame
		if root.get_texture().get_image().save_png(args[0].path_join("aparencia_%dx%d.png" % [dim.x,dim.y])) != OK: quit(1); return
	print("18 capturas em "+args[0])
	quit()
