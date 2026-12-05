extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func frame_sync() -> void:
	for i in range(5):
		await process_frame
	await RenderingServer.frame_post_draw

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://work/capture"))
	var game := root.get_node("Game")
	game.set_process(false)
	game.state = game.defaults()
	game.state.started = true
	game.active = {}
	var scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	root.mode = Window.MODE_WINDOWED
	await frame_sync()
	var failures := 0
	for dimensions in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		root.size = dimensions
		root.position = Vector2i(0,0)
		scene.show_page("robot")
		await frame_sync()
		var w: Control = scene.workshop
		var viewport_size: Vector2 = scene.get_viewport_rect().size
		var passed: bool = w.side_scroll.get_global_rect().end.x <= viewport_size.x+1 and w.optics_row.get_child(0).get_line_count() == 1 and w.side_scroll.get_h_scroll_bar().max_value <= w.side_scroll.get_h_scroll_bar().page+2 and not w.category_picker.visible
		var controls: HFlowContainer = w.preview_stage.get_children().filter(func(node): return node is HFlowContainer)[1]
		var button_row_bottom: float = controls.get_global_rect().end.y
		var control_visible: bool = button_row_bottom <= scene.scroll.get_global_rect().end.y+1
		print("LAYOUT ",root.size," viewport=",viewport_size," side_end=",w.side_scroll.get_global_rect().end.x," optics_lines=",w.optics_row.get_child(0).get_line_count()," bottom_visible=",control_visible)
		if not passed or not control_visible or root.size != dimensions:
			failures += 1
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://work/capture/dockyard-"+str(dimensions.x)+".png"))
		if dimensions.x == 1600:
			scene.show_page("bridge")
			for mode in ["navigation","rest","diagnostics"]:
				scene.bridge_view.set_mode(mode)
				await frame_sync()
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://work/capture/bridge-"+mode+".png"))
	print("LAYOUT RESULT: ",failures," failures")
	quit(0 if failures == 0 else 1)
