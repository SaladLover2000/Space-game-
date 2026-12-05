extends SceneTree

var failures := 0

func check(value: bool, label: String) -> void:
	if value:
		print("PASS: ",label)
	else:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("Game")
	game.set_process(false)
	var path := "user://saving_goal_%d.json" % Time.get_ticks_usec()
	game.save_path = path
	game.state = game.defaults()
	game.state.started = true
	game.state.sound = false
	game.state.focus_task = "Heat transfer practice"
	game.state.credits = 10
	game.active = {}
	var scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	scene.show_page("shop")
	await process_frame
	var shop: Control = scene.workshop
	var goal := "engine_hauler"
	var item: Dictionary = game.part_by_id(goal)
	check(not shop.goal_summary.visible and not scene.focus_dock.saving_goal.visible,"no goal uses the normal compact layout")
	check(not shop.goal_buttons.has("engine_stock") and shop.goal_buttons.has(goal),"free parts are excluded; paid locked parts can be tracked")
	var cash: int = game.state.credits
	var xp: int = game.state.xp
	shop.goal_buttons[goal].pressed.emit()
	check(game.state.saving_goal == goal and game.state.credits == cash and game.state.xp == xp and goal not in game.state.owned,"shop action tracks without purchasing or granting rewards")
	check(shop.goal_summary.visible and item.name in shop.goal_summary.text,"shop summarizes the selected part")
	var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(disk.saving_goal == goal,"selection is written to the standard save")
	scene.show_page("ship")
	await process_frame
	var dock: Control = scene.focus_dock
	dock.duration.value = 1
	check(dock.saving_goal.visible and item.name in dock.saving_goal.text and "%d/%d" % [cash,item.price] in dock.saving_goal.text,"focus displays current progress")
	check("%d/%d after focus" % [cash+int(game.balance.credits_per_minute),item.price] in dock.saving_goal.text,"focus projects the selected countdown reward")
	check("overhaul" in dock.saving_goal.tooltip_text,"technology locks remain visible as a prerequisite")
	dock.start_button.pressed.emit()
	check(not game.active.is_empty(),"named focus starts from the real button")
	game.advance(game.last_tick + 60000)
	check(game.active.is_empty() and game.state.credits == cash+int(game.balance.credits_per_minute) and game.state.history.size() == 1,"actual focus completion credits the balance and log once")
	check("%d/%d" % [game.state.credits,item.price] in dock.saving_goal.text,"focus refreshes progress after earnings")
	game.load_progress()
	check(game.state.saving_goal == goal and game.state.history.size() == 1,"reload preserves the goal and study history")
	scene.show_page("shop")
	await process_frame
	shop = scene.workshop
	shop.goal_clear.pressed.emit()
	check(game.state.saving_goal.is_empty() and not shop.goal_summary.visible,"shop clears the active goal without spending")
	shop.select_slot("repairs")
	shop.goal_buttons["engine"].pressed.emit()
	check(game.state.saving_goal == "engine","repair cards can be tracked")
	var price: int = game.engine_overhaul_price()
	game.state.credits = price
	game.save_path = "user://missing_directory_%d/orbit.json" % Time.get_ticks_usec()
	var failed: Dictionary = game.service_engine(true)
	check(not failed.ok and game.state.saving_goal == "engine" and game.state.credits == price and "engine" not in game.state.owned,"failed repair write rolls back the active goal and purchase")
	check(not game.set_saving_goal("") and game.state.saving_goal == "engine","failed goal write leaves the existing selection intact")
	game.save_path = path
	check(game.service_engine(true).ok and game.state.saving_goal.is_empty() and "engine" in game.state.owned,"successful overhaul clears its completed goal")
	game.state.credits = item.price
	game.state.xp = item.xp
	check(game.set_saving_goal(goal),"select the part after restoring the engine")
	check(game.buy_part(goal).ok and game.state.saving_goal.is_empty(),"part purchase clears its completed goal")
	check(not game.set_saving_goal("missing_part") and not game.set_saving_goal(goal),"unknown and owned items cannot be targeted")
	var legacy: Dictionary = game.state.duplicate(true)
	legacy.erase("saving_goal")
	legacy.credits = 32
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game.load_progress()
	check(game.state.credits == 32 and game.state.history.size() == 1 and game.state.saving_goal.is_empty(),"older save loads with no goal or loss of progress")
	legacy.saving_goal = {"broken": true}
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game.load_progress()
	check(game.state.credits == 32 and game.state.saving_goal.is_empty(),"malformed optional goal is removed without rejecting an otherwise valid save")
	print("RESULT: %d failures" % failures)
	quit(1 if failures else 0)
