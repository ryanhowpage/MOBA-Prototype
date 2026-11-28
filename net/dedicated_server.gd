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
## Joining: the client says hello, the server answers with the lobby (team
## size, champions per team), the client picks a champion and the server gives
## it the bot slot on the team with fewer players, swapping that bot's champion
## for the pick. Then it sends `_welcome` and the snapshots start.
##
## Client: net/client_world.gd draws what the server sends. This node keeps the
## last lobby, roster and every unit description it was sent, so a scene that
## starts late (or reloads between matches) can catch up.
##
## The node always lives at /root/DedicatedServer so RPC paths match on every
## machine, and it survives scene reloads between matches.
##
## Run a server from the project folder:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --team-size=2
## or from an exported game:  MOBA.exe --headless -- --server --port=7777
## Options (all optional): --port=7777  --max-players=10  --team-size=N  --tick-rate=30

signal connected_to_server
signal lobby_received(info: Dictionary)
signal welcomed(champ_id: int, team: int)
signal rejected(reason: String)
signal units_spawned(spawns: Array)
signal units_gone(ids: PackedInt32Array)
signal snapshot_received(tick: int, units: Array, me: Dictionary)
signal roster_received(rows: Array)
signal effects_received(effects: Array)
signal unit_died(victim_id: int, killer_id: int)
## 5v5 map objects that aren't units: tower ruins and the salvage drop.
signal props_received(props: Dictionary)
## A line for the HUD feed (team system events, or why G did nothing).
signal notice_received(text: String, color: Color)
signal match_over(winner_team: int)
signal disconnected

## Bump whenever an RPC signature or the snapshot layout changes.
const PROTOCOL_VERSION := 2
const NODE_NAME := "DedicatedServer"
const DEFAULT_PORT := 7777
const HELLO_TIMEOUT := 5.0
## Orders a client may send per second (token bucket), and the burst it may save up.
const ORDER_RATE := 20.0
const ORDER_BURST := 30.0
const RESTART_DELAY := 10.0
const STATS_INTERVAL := 10.0
## Seconds between roster updates (every champion's level, score and items).
const ROSTER_INTERVAL := 1.0
const MAX_ITEM_ID_LENGTH := 64
const CHAMPION_DIR := "res://data/"

## Snapshot row layout: [net_id, x, z, facing, hp, max_hp, flags, shield, level],
## sent as ROW_SIZE floats per unit in a PackedFloat32Array (much smaller on
## the wire than nested arrays), at most ROWS_PER_PACKET units per message so
## every message fits in one UDP packet. Clients get them back as arrays
## through `snapshot_received`.
const ROW_SIZE := 9
const ROWS_PER_PACKET := 24
## Private state (gold, cooldowns...) goes out every this many ticks.
const PRIVATE_EVERY := 3
## Rows that haven't changed are skipped, but every unit is sent at least
## this often (ticks), in case an unreliable packet was lost.
const FULL_EVERY := 15
const FLAG_ALIVE := 1
const FLAG_WINDING_UP := 2
const FLAG_STUNNED := 4
const FLAG_SLOWED := 8
const FLAG_RECALLING := 16
const FLAG_DASHING := 32
const FLAG_TARGETABLE := 64
const FLAG_SILENCED := 128

var is_server := false
var port := DEFAULT_PORT
var max_players := 10
var tick_rate := 30
## Champions per team, 0 = match_setup.tres default.
var team_size := 0

## Server state ----------------------------------------------------------
## The running match scene (net/server_main.gd), or null between matches.
var world = null
## peer id -> {champ, pick: ChampionData, known: Dictionary, last: Dictionary
## (net id -> last row sent), tokens: float, joined_at: float}
## champ is null while the player is still choosing a champion.
var _peers := {}
## peer ids that connected but haven't said hello yet -> seconds connected
var _pending := {}
var _units_by_id := {}
var _next_id := 1
var _tick := 0
var _stats_left := STATS_INTERVAL
var _roster_left := 0.0
var _restart_left := -1.0
## Effect nodes (shots, zones) added to the world since the last tick.
var _new_effects: Array = []

## Client state ----------------------------------------------------------
var my_champ_id := 0
var my_team := -1
var lobby := {}
## net id -> spawn description, for every unit the server has told us about
## and not yet taken away.
var known_units := {}
var last_roster: Array = []
var winner_team := -1
## Process id of the server this game started for "Host game", or 0.
var hosted_pid := 0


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


## True when this game is connected (or connecting) to a server as a client.
func is_client() -> bool:
	return not is_server and multiplayer.multiplayer_peer != null \
		and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer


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
## connected (from the last match) get their champion again.
func attach_world(w) -> void:
	world = w
	_units_by_id.clear()
	_new_effects.clear()
	_restart_left = -1.0
	_roster_left = 0.0
	if not Game.match_ended.is_connected(_on_match_ended):
		Game.match_ended.connect(_on_match_ended)
	if not Game.unit_died.is_connected(_on_unit_died):
		Game.unit_died.connect(_on_unit_died)
	w.child_entered_tree.connect(_on_world_child)
	var ts = Game.team_systems
	if ts != null:
		ts.drones_spawned.connect(func(_n): _notice_all("Salvage drones have spawned in the river", ThreeLaneMap.PIT_GLOW))
		ts.drones_taken.connect(func(t, n): _notice_all("%s took the salvage (%d / %d)" % [
			"Blue" if t == Game.TEAM_BLUE else "Red", n, Game.rules.packs_to_unlock], Game.team_color(t)))
		ts.pool_items_unlocked.connect(func(t): _notice_all("%s can now buy items with pool gold"
			% ("Blue" if t == Game.TEAM_BLUE else "Red"), Game.team_color(t)))
	for peer_id in _peers.keys():
		var p: Dictionary = _peers[peer_id]
		p.champ = null
		p.known = {}
		p.last = {}
		if p.pick != null:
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
	var effects := _collect_effects()
	_roster_left -= delta
	var roster := []
	if _roster_left <= 0.0:
		_roster_left = ROSTER_INTERVAL
		roster = _roster_rows()
	var props := _props_state() if not roster.is_empty() else {}
	for peer_id in _peers:
		_send_view(peer_id, effects)
		if not roster.is_empty() and _peers[peer_id].champ != null:
			_roster.rpc_id(peer_id, roster)
			if not props.is_empty():
				_props.rpc_id(peer_id, props)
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


## What a joining player needs to choose a champion.
func _lobby_info() -> Dictionary:
	var counts := [0, 0]
	var humans := [0, 0]
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			counts[u.team] += 1
	for id in _peers:
		var c = _peers[id].champ
		if c != null and is_instance_valid(c):
			humans[c.team] += 1
	return {"team_size": maxi(counts[0], counts[1]), "humans": humans,
		"in_match": world != null and not Game.game_over}


## Gives `peer_id` a bot's slot on the team with fewer humans, playing the
## champion they picked.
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
	var pick: ChampionData = _peers[peer_id].pick
	var champ = best
	if pick != null and (best.data == null or best.data.resource_path != pick.resource_path):
		champ = world.replace_champion(best, pick)
	world.take_bot(champ)
	champ.stop()
	_peers[peer_id].champ = champ
	_assign_ids()
	_welcome.rpc_id(peer_id, champ.get_meta("net_id"), champ.team)
	_roster_left = 0.0  # so the newcomer gets the scoreboard on the next tick
	print("DedicatedServer: peer %d plays %s (%s team)"
		% [peer_id, champ.unit_name, "blue" if champ.team == Game.TEAM_BLUE else "red"])


func _assign_ids() -> void:
	for id in _units_by_id.keys():
		if not is_instance_valid(_units_by_id[id]):
			_units_by_id.erase(id)
	for u in Game.units:
		if is_instance_valid(u) and not u.has_meta("net_id"):
			u.set_meta("net_id", _next_id)
			_units_by_id[_next_id] = u
			_next_id += 1


func _id_of(u) -> int:
	if u == null or not is_instance_valid(u) or not u.has_meta("net_id"):
		return 0
	return u.get_meta("net_id")


## Sends `peer_id` what its team can see: spawn and gone events (reliable),
## the effects that started where it can see, then the snapshot (unreliable,
## newest wins).
func _send_view(peer_id: int, effects: Array) -> void:
	var p: Dictionary = _peers[peer_id]
	var champ = p.champ
	if champ == null or not is_instance_valid(champ):
		return
	var team: int = champ.team
	var rows := PackedFloat32Array()
	var full := _tick % FULL_EVERY == 0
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
		var row := PackedFloat32Array([id, u.global_position.x, u.global_position.z, u.rotation.y,
			u.hp, u.max_hp, _flags(u), u.shield, u.level if u.is_champion else 0])
		if full or p.last.get(id) != row:
			rows.append_array(row)
			p.last[id] = row
	var gone := PackedInt32Array()
	for id in p.known:
		if not now_known.has(id):
			gone.append(id)
			p.last.erase(id)
	p.known = now_known
	if not spawns.is_empty():
		_spawn.rpc_id(peer_id, spawns)
	if not gone.is_empty():
		_gone.rpc_id(peer_id, gone)
	var seen_fx := []
	for e in effects:
		if e.team == team or _point_seen(team, Vector3(e.x, 0.0, e.z)):
			seen_fx.append(e.fx)
	if not seen_fx.is_empty():
		_effects.rpc_id(peer_id, seen_fx)
	var chunk := ROW_SIZE * ROWS_PER_PACKET
	for start in range(0, maxi(rows.size(), 1), chunk):
		_snapshot.rpc_id(peer_id, _tick, rows.slice(start, start + chunk))
	if _tick % PRIVATE_EVERY == 0:
		_private.rpc_id(peer_id, _private_state(champ))


## True if any of `team`'s sight sources reaches `pos`.
func _point_seen(team: int, pos: Vector3) -> bool:
	if Game.vision == null:
		return true
	for s in Game.vision.sight_sources(team):
		if Game.flat_dist(s.global_position, pos) <= s.sight_radius:
			return true
	return false


## What a client needs to build a unit the first time it sees it.
func _describe(u) -> Dictionary:
	var d := {"id": u.get_meta("net_id"), "team": u.team, "name": u.unit_name, "kind": "unit",
		"x": u.global_position.x, "z": u.global_position.z}
	if u is Champion:
		d.kind = "champion"
		d.data = u.data.resource_path if u.data != null else ""
		d.spawn = Vector2(u.spawn_point.x, u.spawn_point.z)
	elif u is Minion:
		d.kind = "minion"
		d.minion = u.kind
	elif u is Tower:
		d.kind = "tower"
	elif u is CoreStructure:
		d.kind = "core"
	elif u is SalvageDrone:
		d.kind = "drone"
	elif u is Monster:
		d.kind = "monster"
		d.radius = u.radius
		d.max_hp = u.max_hp
	elif u is LaneGate:
		d.kind = "gate"
		d.max_hp = u.max_hp
	elif u is Ward:
		d.kind = "ward"
		d.life = u.life
		d.max_life = u.max_life
		d.sight = u.sight_radius
	else:
		d.radius = u.radius
		d.max_hp = u.max_hp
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
	if u.is_silenced():
		f |= FLAG_SILENCED
	if u.is_champion:
		if u.is_recalling():
			f |= FLAG_RECALLING
		if u.dashing:
			f |= FLAG_DASHING
	return f


static func _item_ids(c) -> Array:
	var items := []
	if c.inventory != null:
		for slot in Inventory.ITEM_SLOTS + 1:
			var it = c.inventory.get_slot(slot)
			items.append(it.id if it != null else "")
	return items


## Only the owning player sees their own gold, mana, cooldowns, skill points
## and quest progress.
func _private_state(c) -> Dictionary:
	var inv: Inventory = c.inventory
	return {
		"gold": c.gold, "level": c.level, "xp": c.xp, "mana": c.mana, "max_mana": c.max_mana,
		"cooldowns": c.cooldowns.duplicate(), "respawn_left": c.respawn_left,
		"recall_left": c.recall_left, "kills": c.kills, "deaths": c.deaths, "cs": c.cs,
		"items": _item_ids(c), "ranks": c.ranks.duplicate(), "skill_points": c.skill_points,
		"talents": c.talent_picks.duplicate(), "target": _id_of(c.attack_target),
		"ward_charges": inv.ward_charges if inv != null else 0,
		"quest_gold": inv.quest_gold if inv != null else 0.0,
		"can_undo": inv != null and inv.can_undo(),
		"match_time": Game.match_time,
		"channel_left": c.channel_left, "channel_time": c.channel_time, "channel_label": c.channel_label,
		"pool_gold": Game.pool.gold[c.team] if Game.pool != null else 0.0,
		"pool_unlocked": Game.pool != null and Game.pool.items_unlocked[c.team],
	}


## 5v5: where the tower ruins are (and whether a tower stands on each), and
## the salvage drop if one is on the ground. Empty on the single lane.
func _props_state() -> Dictionary:
	var ts = Game.team_systems
	if ts == null:
		return {}
	var ruins := []
	for r in ts.ruins:
		if is_instance_valid(r):
			ruins.append([r.global_position.x, r.global_position.z, r.flips, r.has_tower()])
	var drop := []
	if ts.drop != null and is_instance_valid(ts.drop):
		drop = [ts.drop.global_position.x, ts.drop.global_position.z, ts.drop.time_left]
	return {"ruins": ruins, "drop": drop}


func _notice_all(text: String, color: Color) -> void:
	for peer_id in _peers:
		if _peers[peer_id].champ != null:
			_notice.rpc_id(peer_id, text, color)


## Every champion's public score line, for the scoreboard and top bar. Sent
## to everyone, including champions hidden in the fog.
func _roster_rows() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.has_meta("net_id"):
			out.append([u.get_meta("net_id"), u.team, u.data.resource_path if u.data != null else "",
				u.level, u.kills, u.deaths, u.cs, u.gold, _item_ids(u),
				Vector2(u.spawn_point.x, u.spawn_point.z)])
	return out


func _on_world_child(node: Node) -> void:
	if node is Projectile or node is Skillshot or node is AreaEffect or node is FieldEffect:
		_new_effects.append(node)


## Turns the effect nodes added since the last tick into messages:
## {team, x, z, fx} where fx is what the client needs to draw it.
## Positions are read now, a tick after they were added, once they are placed.
func _collect_effects() -> Array:
	var out := []
	for n in _new_effects:
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		var pos: Vector3 = n.global_position
		var fx := {}
		var team := -1
		if n is Projectile:
			var src_id := _id_of(n.source)
			var dst_id := _id_of(n.target)
			if dst_id == 0:
				continue
			team = n.source.team if src_id != 0 else -1
			fx = {"k": "proj", "src": src_id, "dst": dst_id, "speed": n.speed,
				"col": n.color, "x": pos.x, "y": pos.y, "z": pos.z}
		elif n is Skillshot:
			team = n.team
			fx = {"k": "shot", "team": team, "x": pos.x, "y": pos.y, "z": pos.z,
				"dx": n.dir.x, "dz": n.dir.z, "speed": n.speed,
				"range": maxf(0.0, n.max_range - n._travelled), "width": n.width}
		elif n is AreaEffect:
			team = n.team
			var stuns: bool = n.ability != null and n.ability.stun_duration > 0.0
			fx = {"k": "area", "x": pos.x, "z": pos.z, "r": n.radius,
				"delay": maxf(0.0, n.delay - n._time), "stun": stuns}
		elif n is FieldEffect:
			team = n.team
			fx = {"k": "field", "x": pos.x, "z": pos.z, "r": n.ability.radius,
				"delay": maxf(0.0, n.ability.delay - n._time),
				"dur": n.ability.duration}
		out.append({"team": team, "x": pos.x, "z": pos.z, "fx": fx})
	_new_effects.clear()
	return out


## Champion kills and destroyed structures go to everyone (kill feed).
func _on_unit_died(u, killer) -> void:
	if not is_server or not is_instance_valid(u):
		return
	if not (u.is_champion or u.is_structure):
		return
	var vid := _id_of(u)
	if vid == 0:
		return
	for peer_id in _peers:
		if _peers[peer_id].champ != null:
			_died.rpc_id(peer_id, vid, _id_of(killer))


func _on_match_ended(team: int) -> void:
	if not is_server:
		return
	print("DedicatedServer: %s team wins; next match in %d s"
		% ["Blue" if team == Game.TEAM_BLUE else "Red", int(RESTART_DELAY)])
	_match_over.rpc(team)
	_restart_left = RESTART_DELAY


func _restart_match() -> void:
	world = null
	for peer_id in _peers:
		_peers[peer_id].champ = null
		_peers[peer_id].known = {}
		_peers[peer_id].last = {}
	get_tree().reload_current_scene()


func _print_stats() -> void:
	var line := "DedicatedServer: tick %d, %d players, %d units, %.0f fps" % [
		_tick, _peers.size(), Game.units.size(), Engine.get_frames_per_second()]
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null and enet.host != null:
		var sent := enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
		line += ", %.1f KB/s sent" % (sent / 1024.0 / STATS_INTERVAL)
	print(line)


## Loads a champion the client asked for, accepting only ChampionData
## resources directly inside res://data/.
static func load_champion(path: String) -> ChampionData:
	if not path.begins_with(CHAMPION_DIR) or not path.ends_with(".tres") or ".." in path:
		return null
	if path.substr(CHAMPION_DIR.length()).contains("/"):
		return null
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	return res if res is ChampionData else null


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
	_peers[peer_id] = {"champ": null, "pick": null, "known": {}, "last": {}, "tokens": ORDER_BURST, "joined_at": Time.get_ticks_msec()}
	_lobby.rpc_id(peer_id, _lobby_info())


@rpc("any_peer", "call_remote", "reliable")
func rpc_pick(path: String) -> void:
	if not is_server:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _peers.has(peer_id) or _peers[peer_id].champ != null:
		return
	var pick := load_champion(path)
	if pick == null:
		_reject.rpc_id(peer_id, "The server doesn't have that champion. Update the game.")
		return
	_peers[peer_id].pick = pick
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
func rpc_level_ability(key: String) -> void:
	var c = _order_champ()
	if c != null and c.base_abilities.has(key):
		c.order_level_ability(key)


@rpc("any_peer", "call_remote", "reliable")
func rpc_pick_talent(index: int) -> void:
	var c = _order_champ()
	if c != null:
		c.order_pick_talent(index)


## G: recapture a ruin or pick up the salvage (5v5). The answer comes back
## as a notice when it didn't work.
@rpc("any_peer", "call_remote", "reliable")
func rpc_interact() -> void:
	var c = _order_champ()
	if c == null:
		return
	var why := "Nothing to interact with here"
	if Game.team_systems != null:
		why = Game.team_systems.interact(c)
	if why != "":
		_notice.rpc_id(multiplayer.get_remote_sender_id(), why, Color(0.85, 0.87, 0.92))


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


# ================================================================ hosting

## "Host game": starts a dedicated server in the background, as a second copy
## of this game (headless, so no window). The host then joins it on 127.0.0.1
## like everyone else. Returns the process id, or 0 if it couldn't start.
func host_local_server(server_port: int, size: int) -> int:
	stop_local_server()
	var args := PackedStringArray()
	if OS.has_feature("editor") or not OS.has_feature("template"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--headless", "--", "--server", "--port=%d" % server_port, "--team-size=%d" % size])
	var pid := OS.create_process(OS.get_executable_path(), args)
	hosted_pid = maxi(pid, 0)
	return hosted_pid


## Stops the server started by host_local_server, if any.
func stop_local_server() -> void:
	if hosted_pid > 0:
		OS.kill(hosted_pid)
		hosted_pid = 0


func _notification(what: int) -> void:
	# Don't leave a hosted server running after the game closes.
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		stop_local_server()


# ===================================================================== client

## Connects to a server. Listen for `lobby_received`, call send_pick, then
## wait for `welcomed`.
func start_client(address: String, server_port := DEFAULT_PORT) -> Error:
	leave()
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


## Disconnects (if connected) and forgets everything the server sent.
func leave() -> void:
	if is_server:
		return
	if multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_clear_client_state()


func _clear_client_state() -> void:
	my_champ_id = 0
	my_team = -1
	lobby = {}
	known_units.clear()
	last_roster = []
	winner_team = -1


func _on_connected() -> void:
	connected_to_server.emit()
	rpc_hello.rpc_id(1, PROTOCOL_VERSION)


func _on_server_gone() -> void:
	_clear_client_state()
	disconnected.emit()


## Order helpers for client code (NetChampion). Positions are on the ground
## plane: x along the lane, y = world z.
func send_pick(champion_path: String) -> void: rpc_pick.rpc_id(1, champion_path)
func send_move(p: Vector3) -> void: rpc_move.rpc_id(1, Vector2(p.x, p.z))
func send_attack(target_id: int) -> void: rpc_attack.rpc_id(1, target_id)
func send_stop() -> void: rpc_stop.rpc_id(1)
func send_cast(key: String, p: Vector3) -> void: rpc_cast.rpc_id(1, key, Vector2(p.x, p.z))
func send_level_ability(key: String) -> void: rpc_level_ability.rpc_id(1, key)
func send_pick_talent(index: int) -> void: rpc_pick_talent.rpc_id(1, index)
func send_interact() -> void: rpc_interact.rpc_id(1)
func send_place_ward(p: Vector3) -> void: rpc_place_ward.rpc_id(1, Vector2(p.x, p.z))
func send_recall() -> void: rpc_recall.rpc_id(1)
func send_buy(item_id: String) -> void: rpc_buy.rpc_id(1, item_id)
func send_sell(slot: int) -> void: rpc_sell.rpc_id(1, slot)
func send_undo() -> void: rpc_undo.rpc_id(1)


# ------------------------------------------------- server -> client messages

@rpc("authority", "call_remote", "reliable")
func _lobby(info: Dictionary) -> void:
	lobby = info
	lobby_received.emit(info)


@rpc("authority", "call_remote", "reliable")
func _welcome(champ_id: int, team: int) -> void:
	# A new match (first join, or the server restarted): drop the old one's units.
	known_units.clear()
	last_roster = []
	winner_team = -1
	my_champ_id = champ_id
	my_team = team
	welcomed.emit(champ_id, team)


@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void:
	rejected.emit(reason)


@rpc("authority", "call_remote", "reliable")
func _spawn(spawns: Array) -> void:
	for d in spawns:
		known_units[d.id] = d
	units_spawned.emit(spawns)


@rpc("authority", "call_remote", "reliable")
func _gone(ids: PackedInt32Array) -> void:
	for id in ids:
		known_units.erase(id)
	units_gone.emit(ids)


## Rows may mention a unit whose spawn event hasn't arrived yet (different
## channels); skip those rows until it does. One tick can come in several
## messages; each holds whole rows. `me` is empty except in private updates.
@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(tick: int, packed: PackedFloat32Array) -> void:
	var rows := []
	for i in range(0, packed.size() - ROW_SIZE + 1, ROW_SIZE):
		var r := []
		for j in ROW_SIZE:
			r.append(packed[i + j])
		r[0] = int(r[0])
		r[6] = int(r[6])
		r[8] = int(r[8])
		rows.append(r)
	snapshot_received.emit(tick, rows, {})


@rpc("authority", "call_remote", "unreliable_ordered")
func _private(me: Dictionary) -> void:
	snapshot_received.emit(0, [], me)


@rpc("authority", "call_remote", "reliable")
func _roster(rows: Array) -> void:
	last_roster = rows
	roster_received.emit(rows)


@rpc("authority", "call_remote", "reliable")
func _effects(effects: Array) -> void:
	effects_received.emit(effects)


@rpc("authority", "call_remote", "reliable")
func _died(victim_id: int, killer_id: int) -> void:
	unit_died.emit(victim_id, killer_id)


@rpc("authority", "call_remote", "reliable")
func _props(props: Dictionary) -> void:
	props_received.emit(props)


@rpc("authority", "call_remote", "reliable")
func _notice(text: String, color: Color) -> void:
	notice_received.emit(text, color)


@rpc("authority", "call_remote", "reliable")
func _match_over(team: int) -> void:
	winner_team = team
	match_over.emit(team)
