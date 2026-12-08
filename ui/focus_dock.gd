extends PanelContainer
signal cancel_requested
signal quiet_requested
signal cabin_lights_requested
signal dismissed_now
var timer: Label
var reward: Label
var saving_goal: Label
var starter_hint: Label
var restore_lights: Button
var quiet_button: Button
var hide_button: Button
var cancel_button: Button
var quiet: bool = false
var start_button: Button
var pause_button: Button
var duration: SpinBox
var presets: HBoxContainer
var task: LineEdit
var options: HBoxContainer
var task_save: Timer
var dismissed: bool = false
var context_hidden: bool = false

func text(parent: Node, value: String, size: int) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size",size)
	parent.add_child(node)
	return node

func action(parent: Node, title: String, callback: Callable) -> Button:
	var node := Button.new()
	node.text = title
	node.pressed.connect(callback)
	parent.add_child(node)
	return node

func _ready() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	add_child(row)
	var clock_column := VBoxContainer.new()
	row.add_child(clock_column)
	text(clock_column,"FOCUS",12).modulate = Color("9bb9c7")
	timer = text(clock_column,"25:00",44)
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation",5)
	row.add_child(center)
	task = LineEdit.new()
	task.placeholder_text = "Write what you are working on to begin"
	task.text = Game.state.focus_task
	center.add_child(task)
	options = HBoxContainer.new()
	center.add_child(options)
	duration = SpinBox.new()
	duration.min_value = 1
	duration.max_value = 240
	duration.value = 25
	duration.suffix = " min"
	options.add_child(duration)
	presets = HBoxContainer.new()
	options.add_child(presets)
	for minutes in [25,45,60]:
		var value: int = minutes
		action(presets,str(minutes),func(): duration.value = value)
	reward = text(options,"",12)
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saving_goal = text(center,"",12)
	saving_goal.modulate = Color("e8cf87")
	saving_goal.mouse_filter = Control.MOUSE_FILTER_PASS
	saving_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	saving_goal.visible = false
	starter_hint = text(center,"",12)
	starter_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	starter_hint.modulate = Color("e8cf87")
	var controls := VBoxContainer.new()
	row.add_child(controls)
	start_button = action(controls,"Start focus",func():
		if flush_task(): Game.start_session(int(duration.value)))
	pause_button = action(controls,"Pause",toggle_focus_pause)
	var secondary := HBoxContainer.new()
	controls.add_child(secondary)
	cancel_button = action(secondary,"Cancel",func(): cancel_requested.emit())
	hide_button = action(secondary,"Hide",func(): dismissed = true; hide(); dismissed_now.emit())
	quiet_button = action(secondary,"Quiet view",func(): quiet_requested.emit())
	restore_lights = action(secondary,"Restore cabin lights",func(): cabin_lights_requested.emit())
	restore_lights.tooltip_text = "Install the starter fuse at no credit cost."
	task_save = Timer.new()
	task_save.one_shot = true
	task_save.wait_time = 0.5
	add_child(task_save)
	task_save.timeout.connect(flush_task)
	task.text_changed.connect(func(_value): task_save.start(); refresh())
	task.text_submitted.connect(func(_value): flush_task())
	task.focus_exited.connect(flush_task)
	duration.value_changed.connect(func(_value): refresh(); refresh_saving_goal())
	Game.changed.connect(refresh)
	Game.changed.connect(refresh_saving_goal)
	refresh()
	refresh_saving_goal()

func refresh_saving_goal() -> void:
	var goal := Game.saving_goal_progress()
	saving_goal.visible = not goal.is_empty() and not quiet
	if not saving_goal.visible:
		return
	var minutes: int = int(duration.value) if Game.active.is_empty() else int(Game.active.minutes)
	var earned := minutes*int(Game.balance.credits_per_minute)
	var progress := "%d/%d credits" % [goal.saved, goal.price]
	var note := "Credits ready" if goal.lock.is_empty() else "Prerequisite still needed"
	if goal.remaining > 0:
		var projected := mini(int(goal.price),int(goal.saved)+earned)
		note = "%d/%d after focus" % [projected,goal.price]
	saving_goal.text = "%s: %s | %s" % [goal.name,progress,note]
	saving_goal.tooltip_text = saving_goal.text
	if not goal.lock.is_empty():
		saving_goal.tooltip_text += "\n" + goal.lock

func toggle_focus_pause() -> void:
	if not Game.active.is_empty() and Game.active.paused and Game.active.get("task","").strip_edges().is_empty():
		if not flush_task():
			return
	Game.toggle_pause()

func flush_task() -> bool:
	if not is_instance_valid(task): return false
	return Game.set_focus_task(task.text)

func _process(_delta: float) -> void:
	refresh()

func refresh() -> void:
	if not is_instance_valid(timer): return
	visible = Game.state.started and not dismissed and not context_hidden
	var active: bool = not Game.active.is_empty()
	var settling: bool = active and Game.active.remaining_ms == 0
	starter_hint.visible = not active and not Game.state.cabin_lights_restored
	starter_hint.text = "Starter repair: finish a focus session to unlock the cabin lights." if Game.state.history.is_empty() else "Starter fuse ready. Restore the cabin lights for free, now or later."
	restore_lights.visible = Game.can_restore_cabin_lights()
	quiet_button.visible = active
	quiet_button.text = "Back to ship view" if quiet else "Quiet view"
	hide_button.visible = not quiet
	task.visible = not quiet
	options.visible = not quiet
	var minutes: int = int(Game.active.minutes) if active else int(duration.value)
	var seconds: int = ceili(float(Game.active.remaining_ms)/1000.0) if active else minutes*60
	timer.text = "%02d:%02d" % [seconds/60,seconds%60]
	timer.modulate = Color("e8cf87") if settling or (active and Game.active.paused) else Color("7de1d6") if active else Color.WHITE
	var title_ready := not task.text.strip_edges().is_empty()
	reward.text = "Saving session" if settling else "Paused" if active and Game.active.paused else "Focusing" if active else "Ready" if title_ready else "Add a task to start"
	var effects: Dictionary = Game.active.get("effects",{}) if not Game.active.is_empty() else Game.equipment_effects()
	var xp := minutes*int(Game.balance.xp_per_minute)
	xp += floori(xp*float(effects.get("xp_percent",0))/100.0)
	reward.text += " / +%d credits, +%d XP" % [minutes*int(Game.balance.credits_per_minute),xp]
	start_button.visible = not active
	start_button.disabled = active or not title_ready
	pause_button.visible = active
	cancel_button.disabled = not active or settling
	pause_button.disabled = not active or settling or (active and Game.active.paused and Game.active.get("task","").strip_edges().is_empty() and not title_ready)
	pause_button.text = "Resume" if active and Game.active.paused else "Pause"
	duration.editable = not active
	for button in presets.get_children(): button.disabled = active

func set_quiet(enabled: bool) -> void:
	quiet = enabled
	refresh()
	refresh_saving_goal()

func reveal() -> void:
	dismissed = false
	refresh()
