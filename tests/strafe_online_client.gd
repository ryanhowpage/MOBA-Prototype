extends Node
## Run with strafe_online_server.tscn -- --quick-draft --map=prime --port=N.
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
	pilot.champion = "res://data/strafe.tres"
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
	while (world.player == null or world.player.strafe_tally != 3 or world.player.strafe_next_gun != "L") and frames < 150:
		await get_tree().create_timer(0.2).timeout
		frames += 1
	var c := world.player
	if c == null or c.strafe_tally != 3 or c.strafe_next_gun != "L":
		printerr("Tally or next gun did not reach the puppet")
		get_tree().quit(1)
		return
	print("PASS server assist and first shot sync Tally 3 and next gun L")
	net.send_cast("Q", c.global_position + Vector3.RIGHT * 2.0)
	frames = 0
	while c.strafe_reload_until <= Game.match_time and frames < 20:
		await get_tree().create_timer(0.1).timeout
		frames += 1
	var ready := StrafeKit.next_gun(c) == "both"
	print("PASS client shows both guns after server reload" if ready else "FAIL client reload")
	get_tree().quit(0 if ready else 1)
