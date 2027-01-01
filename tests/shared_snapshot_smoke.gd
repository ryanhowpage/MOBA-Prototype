extends Node
## Run headless with res://tests/shared_snapshot_smoke.tscn. Teammates share one
## snapshot (DedicatedServer.SentView), plain units skip the status questions
## (StatusFx.is_plain) and a player's own data is compared once per send. Each
## has to send exactly what working it out separately would.

var failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		push_error(what)
	print(("PASS  " if ok else "FAIL  ") + what)


func _run() -> void:
	for s in 6:
		_views(s)
	_private_keys()
	await _plain_minions()
	print("ALL PASSED: 0 failure(s)" if failed == 0 else "%d FAILURE(S)" % failed)
	get_tree().quit(1 if failed else 0)


## What the server did before the views were shared: every viewer compared
## with its own last two rows.
func _reference(p: Dictionary, server: DedicatedServer, team: int) -> Dictionary:
	var out := {"spawns": [], "gone": [], "packets": []}
	var buf := PackedByteArray()
	var full := server._tick % DedicatedServer.FULL_EVERY == 0
	var now: Dictionary = server._visible_ids[team]
	for u in server._team_view[team]:
		var id: int = u.get_meta("net_id")
		if not p.known.has(id):
			out.spawns.append(id)
		var row: Array = server._rows_now[id]
		var last = p.last.get(id)
		var last2 = p.last2.get(id)
		var mask := DedicatedServer.ROW_ALL
		if not full and last != null and last2 != null:
			mask = DedicatedServer._changed_mask(row, last, last2)
		if mask != 0:
			var bytes := DedicatedServer._pack_row(row, mask)
			if buf.size() + bytes.size() > DedicatedServer.SNAPSHOT_BYTES:
				out.packets.append(buf)
				buf = PackedByteArray()
			buf.append_array(bytes)
		p.last2[id] = last if last != null else row
		p.last[id] = row
	for id in p.known:
		if not now.has(id):
			out.gone.append(id)
			p.last.erase(id)
			p.last2.erase(id)
	p.known = now
	out.packets.append(buf)
	return out


## Random units moving, dying and coming in and out of sight, while players
## join, leave, come back and (when their team is out) see everything.
func _views(rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var server := DedicatedServer.new()
	var units := []
	var rows := {}
	for i in 90:
		var n := Node.new()
		n.set_meta("net_id", i + 1)
		units.append(n)
		rows[i + 1] = [i + 1, i, i, 0, 100, 100, 1, 0, 1, 255, 0, 0]
	var peers := {}
	var refs := {}
	var seen := [{}, {}]
	var wrong := 0
	var distinct := 0
	var most := 0
	var out_from := 170 + rng_seed
	for tick in 240:
		server._tick += 1
		server._pack_cache.clear()
		server._describe_cache.clear()
		server._rows_now = {}
		server._team_view = {-1: [], 0: [], 1: []}
		server._visible_ids = {-1: {}, 0: {}, 1: {}}
		for u in units:
			var id: int = u.get_meta("net_id")
			if rng.randf() < 0.3:
				rows[id] = rows[id].duplicate()
				rows[id][1 + rng.randi() % 11] = rng.randi() % 200
			server._rows_now[id] = rows[id]
			server._describe_cache[id] = {"id": id}
			for t in 2:
				if rng.randf() < 0.05:
					seen[t][id] = not seen[t].get(id, true)
			for t in [-1, 0, 1]:
				if t < 0 or seen[t].get(id, true):
					server._team_view[t].append(u)
					server._visible_ids[t][id] = true
		if tick == 0:
			for i in 8:
				peers[i] = {"known": {}, "side": i % 2}
		elif rng.randf() < 0.06:
			peers[8 + tick] = {"known": {}, "side": rng.randi() % 2}
		elif rng.randf() < 0.04 and peers.size() > 4:
			peers.erase(peers.keys()[rng.randi() % peers.size()])
		var views := {}
		var order := peers.keys()
		if rng.randf() < 0.2:
			order.reverse()
		for key in order:
			if not refs.has(key):
				refs[key] = {"known": {}, "last": {}, "last2": {}}
			var team: int = peers[key].side
			if team == 0 and tick >= out_from:
				team = -1
			var want := _reference(refs[key], server, team)
			var view := server._view_changes(peers[key], team)
			views[view] = true
			if view.packets != Array(want.packets, TYPE_PACKED_BYTE_ARRAY, &"", null) or Array(view.gone) != want.gone \
					or view.spawns.map(func(d): return d.id) != want.spawns or peers[key].known != refs[key].known:
				wrong += 1
		distinct += views.size()
		most += peers.size()
	_check(wrong == 0, "seed %d: every viewer is sent what it would be alone (%d wrong)" % [rng_seed, wrong])
	_check(distinct < most / 2, "seed %d: teammates share (%d views worked out for %d sends)" % [rng_seed, distinct, most])
	_skipped(server, units)
	for u in units:
		u.free()
	server.free()


## A viewer left out of a tick its teammate was sent gets every row whole, and
## no unit it already has is spawned again.
func _skipped(server: DedicatedServer, _units: Array) -> void:
	var a := {"known": {}}
	var b := {"known": {}}
	server._shared_views.clear()
	for step in 4:
		server._tick += 1
		if server._tick % DedicatedServer.FULL_EVERY == 0:
			server._tick += 1
		server._view_changes(a, 1)
		if step != 2:
			var view := server._view_changes(b, 1)
			if step == 1:
				_check(is_same(a.view, b.view), "two who joined together share a view")
			if step == 3:
				_check(not is_same(a.view, b.view) and view.spawns.is_empty(), "one who missed a tick doesn't")
				var cache := {}
				for packet in view.packets:
					DedicatedServer.unpack_rows(packet, cache)
				_check(cache.size() == server._visible_ids[1].size(), "and gets every unit whole")


## The old rule: a key goes out if it differs from either of the last two sends.
func _private_keys() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var p := {}
	var last := {}
	var last2 := {}
	var state := {}
	var wrong := 0
	for i in 40:
		state["k%d" % i] = 0
	for send in 400:
		state = state.duplicate()
		for k in state:
			if rng.randf() < 0.15:
				state[k] = [0, 1, 1.0, [1], [2], {"a": 1}, null, "x"][rng.randi() % 8]
		if send % 60 == 30:
			state["extra"] = null
		elif send % 60 == 50:
			state.erase("extra")
		var want := {}
		if last.is_empty() or last2.is_empty() or send % DedicatedServer.PRIVATE_FULL_EVERY == 0:
			want = state.duplicate()
			want["_whole"] = true
		else:
			for k in state:
				if _differs(state, last, k) or _differs(state, last2, k):
					want[k] = state[k]
		want["_seq"] = send
		last2 = last
		last = state
		if var_to_bytes(DedicatedServer._private_changes(p, state)) != var_to_bytes(want):
			wrong += 1
	_check(wrong == 0, "a player's own data sends the same keys as before (%d wrong)" % wrong)


func _differs(state: Dictionary, old: Dictionary, k) -> bool:
	return not old.has(k) or typeof(old[k]) != typeof(state[k]) or old[k] != state[k]


## Every status a minion can have, one at a time, against the full answer.
func _carrier(m: Minion) -> void:
	var server := DedicatedServer.new()
	var rider = Game.units.filter(func(u): return u is Champion and u.team != m.team)[0]
	var one := {"champ":Game.player, "known":{}}
	var two := {"champ":Game.player, "known":{}}
	var spec := {"known":{}}
	var ally := {"known":{}}
	var was: Vector3 = Game.player.global_position
	var old_id = m.get_meta("net_id", 0)
	m.set_meta("net_id", 77)
	m.stow_rider = rider
	server._units_by_id[77] = m
	server._peers = {1:one, 2:two, 3:{"champ":rider}}
	server._spectators = {4:{"welcomed":true}}
	var bit := DedicatedServer.STOW_BIT
	var away = Game.units.filter(func(u): return u is Champion and u.team == m.team and u != Game.player)[0]
	var before: Vector3 = away.global_position
	two.champ = away
	var correct := true
	for i in 12:
		server._tick += 1
		var riding := i >= 2 and i < 9
		m.stow_carry_left = 1.0 if riding else 0.0
		Game.player.global_position = m.global_position + Vector3.RIGHT * (3 if i < 5 else 10)
		away.global_position = m.global_position + Vector3.RIGHT * (10 if i < 5 else 3)
		server._build_tick_view()
		for team in [m.team, -1]:
			server._team_view[team] = [m]
			server._visible_ids[team] = {77:true}
		server._describe_cache[77] = {"id":77}
		for p in ([one, two] if i % 2 else [two, one]):
			var view := server._view_changes(p, m.team)
			var expect: bool = riding and ((p.champ == Game.player) == (i < 5))
			correct = correct and bool(view.last[77][10] & bit) == expect
			if i == 5 or (i == 2 and p.champ == Game.player) or (i == 9 and p.champ == away):
				var row: Array = view.last[77]
				var expected := DedicatedServer._pack_row(row, 512 if server._tick % DedicatedServer.FULL_EVERY != 0 else DedicatedServer.ROW_ALL)
				correct = correct and view.packets[0] == expected
		if i in [1, 11]:
			correct = correct and one.view == two.view
		if server._visible_ids[rider.team].has(77):
			correct = correct and bool(server._view_changes(ally, rider.team).last[77][10] & bit) == riding
		correct = correct and bool(server._view_changes(spec, -1).last[77][10] & bit) == riding
	_check(correct, "carrier shimmer splits for nearby peers, clears on exit and rejoins shared history")
	m.stow_rider = null
	m.stow_carry_left = 0.0
	if old_id:
		m.set_meta("net_id", old_id)
	else:
		m.remove_meta("net_id")
	Game.player.global_position = was
	away.global_position = before
	server.free()


func _plain_minions() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 5
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	for kind in ["melee", "caster", "cannon"]:
		get_tree().current_scene._spawn_minion(kind, Game.TEAM_BLUE, 0)
	await get_tree().process_frame
	var minions := Game.units.filter(func(u): return u is Minion)
	_check(minions.size() >= 3 and minions.all(func(m): return StatusFx.is_plain(m)), "a fresh minion is plain")
	_carrier(minions[0])
	_plain(minions, "minion")
	# Every other kind of unit that is no Voyager: what the map holds, one of each.
	var kinds := {}
	for u in Game.units:
		if not (u is Champion or u is Minion):
			kinds[u.get_script().resource_path] = u
	for path in ["relay_beast", "salvage_drone", "scan_probe", "signal_beacon", "ward", "pet", "monster"]:
		var file := "res://entities/%s.gd" % path
		if not kinds.has(file):
			var u: Unit = load(file).new()
			u.team = Game.TEAM_NEUTRAL
			get_tree().current_scene.add_child(u)
			u.set_process(false)
			kinds[file] = u
	_check(kinds.size() >= 10, "%d kinds of unit to try" % kinds.size())
	for file in kinds:
		_plain([kinds[file]], file.get_file().get_basename())
	var rest: Array = kinds.values().filter(func(u): return not u is Pet)
	_check(rest.any(func(u): return u is Tower and StatusFx.is_plain(u)) and rest.any(func(u): return u is Monster and StatusFx.is_plain(u)), "towers and monsters at rest are plain")


## The quick row of each unit in `units` is the full one, also after changing
## any one of its fields.
func _plain(units: Array, what: String) -> void:
	var wrong := []
	var hidden := []
	var tried := 0
	for m in units:
		if DedicatedServer._quantize_row(7, m) != DedicatedServer._full_row(7, m):
			wrong.append(what)
		for prop in m.get_property_list():
			var f: String = prop.name
			if not prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or not prop.type in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT] or f in ["team", "is_champion"]:
				continue
			var was = m.get(f)
			var plain := DedicatedServer._full_row(7, m)
			m.set(f, not was if prop.type == TYPE_BOOL else (Game.match_time + 5.0 if prop.type == TYPE_FLOAT else 3))
			var full := DedicatedServer._full_row(7, m)
			if DedicatedServer._quantize_row(7, m) != full:
				wrong.append(f)
			if full != plain:
				tried += 1
				if StatusFx.is_plain(m) and full[10] != plain[10] and f != "teleport_parity":
					hidden.append(f)
			m.set(f, was)
	_check(tried >= 20 * units.size(), "%d fields change the row of a %s" % [tried, what])
	_check(wrong.is_empty() and hidden.is_empty(), "no status is missed on a %s %s %s" % [what, wrong, hidden])
