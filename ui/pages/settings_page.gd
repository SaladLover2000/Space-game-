extends "res://ui/pages/page_base.gd"

func build() -> void:
	host.names_form(false)
	var calm := CheckButton.new()
	calm.text = "Calm, steady instrument lights"
	calm.button_pressed = Game.state.calm_lights
	calm.toggled.connect(func(value): host.apply_setting(calm,"calm_lights",value))
	host.content.add_child(calm)
	var sound := CheckButton.new()
	sound.text = "Play completion chime"
	sound.button_pressed = Game.state.sound
	sound.toggled.connect(func(enabled: bool): host.apply_setting(sound,"sound",enabled))
	host.content.add_child(sound)
	var action_sounds := CheckButton.new()
	action_sounds.text = "Soft sounds for timer actions and repairs"
	action_sounds.button_pressed = Game.state.action_sounds
	action_sounds.toggled.connect(func(enabled: bool): host.apply_setting(action_sounds,"action_sounds",enabled))
	host.content.add_child(action_sounds)
	var rumble := CheckButton.new()
	rumble.text = "Controller vibration"
	rumble.button_pressed = Game.state.controller_rumble
	rumble.toggled.connect(func(enabled: bool): host.apply_setting(rumble,"controller_rumble",enabled))
	host.content.add_child(rumble)
	host.paragraph("Vibration uses connected controllers that support rumble. Visual feedback works without sound or a controller.")
	host.paragraph("Saves are local and automatic. Closing pauses the saved session; reopening never grants time spent away. While running, minimizing keeps the timer counting.")
