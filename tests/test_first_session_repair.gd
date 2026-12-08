extends SceneTree

var failures := 0

func check(value: bool, description: String) -> void:
	if value:
		print("PASS: ",description)
	else:
		failures += 1
		push_error(description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("Game")
	game.set_process(false)
	game.save_path = "user://first_repair_%s.json" % Time.get_ticks_usec()
	game.state = game.defaults()
	game.active = {}
	var scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	check(scene.current_page == "menu","fresh launch starts at the main menu")
	scene.show_page("setup")
	scene.name_save_button.pressed.emit()
	check(scene.current_page == "ship" and scene.focus_dock.starter_hint.visible,"first launch explains the starter repair aboard the ship")
	check(not game.restore_cabin_lights() and not scene.focus_dock.restore_lights.visible,"repair is locked before completing focus")
	scene.focus_dock.task.text = "Review orbital mechanics"
	scene.duration.value = 1
	scene.start_button.pressed.emit()
	check(not scene.focus_dock.starter_hint.visible and not game.active.is_empty(),"focus begins without requiring the repair")
	scene.focus_dock.quiet_button.pressed.emit()
	check(scene.quiet_active and scene.quiet_panel.visible and not scene.scroll.visible and not scene.nav.visible,"quiet view hides ship and navigation without stopping the clock")
	check(not scene.focus_dock.task.visible and not scene.focus_dock.options.visible,"quiet view hides session setup controls")
	game.toggle_pause()
	var remaining: int = game.active.remaining_ms
	game.advance(game.last_tick+1000)
	check(game.active.remaining_ms == remaining and not game.can_restore_cabin_lights(),"pausing cannot grant the fuse")
	game.cancel_session()
	check(not scene.quiet_active and scene.scroll.visible and not game.can_restore_cabin_lights(),"canceling returns to ship without unlocking the repair")
	scene.start_button.pressed.emit()
	scene.focus_dock.quiet_button.pressed.emit()
	game.advance(game.last_tick+60000)
	check(game.state.history.size() == 1 and game.state.credits == 2 and game.state.xp == 1,"one full minute earns the standard reward exactly once")
	check(not scene.quiet_active and scene.scroll.visible and scene.focus_dock.restore_lights.visible,"completion returns from quiet view and offers a free repair")
	check(not game.state.cabin_lights_restored and game.state.owned.is_empty(),"completion does not install the repair, spend, or mark a room restored")
	game.load_progress()
	game.changed.emit()
	check(game.can_restore_cabin_lights() and scene.focus_dock.restore_lights.visible,"an unclaimed repair remains available after reload")
	var before: Dictionary = game.state.duplicate(true)
	var save_path: String = game.save_path
	game.save_path = "user://missing-restore-directory/save.json"
	check(not game.restore_cabin_lights() and game.state == before,"a failed save rolls back the repair")
	game.save_path = save_path
	scene.show_page("shop")
	var post_focus_repair: Button = scene.get("post_focus_repair")
	check(post_focus_repair != null and post_focus_repair.is_visible_in_tree(),"shop exposes the optional starter repair without the focus bar")
	game.start_session(1)
	check(post_focus_repair == null or not post_focus_repair.is_visible_in_tree(),"starter repair shortcut stays out of the way during the next focus")
	game.cancel_session()
	check(post_focus_repair != null and post_focus_repair.is_visible_in_tree(),"deferring a ready repair does not lose the shortcut")
	if post_focus_repair != null:
		post_focus_repair.pressed.emit()
	else:
		scene.focus_dock.restore_lights.pressed.emit()
	check(scene.current_page == "ship","repair returns to the ship to show the lights")
	check(post_focus_repair == null or not post_focus_repair.is_visible_in_tree(),"shortcut clears after the single installation")

	check(game.state.cabin_lights_restored and not scene.focus_dock.restore_lights.visible,"the actual repair button installs the fuse and clears itself")
	check(scene.ship_view.expression() == "upgraded","the repair triggers a visible companion reaction")
	check(game.state.credits == 2 and game.state.owned.is_empty() and not game.restore_cabin_lights(),"repair is free, separate from upgrades, and cannot repeat")
	game.load_progress()
	check(game.state.cabin_lights_restored and not game.can_restore_cabin_lights(),"the repaired lights stay on after reopening the save")
	scene.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(game.save_path+suffix):
			DirAccess.remove_absolute(game.save_path+suffix)
	print("FIRST SESSION REPAIR RESULT: ",failures," failures")
	quit(0 if failures == 0 else 1)
