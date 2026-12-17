extends Node3D
## Loopback ENet exercises the server's effects RPC and the remote ally's ClientWorld.
class Viewer extends ClientWorld:
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)

var failures := 0
var sockets: Array[ENetMultiplayerPeer] = []
var received_take := false
var view := Viewer.new()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func endpoint(socket: ENetMultiplayerPeer) -> DedicatedServer:
	var root := Node.new()
	root.name = "Endpoint%d" % sockets.size()
	add_child(root)
	var api := SceneMultiplayer.new()
	get_tree().set_multiplayer(api, root.get_path())
	api.multiplayer_peer = socket
	var net := DedicatedServer.new()
	net.name = "Net"
	net.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(net)
	sockets.append(socket)
	return net

func voyager(id: String, nid: int, x: float) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE)
	Game.world.add_child(c)
	c.position.x = x
	c.set_meta("net_id", nid)
	c.process_mode = Node.PROCESS_MODE_DISABLED
	return c

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var port := 7787
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.get_slice("=", 1))
	var server_socket := ENetMultiplayerPeer.new()
	server_socket.set_bind_ip("127.0.0.1")
	if DedicatedServer.open_server(server_socket, port, 1) != OK:
		get_tree().quit(1)
		return
	var host := endpoint(server_socket)
	host.is_server = true
	host.world = self
	var socket := ENetMultiplayerPeer.new()
	if DedicatedServer.open_client(socket, "127.0.0.1", port) != OK:
		get_tree().quit(1)
		return
	var client := endpoint(socket)
	add_child(view)
	client.effects_received.connect(func(events):
		view._on_effects(events)
		for ev in events:
			if ev.get("e") == "pickup" and ev.get("act") == "take" and ev.get("u") == 12:
				received_take = true)
	var until := Time.get_ticks_msec() + 4000
	while host.multiplayer.get_peers().is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	check(not host.multiplayer.get_peers().is_empty(), "remote ally connected")
	if failures == 0:
		var c := voyager("capcom", 11, 0)
		var ally := voyager("rover", 12, 5)
		host._units_by_id = {11: c, 12: ally}
		ally.hp = 40
		c.ranks.E = 1
		var puppet := NetChampion.new()
		puppet.apply_data(ally.data, ally.team)
		puppet.process_mode = Node.PROCESS_MODE_DISABLED
		view.add_child(puppet)
		puppet.position = ally.position
		view.player = puppet
		view._units = {12: puppet, 11: c}
		Game.fx.connect(host._on_game_fx)
		check(c.cast("E", ally.position), "host casts Homing Beacon")
		var k: Pickup = Pickup.owned_by(c)[0]
		k.set_process(false)
		host._new_effects.assign([c.supply_beacon, k])
		var dest := socket.get_unique_id()
		host._effects.rpc_id(dest, host._effects_for(dest, ally.team, host._collect_effects()))
		until = Time.get_ticks_msec() + 3000
		while not Pickup.live.has(-k.pid) and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		var copy = Pickup.live.get(-k.pid)
		check(is_instance_valid(copy) and copy.homing_target == puppet and view.get_children().any(func(n): return n is Construct and n.target == puppet), "remote ally sees their tag and incoming crate")
		var hidden_id := k.pid + 1000000
		view._on_effects([{"k":"pick", "id":hidden_id, "kind":k.kind, "team":ally.team,
			"delay":0.0, "dur":2.0, "x":0.0, "z":0.0, "fol":11}])
		var hidden_copy: Pickup = Pickup.live.get(-hidden_id)
		check(is_instance_valid(hidden_copy) and hidden_copy.homing_target == null, "crate ignores a follower hidden by fog")
		var pid := k.pid
		ally.position.x = 8
		puppet.position = ally.position
		k._process(0.76)
		check(k._taken and k.position == ally.position and ally.hp > 40, "host opens the crate and heals the remote ally")
		host._effects.rpc_id(dest, host._effects_for(dest, ally.team, host._collect_effects()))
		until = Time.get_ticks_msec() + 3000
		while (not received_take or Pickup.live.has(-pid)) and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		check(received_take and not Pickup.live.has(-pid), "recipient gets the authoritative take and removes their crate")
	for s in sockets:
		s.close()
	print("Online beacon failures: ", failures)
	get_tree().quit(int(failures > 0))
