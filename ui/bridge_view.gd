extends Control
const BACKPLATE = preload("res://assets/art/immersive-cockpit-v1.png")
const DAMAGED = preload("res://assets/art/immersive-cockpit-damaged-v2.png")
const RobotArt = preload("res://assets/robot_art.gd")
var space := preload("res://assets/space_backdrop.gd").new()
var art := RobotArt.new()
var clock: float = 0.0
var mode: String = "navigation"
var actor_present: bool = true
var thought: PanelContainer
# Calibrated to the chair silhouette on the original bridge backplates.
const CHAIR_MASK := [
	Vector2(0.304,0.791), Vector2(0.319,0.749), Vector2(0.330,0.723),
	Vector2(0.339,0.673), Vector2(0.358,0.650), Vector2(0.446,0.650),
	Vector2(0.463,0.675), Vector2(0.479,0.726), Vector2(0.502,0.729),
	Vector2(0.512,0.793), Vector2(0.495,0.842), Vector2(0.454,0.869),
	Vector2(0.438,0.940), Vector2(0.363,0.940), Vector2(0.339,0.869),
	Vector2(0.311,0.850)
]

func _ready() -> void:
	thought = preload("res://ui/robot_thought.gd").new()
	thought.room = "cockpit"
	add_child(thought)
	custom_minimum_size = Vector2(620,500)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	clock += delta
	if thought != null:
		thought.follow(actor_state().feet-Vector2(0,size.y*0.48),size,clock)
		thought.visible = thought.visible and actor_present
	queue_redraw()

func set_mode(value: String) -> void:
	if value in ["diagnostics","navigation","rest"]:
		mode = value

func work_state() -> String:
	if not actor_present: return "The robot is waiting at a closed hatch. Open connecting hatches to let him enter."
	if mode == "rest": return "Taking a quiet moment at the window."
	if mode == "navigation":
		return "Navigation rebuild installed. Plotting a safe course." if "navigation_patch" in Game.state.research else "Legacy navigation: tracing faults and preparing a software rebuild."
	return art.work_action(clock).description + ": checking circuits and testing the console."

func _draw() -> void:
	draw_texture_rect(background_texture(),Rect2(Vector2.ZERO,size),false)
	draw_window_space()
	var actor := actor_state()
	if actor.seated:
		draw_keyboard(actor)
	var screen := Rect2(size*Vector2(0.435,0.515),size*Vector2(0.14,0.075))
	var online: bool = "navigation_patch" in Game.state.research
	draw_rect(screen,Color("07131c"))
	var caption: String = "DRIFTING / NAV OFFLINE" if not online else "COURSE HOLD / "+Game.state.flight_mode.to_upper()
	draw_string(ThemeDB.fallback_font,screen.position+Vector2(3,screen.size.y*0.30),caption,HORIZONTAL_ALIGNMENT_LEFT,screen.size.x-6,maxi(7,int(size.y/65)),Color("ea7968" if not online else "78cabc"))
	for i in range(4):
		var width := screen.size.x*(0.2+fposmod(i*0.17+floorf(clock*2)*0.03,0.70))
		draw_rect(Rect2(screen.position+Vector2(3,screen.size.y*(0.45+i*0.12)),Vector2(width,1)),Color("b18165" if not online else "78b7ab"))
	if not actor_present: return
	draw_set_transform(actor.feet,0,Vector2.ONE*actor.scale)
	art.draw(self,Vector2.ZERO,clock,actor.mood,false,Game.state.equipped,actor.seated,actor.angle,actor.targets)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if actor.seated:
		var outline := PackedVector2Array()
		for uv in CHAIR_MASK:
			outline.append(uv*size)
		draw_polygon(outline,PackedColorArray([Color.WHITE]),PackedVector2Array(CHAIR_MASK),background_texture())

func background_texture() -> Texture2D:
	return BACKPLATE if "cockpit" in Game.state.owned else DAMAGED

func actor_state() -> Dictionary:
	var seated := mode in ["navigation","rest"]
	if not seated:
		return {"feet":size*Vector2(0.70,0.96),"scale":size.y/60.0,"seated":false,"angle":1,"mood":"inspecting","targets":{}}
	var outfit: Dictionary = Game.state.equipped
	var torso := art.part_size(art.resolve("robot_shell",outfit),"source",2)
	var legs := art.part_size(art.resolve("robot_legs",outfit),"left",2)
	# Keep the hip on the seat when the player fits a taller chassis or legs.
	var scale := size.y/60.0*14.0/torso.y
	var origin := Vector2(size.x*0.405,size.y*(0.96-11.0/60.0)+legs.y*scale)
	var controls := seated_controls(outfit,clock)
	return {"feet":origin,"scale":scale,"seated":true,"angle":2,"mood":"idle" if mode == "rest" else "typing","targets":controls.targets,"keys":controls.keys,"deck":controls.deck}

func seated_controls(outfit: Dictionary, time: float) -> Dictionary:
	var torso := art.part_size(art.resolve("robot_shell",outfit),"source",2)
	var legs := art.part_size(art.resolve("robot_legs",outfit),"left",2)
	var arms_id := art.resolve("robot_arms",outfit)
	var shoulder_y := -legs.y-torso.y+2.5
	var key_y := shoulder_y+1.6
	var reach_x := 0.0
	var targets := {"hand_angles": {}}
	var keys := {}
	for side in ["left","right"]:
		var side_sign := -1.0 if side == "left" else 1.0
		var arm := art.part_size(arms_id,side,2)
		var shoulder_x := torso.x*0.5-1.5+arm.x*0.5
		var key_x := side_sign*(shoulder_x+0.9)
		var phase := TAU*time*1.8+(PI if side == "right" else 0.0)
		var tap := pow(maxf(0.0,sin(phase)),5.0)
		var hand_angle := PI+side_sign*0.15
		var fingertip := Vector2(key_x+sin(phase*0.5)*0.40,key_y-0.48*(1.0-tap))
		keys[side] = {"center":Vector2(key_x,key_y),"active":mode == "navigation" and tap > 0.55}
		if mode == "navigation":
			targets[side] = fingertip-Vector2.DOWN.rotated(hand_angle)*(arm.y*0.20)
			targets.hand_angles[side] = hand_angle
		else:
			targets[side] = Vector2(side_sign*(shoulder_x+0.22),shoulder_y+arm.y*0.70)
			targets.hand_angles[side] = side_sign*0.055
		reach_x = maxf(reach_x,absf(key_x))
	return {"targets":targets,"keys":keys,"deck":Rect2(-reach_x-4.7,key_y-2.2,(reach_x+4.7)*2.0,4.5)}

func window_scene(time: float) -> Dictionary:
	var corners := PackedVector2Array([size*Vector2(0.10,0.15),size*Vector2(0.88,0.15),size*Vector2(0.92,0.45),size*Vector2(0.08,0.45)])
	var stars: Array = []
	for i in range(90):
		var point := size*Vector2(0.08+fposmod(i*0.041+time*0.0006,0.84),0.16+fposmod(i*0.061,0.27))
		if Geometry2D.is_point_in_polygon(point,corners): stars.append(point.floor())
	var planets: Array = []
	for i in range(2):
		var phase := fposmod(time*0.65+i*170+85,360.0)
		var radius := size.y*(0.065 if i == 0 else 0.035)
		var center := size*Vector2(0.10+phase/360*0.78,0.29+i*0.075)
		var rect := Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2)
		var shape := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
		for clipped in Geometry2D.intersect_polygons(shape,corners):
			var uv := PackedVector2Array()
			for point in clipped: uv.append((point-rect.position)/rect.size)
			planets.append({"index":i,"polygon":clipped,"uv":uv,"rect":rect})
	return {"corners":corners,"stars":stars,"planets":planets}

func draw_window_space() -> void:
	var scene := window_scene(Game.state.cruise_seconds)
	var uv := PackedVector2Array([Vector2.ZERO,Vector2(1,0),Vector2.ONE,Vector2(0,1)])
	draw_polygon(scene.corners,PackedColorArray([Color.WHITE]),uv,space.nebula)
	for point in scene.stars: draw_rect(Rect2(point,Vector2.ONE*maxf(1,floorf(size.y/300))),Color("9baec0"))
	for planet in scene.planets: draw_polygon(planet.polygon,PackedColorArray([Color.WHITE]),planet.uv,space.planets[planet.index])

func draw_keyboard(actor: Dictionary) -> void:
	# Same world-space control deck drives the pixels and finger contacts.
	draw_set_transform(actor.feet,0,Vector2.ONE*actor.scale)
	for side in ["left","right"]:
		var bank: Dictionary = actor.keys[side]
		var center: Vector2 = bank.center
		var plate := Rect2(center-Vector2(3.5,1.8),Vector2(7.0,3.9))
		draw_rect(plate.grow(0.28),Color("15181b"))
		draw_rect(plate,Color("26282a"))
		draw_rect(plate,Color("786347"),false,0.15)
		draw_line(plate.position+Vector2(0,plate.size.y),plate.end,Color("967446"),0.19)
		for offset in [Vector2(-3.14,-1.37),Vector2(3.14,1.6)]:
			draw_rect(Rect2(center+offset,Vector2.ONE*0.23),Color("a78a61"))
		for row in range(2):
			for column in range(4):
				var pos: Vector2 = bank.center+Vector2((column-1.5)*1.45,(row-0.5)*1.4)
				var cap := Rect2(pos-Vector2(0.64,0.52),Vector2(1.28,1.04))
				var active: bool = bank.active and row == 0 and column in [1,2]
				draw_rect(cap,Color("3d3833") if (row+column)%3 == 0 else Color("4e4f4b"))
				draw_line(cap.position,cap.position+Vector2(cap.size.x,0),Color("e9a750" if active else "938267"),0.15)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
