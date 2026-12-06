extends Node
## Run with vela_online_server.tscn -- --quick-draft --map=prime --port=N.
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
	pilot.champion = "res://data/vela.tres"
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
	while (world.player == null or not world.player.vela_sail_ready or world.player.vela_solar_stacks != 2) and frames < 150:
		await get_tree().create_timer(0.2).timeout
		frames += 1
	var c := world.player
	var ok: bool = c != null and c.vela_sail_ready and c.vela_solar_stacks == 2 and VelaKit.solar_on(c)
	print("PASS client sees Full Sail, Solar Sail and 2 stacks" if ok else "FAIL Vela private state did not reach the client")
	if ok:
		var reach := VelaKit.reach_bonus(c)
		ok = is_equal_approx(reach, 2.5)
		print(("PASS" if ok else "FAIL") + " client reach bonus is Full Sail + Solar Sail (%.1f m)" % reach)
	get_tree().quit(0 if ok else 1)
