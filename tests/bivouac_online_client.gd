extends Node
## Paired with bivouac_online_server.tscn -- --quick-draft --map=prime --port=N.
var net: DedicatedServer
var events: Array = []

func _ready() -> void:
	run.call_deferred()


func wait_for(check: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.05).timeout
	return check.call()


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	net = DedicatedServer.instance(get_tree())
	net.effects_received.connect(func(list): events.append_array(list))
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/bivouac.tres"
	add_child(pilot)
	var world: ClientWorld = load("res://net/client.tscn").instantiate()
	if net.start_client("127.0.0.1", port) != OK or not await wait_for(func(): return net.my_champ_id > 0, 80.0):
		printerr("FAIL server connection/draft")
		get_tree().quit(1)
		return
	add_child(world)
	if not await wait_for(func(): return world.player != null and world.player.ability_rank("R") == 3 and world.player.passive_active, 35.0):
		printerr("FAIL replicated passive / level")
		get_tree().quit(1)
		return
	print("PASS Pressurized reaches the real Bivouac puppet")
	net.send_cast("E", world.player.position + Vector3.RIGHT * 3.0)
	if not await wait_for(func(): return events.any(func(e): return e.get("e") == "cast" and e.get("st") == "bivouac:E" and is_equal_approx(e.get("dur", 0.0), 0.45) and is_equal_approx(e.get("r", 0.0), 2.0)), 4.0):
		printerr("FAIL replicated hop marker dimensions and time")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	print("PASS Bounce transmits the landing target, radius and air time")
	net.send_cast("R", world.player.position)
	var shells := func(): return world.get_children().filter(func(n): return n is ShelterDome)
	if not await wait_for(func(): return not shells.call().is_empty(), 5.0):
		printerr("FAIL dome puppet never spawned")
		get_tree().quit(1)
		return
	var shell: ShelterDome = shells.call()[0]
	if not shell.puppet or shell.max_hp < 1200.0 or not await wait_for(func(): return is_instance_valid(shell) and shell.hp < shell.max_hp, 4.0):
		printerr("FAIL replicated dome health")
		get_tree().quit(1)
		return
	print("PASS enemy damage updates the dome puppet's health")
	if not await wait_for(func(): return events.any(func(e): return e.get("e") == "shelter_end" and e.get("st") == "r_deflate"), 8.0):
		printerr("FAIL natural expiry cue")
		get_tree().quit(1)
		return
	print("PASS authoritative deflate event reaches the client")
	net.send_cast("R", world.player.position)
	if not await wait_for(func(): return events.any(func(e): return e.get("e") == "shelter_end" and e.get("st") == "r_pop" and e.get("sid", 0) > 0), 8.0):
		printerr("FAIL shell break cue with stable network ID")
		get_tree().quit(1)
		return
	print("PASS broken shell sends a pop cue with its own ID")
	get_tree().quit()
