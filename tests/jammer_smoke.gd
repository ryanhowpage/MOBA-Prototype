extends Node

class OfflineMatch extends "res://core/main.gd":
	func _ready() -> void:
		Game.reset()

class OfflineSelection extends Node:
	var jammer_spots := [0, 2]
	var bot_champions := [[], [], []]
	var bot_lanes := [[], [], []]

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


func _place(team: int, count: int, pos: Vector3) -> void:
	var champions := _champs(team)
	for i in champions.size():
		champions[i].position = pos if i < count else Game.map_info[team]["fountain"]

func _run() -> void:
	_check(not JammerRules.enabled(MatchSetup.MAP_SPIRE, 5, 2)
		and not JammerRules.enabled(MatchSetup.MAP_DELTA, 3, 3)
		and not JammerRules.enabled(MatchSetup.MAP_PRIME, 3, 2), "Spire, Delta and smaller matches excluded")
	var draft := Draft.new()
	draft.jammer_enabled = true
	draft.setup(DraftRules.new(), 2, 5, ChampionSelect.find_champions())
	draft.set_human(0, 2, true)
	draft.set_human(0, 4, true)
	draft._enter_final()
	_check(not draft.place_jammer(0, 4, 1, true), "only captain can place")
	_check(draft.place_jammer(0, 2, 0, false) and draft.state_for(0).jammer.hover == 0, "allies see hover")
	_check(draft.state_for(1).jammer.hover == -1 and draft.state_for(-1).jammer_teams[0].hover == 0 and draft.state_for(-1).jammer == {"time_left": draft.jammer_left}, "private draft and referee view")
	_check(draft.place_jammer(0, 2, -1, false) and draft.state_for(0).jammer.hover == -1, "captain can clear hover")
	var ping := draft.jammer_ping(0, 4, 3)
	_check(ping.spot == 3 and ping.seat == 4 and draft.jammer_ping(0, 4, 2).id > ping.id, "teammate pings get increasing ids")
	_check(draft.state_for(0).jammer.ping.is_empty() and not draft.state_for(-1).jammer.has("ping"), "ping is transient and private")
	_check(draft.place_jammer(0, 2, 0, true), "captain locks pick")
	draft.tick(15.1)
	_check(draft.jammer_spots[0] == 0 and draft.jammer_spots[1] in range(5), "bot fallback")
	draft.jammer_spots = [-1, -1]
	draft._enter_final()
	draft.tick(draft.jammer_left - 0.1)
	_check(draft.jammer_spots[0] == -1 and not draft.is_done(), "the captain has the whole clock")
	draft.tick(0.2)
	_check(draft.jammer_spots[0] in range(5), "human timeout fallback")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var match_scene := OfflineMatch.new()
	add_child(match_scene)
	var selection := OfflineSelection.new()
	match_scene.add_child(selection)
	match_scene._on_champion_confirmed(setup.blue_team[0], 5, selection)
	for i in 180:
		await _frames(1)
		if Game.team_systems != null and _champs(1).size() == 5:
			break
	var ts: TeamSystems = Game.team_systems
	_check(ts != null and Game.jammers.size() == 2, "Relay Prime spawns two solid Jammers")
	if Game.jammers.size() != 2:
		return
	_check(Game.picked_match_setup.get("jammer_spot") == {0: 0, 1: 2}, "Play Again retains the selected spots")
	var j: Jammer = Game.jammers[0]
	_check(j.position.is_equal_approx(Jammer.RULES.world(0, 0))
		and Game.jammers[1].position.is_equal_approx(Jammer.RULES.world(2, 1)),
		"offline confirmation carries blue and red selected spots into the match")
	var camp
	for c in Game.map_info.camps:
		if c.is_major and Game.flat_dist(c.position, j.position) < Jammer.RULES.ring_radius:
			camp = c
	_check(camp != null and is_equal_approx(Game.flat_dist(camp.position, j.position), 3.0), "major camp lies inside ring and clear of body")
	if camp == null:
		return
	if not camp.is_alive():
		camp._spawn()
	var unlocked := []
	ts.calldowns_unlocked.connect(func(t): unlocked.append(t))
	Game.match_time = 465
	ts._tick_jammers(0)
	_check(ObjectiveTimers.known(0).filter(func(e): return e.kind == "jammer").size() == 2, "both warning timers")
	Game.match_time = 510
	ts._tick_jammers(0)
	_place(0, 0, j.position)
	var bot := BotAI.new()
	bot.champ = _champs(1)[0]
	bot.champ.position = j.position + Vector3(40, 0, 0)
	_check(not bot._rotate_jammer(), "distant laner stays on its assignment")
	bot.champ.position = j.position + Vector3(15, 0, 0)
	_check(bot._rotate_jammer(), "nearby laner rotates to an open Jammer")
	# A defending bot can acquire a visible opponent across the ring before its
	# normal target selection has picked one.
	_place(1, 0, j.position)
	bot.champ = _champs(0)[0]
	bot.champ.position = j.position + Vector3.LEFT * 3
	var invader: Champion = _champs(1)[0]
	invader.position = j.position + Vector3.RIGHT * 3
	j.capturing = 1
	Game.vision.rebuild()
	_check(bot._rotate_jammer() and bot.champ.attack_target == invader, "defender pursues a contesting Voyager")
	bot.champ.stop()
	j.capturing = -1
	_place(0, 0, j.position)
	bot.free()
	var sound_enabled := Audio.enabled
	Audio.enabled = false
	j.get_node("Hum").play()
	j.update_visual()
	_check(not j.get_node("Hum").playing, "disabling sound stops an active Jammer hum")
	Audio.enabled = sound_enabled
	for n in range(1, 4):
		_place(1, n, j.position)
		j.progress = 0
		j.tick(Jammer.RULES.capture_seconds[n - 1] / 2)
		_check(is_equal_approx(j.progress, 0.5), "capture duration with %d Voyagers" % n)
	_place(1, 1, j.position)
	_champs(1)[0].targetable = false
	j.tick(1)
	_check(is_equal_approx(j.progress, 0.4), "untargetable attacker cannot capture")
	_champs(1)[0].targetable = true
	_place(0, 1, j.position)
	_champs(0)[0].targetable = false
	j.tick(2)
	_check(is_equal_approx(j.progress, 0.5) and not j.contested, "untargetable defender cannot contest")
	_champs(0)[0].targetable = true
	j.tick(2)
	_check(j.contested and j.progress == 0.5, "contested progress freezes")
	_place(1, 0, j.position)
	j.tick(2)
	_check(j.progress == 0.5, "owner alone freezes")
	_place(0, 0, j.position)
	j.tick(1)
	_check(is_equal_approx(j.progress, 0.4), "empty ring decays")
	_place(1, 1, j.position)
	Game.match_time += 20.0
	var before: int = _champs(1)[4].gold
	ts._tick_jammers(20)
	ts._tick_jammers(20)
	_check(j.captured and j.enemy_unlocked and camp.is_alive() and unlocked == [1] and _champs(1)[4].gold == before + 50, "live camp capture pays every ally and unlocks once")
	Game.match_time = 1500
	ts._tick_jammers(0)
	ts._tick_jammers(0)
	var other: Jammer = Game.jammers[1]
	_place(0, 3, other.position)
	_check(not other.active and not other.tick(20) and not other.captured and other.enemy_unlocked, "fallback powers down uncaptured ring")
	_check(unlocked == [1, 0], "fallback only unlocks remaining team")
