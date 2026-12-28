extends Node
## Headless test for the BETA Voyager systems online: Oort's icebelt
## (abilities/orbit_belt.gd), Gyre's ally storms (abilities/ally_storm.gd)
## and Cinder's dash trails (abilities/trail_zone.gd). Run from the project
## folder:
##   godot --headless --path . res://tests/voyager_systems_online_smoke.tscn
## For each of the three it plays a local match with a DedicatedServer
## listening to the world the way a real server does (its effect collector
## and fx event queue), triggers the system, and checks:
## 1. The server's _collect_effects turns it into a message ("storm",
##    "trail", or a "passive" event with pe "belt_lend/belt_grow/belt_break").
## 2. The message survives the wire (var_to_bytes and back, no objects).
## 3. The client's ClientWorld._on_effects builds the matching visual-only
##    node (a storm on the right ally, a trail between the right ends), and
##    a puppet Oort's belt follows the server's lend, grow and break events.
## It also checks which basic attacks and homing shots the belt stops.
## Visual-only nodes never deal damage or move anyone.
## No network sockets: it calls the server and client halves directly.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## A client world that skips its boot (no server to connect to here).
class TestClient extends ClientWorld:
	func _ready() -> void:
		pass

var _failures := 0
var _srv: DedicatedServer = null
var _client: TestClient = null


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _test_cinder()
	await _test_gyre()
	await _test_oort()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.move_target = null
	u.attack_target = null


## A 2v2 local match as `n`, bots frozen, with a server collecting effects
## and a client that has every unit under its net id. Returns the player.
func _match(n: String):
	_teardown()
	Game.picked_champion = load("res://data/%s.tres" % n)
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var main := get_tree().current_scene
	for c in main.get_children():
		if c is BotAI:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	_srv = DedicatedServer.new()
	add_child(_srv)
	_srv.is_server = true
	_srv.world = main
	Game.fx.connect(_srv._on_game_fx)
	main.child_entered_tree.connect(_srv._on_world_child)
	_client = TestClient.new()
	add_child(_client)
	var i := 1
	for u in Game.units:
		u.set_meta("net_id", i)
		_client._units[i] = u
		i += 1
	print("\n== %s" % Game.player.data.display_name)
	return Game.player


func _teardown() -> void:
	if _srv != null:
		if Game.fx.is_connected(_srv._on_game_fx):
			Game.fx.disconnect(_srv._on_game_fx)
		_srv.queue_free()
		_srv = null
	if _client != null:
		_client.queue_free()
		_client = null


## Blue stops acting so only the effect under test could touch red.
func _hold_blue() -> void:
	for u in _champs(Game.TEAM_BLUE):
		u.process_mode = Node.PROCESS_MODE_DISABLED


func _champs(team: int) -> Array:
	return Game.units.filter(func(u): return u.is_champion and u.team == team)


## The server's messages since the last call, each sent over the "wire".
func _collect() -> Array:
	var out := []
	for m in _srv._collect_effects():
		var fx: Dictionary = bytes_to_var(var_to_bytes(m.fx))
		out.append(fx)
	return out


func _test_cinder() -> void:
	var p = await _match("cinder")
	var me := Vector3(-40, 0, 14)
	_place(p, me)
	await _frames(2)
	_collect()
	p.start_dash(me + Vector3(4, 0, 0), 20.0)
	await _wait(0.4)
	var server_trails := TrailZone.of(p)
	_check(not server_trails.is_empty(), "Afterburn: a dash lays a trail on the server")
	var msgs := _collect().filter(func(f): return f.get("k", "") == "trail")
	_check(msgs.size() == server_trails.size(), "the server sends one \"trail\" message per trail (%d)" % msgs.size())
	if msgs.is_empty():
		return
	var f: Dictionary = msgs[0]
	_check(f.get("lk", "") == "burn" and float(f.get("dur", 0.0)) > 1.0 and int(f.get("src", 0)) == p.get_meta("net_id"),
		"it carries the burn look, time left (%.1f s) and its caster" % float(f.get("dur", 0.0)))
	_client._on_effects([f])
	await _frames(2)
	var drawn: Array = TrailZone.trails.filter(func(t): return is_instance_valid(t) and t.visual_only)
	_check(drawn.size() == 1, "the client draws a visual-only trail")
	if drawn.size() == 1:
		var t = drawn[0]
		var st = server_trails[0]
		_check(Game.flat_dist(t.a, st.a) < 0.05 and Game.flat_dist(t.b, st.b) < 0.05 and t.caster == p,
			"between the same two ends, owned by Cinder")
		# A visual trail never burns anyone: stand an enemy on it with the server's trails gone.
		var enemy = _champs(Game.TEAM_RED)[0]
		for s in server_trails:
			s.queue_free()
		await _frames(1)
		_hold_blue()
		_place(enemy, (t.a + t.b) * 0.5)
		var hp0: float = enemy.hp
		await _wait(0.6)
		_check(enemy.hp >= hp0 - 0.01, "the client's trail doesn't burn (%d -> %d hp)" % [int(hp0), int(enemy.hp)])
		# Flashover lights the client's copy too.
		t._flare = 0.0
		AbilityFx.cast({"e": "cast", "unit": p, "ak": "flashover", "key": "W", "st": "cinder:W", "pos": p.global_position})
		_check(is_instance_valid(t) and t._flare > 0.5, "Flashover's cast look flares the client's trail")


func _test_gyre() -> void:
	var p = await _match("gyre")
	var ally = _champs(Game.TEAM_BLUE).filter(func(u): return u != p)[0]
	var enemy = _champs(Game.TEAM_RED)[0]
	_place(p, Vector3(-40, 0, 14))
	_place(ally, Vector3(-38, 0, 15))
	_place(enemy, Vector3(-25, 0, 20))
	await _frames(2)
	_collect()
	var a: AbilityData = p.abilities["R"]
	p.ranks["R"] = 1
	p.cooldowns["R"] = 0.0
	p.mana = p.max_mana
	var ok: bool = p.cast("R", ally.global_position)
	_check(ok, "Great Red Spot casts on the ally")
	await _frames(3)
	var msgs := _collect()
	var storms := msgs.filter(func(f): return f.get("k", "") == "storm")
	_check(storms.size() == 1, "the server sends one \"storm\" message")
	var casts := msgs.filter(func(f): return f.get("k", "") == "ev" and f.get("e", "") == "cast")
	_check(not casts.is_empty(), "and the cast event (for its look and sound)")
	if storms.is_empty():
		return
	var f: Dictionary = storms[0]
	_check(int(f.get("dst", 0)) == ally.get_meta("net_id") and is_equal_approx(float(f.get("r", 0.0)), a.radius)
		and is_equal_approx(float(f.get("pe", 0.0)), a.storm_push_every),
		"it names the ally, the radius (%.1f m) and the push timer" % float(f.get("r", 0.0)))
	for s in AllyStorm.storms.duplicate():
		if is_instance_valid(s) and not s.visual_only:
			s.queue_free()
	await _frames(1)
	_client._on_effects([f])
	await _frames(2)
	var drawn: Array = AllyStorm.storms.filter(func(s): return is_instance_valid(s) and s.visual_only)
	_check(drawn.size() == 1 and drawn[0].target == ally, "the client draws a visual-only storm on the ally")
	if drawn.size() == 1:
		_place(ally, Vector3(-36, 0, 12))
		await _wait(0.2)
		_check(Game.flat_dist(drawn[0].global_position, ally.global_position) < 0.6, "it follows the ally as it moves")
		_hold_blue()
		_place(enemy, ally.global_position + Vector3(0.8, 0, 0))
		var hp0: float = enemy.hp
		var at: Vector3 = enemy.global_position
		await _wait(a.storm_push_every + 0.3)
		_check(enemy.hp >= hp0 - 0.01 and Game.flat_dist(enemy.global_position, at) < 0.2,
			"the client's storm neither hurts nor pushes (%d -> %d hp)" % [int(hp0), int(enemy.hp)])


func _test_oort() -> void:
	var p = await _match("oort")
	var ally = _champs(Game.TEAM_BLUE).filter(func(u): return u != p)[0]
	var enemy = _champs(Game.TEAM_RED)[0]
	_place(p, Vector3(-40, 0, 14))
	_place(ally, Vector3(-38, 0, 15))
	_place(enemy, Vector3(-25, 0, 20))
	await _frames(2)
	var belt: OrbitBelt = p.belt
	_check(belt != null and belt.alive_count() == 3, "Oort's belt is up with 3 shards")
	if belt == null:
		return
	_collect()
	# Server: lend, grow, then break a shard of the big ring.
	belt.lend(ally, 4.0)
	await _frames(1)
	var lend := _belt_events("belt_lend")
	_check(lend.size() == 1 and int(lend[0].get("t", 0)) == ally.get_meta("net_id") and is_equal_approx(float(lend[0].get("dur", 0.0)), 4.0),
		"Lend Belt sends a belt_lend event naming the ally and 4 s")
	belt.grow(8, 3.0, 5.0)
	await _frames(1)
	var grow := _belt_events("belt_grow")
	_check(grow.size() == 1 and int(grow[0].get("n", 0)) == 8 and is_equal_approx(float(grow[0].get("r", 0.0)), 3.0),
		"Heliopause sends belt_grow with 8 shards on a 3 m ring")
	var c: Vector3 = belt.center()
	var blocked := OrbitBelt.blocks(enemy.team, c + Vector3(-6, 1, 0), c + Vector3(-2.5, 1, 0), 0.3)
	await _frames(1)
	var brk := _belt_events("belt_break")
	_check(blocked and brk.size() == 1 and int(brk[0].get("n", -1)) == 7, "a blocked shot sends belt_break with 7 shards left")
	if lend.is_empty() or grow.is_empty() or brk.is_empty():
		return
	# Client: the same Oort as a puppet with a fresh belt follows the events.
	belt.reset()
	belt._big_until = 0.0
	belt.visual_only = true
	p.puppet = true
	for ev in [lend[0], grow[0], brk[0]]:
		_client._on_effects([ev])
	_check(belt.current_host() == ally, "the puppet's belt moves to the ally")
	_check(belt.is_big() and belt.alive_count() == 7, "and grows to the big ring with the server's 7 shards (%d)" % belt.alive_count())
	# A client-side belt never breaks shards on its own; the server's count wins.
	var before := belt.alive_count()
	OrbitBelt.blocks(enemy.team, c + Vector3(-6, 1, 0), c + Vector3(-2.5, 1, 0), 0.3, true)
	_check(belt.alive_count() == before, "a shot drawn on the client doesn't break a shard there")
	p.puppet = false
	belt.visual_only = false
	belt.reset()
	await _test_belt_attacks(p, ally, enemy, belt)


## A basic attack of 40 from `from` at `to`, 8 m away unless `at` says where.
func _attack(from, to, at := Vector3.INF) -> Projectile:
	var shot := Projectile.new()
	shot.setup(from, to, 40.0, 28.0, Color.WHITE)
	Game.world.add_child(shot)
	shot.global_position = (to.global_position + Vector3(8, 0, 0) if at == Vector3.INF else at) + Vector3.UP
	return shot


func _belt_stops() -> Array:
	return _collect().filter(func(f): return f.get("k", "") == "ev" and f.get("e", "") == "belt_stop")


## Which basic attacks and homing shots Oort's belt stops, and how often.
func _test_belt_attacks(p, ally, enemy, belt: OrbitBelt) -> void:
	for u in _champs(Game.TEAM_BLUE) + _champs(Game.TEAM_RED):
		u.process_mode = Node.PROCESS_MODE_DISABLED
	belt.process_mode = Node.PROCESS_MODE_ALWAYS
	_place(p, Vector3(-40, 0, 14))
	_place(ally, Vector3(-40, 0, 30))
	_place(enemy, Vector3(-25, 0, 14))
	belt.reset()
	_check(is_equal_approx(belt.attack_gap, 4.0), "the belt stops an attack every 4 s")
	await _frames(2)
	_collect()
	# One attack is stopped, the next lands, and a shard is kept back.
	var hp: float = p.hp
	_attack(enemy, p)
	await _wait(0.5)
	_check(p.hp == hp and belt.alive_count() == 2, "a shard stops an enemy Voyager's attack")
	var stops := _belt_stops()
	_check(stops.size() == 1 and int(stops[0].get("u", 0)) == p.get_meta("net_id") and int(stops[0].get("s", 0)) == enemy.get_meta("net_id"),
		"the server tells clients whose attack was stopped")
	_attack(enemy, p)
	await _wait(0.5)
	_check(p.hp < hp and belt.alive_count() == 2, "the next attack within 4 s lands and breaks nothing")
	belt._attack_at = Game.match_time - 4.0
	hp = p.hp
	_attack(enemy, p)
	await _wait(0.5)
	_check(p.hp == hp and belt.alive_count() == 1, "after 4 s another is stopped")
	# Attacks alone, however fast, always leave a shard for a skillshot.
	belt.reset()
	var least := 3
	for i in 200:
		var c: Vector3 = belt.center()
		OrbitBelt.blocks_attack(enemy, p, c + Vector3(3, 0, 0), c)
		least = mini(least, belt.alive_count())
		# Every clock the belt keeps moves back 0.1 s, as if 0.1 s passed.
		belt._attack_at -= 0.1
		for k in belt._regrow_at.size():
			belt._regrow_at[k] -= 0.1
	_check(least == 1, "20 s of nonstop attacks never empty the belt (fewest shards %d)" % least)
	# Whose attacks, and at whom.
	var center: Vector3 = belt.center()
	var out := center + Vector3(3, 0, 0)
	var tower = Game.units.filter(func(u): return u is Tower and u.team == Game.TEAM_RED)[0]
	var mine := Minion.new()
	mine.configure("caster", Game.TEAM_BLUE)
	var theirs := Minion.new()
	theirs.configure("caster", Game.TEAM_RED)
	belt.reset()
	_check(not OrbitBelt.blocks_attack(tower, p, out, center), "tower shots pass")
	_check(not OrbitBelt.blocks_attack(theirs, p, out, center), "minion shots pass")
	_check(not OrbitBelt.blocks_attack(enemy, mine, out, center), "an attack on a minion beside Oort passes")
	_check(not OrbitBelt.blocks_attack(ally, enemy, out, center), "an ally's own attack passes")
	_check(not OrbitBelt.blocks_attack(enemy, p, center + Vector3(1, 0, 0), center), "an attack from inside the ring passes")
	_check(belt.alive_count() == 3, "and none of those breaks a shard")
	mine.free()
	theirs.free()
	var decoy := Decoy.new()
	decoy.team = Game.TEAM_BLUE
	_check(OrbitBelt.blocks_attack(enemy, decoy, out, center), "an attack on a decoy is stopped like one on a Voyager")
	decoy.free()
	# Lend Belt: the ally is covered, Oort isn't.
	belt.reset()
	belt.lend(ally, 4.0)
	hp = ally.hp
	_attack(enemy, ally)
	await _wait(0.5)
	_check(ally.hp == hp and belt.alive_count() == 2, "a lent belt stops an attack on the ally")
	belt.reset()
	# Heliopause: one a second.
	belt.grow(8, 3.0, 5.0, p.abilities.R.belt_attack_gap)
	out = center + Vector3(5, 0, 0)
	var first := OrbitBelt.blocks_attack(enemy, p, out, center)
	var second := OrbitBelt.blocks_attack(enemy, p, out, center)
	belt._attack_at -= 1.0
	_check(first and not second and OrbitBelt.blocks_attack(enemy, p, out, center) and belt.alive_count() == 6,
		"Heliopause stops an attack every 1 s")
	# Homing ability shots: always stopped; a heal bouncing through isn't.
	belt.reset()
	var arrived := [0]
	var arrive := func(_t): arrived[0] += 1
	SignalHop.launch(enemy, p.global_position + Vector3(8, 1, 0), p, null, 20.0, arrive, "hit", "beepis:R")
	SignalHop.launch(enemy, p.global_position + Vector3(8, 1, 0), p, null, 20.0, arrive, "hit", "beepis:R")
	await _wait(0.7)
	_check(arrived[0] == 0 and belt.alive_count() == 1, "homing ability shots each break a shard and stop")
	SignalHop.launch(enemy, p.global_position + Vector3(8, 1, 0), p, null, 20.0, arrive, "heal", "cadence:Q")
	await _wait(0.7)
	_check(arrived[0] == 1 and belt.alive_count() == 1, "a heal passes")
	# Client: only the attack the server names stops at the drawn belt.
	belt.reset()
	belt.visual_only = true
	var drawn: Array = []
	for i in 2:
		var shot := Projectile.new()
		shot.setup(enemy, p, 0.0, 28.0, Color.WHITE)
		shot.visual_only = true
		shot.process_mode = Node.PROCESS_MODE_DISABLED
		_client.add_child(shot)
		shot.global_position = p.global_position + Vector3(8, 1, 0)
		drawn.append(shot)
	_client._on_effects([stops[0]])
	_check(drawn[0].belt_stopped and not drawn[1].belt_stopped, "the client marks one drawn attack as stopped")
	var steps := 0
	while not drawn[0].is_queued_for_deletion() and steps < 100:
		drawn[0]._process(0.02)
		steps += 1
	_check(Game.flat_dist(drawn[0].global_position, center) > belt.active_radius(), "it ends at the ring")
	for i in 100:
		if not drawn[1].is_queued_for_deletion():
			drawn[1]._process(0.02)
	_check(Game.flat_dist(drawn[1].global_position, center) < 1.0 and belt.alive_count() == 3, "the other flies on to its target")
	belt.visual_only = false
	belt.reset()


## Belt passive events the server queued since the last collect.
func _belt_events(pe: String) -> Array:
	return _collect().filter(func(f): return f.get("k", "") == "ev" and f.get("e", "") == "passive" and f.get("pe", "") == pe)
