extends Node
## Short, optional feedback for committed actions. No hover, ticking, or idle rumble.
const PULSES := {
	"start": Vector3(0.18, 0.06, 0.065),
	"pause": Vector3(0.09, 0.04, 0.045),
	"resume": Vector3(0.15, 0.06, 0.060),
	"cancel": Vector3(0.10, 0.04, 0.055),
	"complete": Vector3(0.30, 0.17, 0.145),
	"repair": Vector3(0.40, 0.22, 0.185),
}
const NOTES := {
	"start": Vector2(430, 600), "pause": Vector2(480, 340),
	"resume": Vector2(350, 515), "cancel": Vector2(390, 280),
	"repair": Vector2(500, 760)
}
var player: AudioStreamPlayer
var clips: Dictionary = {}
var vibrating: Array[int] = []

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	for cue in NOTES:
		clips[cue] = make_clip(NOTES[cue],PULSES[cue].z)

func play(cue: String, rumble: bool, sounds: bool) -> void:
	if not PULSES.has(cue):
		return
	apply_settings(rumble,sounds)
	if rumble:
		var pulse: Vector3 = PULSES[cue]
		for id in connected_pads():
			pulse_pad(id,pulse)
			if id not in vibrating:
				vibrating.append(id)
	if cue == "complete":
		# The separate completion chime owns this moment; don't layer cues.
		player.stop()
	elif sounds and clips.has(cue):
		player.stream = clips[cue]
		player.play()

func apply_settings(rumble: bool, sounds: bool) -> void:
	if not rumble:
		stop_rumble()
	if not sounds and is_instance_valid(player):
		player.stop()

func connected_pads() -> Array[int]:
	return Input.get_connected_joypads()

func pulse_pad(id: int, pulse: Vector3) -> void:
	Input.start_joy_vibration(id,pulse.x,pulse.y,pulse.z)

func stop_pad(id: int) -> void:
	Input.stop_joy_vibration(id)

func stop_rumble() -> void:
	for id in vibrating:
		if id in connected_pads():
			stop_pad(id)
	vibrating.clear()

func _exit_tree() -> void:
	stop_rumble()

func make_clip(notes: Vector2, length: float) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var count := ceili(length*float(clip.mix_rate))
	var samples := PackedByteArray()
	samples.resize(count*2)
	for i in range(count):
		var t := float(i)/float(clip.mix_rate)
		var fade := minf(1.0,t/0.008)*pow(1.0-float(i)/float(count),2.0)
		var signal_value := 0.65*sin(TAU*notes.x*t)+0.35*sin(TAU*notes.y*t)
		samples.encode_s16(2*i,int(signal_value*fade*2700))
	clip.data = samples
	return clip
