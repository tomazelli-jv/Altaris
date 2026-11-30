extends SceneTree
## Manual visual review helper; writes only to the explicitly supplied directory.
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var args = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Informe um diretório de saída após --.")
		quit(1)
		return
	var ui = load("res://main.tscn").instantiate()
	ui.game.storage_root = args[0]
	ui.settings_path = args[0].path_join("settings.json")
	root.add_child(ui)
	for dimensions in [Vector2i(720,1280), Vector2i(1080,1920), Vector2i(1080,2400), Vector2i(1280,720), Vector2i(1920,1080)]:
		DisplayServer.window_set_size(dimensions)
		await process_frame
		await process_frame
		await process_frame
		var img = root.get_texture().get_image()
		var path = args[0].path_join("menu_%dx%d.png" % [dimensions.x,dimensions.y])
		if img == null or img.save_png(path) != OK:
			printerr("Falha ao capturar " + path)
			quit(1)
			return
		print("Capturado: " + path + " (%s)" % str(img.get_size()))
	quit()
