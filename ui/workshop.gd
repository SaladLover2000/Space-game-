extends VBoxContainer
const ShipView = preload("res://assets/ship_view.gd")
const RobotPortrait = preload("res://assets/robot_portrait.gd")
const PartIcon = preload("res://ui/component_icon.gd")
const SLOTS = {"engine":"Engines", "hull":"Hull", "wings":"Fins & solar", "paint":"Paint", "antenna":"Sensors", "lights":"Lighting", "interior":"Interior themes", "repairs":"Room repairs", "robot_shell":"Robot / Chassis", "robot_visor":"Robot / Heads", "robot_arms":"Robot / Arms", "robot_legs":"Robot / Legs", "robot_core":"Robot / Chest & packs", "robot_paint":"Robot / Paint"}
var sensor_panel: VBoxContainer
var sensor_mount_picker: OptionButton
var graffiti_panel: VBoxContainer
var graffiti_picker: OptionButton
var callsign_input: LineEdit
var graffiti_dialog: FileDialog
var optics_row: HBoxContainer
var optics_picker: OptionButton
var robot_tabs: GridContainer
var turn_buttons: Array[Button] = []
var hull_patch_button: Button
var robot_oil_button: Button
var robot_repair_button: Button
var robot_credit_note: Label
var fit_ship_button: Button
var rack_button: Button
var rack_status: Label
var ship_view: ShipView
var robot_preview: RobotPortrait
var engine_title: Label
var cards: GridContainer
var detail: Label
var feedback: Label
var condition: ProgressBar
var patch_button: Button
var overhaul_button: Button
var selected_slot: String = "engine"
var preview_id: String = ""
var action_buttons: Dictionary = {}
var preview_buttons: Dictionary = {}
var goal_buttons: Dictionary = {}
var goal_summary: Label
var goal_clear: Button
var category_buttons: Dictionary = {}
var repair_note: Label
var category_picker: OptionButton
var category_indices: Dictionary = {}
var side_scroll: ScrollContainer
var preview_stage: VBoxContainer

func text(parent: Node, value: String, font_size: int = 17) -> Label:
	var result := Label.new()
	result.text = value
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size", font_size)
	parent.add_child(result)
	return result

func button(parent: Node, value: String, callback: Callable) -> Button:
	var result := Button.new()
	result.text = value
	result.pressed.connect(callback)
	parent.add_child(result)
	return result

func _ready() -> void:
	add_theme_constant_override("separation",10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text(self,"ORBITAL DOCKYARD",24)
	var stage_height := maxf(360,get_viewport_rect().size.y-250)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation",16)
	add_child(split)
	preview_stage = VBoxContainer.new()
	preview_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_stage.custom_minimum_size.x = 340
	split.add_child(preview_stage)
	ship_view = ShipView.new()
	ship_view.exterior = true
	ship_view.interactive = true
	ship_view.workshop_mode = true
	preview_stage.add_child(ship_view)
	ship_view.custom_minimum_size = Vector2(340,stage_height-155)
	ship_view.part_selected.connect(select_slot)
	robot_preview = RobotPortrait.new()
	robot_preview.preview_mode = true
	robot_preview.service_mode = true
	robot_preview.service_changed.connect(refresh)
	robot_preview.custom_minimum_size = Vector2(340,stage_height-155)
	preview_stage.add_child(robot_preview)
	robot_preview.hide()
	var turn_row := HFlowContainer.new()
	preview_stage.add_child(turn_row)
	for index in range(4):
		var angle: int = index
		var turn_button := button(turn_row,["Front","Right side","Back","Left side"][index],func(): robot_preview.view_angle = angle; robot_preview.queue_redraw())
		turn_buttons.append(turn_button)

	rack_status = text(preview_stage,"",16)
	rack_button = button(preview_stage,"Hoist robot for service",toggle_rack)
	rack_button.hide()
	rack_status.hide()
	var destinations := HFlowContainer.new()
	preview_stage.add_child(destinations)
	button(destinations,"Ship upgrades",func(): select_slot("engine"))
	button(destinations,"Robot upgrades",func(): select_slot("robot_shell"))
	fit_ship_button = button(destinations,"Fit ship",ship_view.reset_zoom)
	feedback = text(preview_stage,"Your equipped design is shown.",15)
	feedback.modulate = Color("c8b98a")
	side_scroll = ScrollContainer.new()
	side_scroll.custom_minimum_size = Vector2(330,stage_height)
	split.add_child(side_scroll)
	var sidebar := VBoxContainer.new()
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.add_theme_constant_override("separation",10)
	side_scroll.add_child(sidebar)
	category_picker = OptionButton.new()
	sidebar.add_child(category_picker)
	for slot in SLOTS:
		category_indices[slot] = category_picker.item_count
		category_picker.add_item(SLOTS[slot])
	category_picker.item_selected.connect(func(index): select_slot(SLOTS.keys()[index]))
	robot_tabs = GridContainer.new()
	robot_tabs.columns = 3
	sidebar.add_child(robot_tabs)
	var robot_tab_group := ButtonGroup.new()
	for slot in ["robot_visor","robot_shell","robot_arms","robot_legs","robot_core","robot_paint"]:
		var tab_slot: String = slot
		var tab := button(robot_tabs,{"robot_visor":"Heads","robot_shell":"Chassis","robot_arms":"Arms","robot_legs":"Legs","robot_core":"Packs","robot_paint":"Paint"}[slot],func():
			if selected_slot != tab_slot:
				select_slot(tab_slot))
		tab.toggle_mode = true
		tab.button_group = robot_tab_group
		category_buttons[slot] = tab
	robot_tabs.hide()
	optics_row = HBoxContainer.new()
	optics_row.add_theme_constant_override("separation",12)
	sidebar.add_child(optics_row)
	var optics_label := text(optics_row,"Optics",15)
	optics_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	optics_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	optics_picker = OptionButton.new()
	optics_picker.custom_minimum_size = Vector2(160,40)
	optics_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var colors := ["cyan","blue","green","violet","white"]
	for color in colors: optics_picker.add_item(color.capitalize())
	optics_picker.select(maxi(0,colors.find(Game.state.robot_light)))
	optics_picker.item_selected.connect(func(index):
		if not Game.set_robot_light(colors[index]):
			optics_picker.select(maxi(0,colors.find(Game.state.robot_light)))
			feedback.text = Game.last_error
		robot_preview.queue_redraw())
	optics_row.add_child(optics_picker)

	detail = text(sidebar,"",17)
	engine_title = text(sidebar,"Engine condition",14)
	condition = ProgressBar.new()
	condition.custom_minimum_size.y = 20
	sidebar.add_child(condition)
	patch_button = button(sidebar,"",func(): service(false))
	overhaul_button = button(sidebar,"",func(): service(true))
	repair_note = text(sidebar,"A patch restores some condition. A full overhaul restores 100% and unlocks replacement engines.",13)
	hull_patch_button = button(sidebar,"Patch hull / %d credits" % Game.balance.hull_patch_price,func(): feedback.text = Game.patch_hull().message; refresh())
	robot_oil_button = button(sidebar,"",func(): care_robot(false))
	robot_repair_button = button(sidebar,"",func(): care_robot(true))
	robot_credit_note = text(sidebar,"",14)
	button(sidebar,"Use equipped design",clear_preview)
	graffiti_panel = VBoxContainer.new()
	sidebar.add_child(graffiti_panel)
	text(graffiti_panel,"SPRAY STENCILS & PERSONAL ART",14)
	graffiti_picker = OptionButton.new()
	for value in ["none","orbit","comet","constellation"]: graffiti_picker.add_item(value.capitalize())
	graffiti_panel.add_child(graffiti_picker)
	callsign_input = LineEdit.new()
	callsign_input.placeholder_text = "Personal callsign / up to 12 characters"
	callsign_input.max_length = 12
	callsign_input.text = Game.state.callsign
	graffiti_panel.add_child(callsign_input)
	button(graffiti_panel,"Apply stencil and callsign",func(): Game.set_graffiti(["none","orbit","comet","constellation"][graffiti_picker.selected],callsign_input.text); feedback.text = "Personal stencil applied.")
	button(graffiti_panel,"Import personal PNG artwork",open_art_dialog)

	sensor_panel = VBoxContainer.new()
	sidebar.add_child(sensor_panel)
	text(sensor_panel,"SENSOR HARDPOINTS",14)
	sensor_mount_picker = OptionButton.new()
	for value in ["Fore / clear approach sightline","Dorsal / wide sky coverage","Aft / rear communications"]: sensor_mount_picker.add_item(value)
	sensor_panel.add_child(sensor_mount_picker)
	button(sensor_panel,"Mount selected sensor here",func():
		var id: String = preview_id if not preview_id.is_empty() else Game.state.equipped.antenna
		feedback.text = Game.mount_sensor(["fore","dorsal","aft"][sensor_mount_picker.selected],id).message
		ship_view.queue_redraw())
	button(sensor_panel,"Clear this hardpoint",func(): Game.unmount_sensor(["fore","dorsal","aft"][sensor_mount_picker.selected]); ship_view.queue_redraw())
	goal_summary = text(sidebar,"",14)
	goal_clear = button(sidebar,"Clear saving goal",func(): Game.set_saving_goal(""))
	cards = GridContainer.new()
	cards.columns = 1
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("v_separation",10)
	sidebar.add_child(cards)
	Game.changed.connect(refresh)
	resized.connect(on_resized)
	select_slot(selected_slot)

func on_resized() -> void:
	if is_instance_valid(side_scroll):
		side_scroll.custom_minimum_size.x = clampf(size.x*0.35,330,440)
		var stage_height := maxf(360,get_viewport_rect().size.y-250)
		side_scroll.custom_minimum_size.y = stage_height
		ship_view.custom_minimum_size.y = stage_height-155
		robot_preview.custom_minimum_size.y = stage_height-155

func select_slot(slot: String) -> void:
	if not SLOTS.has(slot):
		return
	if selected_slot != slot:
		side_scroll.scroll_vertical = 0
	selected_slot = slot
	category_picker.select(category_indices[slot])
	ship_view.selected_slot = slot
	robot_preview.visible = slot.begins_with("robot_")
	robot_tabs.visible = robot_preview.visible
	if robot_tabs.visible:
		for tab_slot in category_buttons:
			category_buttons[tab_slot].set_pressed_no_signal(tab_slot == slot)
	category_picker.visible = not robot_preview.visible
	optics_row.visible = robot_preview.visible
	ship_view.visible = not robot_preview.visible
	fit_ship_button.visible = ship_view.visible
	rack_button.visible = robot_preview.visible
	rack_status.visible = robot_preview.visible
	for turn_button in turn_buttons: turn_button.visible = robot_preview.visible
	ship_view.exterior = slot != "interior" and slot != "repairs"
	clear_preview()

func clear_preview() -> void:
	preview_id = ""
	ship_view.preview_equipped = {}
	robot_preview.preview_equipped = {}
	feedback.text = "Your equipped design is shown."
	refresh()

func preview_part(id: String) -> void:
	var item: Dictionary = Game.part_by_id(id)
	if item.is_empty():
		return
	preview_id = id
	ship_view.preview_equipped = Game.state.equipped.duplicate(true)
	ship_view.preview_equipped[item.slot] = id
	robot_preview.preview_equipped = ship_view.preview_equipped.duplicate(true)
	robot_preview.queue_redraw()
	ship_view.queue_redraw()
	feedback.text = "PREVIEW ONLY / " + item.name + " - no credits spent."
	update_build_detail()

func buy_part(id: String) -> void:
	var item: Dictionary = Game.part_by_id(id)
	if item.get("slot","").begins_with("robot_") and not robot_preview.service_ready():
		feedback.text = "Rack your robot in the maintenance lift before installing parts or paint."
		return
	var result: Dictionary = Game.buy_part(id)
	if result.ok:
		preview_id = ""
		ship_view.preview_equipped = {}
	if result.ok and item.slot.begins_with("robot_"): robot_preview.begin_install()
	feedback.text = result.message
	refresh()

func service(full: bool) -> void:
	var result: Dictionary = Game.service_engine(full)
	feedback.text = result.message
	refresh()

func update_build_detail() -> void:
	detail.text = SLOTS[selected_slot] + ("\nPreview: " + Game.part_by_id(preview_id).name if not preview_id.is_empty() else "\nEquipped design")
	if selected_slot.begins_with("robot_"):
		var showing_preview := not preview_id.is_empty()
		var outfit: Dictionary = robot_preview.preview_equipped if showing_preview else Game.state.equipped
		detail.text += ("\nPreview dimensions: " if showing_preview else "\nEquipped dimensions: ") + robot_preview.art.build_description(outfit)

func refresh() -> void:
	if not is_instance_valid(cards):
		return
	sensor_panel.visible = selected_slot == "antenna"
	graffiti_panel.visible = selected_slot in ["paint","robot_paint"]
	update_rack_status()
	update_build_detail()
	var robot_mode := selected_slot.begins_with("robot_")
	hull_patch_button.visible = not robot_mode
	robot_oil_button.visible = robot_mode
	robot_repair_button.visible = robot_mode
	var needs_service: bool = Game.state.robot_condition < 100
	var oil: Dictionary = Game.robot_service_quote()
	var repair: Dictionary = Game.robot_service_quote(true)
	robot_oil_button.text = "Oil joints to %d%% / %d credits" % [oil.condition, oil.price]
	robot_repair_button.text = "Repair frame to %d%% / %d credits" % [repair.condition, repair.price]
	if not needs_service:
		robot_oil_button.text = "Joints serviced"
		robot_repair_button.text = "Frame serviced"
	var racked_for_care: bool = robot_preview.service_ready() and needs_service
	var oil_short: int = maxi(0, int(oil.price) - Game.state.credits)
	var repair_short: int = maxi(0, int(repair.price) - Game.state.credits)
	robot_oil_button.disabled = not racked_for_care or oil_short > 0
	robot_repair_button.disabled = not racked_for_care or repair_short > 0
	var credit_notes := PackedStringArray()
	if oil_short > 0:
		credit_notes.append("Oil: %d short" % oil_short)
	if repair_short > 0:
		credit_notes.append("Frame: %d short" % repair_short)
	robot_credit_note.text = "Credits needed | " + "   /   ".join(credit_notes)
	robot_credit_note.visible = robot_mode and racked_for_care and not credit_notes.is_empty()
	engine_title.text = "Robot condition / %d%%" % Game.state.robot_condition if robot_mode else "Engine condition / Hull %d%%" % Game.state.hull_integrity
	condition.value = Game.state.robot_condition if robot_mode else Game.state.engine_condition
	condition.visible = true
	engine_title.visible = condition.visible
	if preview_id.is_empty():
		robot_preview.preview_equipped = {}
	var show_repairs := selected_slot in ["engine", "repairs"]
	patch_button.visible = show_repairs
	overhaul_button.visible = show_repairs
	repair_note.visible = show_repairs
	patch_button.text = Game.engine_patch_label()
	patch_button.disabled = Game.state.engine_condition >= 100
	overhaul_button.text = "Full overhaul  /  %d credits" % Game.engine_overhaul_price()
	overhaul_button.disabled = Game.state.engine_condition >= 100 and "engine" in Game.state.owned
	
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	action_buttons.clear()
	preview_buttons.clear()
	goal_buttons.clear()
	var tracked := Game.saving_goal_progress()
	goal_summary.visible = not tracked.is_empty()
	goal_clear.visible = goal_summary.visible
	if goal_summary.visible:
		goal_summary.text = "Saving for %s: %d / %d credits" % [tracked.name, tracked.saved, tracked.price]
	if selected_slot == "repairs":
		build_repairs()
	else:
		for item in Game.parts:
			if item.slot == selected_slot:
				build_card(item)
	ship_view.queue_redraw()

func build_card(item: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var icon := PartIcon.new()
	icon.slot = item.slot
	icon.item_id = item.id
	header.add_child(icon)
	var title := text(header, item.name, 19)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text(body, item.description, 15)
	var diagram := HBoxContainer.new()
	body.add_child(diagram)
	var badge := Label.new()
	badge.text = "[+]" if not item.get("effects",{}).is_empty() else "[=]"
	badge.modulate = Color("bca877")
	diagram.add_child(badge)
	var benefits := text(diagram,"\n".join(Game.effect_lines(item)),14)
	benefits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not item.get("effects",{}).is_empty():
		var candidate: Dictionary = Game.state.equipped.duplicate(true)
		candidate[item.slot] = item.id
		var key: String = item.effects.keys()[0]
		var old_value: int = Game.equipment_effects().get(key,0)
		var new_value: int = Game.equipment_effects(candidate).get(key,0)
		text(body,"BUILD / %s: %d -> %d" % [key.replace("_percent"," %").replace("_"," "),old_value,new_value],13)
		var meter := ProgressBar.new()
		meter.custom_minimum_size.y = 6
		meter.show_percentage = false
		meter.max_value = 2 if key in ["damage_reduction","work_lamp"] else 60
		meter.value = new_value
		body.add_child(meter)
	var owned: bool = Game.part_owned(item.id)
	var equipped: bool = Game.state.equipped.get(item.slot) == item.id
	var lock: String = Game.part_lock(item)
	text(body, "Equipped" if equipped else "Owned  /  swap for free" if owned else "%d credits  /  %d research XP required" % [item.price, item.xp], 14)
	if not owned and not lock.is_empty():
		text(body, lock, 14).modulate = Color("e8cf87")
	var controls := HFlowContainer.new()
	body.add_child(controls)
	var id: String = item.id
	preview_buttons[id] = button(controls, "Preview", func(): preview_part(id))
	var verb := "Install" if item.slot.begins_with("robot_") else "Equip"
	var action := button(controls, "Equipped" if equipped else verb + " free" if owned else "Buy & " + verb.to_lower() + "  /  %d" % item.price, func(): buy_part(id))
	action.disabled = equipped or (not owned and not lock.is_empty()) or (item.slot.begins_with("robot_") and not robot_preview.service_ready())
	action_buttons[id] = action
	add_goal_button(body, id)

func build_repairs() -> void:
	for item in Game.balance.repairs:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(panel)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 8)
		panel.add_child(body)
		text(body, item.name, 20)
		text(body, item.description, 15)
		var id: String = item.id
		var action := button(body, "Restored" if id in Game.state.owned else "Restore  /  %d credits" % item.price, func(): feedback.text = Game.purchase(id); refresh())
		action.disabled = id in Game.state.owned
		action_buttons[id] = action
		add_goal_button(body, id)

func add_goal_button(parent: Node, id: String) -> void:
	if Game.saving_goal_item(id).is_empty():
		return
	var tracked: bool = Game.state.saving_goal == id
	goal_buttons[id] = button(parent, "Clear saving goal" if tracked else "Set as saving goal", func():
		if Game.set_saving_goal("" if tracked else id):
			feedback.text = "Saving goal cleared." if tracked else "Saving goal set. Track it in Focus."
		else:
			feedback.text = Game.last_error
	)

func toggle_rack() -> void:
	if robot_preview.service_state == "free": robot_preview.request_rack()
	else: robot_preview.request_release()

func update_rack_status() -> void:
	var status: String = robot_preview.service_state
	rack_button.text = "Hoist robot for service" if status == "free" else "Lower robot" if status == "racked" else "Installing..." if status == "installing" else "Lift moving..."
	rack_button.disabled = status in ["installing","racking","releasing"]
	rack_status.text = "CHAIN HOIST / " + status.to_upper() + (" - choose parts or paint" if status == "racked" else " - hoist to install upgrades" if status == "free" else "")

func care_robot(full: bool) -> void:
	if not robot_preview.service_ready():
		feedback.text = "Hoist the robot before oiling or repairing the frame."
		return
	var result: Dictionary = Game.service_robot(full)
	feedback.text = result.message
	if result.ok: robot_preview.begin_install()
	refresh()

func open_art_dialog() -> void:
	if graffiti_dialog == null:
		graffiti_dialog = FileDialog.new()
		graffiti_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		graffiti_dialog.access = FileDialog.ACCESS_FILESYSTEM
		graffiti_dialog.filters = PackedStringArray(["*.png ; PNG artwork"])
		graffiti_dialog.file_selected.connect(func(path): feedback.text = Game.import_decal(path).message)
		add_child(graffiti_dialog)
	graffiti_dialog.popup_centered_ratio(0.65)
