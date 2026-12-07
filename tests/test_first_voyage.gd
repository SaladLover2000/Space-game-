extends SceneTree

var failures := 0

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ",message)
	else:
		failures += 1
		push_error(message)

func action(scene: Control, caption: String) -> Button:
	for child in scene.room_panel.get_children():
		if child is Button and child.text.begins_with(caption):
			return child
	return null

func visible_copy(node: Node, line: String) -> bool:
	if node is Label and node.text == line and node.is_visible_in_tree():
		return true
	for child in node.get_children():
		if visible_copy(child,line): return true
	return false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("Game")
	game.set_process(false)
	game.state = game.defaults()
	game.state.started = true
	game.state.sound = false
	game.active = {}
	var valid_path := "user://first_voyage_%s.json" % Time.get_ticks_usec()
	game.save_path = valid_path
	var scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(game.shakedown_phase() == "engine" and action(scene,"Focus to earn credits") != null,"first ship view shows an actionable first-voyage goal")
	check(action(scene,"Restore engine") == null and game.state.credits == 0,"an unaffordable engine can't be bought from the overview")
	action(scene,"Focus to earn credits").pressed.emit()
	check(scene.focus_dock.task.has_focus() or scene.focus_dock.visible,"new player can get directly to the focus timer")
	scene.focus_dock.task.text = "Test study session"
	scene.focus_dock.task.text_changed.emit("Test study session")
	scene.focus_dock.duration.value = 25
	scene.focus_dock.start_button.pressed.emit()
	check(not game.active.is_empty() and action(scene,"Restore engine") == null,"voyage actions stay out of the way during focus")
	game.advance(game.last_tick+25*60000)
	check(game.state.credits == 50 and game.state.history.size() == 1,"a 25-minute session funds the existing 50-credit repair")
	check(action(scene,"Restore cabin lights") != null and action(scene,"Restore engine") != null,"completion reveals the free lights and optional engine repair")
	action(scene,"Restore cabin lights").pressed.emit()
	check(game.state.cabin_lights_restored and game.state.credits == 50,"cabin lights still cost nothing")
	action(scene,"Restore engine").pressed.emit()
	check("engine" in game.state.owned and game.state.engine_condition == 100 and game.state.credits == 0,"engine restores and charges exactly once")
	check(action(scene,"Take first flight") != null and game.state.engine_modules.nozzle == 0,"first flight is available without changing normal cruise upgrades")
	var old_mode: String = game.state.flight_mode
	var old_progress: float = game.state.cruise_seconds
	action(scene,"Take first flight").pressed.emit()
	check(game.shakedown_phase() == "flying" and game.flight_speed() > 1.0,"the player flies the actual ship instead of claiming an instant reward")
	check(game.begin_shakedown() == "The first flight is not ready.","the flight cannot be started twice")
	for i in range(5):
		game.advance_flight(1.0)
	check(game.shakedown_phase() == "flying" and game.state.cruise_seconds > old_progress and is_instance_valid(scene.voyage_progress),"test flight moves through space and shows progress")
	game.advance_flight(1.0)
	check(game.shakedown_phase() == "signal" and game.state.flight_mode == old_mode,"Echo Beacon is received without silently changing permanent flight settings")
	check(action(scene,"Log Echo Beacon") != null and not game.state.first_signal_received,"discovery takes a deliberate player action")
	game.save_path = "user://first_voyage_save_missing/progress.json"
	check(not game.log_first_signal().is_empty() and game.shakedown_phase() == "signal","failed saves do not discard the opportunity to log the signal")
	game.save_path = valid_path
	action(scene,"Log Echo Beacon").pressed.emit()
	check(game.state.first_signal_received and game.shakedown_phase() == "logged" and game.state.credits == 0,"one discovery is logged without awarding additional study credits")
	check(game.log_first_signal() == "No new signal to log yet." and action(scene,"Check passing stations") != null,"completed voyage cannot be logged twice and points to a real next screen")
	game.load_progress()
	game.changed.emit()
	check(game.shakedown_phase() == "logged" and game.state.cabin_lights_restored,"discovery, engine and lights survive reopening the save")
	action(scene,"Check passing stations").pressed.emit()
	check(scene.current_page == "stations","voyage leads into the existing station game")
	var page = scene.active_page
	check(page.checklist.size() == 5 and page.request_button.disabled,"all docking requirements are visible before a contact appears")
	check(page.checklist[0].text.begins_with("Needed:") and "350 docking fee" in page.checklist[4].text,"out-of-range and existing fee are visible together")
	game.state.cruise_seconds = 190.0
	scene.refresh_contacts()
	await process_frame
	await process_frame
	page = scene.active_page
	check(page.checklist[0].text.begins_with("Ready:") and page.request_button.disabled,"contact entering range updates the page without unlocking an unqualified ship")
	game.state.engine_modules = {"pump":1,"injector":1,"cooling":1,"nozzle":1}
	game.state.equipped.antenna = "antenna_sensor"
	game.state.credits = 350
	game.state.hull_integrity = 89
	game.changed.emit()
	check(page.checklist[1].text.begins_with("Ready:") and page.checklist[2].text.begins_with("Ready:") and page.checklist[3].text.begins_with("Needed:") and page.request_button.disabled,"level and sensor clear independently of hull readiness")
	game.state.hull_integrity = 90
	game.changed.emit()
	check(page.checklist[3].text.begins_with("Ready:") and page.checklist[4].text.begins_with("Ready:") and not page.request_button.disabled and game.docking_lock().is_empty(),"request unlocks only when all docking rules pass")
	page.request_button.pressed.emit()
	check(not game.state.docked_station.is_empty() and game.state.credits == 0 and scene.active_page.checklist.is_empty(),"docking charges once and replaces the checklist with station services")
	scene.refresh_contacts()
	check(scene.contact_button.text == "Docked" and scene.contact_button.tooltip_text == "Wayfarer Exchange","the persistent nav shows the docked state instead of a new approach price")
	check(visible_copy(scene,"Docked at Wayfarer Exchange"),"arrival shows the station name rather than its internal identifier")
	check(not game.dock_station().ok and game.state.credits == 0,"a repeated docking request cannot charge again")
	game.load_progress()
	check(game.state.docked_station == "station_0" and game.state.credits == 0,"docking and its fee survive a reload")
	game.state.cruise_seconds = 430.0
	scene.show_page("stations")
	check(visible_copy(scene,"Docked at Wayfarer Exchange"),"the named saved port is independent of the next station contact")
	game.state.docked_station = "planet_2"
	scene.show_page("stations")
	check(visible_copy(scene,"Docked at Amethyst Moon"),"the same arrival screen names a planetary port")
	scene.refresh_contacts()
	check(scene.contact_button.text == "Docked" and scene.contact_button.tooltip_text == "Amethyst Moon","the docked tooltip updates even when the nav caption stays the same")
	game.state.docked_station = "station_99"
	scene.show_page("stations")
	check(visible_copy(scene,"Docked at an unlisted port"),"an unfamiliar save identifier still allows a readable port screen")
	check(game.undock_station() and game.state.docked_station.is_empty(),"the saved port state can be cleared without another fee")
	scene.refresh_contacts()
	check(scene.contact_button.text != "Docked" and scene.contact_button.tooltip_text.is_empty(),"departing restores the live contact label and clears the docked tooltip")
	scene.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(valid_path+suffix): DirAccess.remove_absolute(valid_path+suffix)
	print("FIRST VOYAGE RESULT: ",failures," failures")
	quit(0 if failures == 0 else 1)
