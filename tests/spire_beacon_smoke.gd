extends Node
## Headless test for The Spire Beacon (data/spire_beacon.tres), the capture
## objective of The Spire. Run from the project folder:
##   godot --headless --path . res://tests/spire_beacon_smoke.tscn
## 1. A Spire match has the Beacon at mid-lane, closed with a public timer
##    until it opens; Relay Prime has none and The Delta keeps its Reactor.
## 2. One team alone in the ring captures it: gold for every Voyager and the
##    holder's light beam. Two teams freeze it.
## 3. While held it reveals enemies near it.
##    Level on towers, the captor gets only the gold. Once a team has lost more
##    towers, the Beacon opens where its outer tower stood and that team alone
##    gets the waves.
## 4. Bots call it as their team objective; its online state round-trips
##    and a visual-only copy plays the open and capture sounds.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _fx: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Game.fx.connect(func(kind, _u, _p, info): _fx.append([kind, info]))
	await _spire()
	await _other_maps()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _load_match(mode: MatchSetup.Mode, size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)


func _champs(team: int) -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == team)


## Parks every Voyager at its fountain, then puts one of each of `teams` in the ring.
func _place(b: CaptureReactor, teams: Array) -> void:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			u.stop()
			u.global_position = Game.map_info[u.team]["fountain"]
	for t in teams:
		_champs(t)[0].global_position = b.global_position + Vector3(1.5 * (t - 0.5), 0, 1.0)


func _run_for(b: CaptureReactor, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		Game.match_time += 0.25
		b.tick(0.25)
		t += 0.25


func _spire() -> void:
	print("\n== The Spire 2v2")
	await _load_match(MatchSetup.Mode.CLASSIC, 2)
	# The test drives the Beacon and waves itself.
	Game.world.set_physics_process(false)
	var b := Game.reactor()
	_check(Game.map_id == MatchSetup.MAP_SPIRE and b != null, "The Spire has a capture objective")
	if b == null:
		return
	var r := b.rules
	_check(r.display_name == "Spire Beacon" and r.look == "beacon", "it is the Spire Beacon (%s)" % r.display_name)
	_check(Game.flat_dist(b.global_position, Vector3.ZERO) < 0.1, "it stands at mid-lane")
	_check(Game.map_info.get("pits", {}).has("reactor"), "the minimap marks it")
	_check(b._beam != null and b.has_node("Model/Halo1"), "it has the Beacon look (mast, halos, beam)")
	_check(b.state == "closed" and ObjectiveTimers.known(Game.TEAM_BLUE).any(func(e): return e["kind"] == "reactor" and e["name"] == "Spire Beacon"),
		"it starts closed, with a public timer")

	print("-- opening")
	_fx.clear()
	Game.match_time = r.open_seconds - 0.1
	_run_for(b, 0.5)
	_check(b.state == "ready", "it opens at %d:%02d" % [int(r.open_seconds) / 60, int(r.open_seconds) % 60])
	_check(_fx.any(func(e): return e[0] == "reactor_open" and e[1].get("sound") == "beacon_open"), "with its own open sound")
	_check(CaptureReactor.open_notice(r).contains("Spire Beacon") and CaptureReactor.open_notice(r).contains("Mid-lane"), "and its own feed line")
	var plan := BotTeamPlan.for_team(Game.TEAM_RED)
	plan._next_update = -INF
	plan.update([])
	_check(plan.objective == "reactor" and Game.flat_dist(plan.pos, b.global_position) < 0.1, "bots call it as their team objective")

	print("-- contest and capture")
	_place(b, [Game.TEAM_BLUE, Game.TEAM_RED])
	_run_for(b, 5.0)
	_check(b.charge[0] == 0.0 and b.charge[1] == 0.0 and b.status_text().contains("contested"), "two teams in the ring freeze it")
	_place(b, [Game.TEAM_BLUE])
	var gold0 := []
	for c in _champs(Game.TEAM_BLUE):
		gold0.append(c.gold)
	_fx.clear()
	_run_for(b, r.capture_seconds + 0.5)
	_check(b.state == "reforming" and b.last_captor == Game.TEAM_BLUE, "blue alone captures it in %.0f s" % r.capture_seconds)
	var paid := true
	var blues := _champs(Game.TEAM_BLUE)
	for i in blues.size():
		paid = paid and blues[i].gold == gold0[i] + r.gold_each
	_check(paid, "every blue Voyager gets %d gold" % r.gold_each)
	_check(_fx.any(func(e): return e[0] == "reactor_captured" and e[1].get("sound") == "beacon_captured"), "with its own capture sound")
	_check(b._beam.visible, "the holder's light beam shines")
	_check(b.waves_left[Game.TEAM_BLUE] == 0, "level on towers, blue gets no stronger waves")

	print("-- reveal")
	var red = _champs(Game.TEAM_RED)[0]
	red.global_position = b.global_position + Vector3(r.reveal_radius - 2.0, 0, 0)
	var far = _champs(Game.TEAM_RED)[1]
	far.global_position = b.global_position + Vector3(-(r.reveal_radius + 6.0), 0, 0)
	far.revealed_until = 0.0
	_run_for(b, 0.5)
	_check(red.is_revealed_to(Game.TEAM_BLUE), "a red Voyager near it is revealed to blue")
	var sources := FogOverlay.collect_sources(Game.TEAM_BLUE, SightBlockers.current())
	_check(sources.has(Vector4(b.global_position.x, b.global_position.z, r.reveal_radius, 512.0)), "held beacon lights its true-sight radius on the fog overlay")
	_check(not far.is_revealed_to(Game.TEAM_BLUE), "one farther away is not")
	_check(not _champs(Game.TEAM_BLUE)[0].is_revealed_to(Game.TEAM_RED), "the holder's own Voyagers are not revealed")

	print("-- the team behind")
	var outer: Tower = Game.map_info[Game.TEAM_BLUE]["outer"]
	var outer_spot := outer.global_position
	outer.take_damage(1e6, _champs(Game.TEAM_RED)[0])
	await _frames(3)
	_check(CaptureReactor.trailing_team() == Game.TEAM_BLUE, "blue is behind once its outer tower falls")
	_check(Game.flat_dist(b.global_position, Vector3.ZERO) < 0.1, "the Beacon stays put until the warning")
	var lines := []
	var on_soon := func(): lines.append(CaptureReactor.soon_notice(r, b.site))
	b.opening_soon.connect(on_soon)
	Game.match_time = b.opens_at - r.warning_seconds - 0.1
	_run_for(b, 0.5)
	b.opening_soon.disconnect(on_soon)
	_check(b.site == Game.TEAM_BLUE and Game.flat_dist(b.global_position, outer_spot) < 0.1, "with the warning it moves to where that tower stood")
	_check(Game.map_info["pits"]["reactor"].is_equal_approx(b.global_position), "and so does its minimap mark")
	_check(lines.size() == 1 and lines[0].contains("on Blue's Side"), "the feed says where (%s)" % [lines])
	Game.match_time = b.opens_at - 0.1
	_run_for(b, 0.5)
	plan._next_update = -INF
	plan.update([])
	_check(b.state == "ready" and plan.objective == "reactor" and Game.flat_dist(plan.pos, outer_spot) < 0.1, "bots go there too")
	_place(b, [Game.TEAM_RED])
	_run_for(b, r.capture_seconds + 0.5)
	_check(b.last_captor == Game.TEAM_RED and b.waves_left[Game.TEAM_RED] == 0, "the team ahead can take it, but gets no stronger waves")
	Game.match_time = b.opens_at - 0.1
	_run_for(b, 0.5)
	_place(b, [Game.TEAM_BLUE])
	_run_for(b, r.capture_seconds + 0.5)
	_check(b.last_captor == Game.TEAM_BLUE and b.waves_left[Game.TEAM_BLUE] == r.waves, "blue's next %d waves are empowered" % r.waves)
	_check(CaptureReactor.capture_notice(Game.TEAM_BLUE, r, true).contains("Stronger Waves"), "and the feed says so")

	print("-- empowered waves")
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _frames(2)
	Game.world._spawn_wave()
	await get_tree().create_timer(6.0).timeout
	var blue_m = Game.units.filter(func(u): return is_instance_valid(u) and u is Minion and u.team == Game.TEAM_BLUE)
	var red_m = Game.units.filter(func(u): return is_instance_valid(u) and u is Minion and u.team == Game.TEAM_RED)
	_check(not blue_m.is_empty() and blue_m.all(func(m): return m.is_reinforced), "blue's wave comes out empowered")
	_check(red_m.all(func(m): return not m.is_reinforced), "red's does not")
	_check(b.waves_left[Game.TEAM_BLUE] == r.waves - 1, "one empowered wave used")

	print("-- reform and online")
	_run_for(b, r.reform_seconds + 0.5)
	_check(b.state == "ready" and not b._beam.visible, "it opens again %.0f s later" % r.reform_seconds)
	var copy := CaptureReactor.new()
	copy.setup(r)
	copy.visual_only = true
	copy.sites = b.sites
	Game.world.add_child(copy)
	_fx.clear()
	copy.apply_state(b.state_dict())
	_check(copy.state == "ready" and copy.site == b.site, "online state round-trips")
	_check(copy.global_position.is_equal_approx(b.global_position), "a client copy stands where the server's does")
	_check(_fx.any(func(e): return e[0] == "reactor_open" and e[1].get("sound") == "beacon_open"), "a client copy plays the open sound")
	_fx.clear()
	copy.apply_state({"s": "reforming", "c": [0, 0, 0], "p": [], "at": Game.match_time + 100.0, "last": Game.TEAM_RED})
	_check(_fx.any(func(e): return e[0] == "reactor_captured" and e[1].get("sound") == "beacon_captured"), "and the capture sound")
	copy.queue_free()


func _other_maps() -> void:
	print("\n== Relay Prime")
	await _load_match(MatchSetup.Mode.CLASSIC, 5)
	_check(Game.map_id == MatchSetup.MAP_PRIME and Game.reactor() == null, "Relay Prime has no capture objective")
	print("\n== The Delta")
	await _load_match(MatchSetup.Mode.THREE_TEAMS, 3)
	var r := Game.reactor()
	_check(r != null and r.rules.display_name == "Reactor" and r.rules.look == "reactor", "The Delta keeps its Reactor")
	_check(r != null and CaptureReactor.open_notice(r.rules) == "The Reactor Is Online at the Center: Hold Its Ring Alone to Capture It", "with the same feed line")
