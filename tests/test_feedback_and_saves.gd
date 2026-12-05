extends SceneTree

var failures := 0

class FakeFeedback extends "res://ui/study_feedback.gd":
	var pads: Array[int] = [7]
	var pulses: Array[Vector3] = []
	var stops: Array[int] = []

	func connected_pads() -> Array[int]:
		return pads

	func pulse_pad(_id: int, pulse: Vector3) -> void:
		pulses.append(pulse)

	func stop_pad(id: int) -> void:
		stops.append(id)

func check(condition: bool, text: String) -> void:
	if condition:
		print("PASS: ",text)
	else:
		failures += 1
		push_error(text)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("Game")
	game.set_process(false)
	game.state = game.defaults()
	game.state.started = true
	game.state.focus_task = "Read flight notes"
	game.active = {}
	var cues: Array[String] = []
	game.focus_feedback.connect(func(cue: String): cues.append(cue))
	game.completed.connect(func(_credits: int, _xp: int): cues.append("complete"))
	check(not game.state.action_sounds and not game.state.controller_rumble,"new and migrated users are not opted into extra feedback")
	var path := "user://feedback_%s.json" % Time.get_ticks_usec()
	var blocked := "user://missing_feedback_directory/session.json"
	game.save_path = blocked
	check(not game.start_session(1) and game.active.is_empty(),"a failed start cannot leave a running session")
	check(cues.is_empty(),"a failed start emits no success cue")
	game.active = {}
	game.save_path = path
	game.start_session(1)
	game.save_path = blocked
	game.toggle_pause()
	check(not game.active.paused,"a failed pause leaves the session running")
	game.cancel_session()
	check(not game.active.is_empty(),"a failed cancel does not throw away the live session")
	check(cues == ["start"],"failed pause and cancel emit no haptic confirmation")
	game.save_path = path
	check(game.toggle_pause() and game.toggle_pause() and game.cancel_session(),"pause, resume and cancel commit successfully once storage recovers")
	check(cues == ["start","pause","resume","cancel"],"successful actions produce one distinct cue each")
	game.active = {}
	game.save_path = path
	game.start_session(1)
	game.save_path = blocked
	game.advance(game.last_tick+60000)
	check(not game.active.is_empty() and game.state.credits == 0,"an unsaved completion remains pending, not falsely rewarded")
	check(cues.count("complete") == 0 and not game.cancel_session(),"a pending payout gives no completion cue and cannot be canceled")
	game.save_path = path
	check(game.save_progress(),"a zero-time pending session can be checkpointed before closing")
	game.load_progress()
	check(not game.active.is_empty() and game.active.remaining_ms == 0,"relaunch retains a persisted pending payout")
	game.advance(Time.get_ticks_msec())
	check(game.active.is_empty() and game.state.credits == 2 and game.state.history.size() == 1,"retry commits the pending reward once")
	game.load_progress()
	check(game.state.credits == 2 and game.state.history.size() == 1,"the recovered reward survives reopening")
	check(cues.count("complete") == 1,"the recovered payout signals once")
	check(game.set_setting("controller_rumble",true) and game.set_setting("action_sounds",true),"both preferences can be set independently")
	game.load_progress()
	check(game.state.controller_rumble and game.state.action_sounds,"feedback preferences persist across reopen")
	check(not game.valid_snapshot({"version":1,"controller_rumble":"bad"}),"malformed controller settings are rejected")
	var feedback := FakeFeedback.new()
	root.add_child(feedback)
	feedback.play("start",false,false)
	check(feedback.pulses.is_empty() and not feedback.player.playing,"muted feedback has no motor or audio output")
	feedback.play("hover",true,true)
	check(feedback.pulses.is_empty() and not feedback.player.playing,"hover produces no action feedback")
	feedback.play("start",true,false)
	feedback.play("repair",true,true)
	check(feedback.pulses.size() == 2 and feedback.pulses[1].z > feedback.pulses[0].z and feedback.pulses[1].x > feedback.pulses[0].x,"a repair gets a stronger and longer pulse than Start")
	check(feedback.player.playing and feedback.player.stream == feedback.clips.repair,"repair plays its reusable soft sound")
	feedback.play("complete",true,true)
	check(not feedback.player.playing and feedback.pulses.size() == 3,"completion does not layer action audio over the chime")
	feedback.apply_settings(false,false)
	check(feedback.stops == [7],"turning vibration off stops any pulse still playing")
	feedback.pads.clear()
	feedback.play("pause",true,false)
	check(feedback.pulses.size() == 3,"no connected controller is safe")
	feedback.queue_free()
	var scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	scene.focus_dock.duration.value = 1
	scene.start_button.pressed.emit()
	scene.focus_dock.quiet_button.pressed.emit()
	game.save_path = blocked
	scene.pause_button.pressed.emit()
	check(scene.quiet_active and scene.message.visible and "Could not save" in scene.message.text,"Quiet View keeps storage errors visible")
	check(scene.pause_button.text == "Pause","visible controls do not falsely acknowledge the failed pause")
	scene.open_compact()
	check(scene.compact_pause_button.text == "Pause","compact timer mirrors the real session action")
	game.save_path = path
	scene.pause_button.pressed.emit()
	check(scene.pause_button.text == "Resume" and scene.compact_pause_button.text == "Resume","both timer views agree after a successful pause")
	scene.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("FEEDBACK AND SAVES RESULT: ",failures," failures")
	quit(0 if failures == 0 else 1)
