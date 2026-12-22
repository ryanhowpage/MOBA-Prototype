extends Node
## Run headless with res://tests/snapshot_sight_caps.tscn.

var failed := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 5
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	# Spawn a full wave immediately so both timing paths use the same units.
	for team in Game.teams():
		for lane in Game.lanes.size():
			for kind in ["melee", "melee", "melee", "caster", "caster", "caster"]:
				get_tree().current_scene._spawn_minion(kind, team, lane)
	var owners := []
	for u in Game.units:
		u.set_meta("net_id", u.get_instance_id())
		if u.is_champion:
			owners.append(u)
	_check(owners.size() == 10, "expected ten private-state recipients")
	var server := DedicatedServer.new()
	var player: Champion = Game.player
	player.apply_sight_cap(2.34, 5.0)
	server._peers[2] = {"champ": player}
	server._spectators[3] = {"welcomed": true}
	var prior_ids := {}
	for tick in 3:
		server._build_tick_view()
		for team in [player.team, -1]:
			var expected := {}
			for u in server._team_view[team]:
				expected[u.get_meta("net_id")] = true
			_check(expected == server._visible_ids[team], "shared visibility matches the ordered unit view")
		if tick > 0:
			_check(not prior_ids.is_empty() and not is_same(prior_ids, server._visible_ids[player.team]),
				"prior peer visibility survives the next tick")
		prior_ids = server._visible_ids[player.team]
		_check(server._private_by_team.is_empty(), "private cache cleared before the next tick")
		for owner in owners:
			var old := server._private_state(owner)
			var caps := server._tick_sight_caps(owner.team)
			var shared := server._tick_team_kit_state(owner.team)
			_check(is_same(shared, server._tick_team_kit_state(owner.team)), "same team reuses its kit state")
			var snapshot := server._private_state(owner, caps, shared)
			_check(var_to_bytes(snapshot) == var_to_bytes(old), "shared private fields preserve wire bytes")
			_check(snapshot.caps == old.caps, "caps differ for team %d on tick %d" % [owner.team, tick])
		var sent := server._tick_sight_caps(player.team)
		if tick == 0:
			_check(sent.has(player.get_meta("net_id")), "active cap missing")
			player.sight_cap_time = 0.0
			_check(server._private_state(player).caps.is_empty(), "standalone lookup returned expired cap")
			_check(not sent.is_empty(), "previous private delta mutated")
		elif tick == 1:
			_check(sent.is_empty(), "expired cap survived into the next tick")
			player.apply_sight_cap(3.5, 5.0)
	if "--profile" in OS.get_cmdline_user_args():
		for cached in [false, true]:
			var start := Time.get_ticks_usec()
			for tick in 2000:
				server._caps_by_team.clear()
				for owner in owners:
					if cached:
						server._tick_sight_caps(owner.team)
					else:
						DedicatedServer._sight_caps(owner.team)
			print("cached=%s units=%d usec/ten owners=%.2f" % [
				cached, Game.units.size(), (Time.get_ticks_usec() - start) / 2000.0])
	var watch := ClientWorld.new()
	var puppet := Unit.new()
	watch._units[7] = puppet
	var until := Game.match_time + 5.0
	watch._on_watch({"reveals": {7: [until, 0.0, 0.0]}, "caps": {7: 2.3}, "sweep": [until, 0.0, 0.0], "ward_sweep": [until, 0.0, 0.0]})
	_check(puppet.is_revealed_to(0) and not puppet.is_revealed_to(1) and Game.vision.reveal_all_until[0] == until, "spectator uses team reveal and sweep deadlines")
	_check(puppet.sight_cap_time > 0.0 and is_equal_approx(puppet.sight_cap, 2.3), "watch applies the exact cap to an existing puppet")
	watch._on_watch({"reveals": {}, "caps": {}})
	_check(not puppet.is_revealed_to(0) and puppet.sight_cap_time == 0.0, "omitted reveals and caps clear")
	# A late spectator missed the death event and starts with a fresh puppet.
	var observed := Champion.new()
	var id: int = player.get_meta("net_id")
	watch._units[id] = observed
	player.alive = false
	player.respawn_left = 7.25
	watch._on_watch(server._watch_state())
	_check(is_equal_approx(observed.respawn_left, 7.25), "late spectator receives the remaining respawn time")
	watch._on_watch({})
	_check(is_equal_approx(observed.respawn_left, 7.25), "older watch packets preserve the event countdown")
	player.alive = true
	watch._on_watch(server._watch_state())
	_check(observed.respawn_left == 0.0, "respawning clears the spectator countdown")
	observed.free()
	watch.free()
	puppet.free()
	server.free()
	print("FAIL" if failed else "PASS snapshot sight caps")
	get_tree().quit(1 if failed else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)
