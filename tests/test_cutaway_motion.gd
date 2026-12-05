extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	if ok: print("PASS: ",message)
	else:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("Game")
	game.set_process(false)
	game.state = game.defaults()
	var view: Control = load("res://assets/ship_view.gd").new()
	root.add_child(view)
	view.set_process(false)
	var art: RefCounted = load("res://assets/robot_art.gd").new()
	for travel_direction in [1,-1]:
		view.robot_position = Vector2(105 if travel_direction == 1 else 215,103)
		view.robot_walking = false
		view.set_robot_route(Vector2(215 if travel_direction == 1 else 105,103))
		var previous := {}
		var comparison_count := 0
		var slip := 0.0
		var floor_error := 0.0
		var torso_min := INF
		var torso_max := -INF
		var first_weight := 1.0
		for frame in range(300):
			view.advance_robot(1.0/60.0)
			var motion: Dictionary = view.deck_motion()
			if frame == 0: first_weight = motion.weight
			if not view.robot_walking: break
			if motion.weight < 0.9999:
				previous.clear()
				continue
			var pieces: Array = art.oriented_pose({},0,"idle",true,false,view.robot_facing,{},motion)
			var on_deck := {}
			for part in pieces:
				if part.id == "robot_shell_stock":
					var center: Vector2 = (art.vertices(part)[0]+art.vertices(part)[2])*0.5
					torso_min = minf(torso_min,center.y)
					torso_max = maxf(torso_max,center.y)
				if part.get("segment","") != "shoe" or not part.stance: continue
				floor_error = maxf(floor_error,absf(part.rect.end.y))
				var world_x: float = view.robot_position.x+part.rect.get_center().x*travel_direction
				if previous.has(part.side):
					slip = maxf(slip,absf(world_x-previous[part.side]))
					comparison_count += 1
				on_deck[part.side] = world_x
			previous = on_deck
		check(comparison_count > 60 and slip < 0.04,"planted shoes don't skate during continuous travel, direction %s (max slip %.4f)" % [travel_direction,slip])
		check(floor_error < 0.03,"stance soles touch the deck, direction %s (max lift %.4f)" % [travel_direction,floor_error])
		check(torso_max-torso_min > 0.35 and torso_max-torso_min < 1.1,"torso transfers its weight instead of staying frozen or bouncing, direction %s" % travel_direction)
		check(first_weight < 0.05 and view.gait_weight == 0 and view.robot_facing == (1 if travel_direction == 1 else 3),"gait eases in, settles and keeps facing the direction of travel")
	view.manual_task = "maintenance"
	view.manual_hold = 60.0
	view.advance_robot(0.1)
	check(view.work_blend > 0.0 and view.work_blend < 1.0,"starting maintenance eases the torso into its working stance")
	var work: Array = art.pose({},4.0,"working",false,false,1,{},view.deck_motion())
	var shell: Dictionary = work.filter(func(p): return p.id == "robot_shell_stock")[0]
	var legs := work.filter(func(p): return p.id == "robot_legs_stock")
	check(shell.parent_rotation < 0 and legs.all(func(p): return is_zero_approx(p.rect.end.y) and not p.has("parent_rotation")),"maintenance shifts the body from its hips without lifting feet")
	view.free()
	print("RESULT: ",failures)
	quit(failures)
