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
	scene.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(valid_path+suffix): DirAccess.remove_absolute(valid_path+suffix)
	print("FIRST VOYAGE RESULT: ",failures," failures")
	quit(0 if failures == 0 else 1)
