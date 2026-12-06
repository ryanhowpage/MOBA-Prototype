extends Node
## Run with roche_online_server.tscn -- --quick-draft --map=prime --port=N.
var net: DedicatedServer

func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/roche.tres"
	add_child(pilot)
	var world: ClientWorld = load("res://net/client.tscn").instantiate()
	if net.start_client("127.0.0.1", port) != OK:
		get_tree().quit(1)
		return
	var frames := 0
	while net.my_champ_id <= 0 and frames < 400:
		await get_tree().create_timer(0.2).timeout
		frames += 1
	if net.my_champ_id <= 0:
		printerr("No draft assignment")
		get_tree().quit(1)
		return
	add_child(world)
	frames = 0
	while (world.player == null or world.player.roche_bank < 119.0) and frames < 150:
		await get_tree().create_timer(0.2).timeout
		frames += 1
	var ok: bool = world.player != null and is_equal_approx(world.player.roche_bank, 120.0)
	print("PASS client sees the Tidal Mass bank (120)" if ok else "FAIL Tidal Mass did not reach the client")
	get_tree().quit(0 if ok else 1)
