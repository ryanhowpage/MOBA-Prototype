extends Node
## godot --headless --path . res://tests/bot_objective_stall_smoke.tscn

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _minion(kind: String, team: int, x: float) -> Minion:
	var m := Minion.new()
	m.configure(kind, team)
	Game.world.add_child(m)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.global_position = Vector3.RIGHT * x
	return m


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_team_size = 5
	Game.picked_champion = load("res://data/glass.tres")
	get_tree().change_scene_to_file("res://main.tscn")
	for frame in 6:
		await get_tree().process_frame
	Game.vision = null
	var c: Champion = Game.player
	var bot := BotAI.new()
	bot.champ = c
	bot.lane = Game.lanes[1]
	Game.world.add_child(bot)
	var bots := bot._team_bots()
	var foe: Champion
	for u in Game.units:
		if u.is_champion and u.team != c.team:
			foe = u
			u.global_position = u.spawn_point
	for b in bots:
		b.set_physics_process(false)
		b.champ.global_position = Vector3.LEFT * 30.0
		b.champ.hp = b.champ.max_hp
	c.stop()
	c.global_position = Vector3.ZERO
	c.hp = 0.8 * c.max_hp
	c.attack_damage = 80.0
	bot.tune = bot.tune.duplicate()
	var tune := bot.tune
	var ts = Game.team_systems
	Game.match_time = 360.0
	ts.drone_timer = -1.0
	ts._spawn_drones()
	var pit: Vector3 = ts.drone_pit()
	for d in ts.drones:
		d.hp = d.max_hp * 0.9
	var plan := BotTeamPlan.for_team(c.team)
	for b in bots:
		b.champ.global_position = pit
		b.champ.stop()
	plan.update(bots)
	check(plan.objective == "drones" and plan._up_since == Game.match_time, "Start timer at the live pack")
	Game.match_time += 59.0
	plan.update(bots)
	check(plan.objective == "drones", "Do not stall before sixty seconds")
	Game.match_time += 1.0
	plan.update(bots)
	check(plan.objective != "drones" and plan.squad.is_empty() and plan.objective_stalls == 1, "Release the stalled squad")
	check(plan.stalled_until.drones == Game.match_time + 75.0, "Cooldown lasts seventy-five seconds")
	foe.global_position = pit + Vector3.RIGHT * 6.0
	plan._pick_objective(tune)
	check(plan.objective == "drones", "Contest a visible attacker with equal numbers")
	foe.global_position = foe.spawn_point
	for d in ts.drones:
		d.hp = d.max_hp * 0.3
	plan._pick_objective(tune)
	check(plan.objective == "drones", "Finish a low pack")
	for d in ts.drones:
		d.hp = d.max_hp
	Game.match_time += 74.9
	plan._pick_objective(tune)
	check(plan.objective != "drones", "Cooldown survives temporary exceptions")
	Game.match_time += 0.2
	plan._pick_objective(tune)
	check(plan.objective == "drones", "Reconsider the pack after cooldown")
	plan.give_up()
	check(plan._give_ups == 1, "First retreat counts")
	plan.give_up()
	check(plan.objective_stalls == 2 and plan.objective == "", "Two retreats release the call")
	ts.gate_state = "ready"
	plan._pick_objective(tune)
	check(plan.objective == "gate", "Stalled drones allow a gate call")
	plan.give_up()
	plan.give_up()
	plan._pick_objective(tune)
	check(plan.objective != "gate" and plan.objective_stalls == 3, "Gate has its own stall cooldown")
	ts.gate_state = "closed"

	plan.stalled_until.clear()
	plan.objective = "drones"
	plan.pos = pit
	plan._next_update = INF
	plan.squad = [c, bots[0].champ]
	var mate: Champion = bots[0].champ
	mate.global_position = pit + Vector3.LEFT * 21.0
	foe.global_position = pit + Vector3.RIGHT * 6.0
	plan.enemies_there = 1
	bot.temperament = 0.65 / bot._odds_at(foe.global_position, 14.0, foe.team)
	bot._try_objective(1.0)
	Game.match_time += 8.0
	bot._try_objective(1.0)
	check(plan._give_ups == 0, "Wait while a member is still coming")
	# Near the pit, but not yet close enough to count in the odds.
	mate.global_position = pit + Vector3.LEFT * 19.0
	bot._try_objective(1.0)
	check(plan._give_ups == 0, "Do not give up as the last ally enters the pit approach")
	Game.match_time += 3.9
	bot._try_objective(1.0)
	check(plan._give_ups == 0, "The last ally gets a moment to join the odds")
	# Holding 11 m out, across the pit from the foe: out of the odds' reach
	# for good, which must not keep the squad waiting forever.
	mate.global_position = pit + Vector3.LEFT * 11.0
	Game.match_time += 0.2
	bot._try_objective(1.0)
	check(plan._give_ups == 1 and plan.backoff_until > Game.match_time, "After eight seconds at the edge give up with everyone here")
	# A second holder's old timer must not immediately trigger a stall.
	var retry := BotTeamPlan.new()
	retry.team = c.team
	retry.objective = "drones"
	retry.pos = pit
	retry.squad = [c, mate]
	var holder: BotAI = bots[0]
	holder._edge_call = retry.call_id
	holder._edge_held = tune.edge_hold_seconds
	retry.give_up()
	Game.match_time = retry.backoff_until + 0.1
	check(not holder._edge_timeout(retry) and retry._give_ups == 1, "A teammate cannot immediately spend the same hold again")
	plan._reset_call()
	check(not bot._edge_timeout(plan), "A new call has a fresh edge timer")
	foe.global_position = foe.spawn_point
	plan.enemies_there = 0
	plan.backoff_until = -INF

	var side: Lane = Game.lanes[0]
	var p: Vector3 = side.team_point(c.team, side.length() * 0.32)
	for i in 5:
		var m := _minion("melee", Game.TEAM_RED, 0.0)
		m.set_lane(side)
		m.global_position = p
	for b in bots:
		b.champ.global_position = p + Vector3.RIGHT * 70.0
	c.global_position = p + Vector3.RIGHT * 40.0
	mate.global_position = p + Vector3.RIGHT * 30.0
	plan.squad = [mate, bots[1].champ, bots[2].champ]
	plan._pick_covers(bots, tune)
	check(plan.wave_covers.has(c) and plan.squad.size() == 3, "Free bot forty meters away beats a closer squad member")
	check(bot._try_objective(1.0) and bot.note == "side_wave", "Cover walks toward the wave")
	c.hp = c.max_hp * 0.49
	plan._refresh_covers(tune)
	check(plan.wave_covers.is_empty(), "Low health ends coverage")
	plan._pick_covers(bots, tune)
	check(plan.wave_covers.has(mate) and plan.squad.size() == 2, "Spare squad member covers while two stay")
	var drone = ts.drones[0]
	drone.hp = drone.max_hp * 0.9
	plan.squad[0].attack_target = drone
	plan._refresh_covers(tune)
	check(plan.wave_covers.is_empty() and plan.has(mate), "Attacking a damaged drone ends coverage")
	plan._select_squad(bots, tune)
	check(plan.wave_covers.is_empty(), "No new covers while hitting drones")
	for b in bots:
		b.champ.stop()
	plan.squad = [mate, bots[1].champ]
	plan._pick_covers(bots, tune)
	check(plan.wave_covers.is_empty(), "Nobody leaves a two-bot squad")
	c.hp = c.max_hp
	c.global_position = p + Vector3.RIGHT * 15.0
	plan._pick_covers(bots, tune)
	check(plan.wave_covers.is_empty(), "An ally nearby already guards the wave")
	c.global_position = p + Vector3.RIGHT * 40.0
	plan._pick_covers(bots, tune)
	check(plan.wave_covers.has(c), "Free bot can cover again")
	plan.give_up()
	plan.give_up()
	check(plan.wave_covers.is_empty() and plan.squad.is_empty(), "Giving up the call releases covers immediately")
	tune.lane_cover = false
	check(not plan._cover_allowed(tune), "Lane coverage can be disabled")
	tune.objective_stall_release = false
	check(not bot._edge_timeout(plan), "Disabling stall release disables edge timeouts")
	print("\n%s: %d failure(s)" % ["FAILED" if failures else "ALL PASSED", failures])
	get_tree().quit(1 if failures else 0)
