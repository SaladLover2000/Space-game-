extends RefCounted
## Browser scheduling never calculates rewards. It wakes the same authoritative clock used on desktop.
var game: Node
var host: JavaScriptObject
var pulse_callback: JavaScriptObject
var last_checkpoint: int

func bind(owner: Node) -> void:
	if OS.has_feature("web"):
		host = JavaScriptBridge.get_interface("LittleOrbitWeb")
		game = owner

func available() -> bool:
	return host != null

func stored_save(previous: bool) -> String:
	return str(host.readSave(previous)) if available() else ""

func write_save(snapshot: String, previous: String) -> bool:
	return bool(host.writeSave(snapshot,previous)) if available() else false

func install() -> void:
	if not available():
		return
	last_checkpoint = Time.get_ticks_msec()
	pulse_callback = JavaScriptBridge.create_callback(pulse)
	game.changed.connect(publish)
	game.completed.connect(func(_credits: int, _xp: int): host.completed())
	publish()
	host.install(pulse_callback)

func pulse(args: Array) -> void:
	var now := Time.get_ticks_msec()
	game.advance(now)
	var checkpoint_due := now-last_checkpoint >= 10000
	if (checkpoint_due and not game.active.is_empty()) or args.has("pagehide"):
		last_checkpoint = now
		game.save_progress()
	publish()

func publish() -> void:
	if game.active.is_empty():
		host.update(0,"ready")
	else:
		var remaining: int = maxi(0,int(game.active.remaining_ms))
		host.update(remaining,"saving" if remaining == 0 else "paused" if game.active.paused else "running")
