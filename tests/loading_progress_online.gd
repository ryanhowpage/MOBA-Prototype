extends Node
## Verify ordered load-state delivery over two independent ENet connections.
var peers: Array[DedicatedServer] = []
var endpoints: Array[ENetMultiplayerPeer] = []
var failures := 0

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 3000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return condition.call()

func peer(socket: ENetMultiplayerPeer) -> DedicatedServer:
	var root := Node.new()
	root.name = "Peer%d" % peers.size()
	add_child(root)
	var api := SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.multiplayer_peer = socket
	var net := DedicatedServer.new()
	net.name = "Net"
	net.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(net)
	peers.append(net)
	endpoints.append(socket)
	return net


func run() -> void:
	var port := 7787
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.get_slice("=", 1))
	var host_socket := ENetMultiplayerPeer.new()
	host_socket.set_bind_ip("127.0.0.1")
	if DedicatedServer.open_server(host_socket, port, 4) != OK:
		printerr("Could not bind loopback smoke port ", port)
		get_tree().quit(1)
		return
	var host := peer(host_socket)
	host.is_server = true
	host.world = Node3D.new()
	add_child(host.world)
	host.world.process_mode = Node.PROCESS_MODE_DISABLED
	host._load_round = 7
	host._load_left = 30.0
	for side in 4:
		var socket := ENetMultiplayerPeer.new()
		if DedicatedServer.open_client(socket, "127.0.0.1", port) != OK:
			get_tree().quit(1)
			return
		peer(socket)
	if await until(func(): return host.multiplayer.get_peers().size() == 4):
		await samples(host)
	else:
		check(false, "four loopback clients connect")
	for socket in endpoints:
		socket.close()
	get_tree().quit(int(failures != 0))

func samples(host: DedicatedServer) -> void:
	var first := peers[1]
	var second := peers[2]
	var first_id := first.multiplayer.get_unique_id()
	var second_id := second.multiplayer.get_unique_id()
	host._peers[first_id] = {"team":0,"seat":0,"loaded":false,"load_pct":0}
	host._peers[second_id] = {"team":1,"seat":0,"loaded":false,"load_pct":0}
	var spectator := peers[3]
	var spectator_id := spectator.multiplayer.get_unique_id()
	host.spectator_delay = 30.0
	host.phase = DedicatedServer.PHASE_MATCH
	host._spectators[spectator_id] = {"name":"Delayed"}
	host._welcome_spectator(spectator_id, true)
	check(await until(func(): return spectator.load_round == 7), "late spectator receives its welcome immediately")
	check(not spectator.load_holding, "delayed spectator starts watching without waiting for the load gate")
	for i in 2:
		host._welcome.rpc_id(peers[i+1].multiplayer.get_unique_id(), i+1, i, 7, true, host._seat_loads())
	check(await until(func(): return first.load_holding and second.load_holding), "both clients see the load gate")
	first.send_load_progress(39)
	first.send_load_progress(80)
	check(await until(func(): return host._peers[first_id].load_pct == 39), "sender throttles rapid progress")
	host._tick_load_gate(0.01)
	check(await until(func(): return second.seat_load_progress[0] == 39), "other player sees intermediate progress")
	host._flush_spec_queue(true)
	check(await until(func(): return spectator.seat_load_progress[0] == 39), "spectator receives the delayed progress snapshot")
	check(not spectator.load_holding, "queued progress never rearms the spectator load gate")
	first.rpc_load_progress.rpc_id(1, 7, 100)
	check(await until(func(): return host._peers[first_id].load_pct == 99), "unreliable progress reserves 100 for completion")
	first.send_loaded()
	check(await until(func(): return host._peers[first_id].loaded), "server receives reliable completion")
	host._next_load_update = 0
	host._tick_load_gate(0.01)
	check(await until(func(): return second.seat_load_progress[0] == 100), "remote player receives 100 before match start")
	check(second.load_holding and host.world.process_mode == Node.PROCESS_MODE_DISABLED, "world still waits for the second player")
	var states := []
	first.loading_changed.connect(func(): states.append([first.load_holding, first.seat_load_progress[host.seats_per_team()]]))
	second.send_loaded()
	check(await until(func(): return host._peers[second_id].loaded), "second completion received")
	host._tick_load_gate(0.01)
	check(await until(func(): return not first.load_holding and not second.load_holding), "both clients released")
	check(states == [[true,100],[false,100]], "final progress arrives before release")
	check(host.world.process_mode == Node.PROCESS_MODE_INHERIT, "server resumes world")
	var rejected: Array[String] = []
	first.rejected.connect(func(reason: String): rejected.append(reason))
	host._pending[first_id] = 0.0
	first.rpc_hello.rpc_id(1, DedicatedServer.PROTOCOL_VERSION - 1)
	check(await until(func(): return not rejected.is_empty()), "connected client receives version mismatch")
	check(await until(func(): return first_id not in host.multiplayer.get_peers()), "rejection disconnects the client")
	host._reject_version(first_id, 0)

	# The remaining clients exercise all three full-match refusals.
	var newcomer := peers[4]
	var newcomer_id := newcomer.multiplayer.get_unique_id()
	host._seats = [[first_id], [second_id]]
	host._pending[newcomer_id] = 0.0
	host._spectators.erase(spectator_id)
	host.max_spectators = 0
	host._pending[spectator_id] = 0.0
	var reasons := {}
	newcomer.rejected.connect(func(reason: String): reasons.player = reason)
	spectator.rejected.connect(func(reason: String): reasons.watcher = reason)
	second.rejected.connect(func(reason: String): reasons.assignment = reason)
	newcomer.rpc_hello.rpc_id(1, DedicatedServer.PROTOCOL_VERSION, "Newcomer")
	check(await until(func(): return newcomer_id not in host.multiplayer.get_peers()), "full match closes player connection")
	spectator.rpc_spectate.rpc_id(1, DedicatedServer.PROTOCOL_VERSION, "Watcher")
	check(await until(func(): return spectator_id not in host.multiplayer.get_peers()), "full match closes spectator connection")
	host._assign_champion(second_id)
	check(await until(func(): return host.multiplayer.get_peers().is_empty()), "full match closes refused connections")
	check(reasons.get("player") == "The match is full.", "full match explains player refusal")
	check(reasons.get("assignment") == "The match is full.", "missing champion explains refusal")
	check(reasons.get("watcher") == "No spectator slots left on this server.", "full spectator list explains refusal")
