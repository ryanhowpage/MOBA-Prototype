extends Node
## Headless test for two groups of bots that each stand under a tower next to
## the other's (Dec 26 bot Cup, The Delta): Null & Void's rebuilt core tower at
## (57, 29) and Salvage-Crew's recaptured tower at (56, 18) are 12 m apart. Each
## team was called to defend its own, and no bot would hit an enemy covered by
## the other tower, so all six stood still for 50 s.
## Run from the project folder:
##   godot --headless --path . --fixed-fps 60 res://tests/bot_tower_standoff_smoke.tscn
## 1. Both towers healthy, no minions: the six never all stand still for
##    STILL_LIMIT seconds with the other team FACE_OFF meters away.
## 2. Both towers on their last health, as in the Cup: one of them falls.
## 3. Switch to an exposed Voyager, or return to lane after a bounded hold.
## Exits 1 on any failure.

const STILL_LIMIT := 8.0
const FACE_OFF := 8.0
const RUN_SECONDS := 60.0
const FINISH_SECONDS := 15.0
const SPOTS := {
	"chorus": Vector3(64.7, 0, 23.7), "capcom": Vector3(64.5, 0, 23.6), "vela": Vector3(66.3, 0, 20.1),
	"salvor": Vector3(62.6, 0, 20.2), "ballast": Vector3(59.5, 0, 18.9), "roche": Vector3(52.7, 0, 19.6)}
## Structures already down in that corner: team, x, z.
const FALLEN := [[1, 44.4, -7.0], [1, 56.4, 17.6], [1, 58.7, 23.2], [1, 57.0, 29.2], [1, 16.1, 42.0], [1, 43.5, 40.0], [2, 28.3, -35.0], [2, 12.9, -57.7]]

var _failures := 0
var _who := {}
var _brains := {}
var _core_tower: Tower
var _taken_tower: Tower


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	seed(1)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	var d := func(ids): return ids.map(func(id): return load("res://data/%s.tres" % id))
	Game.picked_champion = load("res://data/coil.tres")
	Game.picked_bot_champions = [[null] + d.call(["glass", "rime"]), d.call(["chorus", "capcom", "vela"]), d.call(["salvor", "ballast", "roche"])]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 600:
		await get_tree().process_frame
		if Game.team_systems != null and Game.units.size() > 30:
			break
	for i in 5:
		await get_tree().process_frame
	for u in Game.units:
		if u.is_champion:
			_who[u.data.resource_path.get_file().get_basename()] = u
	for id in SPOTS:
		_check(_who.has(id), "%s is in the match" % id)
	if _failures > 0:
		return
	Game.match_time = 4020.0
	Game.eliminate_team(0, 1)
	for f in FALLEN:
		var s = _near(Game.units.filter(func(u): return u.is_structure and u.team == f[0]), f[1], f[2])
		s.targetable = true
		s.die(null)
	for i in 5:
		await get_tree().process_frame
	_core_tower = _recapture(57.0, 29.2, _who.chorus)
	_taken_tower = _recapture(56.4, 17.6, _who.salvor)
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		var id: String = b.champ.data.resource_path.get_file().get_basename()
		_brains[id] = b
		if SPOTS.has(id):
			b._set_temperament(1 + SPOTS.keys().find(id))

	print("\n== Two healthy towers, no minions")
	await _stage(900.0, 900.0)
	var still := 0.0
	var longest := 0.0
	var last := {}
	var until: float = Game.match_time + RUN_SECONDS
	while Game.match_time < until:
		var from: float = Game.match_time
		await _seconds(1.0)
		var moved := false
		for id in SPOTS:
			var p: Vector3 = _who[id].global_position
			if not _who[id].alive or Game.flat_dist(p, last.get(id, Vector3.INF)) > 0.35 or _who[id].is_winding_up():
				moved = true
			last[id] = p
		# Holding a lane with nobody around is fine: only a face-off counts.
		still = 0.0 if moved or not _facing_off() else still + Game.match_time - from
		longest = maxf(longest, still)
	print("  notes at the end: ", _brains.keys().filter(func(k): return SPOTS.has(k)).map(func(k): return k + " " + _brains[k].note))
	_check(longest < STILL_LIMIT, "the two teams never face off without moving for %.0f s (longest %.0f s)" % [STILL_LIMIT, longest])

	print("\n== Both towers nearly dead, as in the Cup")
	await _stage(154.0, 34.0)
	until = Game.match_time + FINISH_SECONDS
	while Game.match_time < until and _standing(_core_tower) and _standing(_taken_tower):
		await _seconds(0.25)
	_check(not (_standing(_core_tower) and _standing(_taken_tower)), "a team finishes one of the towers within %.0f s" % FINISH_SECONDS)

	await _stage(2000.0, 2000.0)
	for b in _brains.values():
		b.set_physics_process(false)
	var bot: BotAI = _brains.chorus
	var covered: Champion = _who.ballast
	var exposed: Champion = _who.salvor
	var edge := _taken_tower.global_position + Vector3.RIGHT * (_taken_tower.attack_range + _taken_tower.radius + 2.0)
	bot.champ.global_position = edge
	exposed.global_position = edge + Vector3.BACK
	await get_tree().physics_frame
	bot._ability_delay = 1.0
	bot._tower_since = Game.match_time - bot.tune.tower_hold_seconds
	bot._fight(covered, 1.0, true)
	_check(bot.enemy == exposed and bot.champ.attack_target == exposed and bot._tower_since == INF,
			"a covered target gives way to a safe trade and resets the hold")

	exposed.global_position = covered.global_position
	bot.champ.stop()
	# Keep the same defense call across the simulated support turn.
	var plan := BotTeamPlan.for_team(bot.champ.team)
	plan._next_update = INF
	plan.objective = "defend_structure"
	plan.target_structure = _core_tower
	plan.pos = _core_tower.global_position
	plan.squad = [bot.champ, _who.capcom]
	plan.enemies_there = 3
	_check(bot._try_objective(1.0) and bot.note == "tower_hold" and bot._tower_since == Game.match_time,
			"holds outside a healthy tower")
	var start: float = Game.match_time
	bot.note = "support"
	Game.match_time += bot.tune.tower_hold_seconds
	_check(not bot._try_objective(1.0) and bot._tower_since == INF and plan.has(_who.capcom),
			"support does not restart the hold and only this bot returns to lane")
	Game.match_time += bot.tune.give_up_seconds * 0.5
	_check(not bot._try_objective(1.0), "the same call cannot immediately pull the bot back")
	Game.match_time += bot.tune.give_up_seconds * 0.5
	_check(bot._try_objective(1.0) and bot._tower_since == Game.match_time,
			"the bot answers again after give_up_seconds")
	Game.match_time = start


func _standing(tower) -> bool:
	return is_instance_valid(tower) and tower.alive


func _facing_off() -> bool:
	for a in ["chorus", "capcom", "vela"]:
		for b in ["salvor", "ballast", "roche"]:
			if Game.flat_dist(_who[a].global_position, _who[b].global_position) <= FACE_OFF:
				return true
	return false


## Puts everyone back on their Cup spots, with nothing else going on.
func _stage(core_hp: float, taken_hp: float) -> void:
	var ts = Game.team_systems
	ts.reactor.state = "reforming"
	ts.reactor.opens_at = Game.match_time + 1000.0
	ts.drone_timer = 1000.0
	if not _standing(_core_tower):
		_core_tower = _recapture(57.0, 29.2, _who.chorus)
	if not _standing(_taken_tower):
		_taken_tower = _recapture(56.4, 17.6, _who.salvor)
	_clear_field()
	for i in 3:
		await get_tree().process_frame
	_core_tower.hp = core_hp
	_taken_tower.hp = taken_hp
	for id in SPOTS:
		var c: Champion = _who[id]
		if not c.alive:
			c.respawn_left = 0.0
			for i in 5:
				await get_tree().process_frame
		if c.level < Champion.max_level():
			c.gain_xp(1e6)
		c.cancel_dash()
		c.teleport_to(SPOTS[id])
		c.stop()
		c.hp = c.max_hp
	BotTeamPlan._plans.clear()


func _clear_field() -> void:
	for u in Game.units.duplicate():
		if u is Minion or u is SalvageDrone:
			Game.unregister(u)
			u.queue_free()


func _seconds(s: float) -> void:
	var until: float = Game.match_time + s
	while Game.match_time < until:
		await get_tree().process_frame
		_clear_field()


func _recapture(x: float, z: float, by: Champion) -> Tower:
	var ruin = _near(Game.team_systems.ruins, x, z)
	ruin.place_recaptured(by, 0)
	return ruin.tower


func _near(list: Array, x: float, z: float):
	var p := Vector3(x, 0, z)
	var best = null
	for u in list:
		if is_instance_valid(u) and (best == null or Game.flat_dist(u.global_position, p) < Game.flat_dist(best.global_position, p)):
			best = u
	return best
