extends SceneTree

var failures := 0

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ",description)
	else:
		failures += 1
		push_error(description)

func segment_point(points: PackedVector2Array, tip: bool) -> Vector2:
	return (points[2]+points[3])*0.5 if tip else (points[0]+points[1])*0.5

func find_part(pose: Array, side: String, segment: String) -> Dictionary:
	return pose.filter(func(part): return part.get("segment","") == segment and part.side == side)[0]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := root.get_node("Game")
	game.set_process(false)
	game.state = game.defaults()
	var view: Control = load("res://ui/bridge_view.gd").new()
	root.add_child(view)
	view.set_process(false)
	view.size = Vector2(1350,500)
	var art: RefCounted = view.art
	var idle_hip_y := 0.0
	for model in ["stock","explorer","loader"]:
		for slot in ["robot_visor","robot_shell","robot_arms","robot_legs"]:
			game.state.equipped[slot] = slot+"_"+model
		view.set_mode("navigation")
		var contacts := true
		var connected := true
		var silhouette := true
		var alternating := false
		var seat := true
		for i in range(32):
			view.clock = float(i)*0.042
			var a: Dictionary = view.actor_state()
			var pose: Array = art.oriented_pose(game.state.equipped,view.clock,a.mood,false,a.seated,a.angle,a.targets)
			var legs: Vector2 = art.part_size(art.resolve("robot_legs",game.state.equipped),"left",2)
			var hip_y: float = a.feet.y-legs.y*a.scale
			if model == "stock":
				idle_hip_y = hip_y
			seat = seat and absf(idle_hip_y-hip_y) < 0.01
			alternating = alternating or (a.keys.left.active != a.keys.right.active)
			for side in ["left","right"]:
				var upper: PackedVector2Array = art.vertices(find_part(pose,side,"upper_arm"))
				var lower: PackedVector2Array = art.vertices(find_part(pose,side,"forearm"))
				var hand: PackedVector2Array = art.vertices(find_part(pose,side,"hand"))
				var tip := segment_point(hand,true)
				contacts = contacts and tip.distance_to(a.keys[side].center) < 0.65 and a.deck.has_point(tip)
				contacts = contacts and a.feet.y+tip.y*a.scale < view.size.y*0.65
				connected = connected and segment_point(upper,true).distance_to(segment_point(lower,false)) < 0.01
				connected = connected and segment_point(lower,true).distance_to(segment_point(hand,false)) < 0.01
				silhouette = silhouette and signf(tip.x) == (-1.0 if side == "left" else 1.0)
				silhouette = silhouette and absf(segment_point(upper,true).x-segment_point(upper,false).x) < 3.5
		check(contacts,model+": visible fingertips track the correct key bank through the whole animation")
		check(connected,model+": shoulders, elbows, forearms and wrists stay connected")
		check(silhouette and alternating,model+": elbows stay tucked and fingers alternate without crossing")
		check(seat,model+": the hip stays pinned to the same chair across chassis sizes")
		view.set_mode("rest")
		var rest: Dictionary = view.actor_state()
		var rest_pose: Array = art.oriented_pose(game.state.equipped,view.clock,rest.mood,false,rest.seated,rest.angle,rest.targets)
		var still: bool = not rest.keys.left.active and not rest.keys.right.active
		for side in ["left","right"]:
			var palm := segment_point(art.vertices(find_part(rest_pose,side,"hand")),true)
			still = still and palm.y > rest.deck.end.y and signf(palm.x) == (-1.0 if side == "left" else 1.0)
		check(still,model+": resting hands lower beside the body and release the keys")
	view.set_mode("diagnostics")
	var diagnostic: Dictionary = view.actor_state()
	check(not diagnostic.seated and diagnostic.mood == "inspecting" and diagnostic.targets.is_empty(),"diagnostics uses the standing inspection animation, not the chair rig")
	view.queue_free()
	await process_frame
	print("BRIDGE POSE RESULT: ",failures," failures")
	quit(0 if failures == 0 else 1)
