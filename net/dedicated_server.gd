class_name DedicatedServer
extends Node
## Networking for online matches: an authoritative ENet server, plus the thin
## client side of the same protocol (Godot RPCs need the same node and the same
## RPC functions on both ends, so both live here).
##
## Server: started by net/server_main.gd. The server runs the whole simulation.
## Clients only send orders (rpc_move, rpc_attack, rpc_cast...), and the server
## checks each one and calls the matching Champion.order_* function, exactly as
## PlayerController and BotAI do offline. Every tick each client is sent only the
## units its team can see (Game.can_see), so fog of war can't be read off the wire.
## Empty champion slots are played by bots; a player who leaves is replaced by one.
##
## The node always lives at /root/DedicatedServer so RPC paths match on every
## machine, and it survives scene reloads between matches.
##
## Run a server from the project folder:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --team-size=2
## Options (all optional): --port=7777  --max-players=10  --team-size=N  --tick-rate=30

signal connected_to_server
signal welcomed(champ_id: int, team: int)
signal rejected(reason: String)
signal units_spawned(spawns: Array)
signal units_gone(ids: PackedInt32Array)
signal snapshot_received(tick: int, units: Array, me: Dictionary)
signal match_over(winner_team: int)
signal disconnected

## Bump whenever an RPC signature or the snapshot layout changes.
const PROTOCOL_VERSION := 1
const NODE_NAME := "DedicatedServer"
const DEFAULT_PORT := 7777
const HELLO_TIMEOUT := 5.0
## Orders a client may send per second (token bucket), and the burst it may save up.
const ORDER_RATE := 20.0
const ORDER_BURST := 30.0
const RESTART_DELAY := 10.0
const STATS_INTERVAL := 10.0
const MAX_ITEM_ID_LENGTH := 64

## Snapshot row layout: [net_id, x, z, facing, hp, max_hp, flags]
const FLAG_ALIVE := 1
const FLAG_WINDING_UP := 2
const FLAG_STUNNED := 4
const FLAG_SLOWED := 8
const FLAG_RECALLING := 16
const FLAG_DASHING := 32
const FLAG_TARGETABLE := 64

var is_server := false
var port := DEFAULT_PORT
var max_players := 10
var tick_rate := 30
## Champions per team, 0 = match_setup.tres default.
var team_size := 0

## Server state ----------------------------------------------------------
## The running match scene (net/server_main.gd), or null between matches.
var world = null
## peer id -> {champ, known: Dictionary, tokens: float, joined_at: float}
var _peers := {}
## peer ids that connected but haven't said hello yet -> seconds connected
var _pending := {}
var _units_by_id := {}
var _next_id := 1
var _tick := 0
var _stats_left := STATS_INTERVAL
var _restart_left := -1.0

## Client state ----------------------------------------------------------
var my_champ_id := 0
var my_team := -1


## Finds the shared node, creating it at /root/DedicatedServer if needed.
## Call it outside _ready (for example deferred): the root can't take new
## children while the first scene is still being added.
static func instance(tree: SceneTree) -> DedicatedServer:
	var existing := tree.root.get_node_or_null(NODE_NAME)
	if existing != null:
		return existing
	var node := DedicatedServer.new()
	node.name = NODE_NAME
	tree.root.add_child(node)
	return node


# ===================================================================== server

## Reads the command line and opens the ENet port. Returns OK or an error code.
func start_server() -> Error:
	_read_args()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, max_players)
	if err != OK:
		push_error("DedicatedServer: could not open UDP port %d (error %d)" % [port, err])
		return err
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	is_server = true
	Engine.physics_ticks_per_second = tick_rate
	# The simulation runs in _process, so cap frames to the tick rate. Without
	# this a headless server spins as fast as it can and uses a whole core.
	Engine.max_fps = tick_rate
	print("DedicatedServer: listening on UDP %d, up to %d players, %d ticks/s, protocol %d"
		% [port, max_players, tick_rate, PROTOCOL_VERSION])
	return OK


func _read_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var a: String = args[i]
		if not a.begins_with("--"):
			continue
		var key := a.substr(2)
		var value := ""
		if "=" in key:
			value = key.get_slice("=", 1)
			key = key.get_slice("=", 0)
		elif i + 1 < args.size() and not args[i + 1].begins_with("--"):
			value = args[i + 1]
		match key:
			"port":
				port = clampi(value.to_int(), 1, 65535)
			"max-players":
				max_players = clampi(value.to_int(), 1, 32)
			"team-size":
				team_size = clampi(value.to_int(), 0, 5)
			"tick-rate":
				tick_rate = clampi(value.to_int(), 10, 60)


## Called by server_main.gd once a match's units exist. Players already
## connected (from the last match) get a champion again.
func attach_world(w) -> void:
	world = w
	_units_by_id.clear()
	_restart_left = -1.0
	if not Game.match_ended.is_connected(_on_match_ended):
		Game.match_ended.connect(_on_match_ended)
	for peer_id in _peers.keys():
		var p: Dictionary = _peers[peer_id]
		p.champ = null
		p.known = {}
		_assign_champion(peer_id)


func _physics_process(delta: float) -> void:
	if not is_server:
		return
	_kick_silent_peers(delta)
	for peer_id in _peers:
		var p: Dictionary = _peers[peer_id]
		p.tokens = minf(ORDER_BURST, p.tokens + ORDER_RATE * delta)
	if _restart_left >= 0.0:
		_restart_left -= delta
		if _restart_left < 0.0:
			_restart_match()
		return
	if world == null or Game.world == null:
		return
	_tick += 1
	_assign_ids()
	for peer_id in _peers:
		_send_view(peer_id)
	_stats_left -= delta
	if _stats_left <= 0.0:
		_stats_left = STATS_INTERVAL
		_print_stats()


func _on_peer_connected(peer_id: int) -> void:
	_pending[peer_id] = 0.0
	print("DedicatedServer: peer %d connected, waiting for hello" % peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	_pending.erase(peer_id)
	if not _peers.has(peer_id):
		return
	var champ = _peers[peer_id].champ
	_peers.erase(peer_id)
	if champ != null and is_instance_valid(champ) and world != null:
		champ.stop()
		world.give_bot(champ)
	print("DedicatedServer: peer %d left; a bot takes over their champion" % peer_id)


func _kick_silent_peers(delta: float) -> void:
	for peer_id in _pending.keys():
		_pending[peer_id] += delta
		if _pending[peer_id] > HELLO_TIMEOUT:
			_pending.erase(peer_id)
			print("DedicatedServer: peer %d never said hello; dropping" % peer_id)
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)


## Gives `peer_id` a bot's champion on the team with fewer humans.
func _assign_champion(peer_id: int) -> void:
	if world == null:
		return
	var humans := [0, 0]
	var taken := {}
	for id in _peers:
		var c = _peers[id].champ
		if c != null and is_instance_valid(c):
			humans[c.team] += 1
			taken[c] = true
	var best = null
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_champion or taken.has(u):
			continue
		if best == null or humans[u.team] < humans[best.team]:
			best = u
	if best == null:
		_reject.rpc_id(peer_id, "The match is full.")
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		_peers.erase(peer_id)
		return
	world.take_bot(best)
	best.stop()
	_peers[peer_id].champ = best
	_assign_ids()
	_welcome.rpc_id(peer_id, best.get_meta("net_id"), best.team)
	print("DedicatedServer: peer %d plays %s (%s team)"
		% [peer_id, best.unit_name, "blue" if best.team == Game.TEAM_BLUE else "red"])


func _assign_ids() -> void:
	for id in _units_by_id.keys():
		if not is_instance_valid(_units_by_id[id]):
			_units_by_id.erase(id)
	for u in Game.units:
		if is_instance_valid(u) and not u.has_meta("net_id"):
			u.set_meta("net_id", _next_id)
			_units_by_id[_next_id] = u
			_next_id += 1


## Sends `peer_id` what its team can see: spawn and gone events (reliable),
## then the snapshot (unreliable, newest wins).
func _send_view(peer_id: int) -> void:
	var p: Dictionary = _peers[peer_id]
	var champ = p.champ
	if champ == null or not is_instance_valid(champ):
		return
	var team: int = champ.team
	var rows := []
	var now_known := {}
	var spawns := []
	for u in Game.units:
		if not is_instance_valid(u) or not u.has_meta("net_id"):
			continue
		if u.team != team and not (u.alive and Game.can_see(team, u)):
			continue
		var id: int = u.get_meta("net_id")
		now_known[id] = true
		if not p.known.has(id):
			spawns.append(_describe(u))
		rows.append([id, u.global_position.x, u.global_position.z, u.rotation.y,
			u.hp, u.max_hp, _flags(u)])
	var gone := PackedInt32Array()
	for id in p.known:
		if not now_known.has(id):
			gone.append(id)
	p.known = now_known
	if not spawns.is_empty():
		_spawn.rpc_id(peer_id, spawns)
	if not gone.is_empty():
		_gone.rpc_id(peer_id, gone)
	_snapshot.rpc_id(peer_id, _tick, rows, _private_state(champ))


## What a client needs to build a unit the first time it sees it.
func _describe(u) -> Dictionary:
	var d := {"id": u.get_meta("net_id"), "team": u.team, "name": u.unit_name, "kind": "unit"}
	if u is Champion:
		d.kind = "champion"
		d.data = u.data.resource_path if u.data != null else ""
	elif u is Minion:
		d.kind = "minion"
		d.minion = u.kind
	elif u is Tower:
		d.kind = "tower"
	elif u is CoreStructure:
		d.kind = "core"
	elif u is Ward:
		d.kind = "ward"
	return d


func _flags(u) -> int:
	var f := 0
	if u.alive:
		f |= FLAG_ALIVE
	if u.targetable:
		f |= FLAG_TARGETABLE
	if u.is_winding_up():
		f |= FLAG_WINDING_UP
	if u.is_stunned():
		f |= FLAG_STUNNED
	if u.is_slowed():
		f |= FLAG_SLOWED
	if u.is_champion:
		if u.is_recalling():
			f |= FLAG_RECALLING
		if u.dashing:
			f |= FLAG_DASHING
	return f


## Only the owning player sees their own gold, mana, cooldowns and items.
func _private_state(c) -> Dictionary:
	var items := []
	if c.inventory != null:
		for slot in Inventory.ITEM_SLOTS + 1:
			var it = c.inventory.get_slot(slot)
			items.append(it.id if it != null else "")
	return {
		"gold": c.gold, "level": c.level, "xp": c.xp, "mana": c.mana, "max_mana": c.max_mana,
		"cooldowns": c.cooldowns.duplicate(), "respawn_left": c.respawn_left,
		"kills": c.kills, "deaths": c.deaths, "cs": c.cs, "items": items,
		"ward_charges": c.inventory.ward_charges if c.inventory != null else 0,
	}


func _on_match_ended(winner_team: int) -> void:
	if not is_server:
		return
	print("DedicatedServer: %s team wins; next match in %d s"
		% ["Blue" if winner_team == Game.TEAM_BLUE else "Red", int(RESTART_DELAY)])
	_match_over.rpc(winner_team)
	_restart_left = RESTART_DELAY


func _restart_match() -> void:
	world = null
	for peer_id in _peers:
		_peers[peer_id].champ = null
		_peers[peer_id].known = {}
	get_tree().reload_current_scene()


func _print_stats() -> void:
	var line := "DedicatedServer: tick %d, %d players, %d units, %.0f fps" % [
		_tick, _peers.size(), Game.units.size(), Engine.get_frames_per_second()]
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null and enet.host != null:
		var sent := enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
		line += ", %.1f KB/s sent" % (sent / 1024.0 / STATS_INTERVAL)
	print(line)


# ---------------------------------------------------- orders (client -> server)
# Every order is checked here before it reaches the simulation. The sender can
# only ever command the champion the server gave them.

## The sender's champion if they may give an order now, else null.
func _order_champ():
	if not is_server:
		return null
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id) or _restart_left >= 0.0 or Game.game_over:
		return null
	var p: Dictionary = _peers[peer_id]
	if p.tokens < 1.0:
		return null
	p.tokens -= 1.0
	var c = p.champ
	if c == null or not is_instance_valid(c):
		return null
	return c


static func _ground(pos: Vector2) -> Vector3:
	return Game.clamp_to_map(Vector3(pos.x, 0.0, pos.y))


static func _ok_pos(pos: Vector2) -> bool:
	return pos.is_finite()


@rpc("any_peer", "call_remote", "reliable")
func rpc_hello(version: int) -> void:
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _pending.has(peer_id):
		return
	_pending.erase(peer_id)
	if version != PROTOCOL_VERSION:
		_reject.rpc_id(peer_id, "Version mismatch: server %d, client %d. Update the game." % [PROTOCOL_VERSION, version])
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	_peers[peer_id] = {"champ": null, "known": {}, "tokens": ORDER_BURST, "joined_at": Time.get_ticks_msec()}
	_assign_champion(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func rpc_move(pos: Vector2) -> void:
	var c = _order_champ()
	if c != null and _ok_pos(pos):
		c.order_move(_ground(pos))


@rpc("any_peer", "call_remote", "reliable")
func rpc_attack(target_id: int) -> void:
	var c = _order_champ()
	if c == null:
		return
	var t = _units_by_id.get(target_id)
	# Same rule as PlayerController: only enemies your team can see.
	if t == null or not is_instance_valid(t) or not t.alive or not t.targetable:
		return
	if t.team == c.team or not Game.can_see(c.team, t):
		return
	c.order_attack(t)


@rpc("any_peer", "call_remote", "reliable")
func rpc_stop() -> void:
	var c = _order_champ()
	if c != null:
		c.stop()


@rpc("any_peer", "call_remote", "reliable")
func rpc_cast(key: String, pos: Vector2) -> void:
	var c = _order_champ()
	if c != null and _ok_pos(pos) and c.abilities.has(key):
		c.cast(key, _ground(pos))


@rpc("any_peer", "call_remote", "reliable")
func rpc_place_ward(pos: Vector2) -> void:
	var c = _order_champ()
	if c != null and _ok_pos(pos):
		c.order_place_ward(_ground(pos))


@rpc("any_peer", "call_remote", "reliable")
func rpc_recall() -> void:
	var c = _order_champ()
	if c != null:
		c.start_recall()


@rpc("any_peer", "call_remote", "reliable")
func rpc_buy(item_id: String) -> void:
	var c = _order_champ()
	if c != null and item_id.length() <= MAX_ITEM_ID_LENGTH:
		c.order_buy(item_id)


@rpc("any_peer", "call_remote", "reliable")
func rpc_sell(slot: int) -> void:
	var c = _order_champ()
	if c != null and slot >= 0 and slot <= Inventory.WARD_SLOT:
		c.order_sell(slot)


@rpc("any_peer", "call_remote", "reliable")
func rpc_undo() -> void:
	var c = _order_champ()
	if c != null:
		c.order_undo()


# ===================================================================== client

## Connects to a server. Listen for `welcomed`, then `snapshot_received`.
func start_client(address: String, server_port := DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, server_port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
		multiplayer.server_disconnected.connect(_on_server_gone)
		multiplayer.connection_failed.connect(_on_server_gone)
	return OK


func _on_connected() -> void:
	connected_to_server.emit()
	rpc_hello.rpc_id(1, PROTOCOL_VERSION)


func _on_server_gone() -> void:
	my_champ_id = 0
	my_team = -1
	disconnected.emit()


## Order helpers for client code (PlayerController, shop panel). Positions
## are on the ground plane: x along the lane, y = world z.
func send_move(p: Vector3) -> void: rpc_move.rpc_id(1, Vector2(p.x, p.z))
func send_attack(target_id: int) -> void: rpc_attack.rpc_id(1, target_id)
func send_stop() -> void: rpc_stop.rpc_id(1)
func send_cast(key: String, p: Vector3) -> void: rpc_cast.rpc_id(1, key, Vector2(p.x, p.z))
func send_place_ward(p: Vector3) -> void: rpc_place_ward.rpc_id(1, Vector2(p.x, p.z))
func send_recall() -> void: rpc_recall.rpc_id(1)
func send_buy(item_id: String) -> void: rpc_buy.rpc_id(1, item_id)
func send_sell(slot: int) -> void: rpc_sell.rpc_id(1, slot)
func send_undo() -> void: rpc_undo.rpc_id(1)


# ------------------------------------------------- server -> client messages

@rpc("authority", "call_remote", "reliable")
func _welcome(champ_id: int, team: int) -> void:
	my_champ_id = champ_id
	my_team = team
	welcomed.emit(champ_id, team)


@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void:
	rejected.emit(reason)


@rpc("authority", "call_remote", "reliable")
func _spawn(spawns: Array) -> void:
	units_spawned.emit(spawns)


@rpc("authority", "call_remote", "reliable")
func _gone(ids: PackedInt32Array) -> void:
	units_gone.emit(ids)


## Rows may mention a unit whose spawn event hasn't arrived yet (different
## channels); skip those rows until it does.
@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(tick: int, rows: Array, me: Dictionary) -> void:
	snapshot_received.emit(tick, rows, me)


@rpc("authority", "call_remote", "reliable")
func _match_over(winner_team: int) -> void:
	match_over.emit(winner_team)
