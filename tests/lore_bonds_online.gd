extends Node
## Loopback ENet host and two clients on separate SceneMultiplayer roots.
## Exercise the real dedicated-server FX/private RPCs and client decoder without a draft.
const Held := preload("res://tests/held.gd")

var peers: Array[DedicatedServer] = []
var endpoints: Array[ENetMultiplayerPeer] = []
var worlds: Array[ClientWorld] = []
var players: Array[NetChampion] = []
var bars: Array[BondBar] = []
var callouts := [[], []]
var current_client := -1
var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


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


func on_effects(events: Array, side: int) -> void:
	current_client = side
	worlds[side]._on_effects(events)
	current_client = -1


func on_private(_tick, _rows, state: Dictionary, side: int) -> void:
	if state.has("bonds"):
		ClientWorld._set_bonds(players[side], state.bonds)
		bars[side].show_rows(players[side].bond_rows, {})


func on_callout(id: String, template: String, label: String, _u, _p) -> void:
	if current_client >= 0:
		callouts[current_client].append([id, template, label])


func run() -> void:
	var port := 7787
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.get_slice("=", 1))
	var host_socket := ENetMultiplayerPeer.new()
	host_socket.set_bind_ip("127.0.0.1")
	if DedicatedServer.open_server(host_socket, port, 2) != OK:
		printerr("Could not bind loopback smoke port ", port)
		get_tree().quit(1)
		return
	var host := peer(host_socket)
	Game.reset()
	Game.presentation = false
	Game.world = Node3D.new()
	add_child(Game.world)
	host.is_server = true
	host.world = Game.world
	Game.fx.connect(host._on_game_fx)
	Game.bond_callout.connect(on_callout)
	for side in 2:
		var socket := ENetMultiplayerPeer.new()
		if DedicatedServer.open_client(socket, "127.0.0.1", port) != OK:
			get_tree().quit(1)
			return
		var client := peer(socket)
		worlds.append(ClientWorld.new())
		players.append(NetChampion.new())
		bars.append(BondBar.new())
		add_child(bars[side])
		client.effects_received.connect(on_effects.bind(side))
		client.snapshot_received.connect(on_private.bind(side))
	var deadline := Time.get_ticks_msec() + 5000
	while host.multiplayer.get_peers().size() < 2 and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(host.multiplayer.get_peers().size() == 2, "two independent clients connected")
	if failures == 0:
		await samples(host)
	for side in worlds.size():
		worlds[side].free()
		players[side].free()
	for socket in endpoints:
		socket.close()
	print("Online bond failures: ", failures)
	get_tree().quit(int(failures != 0))


func samples(host: DedicatedServer) -> void:
	var tested := {}
	var wave_ids := ["everyone_out", "deep_bore", "doors_shut", "stowed_in_the_hold", "nobody_saw_her"]
	wave_ids.append_array(preload("res://tests/lore_bonds_t_smoke.gd").IDS)
	wave_ids = wave_ids.filter(func(id: String) -> bool: return not Held.bond_out(id))
	for s in Synergies.load_all():
		if s.bond_id.is_empty() or (tested.has(s.trigger) and s.bond_id not in wave_ids):
			continue
		tested[s.trigger] = true
		var crew := [s.champion_a, s.champion_b] if s.trigger != "squad" else [
				load("res://data/astronaut.tres"), load("res://data/rover.tres"), load("res://data/capcom.tres")]
		if s.trigger != "rival":
			crew.append(load("res://data/rime.tres"))
		var units := []
		for i in crew.size():
			var u := Champion.new()
			u.apply_data(crew[i], 1 if i == crew.size() - 1 else 0)
			Game.world.add_child(u)
			u.set_process(false)
			u.set_physics_process(false)
			u.set_meta("net_id", i + 10)
			units.append(u)
			for view in worlds:
				view._units[i + 10] = u
		var syn := Synergies.new()
		Game.world.add_child(syn)
		var entry := syn.find_bond(units[0], s.bond_id)
		check(not entry.is_empty(), s.trigger + " forms for the host roster")
		if entry.is_empty():
			return
		if s.trigger != "squad":
			syn.fire(entry, units[0], units[1])
		var effects := host._collect_effects()
		check(effects.any(func(e): return e.fx.get("bond") == s.bond_id and e.get("all", false)), s.trigger + " bypasses fog filtering")
		if s.trigger == "rescue":
			check_rescue_visibility(host, effects, units, s)
		for side in 2:
			var dest := endpoints[side + 1].get_unique_id()
			host._effects.rpc_id(dest, host._effects_for(dest, side, effects))
			var state := host._private_state(units[0] if side == 0 else units.back())
			state["_whole"] = true
			host._private_full.rpc_id(dest, state)
		var until := Time.get_ticks_msec() + 1500
		var expected := [s.bond_id, s.trigger, s.display_name + "!"]
		while Time.get_ticks_msec() < until and not (expected in callouts[0] and expected in callouts[1] and chip_matches(s.display_name)):
			await get_tree().process_frame
		check(expected in callouts[0] and expected in callouts[1], s.trigger + " reaches both teams with correct callout")
		wave_ids.erase(s.bond_id)
		check(chip_matches(s.display_name), s.trigger + " updates the bonded player's chip")
		Game.synergies = null
		syn.free()
		for u in units:
			u.free()
		for view in worlds:
			view._units.clear()
	check(wave_ids.is_empty(), "every newer bond in this build crossed the network")
	check(tested.size() == 8, "all eight templates crossed the network")


func check_rescue_visibility(host: DedicatedServer, effects: Array, units: Array, s: SynergyData) -> void:
	var e: Dictionary = effects.filter(func(entry): return entry.fx.get("bond") == s.bond_id)[0]
	var foe: Champion = units.back()
	foe.position = Vector3(99, 0, 99)
	var vision := Vision.new()
	Game.world.add_child(vision)
	Game.vision = vision
	vision.rebuild()
	var hidden: Dictionary = host._effects_for(97, foe.team, [e])[0]
	check(hidden.bond == s.bond_id and not hidden.has("x") and not hidden.has("z")
			and hidden.u == 0 and hidden.s == 0 and hidden.t == 0, "hidden rescue sends callout without coordinates or participant IDs")
	var spectator: Dictionary = host._effects_for(98, -1, [e])[0]
	check(spectator.has("x") and spectator.u != 0 and spectator.s != 0, "spectator retains full rescue data")
	foe.position = units[0].position
	units[1].position = Vector3(99, 0, 99)
	vision.rebuild()
	var partial: Dictionary = host._effects_for(97, foe.team, [e])[0]
	check(partial.u == spectator.u and partial.s == 0 and partial.has("x"), "partial sight only reveals visible participants")
	var ping_count := Pings.ensure().active.size()
	Game.player = foe
	var ev := FxDirector.decode(spectator, func(id): return worlds[0]._units.get(id))
	FxDirector.play(ev)
	check(Pings.ensure().active.size() == ping_count, "opponent receives no rescue ping even with a recognized partner")
	Game.player = units[0]
	FxDirector.play(ev)
	check(Pings.ensure().active.size() == ping_count + 1, "own team receives rescue ping")
	Game.player = null
	Game.vision = null
	vision.free()


func chip_matches(label: String) -> bool:
	for chip in bars[0]._chips:
		if chip.row[0] == label and chip.row[3] == 1:
			return true
	return false
