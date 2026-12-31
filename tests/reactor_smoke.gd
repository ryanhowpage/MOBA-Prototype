extends Node
## Headless test for The Delta's capture reactor. Run from the project folder:
##   godot --headless --path . res://tests/reactor_smoke.tscn
## Starts a 3v3v3 match with bots off and checks: the reactor sits at the
## center and is closed until it opens; one team alone in the ring charges it
## and captures it (gold for every Voyager, pool gold, empowered waves); two
## teams in the ring freeze the charge; charge leaks when nobody is there;
## it reforms after a capture; online state round-trips. Prints PASS/FAIL
## lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _champs(team: int) -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == team)


## Parks every Voyager far from the center, then puts those of `teams` in the ring.
func _place(ts: TeamSystems, teams: Array) -> void:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			u.stop()
			u.global_position = Game.map_info[u.team]["fountain"]
	for t in teams:
		var c = _champs(t)[0]
		c.global_position = ts.reactor.global_position + Vector3(1.5 * (t - 1), 0, 1.0)


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI:
			n.queue_free()
	await _frames(1)
	var ts: TeamSystems = Game.team_systems
	var r: CaptureReactor = ts.reactor if ts != null else null
	_check(r != null, "The Delta has a capture reactor")
	if r == null:
		return
	var rules := r.rules
	_check(Game.flat_dist(r.global_position, Vector3.ZERO) < 0.01, "it sits at the center, the same distance from every base")
	_check(r.state == "closed" and ObjectiveTimers.known(Game.TEAM_BLUE).any(func(e): return e["kind"] == "reactor"), "it starts closed, with a public timer")

	print("\n== Opens")
	Game.match_time = rules.open_seconds + 0.1
	r.tick(0.01)
	_check(r.state == "ready", "it opens at %d:%02d" % [int(rules.open_seconds) / 60, int(rules.open_seconds) % 60])

	print("\n== One team charges and captures")
	var blue_gold := []
	for c in _champs(Game.TEAM_BLUE):
		blue_gold.append(c.gold)
	var pool_before: float = Game.pool.gold[Game.TEAM_BLUE]
	_place(ts, [Game.TEAM_BLUE])
	r.tick(rules.capture_seconds * 0.5)
	_check(r.state == "ready" and r.present == [Game.TEAM_BLUE] and absf(r.charge[Game.TEAM_BLUE] - rules.capture_seconds * 0.5) < 0.05, "blue alone in the ring charges it (%.1f s)" % r.charge[Game.TEAM_BLUE])
	_check(r.status_text().contains("50%"), "the label shows blue's charge (%s)" % r.status_text().replace("\n", " "))

	print("\n== Contested")
	_place(ts, [Game.TEAM_BLUE, Game.TEAM_RED])
	var before: float = r.charge[Game.TEAM_BLUE]
	r.tick(5.0)
	_check(r.present.size() == 2 and absf(r.charge[Game.TEAM_BLUE] - before) < 0.01 and r.charge[Game.TEAM_RED] == 0.0, "blue and red in the ring: nobody charges")
	_check(r.status_text().contains("Contested"), "the label says contested")

	print("\n== Leaks")
	_place(ts, [])
	r.tick(2.0)
	_check(absf(r.charge[Game.TEAM_BLUE] - (before - rules.decay_per_second * 2.0)) < 0.05, "an empty ring leaks charge (%.1f s left)" % r.charge[Game.TEAM_BLUE])
	_place(ts, [Game.TEAM_GREEN])
	r.tick(1.0)
	_check(r.charge[Game.TEAM_GREEN] > 0.9 and r.charge[Game.TEAM_BLUE] < before - rules.decay_per_second * 2.0, "green charging alone makes blue's charge leak")

	print("\n== More Voyagers charge faster")
	r.charge = [0.0, 0.0, 0.0]
	_place(ts, [])
	var trio := _champs(Game.TEAM_BLUE)
	for i in trio.size():
		trio[i].global_position = r.global_position + Vector3(0.8 * (i - 1), 0, 0.5)
	r.tick(2.0)
	_check(r.voyagers_in_ring(Game.TEAM_BLUE) == trio.size() and absf(r.charge[Game.TEAM_BLUE] - 2.0 * r.charge_rate(trio.size())) < 0.05, "%d blue Voyagers charge x%.2f (%.2f s in 2 s)" % [trio.size(), r.charge_rate(trio.size()), r.charge[Game.TEAM_BLUE]])
	_check(r.charge_rate(1) == 1.0, "one Voyager charges at the normal rate")
	print("\n== Capture")
	_place(ts, [Game.TEAM_BLUE])
	for i in 40:
		r.tick(1.0)
		if r.state != "ready":
			break
	_check(r.state == "reforming" and r.last_captor == Game.TEAM_BLUE and r.captures[Game.TEAM_BLUE] == 1, "blue captures it")
	var paid := true
	var champs := _champs(Game.TEAM_BLUE)
	for i in champs.size():
		paid = paid and champs[i].gold >= blue_gold[i] + rules.gold_each
	_check(paid, "every blue Voyager gets %d gold" % rules.gold_each)
	_check(Game.pool.gold[Game.TEAM_BLUE] >= pool_before + rules.pool_gold - 0.01, "blue's pool gets %d gold" % rules.pool_gold)
	var mults := {}
	_check(ts.take_reinforced_wave(Game.TEAM_BLUE, mults) and absf(mults.get("hp", 0.0) - rules.minion_hp_mult) < 0.001, "blue's next waves come out empowered")
	_check(not ts.take_reinforced_wave(Game.TEAM_RED, {}), "red's waves stay normal")
	_check(r.charge.all(func(c): return c == 0.0), "every team's charge resets")
	var blue1: Champion = champs[0]
	var red1: Champion = _champs(Game.TEAM_RED)[0]
	_check(r.holds(Game.TEAM_BLUE) and absf(ts.attacker_structure_mult(blue1) - (1.0 + rules.structure_damage_bonus)) < 0.001 and absf(ts.attacker_structure_mult(red1) - 1.0) < 0.001, "while blue holds it, blue deals +%d%% damage to structures" % roundi(rules.structure_damage_bonus * 100.0))
	var warned := [0]
	r.opening_soon.connect(func(): warned[0] += 1)

	print("\n== Reforms")
	var wallets := {}
	for team in Game.teams():
		var roster := _champs(team)
		_check(roster.size() == 3, "three Voyagers on team %d" % team)
		for c in roster:
			wallets[c] = c.gold
	var pools := Game.pool.gold.duplicate()
	for step in 1439:
		Game.match_time += 0.125
		r.tick(0.125)
		if step == 7:
			for c in champs:
				_check(c.gold == wallets[c] + int(rules.gold_per_sec), "captor earns %d gold in the first second" % int(rules.gold_per_sec))
	# The last step straddles reform by half a second.
	Game.match_time += 0.625
	r.tick(0.625)
	Game.match_time += 1.0
	r.tick(1.0)
	for c in wallets:
		var expected := int(rules.gold_per_sec * rules.reform_seconds) if c.team == Game.TEAM_BLUE else 0
		_check(c.gold == wallets[c] + expected, "team %d Voyager earns %d ongoing gold" % [c.team, expected])
	_check(Game.pool.gold == pools, "ongoing income bypasses all three pools")
	_check(r.state == "ready", "it opens again %d s after the capture" % int(rules.reform_seconds))
	_check(rules.warning_seconds <= 0.0 or warned[0] == 1, "every team is warned once, %d s before it reopens (%d warnings)" % [int(rules.warning_seconds), warned[0]])
	_check(not r.holds(Game.TEAM_BLUE) and absf(ts.attacker_structure_mult(blue1) - 1.0) < 0.001, "the structure bonus ends when it reopens")

	print("\n== Online state")
	var copy := CaptureReactor.new()
	copy.setup(rules)
	copy.visual_only = true
	add_child(copy)
	r.tick(0.5)
	copy.apply_state(r.state_dict())
	_check(copy.state == r.state and copy.last_captor == r.last_captor and absf(copy.opens_at - r.opens_at) < 0.01, "a client copy shows the server's state")
	var c0: float = copy.charge[0]
	copy.tick(5.0)
	_check(copy.charge[0] == c0, "the client copy never simulates")
	# Mirror a fresh capture while the client ticks independently.
	_place(ts, [Game.TEAM_GREEN])
	r.tick(rules.capture_seconds)
	copy.apply_state(r.state_dict())
	var green: Champion = _champs(Game.TEAM_GREEN)[0]
	var balance := green.gold
	copy.tick(5.0)
	_check(green.gold == balance, "client never pays capture income")
	Game.eliminated.append(Game.TEAM_GREEN)
	Game.match_time += 1.0
	r.tick(1.0)
	_check(green.gold == balance, "an eliminated holder stops earning immediately")
	Game.eliminated.erase(Game.TEAM_GREEN)
	r.state = "closed"
	Game.match_time += 1.0
	r.tick(1.0)
	_check(green.gold == balance, "resetting the Reactor ends capture income")
	copy.queue_free()
