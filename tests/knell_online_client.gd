extends Node
## Paired with knell_online_server.tscn -- --quick-draft --map=prime --port=N.
## A real client draws Toll's ring and the Candle, hears the bell, sees the
## light a fallen ally leaves and calls that ally back.

var net: DedicatedServer
var events: Array = []
var heard: Array = []


func _ready() -> void:
	run.call_deferred()


func wait_for(check: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.03).timeout
	return check.call()


## Waits for `check`; without it the test ends here.
func need(check: Callable, seconds: float, what: String) -> bool:
	var ok := await wait_for(check, seconds)
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		get_tree().quit(1)
	return ok


func zone(kind: Variant) -> KitZone:
	for z in KitZone.active:
		if is_instance_valid(z) and is_instance_of(z, kind):
			return z
	return null


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(func(s: String) -> void: heard.append(s))
	net = DedicatedServer.instance(get_tree())
	net.effects_received.connect(func(list): events.append_array(list))
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/knell.tres"
	add_child(pilot)
	var world: ClientWorld = load("res://net/client.tscn").instantiate()
	if net.start_client("127.0.0.1", port) != OK or not await need(func(): return net.my_champ_id > 0, 80.0, "she is drafted and joins the match"):
		get_tree().quit(1)
		return
	add_child(world)
	if not await need(func(): return world.player != null and world.player.ability_rank("R") == 3, 35.0, "her ranks arrive"):
		return
	var me = world.player
	check_kit(me)
	await get_tree().create_timer(0.5).timeout
	net.send_cast("W", me.position + Vector3(2, 0, 0))
	if not await need(func(): return Game.units.any(func(u): return u is KnellKit.Candle and u.puppet), 5.0, "the Candle stands on the client"):
		return
	net.send_cast("Q", me.position)
	if not await need(func(): return zone(KnellKit.Ring) != null and zone(KnellKit.Ring).visual_only, 4.0, "Toll's ring spreads on the client"):
		return
	if not await need(func(): return zone(KnellKit.Light) != null, 6.0, "a fallen ally leaves a light on the client"):
		return
	var fallen: Champion = zone(KnellKit.Light).fallen
	if not await need(func(): return fallen != null and not fallen.alive, 2.0, "the light knows who fell"):
		return
	net.send_cast("R", zone(KnellKit.Light).global_position)
	if not await need(func(): return me.kit != null and me.kit.is_ringing(), 4.0, "she rings on the client"):
		return
	if not await need(func(): return fallen.alive, 6.0, "her ally stands up on the client"):
		return
	await get_tree().create_timer(0.5).timeout
	if not await need(func(): return not me.kit.is_ringing() and zone(KnellKit.Light) == null, 2.0, "the ringing and the light end"):
		return
	for s in ["knell_q", "knell_w", "knell_r", "knell_stroke1", "knell_stroke2", "knell_stroke3", "knell_stroke4", "knell_stroke5"]:
		if not await need(func(): return heard.has("champions/" + s), 0.1, "the client hears " + s):
			return
	get_tree().quit()


func check_kit(me) -> void:
	print("PASS her kit runs on the client" if me.kit is KnellKit else "FAIL her kit runs on the client")
