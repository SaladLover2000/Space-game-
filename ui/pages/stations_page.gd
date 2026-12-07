extends "res://ui/pages/page_base.gd"

var checklist: Array[Label] = []
var request_button: Button

func build() -> void:
	host.station_signature = str(Game.station_contact().get("id",""))+str(Game.planet_contact().get("id",""))+Game.state.docked_station
	host.paragraph("PASSING STATIONS / Ship level %d" % Game.ship_level())
	var contact: Dictionary = Game.station_contact()
	var planet: Dictionary = Game.planet_contact()
	if Game.state.docked_station.is_empty() and not planet.is_empty():
		host.button(host.content,planet.name+" / Planetary port / %d credits / Level %d" % [planet.price,planet.level],func(): host.show_page("planet"))
	host.paragraph("Docked at "+Game.docked_port_name() if not Game.state.docked_station.is_empty() else "No station in range yet." if contact.is_empty() else contact.name+" / Docking %d credits / Level %d" % [contact.price,contact.level])
	if Game.state.docked_station.is_empty():
		host.content.add_child(host.label("DOCKING CHECKLIST", 17))
		for requirement in Game.docking_readiness():
			var row: Label = host.label("", 17)
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			host.content.add_child(row)
			checklist.append(row)
		request_button = host.button(host.content,"Request docking / %d credits" % Game.port_rules("station").price,func(): host.notice = Game.dock_station().message; host.show_page("stations"))
		refresh_state()
	else:
		host.button(host.content,"Visit robot services",func(): host.show_page("robot"))
		host.button(host.content,"Visit engine services",func(): host.show_page("engine_bay"))
		host.button(host.content,"Undock and continue",host.depart_station)
	host.button(host.content,"Return to ship",host.return_to_ship)
	var artwork := MarginContainer.new()
	artwork.clip_contents = true
	host.content.add_child(artwork)
	artwork.add_child(preload("res://ui/station_view.gd").new())

func refresh_state() -> void:
	if not is_instance_valid(request_button): return
	var requirements: Array[Dictionary] = Game.docking_readiness()
	for index in range(checklist.size()):
		var requirement: Dictionary = requirements[index]
		checklist[index].text = ("Ready: " if requirement.ready else "Needed: ") + requirement.detail
		checklist[index].modulate = Color("9fe2d5") if requirement.ready else Color("edd4a7")
	request_button.disabled = not Game.state.docked_station.is_empty()
	for requirement in requirements:
		if not requirement.ready: request_button.disabled = true
