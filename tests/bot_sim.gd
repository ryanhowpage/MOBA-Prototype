extends Node
## Headless bot-vs-bot simulation: bots play a full match on every seat (the
## player's champion is handed to a bot too), a 5v5 on Relay Prime (or a
## 3v3v3 on The Delta with --delta, or The Spire with --spire), and it measures how they
## play: team fights, fights over neutral objectives, jungle farm, objectives
## taken and match length. Used to tune core/bot_ai.gd and core/jungle_ai.gd.
## Run from the project folder (fixed fps runs far faster than real time):
##   godot --headless --path . --fixed-fps 30 res://tests/bot_sim.tscn -- --minutes=30
## Options: --minutes=N (cap in game minutes, default 55; stops when a core
##   falls)  --out=path.json (also write the summary there)
##   --items=path.json (every champion's item buys and sells with timings)
##   --trace=S (a line every S game seconds on what each bot is doing)
##   --verbose (a line a minute; --verbose=S for every S game seconds)  --tune=name=value (try another data/bot_tuning.tres value; repeatable)
##   --feature=a,b (with --roster-seed: two of these Voyagers on opposite
##   teams every seed, rotating; add --feature-solo for one of them a seed
##   against random Voyagers)  --roster-seed=N (5v5: ten random Voyagers from every data file, seeded,
##   so the same N always gives the same two teams)  --swap-sides (with
##   --roster-seed: the same two teams on the other sides, to cancel side bias)
##   On The Delta --roster-seed=N draws nine Voyagers for three teams, --roster
##   names three teams (a,b,c/d,e,f/g,h,i), and --rotate=1 or 2 turns the same
##   three teams one or two bases round (--swap-sides is --rotate=1). Play all
##   three turns of a seed to cancel base bias.
## The summary lists each team's Voyagers under "rosters" (data file names)
## and what each one holds at the end under "inventories", which
## tools/bot_sim_batch.py adds up into per-Voyager and per-item win rates.
## Each inventory row also has "buys": [game seconds, item id] for every item
## that arrived, in order (finished combines included), for item timing stats.
##   --build-weights=PATH (sim-only provisional scores for teams with learned_builds enabled)
##   --lane-policy=PATH (a trained lane bot, tools/rl) with --lane-policy-team=T
##   (0 or 1): that team's solo lane bots play the first ten minutes with it
##   (tests/lane_policy_pilot.gd). The summary's "solo_lanes" compares both teams.
##   --tune-team=T:name=value (only team T; repeatable), --team-metrics (per-team outnumbered deaths)
##   --knockout=N (3v3v3: red is knocked out at N game minutes, to look at the
##   final duel without waiting for one)
## Prints a summary and a SIM_JSON line. Exits 1 only if the match could not
## start. Run it several times and average: bots roll dice.
##
## Definitions (sampled every half second of game time):
## - engaged: a champion an enemy champion damaged or crowd-controlled in the
##   last 2 s (Unit.assist_marks).
## - skirmish: engaged champions from both teams within 12 m of each other.
##   One skirmish runs while samples keep coming within 4 s and 20 m.
## - team fight: a skirmish that at some point had 2+ champions of each team
##   within 12 m of its center, 3+ of them engaged.
## - objective fight: a skirmish centered within 18 m of a live neutral
##   objective (Salvage drones up, the Relay gate open or fighting, a major
##   camp up, the Reactor or Spire Beacon open) or inside the Relay arena.
## - objective contest: both teams with a living champion within 16 m of a
##   live neutral objective at once (one per objective spawn), fight or not.

const LanePolicyPilot := preload("res://tests/lane_policy_pilot.gd")
const SAMPLE := 0.5
const ENGAGED_WINDOW := 2.0
const FIGHT_RADIUS := 12.0
const MERGE_GAP := 4.0
const MERGE_DIST := 20.0
const OBJECTIVE_FIGHT_DIST := 18.0
const CONTEST_DIST := 16.0

var _minutes := 55.0
var _out := ""
var _verbose := false
var _verbose_every := 60
var _winner := -1
var _deaths_by := {"voyager": [0, 0, 0], "tower": [0, 0, 0], "minion": [0, 0, 0], "monster": [0, 0, 0], "other": [0, 0, 0]}
var _stray_credited := [0, 0, 0]
var _kills := [0, 0, 0]
var _cs_near := {}
# Per observing team, then five-minute bucket. Include teams with zero kills.
var _lane_minions_died := [[], [], []]
var _lane_minions_unattended := [[], [], []]
var _koi_log: Array = []
var _first_camp := -1.0
var _fights: Array = []          # {start, end, pos, most (champions), team_fight, objective}
var _contested := {}             # objective spawn key -> true
var _objective_alive_samples := 0
var _major_kills := [0, 0, 0]
var _drone_kills := [0, 0, 0]
var _pack_spawned := -INF
var _pack_seconds := []
var _delta := false
## --spire: The Spire at _size a side (1 to 5); otherwise 5 a side.
var _spire := false
var _decision_path := ""
var _simulation_seed := -1
var _seeded_seats := 0
var _size := 5
## True once --team-size= is given (bare --spire plays 3v3).
var _size_set := false
var _roster_seed := -1
var _swap_sides := false
## The Delta: team k of the lineups plays from base (k + _rotate) % 3.
var _rotate := 0
## --roster=a,b,c,d,e/f,g,h,i,j: play exactly these two teams (data file
## names, blue / red), e.g. from a draft (tools/bot_sim_draft.py).
var _roster_spec := ""
## --feature=a,b,c: with --roster-seed, Voyagers (data file names) to test.
## Each seed puts two of them on opposite teams, rotating through the list,
## so every featured Voyager plays often and both sides with --swap-sides.
var _feature: PackedStringArray = PackedStringArray()
## --feature-solo: with --feature, seed N puts only feature[N % n] in the
## match (on the first team; --swap-sides moves it to the second), against
## random Voyagers, so its win rate isn't measured against another featured one.
var _feature_solo := false
## Monsters each champion killed (works without post-game stats).
var _monsters := {}
var _first_drone_contest := -1.0
## Jungle bots' time by activity (samples), for tuning.
var _jungle_time := {}
## Every bot's time by decision (BotAI.note), in samples, and the total.
var _activity := {}
var _activity_n := 0
## Samples the Spire Beacon stood open (ready to capture).
var _beacon_open_samples := 0
## Voyager deaths to enemy Voyagers while outnumbered within 12 m.
var _deaths_outnumbered := 0
var _outnumbered_by_team := [0, 0, 0]
var _team_metrics := false
## 3v3v3: from the first knockout on, how the two lanes that led to the team
## that is out (the side lane) are played. See _sample_duel.
var _knockout := -1.0
var _duel := {}
## --trace=S: a line every S game seconds on what each bot is doing.
var _trace := 0.0
var _trace_next := 0.0
## --trace-adv=S: a line every S game seconds while one team has more
## Voyagers alive (two-team maps): what the team with the numbers does.
var _trace_adv := 0.0
## Pushing: structures (towers, lane gates, core) each team lost, and when the first fell.
var _towers_lost := [0, 0, 0]
var _structures_lost := [0, 0, 0]
var _first_structure := -1.0
## Fight quality: champion kills as {t, team (the killer's), pos}, structure
## deaths as {t, team (the owner)}, and champions who died in reach of an
## enemy tower (dives gone wrong).
var _kill_log: Array = []
var _structure_log: Array = []
var _tower_deaths := 0
## --items: item log. Champion instance id -> {id: count} at the last sample.
var _items_path := ""
var _inv_last := {}
var _item_events: Array = []
## Always on: champion instance id -> [[game seconds, item id], ...] for every
## item that showed up in the inventory (buys and finished combines), in order.
## Written per Voyager as "buys" under "inventories" (review sheets read it).
var _buys := {}
## --lane-policy: the trained lane bot, the team that uses it, and its pilots.
var _lane_policy := ""
var _lane_policy_team := -1
var _solo_lanes: Array = []


func _ready() -> void:
	var team_flags := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--minutes="):
			_minutes = a.get_slice("=", 1).to_float()
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
		elif a.begins_with("--sim-seed="):
			_simulation_seed = a.trim_prefix("--sim-seed=").to_int()
		elif a.begins_with("--decision-log="):
			_decision_path = a.trim_prefix("--decision-log=")
		elif a.begins_with("--items="):
			_items_path = a.get_slice("=", 1)
		elif a.begins_with("--roster-seed="):
			_roster_seed = a.get_slice("=", 1).to_int()
		elif a.begins_with("--roster="):
			_roster_spec = a.get_slice("=", 1)
		elif a == "--swap-sides":
			_swap_sides = true
		elif a.begins_with("--rotate="):
			_rotate = posmod(a.get_slice("=", 1).to_int(), 3)
		elif a.begins_with("--feature="):
			_feature = a.get_slice("=", 1).split(",", false)
		elif a == "--feature-solo":
			_feature_solo = true
		elif a == "--delta":
			_delta = true
		elif a == "--spire":
			_spire = true
		elif a.begins_with("--team-size="):
			_size = a.get_slice("=", 1).to_int()
			_size_set = true
		elif a.begins_with("--trace-adv="):
			_trace_adv = a.get_slice("=", 1).to_float()
		elif a.begins_with("--knockout="):
			_knockout = a.get_slice("=", 1).to_float()
		elif a.begins_with("--trace="):
			_trace = a.get_slice("=", 1).to_float()
		elif a == "--verbose" or a.begins_with("--verbose="):
			_verbose = true
			if a.contains("="):
				_verbose_every = maxi(1, a.get_slice("=", 1).to_int())
		elif a.begins_with("--build-weights="):
			if not Shop.load_build_weights(a.trim_prefix("--build-weights=")):
				push_error("Invalid sim build weights")
				get_tree().quit(1)
				return
		elif a.begins_with("--lane-policy="):
			_lane_policy = a.trim_prefix("--lane-policy=")
		elif a.begins_with("--lane-policy-team="):
			_lane_policy_team = a.get_slice("=", 1).to_int()
		elif a.begins_with("--tune-team="):
			team_flags.append(a.trim_prefix("--tune-team="))
		elif a == "--team-metrics":
			_team_metrics = true
		elif a.begins_with("--tune="):
			var kv := a.trim_prefix("--tune=")
			if not BotTuning.override(kv.get_slice("=", 0), kv.get_slice("=", 1)):
				print("SIM: unknown tuning value " + kv)
	for flag in team_flags:
		var split_at := flag.find(":")
		var team_text := flag.left(split_at)
		var kv := flag.substr(split_at + 1)
		var valid := split_at > 0 and kv.count("=") == 1 and team_text.is_valid_int()
		if not valid or not BotTuning.override_team(team_text.to_int(), kv.get_slice("=", 0), kv.get_slice("=", 1)):
			push_error("Invalid --tune-team override: " + flag)
			get_tree().quit(1)
			return
	if _spire:
		_size = clampi(_size if _size_set else 3, 1, MatchSetup.max_size_on(MatchSetup.MAP_SPIRE))
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Engine.max_fps = 0
	if _simulation_seed >= 0:
		seed(_simulation_seed)
		get_tree().node_added.connect(_seed_sim_bot)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	if _delta:
		setup.mode = 1  # MatchSetup.Mode.THREE_TEAMS
		Game.picked_bot_lanes = [[], [], []]
		if _swap_sides and _rotate == 0:
			_rotate = 1
		if not _seat_three_teams(setup):
			print("SIM FAIL: bad --roster or --roster-seed for The Delta")
			get_tree().quit(1)
			return
	else:
		# --spire plays The Spire at any size (MatchSetup.two_team_map);
		# otherwise below five a side plays it and five plays Relay Prime.
		Game.picked_team_size = _size
		Game.picked_map = MatchSetup.MAP_SPIRE if _spire else ""
		if _roster_spec != "":
			if not _pick_named_rosters():
				print("SIM FAIL: bad --roster " + _roster_spec)
				get_tree().quit(1)
				return
		elif _roster_seed >= 0 and not _pick_random_rosters():
			print("SIM FAIL: too few eligible Voyagers for the requested seeded roster")
			get_tree().quit(1)
			return
	get_tree().node_added.connect(_watch_inventory)
	get_tree().change_scene_to_file("res://main.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	if Game.player == null or Game.world == null:
		print("SIM FAIL: the match did not start")
		get_tree().quit(1)
		return
	var world = Game.world
	world.add_child(world._new_bot(Game.player, 0))
	if _simulation_seed >= 0:
		Crits.reset(_simulation_seed)
	if _lane_policy != "" and not _start_lane_pilots():
		print("SIM FAIL: bad --lane-policy or --lane-policy-team")
		get_tree().quit(1)
		return
	Game.match_ended.connect(func(team): _winner = team)
	Game.unit_died.connect(_on_unit_died)
	Game.team_eliminated.connect(_on_team_out)
	if Game.team_systems != null:
		Game.team_systems.drones_spawned.connect(func(_count): _pack_spawned = Game.match_time)
		Game.team_systems.koi_captured.connect(func(t): _koi_log.append({"t": Game.match_time, "team": t}))

	var decisions: DecisionLog
	if _decision_path != "":
		decisions = DecisionLog.new()
		var roster_size := 0
		for c in _champs():
			if c.team == Game.TEAM_BLUE:
				roster_size += 1
		if not decisions.open(_decision_path, DedicatedServer.PROTOCOL_VERSION, BuildInfo.label(),
				Game.map_id, roster_size, Game.team_count):
			get_tree().quit(1)
			return
		decisions.tick()
	var next_sample := 0.0
	var wall0 := Time.get_ticks_usec()
	while Game.match_time < _minutes * 60.0 and _winner < 0:
		await get_tree().process_frame
		if decisions != null:
			decisions.tick()
		if Game.match_time >= next_sample:
			next_sample = Game.match_time + SAMPLE
			_sample()
			_sample_items()
			for row in _solo_lanes:
				row.sample()
			if _verbose and int(Game.match_time) % _verbose_every == 0 and Game.match_time - floorf(Game.match_time) < SAMPLE:
				_log_minute()
	var wall_s := (Time.get_ticks_usec() - wall0) / 1.0e6
	if decisions != null:
		decisions.close(_winner)
	_sample_items()  # Flush any unsignalled changes since the last tick before both reports.
	print(_report(wall_s))
	if _items_path != "":
		_write_items()
	get_tree().quit(0)


## Watches both bots of every lane that has one laner a team, and lets the
## chosen team's play it with the trained policy (none if the team is -1).
func _start_lane_pilots() -> bool:
	var model := LanePolicyPilot.load_model(_lane_policy)
	if model.is_empty() or _lane_policy_team not in [-1, 0, 1] or Game.team_count != 2:
		return false
	var laners := {}
	for node in Game.world.get_children():
		if node is BotAI and not node is JungleAI and node.lane != null:
			if not laners.has(node.lane):
				laners[node.lane] = [[], []]
			laners[node.lane][node.champ.team].append(node)
	for lane in laners:
		var pair: Array = laners[lane]
		if pair[0].size() != 1 or pair[1].size() != 1:
			continue
		for team in 2:
			var pilot := LanePolicyPilot.new()
			pilot.setup(pair[team][0], pair[1 - team][0].champ, model, team == _lane_policy_team)
			pair[team][0].add_child(pilot)
			_solo_lanes.append(pilot)
	return not _solo_lanes.is_empty()


## A newly added bot emits ready after its normal random initialization and
## before its first physics tick. Only paired validation runs override the seed.
func _seed_sim_bot(node: Node) -> void:
	if node is BotAI:
		node.ready.connect(node._set_temperament.bind(_simulation_seed + _seeded_seats), CONNECT_ONE_SHOT)
		_seeded_seats += 1


## Team indices playing this match.
func _teams() -> Array:
	return Game.teams()


## --verbose: one line a minute on pools, the gate and each team's call.
func _log_minute() -> void:
	var ts = Game.team_systems
	var calls := []
	var pools := []
	var left := []
	var alive := []
	for t in _teams():
		var p := BotTeamPlan.for_team(t)
		calls.append("%s(%d)" % [p.objective, p.squad.size()])
		pools.append(Game.pool.available(t) if Game.pool != null else 0)
		var n := 0
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u.is_structure and u.team == t:
				n += 1
		left.append(n)
		var a := 0
		var lv := 0
		for c in _champs():
			if c.team == t:
				lv += c.level
				if c.alive:
					a += 1
		alive.append("%d/L%d" % [a, lv])
	print("  %5.0f s: structures %s, alive %s, calls %s, kills %s, gate %s" % [Game.match_time,
		str(left), str(alive), str(calls), str(_kills), ts.gate_state if ts != null else "-"])


func _record_pack_lifetime() -> void:
	if _pack_spawned != -INF:
		_pack_seconds.append(snappedf(Game.match_time - _pack_spawned, 0.01))
		_pack_spawned = -INF


func _on_team_out(t: int, by: int) -> void:
	if _duel.is_empty():
		_duel = {"out": t, "by": by, "start_min": snappedf(Game.match_time / 60.0, 0.01), "alive_samples": [0, 0, 0],
			"side_samples": [0, 0, 0], "side_cs": [0, 0, 0], "side_structures_lost": [0, 0, 0], "other_structures_lost": [0, 0, 0],
			"level": _avg_by_team("level"), "gold": _avg_by_team("gold_earned")}


## True on the plating of a lane the map built toward the team that is out.
func _on_side(p: Vector3) -> bool:
	for l in Game.map_info["lanes"]:
		if l.has_team(_duel.out) and l.distance_to(p) <= l.width * 0.5 + 3.0:
			# Not inside the base the two lanes of a surviving team share.
			var home: int = l.enemy_of(_duel.out)
			return l.team_progress(home, p) > 12.0
	return false


func _sample_duel(champs: Array) -> void:
	for c in champs:
		if c.alive and c.team != _duel.out:
			_duel.alive_samples[c.team] += 1
			if _on_side(c.global_position):
				_duel.side_samples[c.team] += 1


func _on_unit_died(u, killer) -> void:
	if u is SalvageDrone and Game.team_systems != null and Game.team_systems.drones_alive() == 0:
		_record_pack_lifetime()
	if u is Minion:
		var nearby := {}
		for c in Game.units:
			if is_instance_valid(c) and c.is_champion and c.alive and c.team != u.team:
				if Game.flat_dist(c.global_position, u.global_position) <= Game.XP_SHARE_RADIUS:
					_cs_near[c] = _cs_near.get(c, 0) + 1
					nearby[c.team] = true
		if BotTeamPlan.is_lane_minion(u):
			var bucket := int(Game.match_time / 300.0)
			for t in _teams():
				while _lane_minions_died[t].size() <= bucket:
					_lane_minions_died[t].append(0)
					_lane_minions_unattended[t].append(0)
				if t != u.team:
					_lane_minions_died[t][bucket] += 1
					if not nearby.has(t):
						_lane_minions_unattended[t][bucket] += 1
	if is_instance_valid(killer) and killer.is_pet:
		killer = killer.owner_champ
	var kc = killer if killer != null and is_instance_valid(killer) and killer.is_champion else null
	if not _duel.is_empty() and u is Minion and kc != null and _on_side(u.global_position):
		_duel.side_cs[kc.team] += 1
	if u.is_structure and u.team >= 0 and u.team < 3:
		if u is Tower:
			_towers_lost[u.team] += 1
		_structures_lost[u.team] += 1
		if _first_structure < 0.0:
			_first_structure = Game.match_time
		_structure_log.append({"t": Game.match_time, "team": u.team})
		if not _duel.is_empty() and u.team != _duel.out:
			_duel["side_structures_lost" if _on_side(u.global_position) else "other_structures_lost"][u.team] += 1
	if u.is_champion:
		var source = u.death_finisher
		if is_instance_valid(source) and source.is_pet:
			source = source.owner_champ
		if source is Decoy and is_instance_valid(source.maker):
			source = source.maker
		var kind := "other"
		if is_instance_valid(source):
			if source.is_champion and source.team != u.team:
				kind = "voyager"
			elif source is Tower:
				kind = "tower"
			elif source is Minion:
				kind = "minion"
			elif source.is_monster:
				kind = "monster"
		_deaths_by[kind][u.team] += 1
		if u.last_kill_credited:
			_stray_credited[u.team] += 1
		if kc != null and kc.team != u.team:
			_kills[kc.team] += 1
			# A death with more enemy than allied Voyagers within 12 m (the
			# victim counts as one ally): a fight it should not have been in.
			var allies := 1
			var foes := 0
			for o in _champs():
				if o != u and o.alive and Game.flat_dist(o.global_position, u.global_position) <= FIGHT_RADIUS:
					if o.team == u.team:
						allies += 1
					else:
						foes += 1
			if foes > allies:
				_deaths_outnumbered += 1
				_outnumbered_by_team[u.team] += 1
			_kill_log.append({"t": Game.match_time, "team": kc.team, "pos": u.global_position})
		for t in Game.units:
			if is_instance_valid(t) and t.alive and t is Tower and t.team != u.team \
					and Game.flat_dist(t.global_position, u.global_position) <= t.attack_range + t.radius + 1.0:
				_tower_deaths += 1
				break
	elif u.is_monster and kc != null:
		if _first_camp < 0.0 and not (u is SalvageDrone):
			_first_camp = Game.match_time
		_monsters[kc] = int(_monsters.get(kc, 0)) + 1
		if u is SalvageDrone:
			_drone_kills[kc.team] += 1
		elif u.camp != null and is_instance_valid(u.camp) and u.camp.is_major:
			_major_kills[kc.team] += 1


func _champs() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.alive)


func _contest_counts() -> Dictionary:
	var contests := {"drones": 0, "gate": 0, "arena": 0, "major": 0, "reactor": 0}
	for k in _contested:
		# Keep the historical arena bucket for the Leviathan, now fought at the gate pit.
		if String(k).begins_with("leviathan"):
			contests.arena += 1
			continue
		for kind in contests:
			if String(k).begins_with(kind):
				contests[kind] += 1
	return contests


## Live neutral objectives as {key, pos}: one key per spawn, so a contest
## is counted once per objective spawn.
func _live_objectives() -> Array:
	var out := []
	var ts = Game.team_systems
	var pits: Dictionary = Game.map_info.get("pits", {})
	if ts != null:
		if ts.drones_alive() > 0:
			var pit: Vector3 = ts.drone_pit()
			out.append({"key": "drones%d" % ts.drone_packs_spawned, "pos": pit})
		if ts.gate_state in ["ready", "fight"]:
			out.append({"key": "gate%d" % (ts.gate_wins[0] + ts.gate_wins[1]) + ts.gate_state, "pos": pits.get("relay", Vector3.ZERO)})
		if ts.gate_state == "fight" and is_instance_valid(ts.beast):
			out.append({"key": "leviathan%d" % (ts.gate_wins[0] + ts.gate_wins[1]), "pos": ts.beast.global_position})
	# The capture objective (The Delta's Reactor, The Spire's Beacon) while open.
	var r := Game.reactor()
	if r != null and r.state == "ready":
		out.append({"key": "reactor%d" % (r.captures[0] + r.captures[1] + r.captures[2]), "pos": r.global_position})
	for c in Game.map_info.get("camps", []):
		if is_instance_valid(c) and c.is_major and c.is_alive():
			out.append({"key": "major%d@%d" % [c.get_instance_id(), int(c.get_meta("spawns", 0))], "pos": c.global_position})
	return out


func _sample() -> void:
	var now: float = Game.match_time
	var champs := _champs()
	if _knockout >= 0.0 and now >= _knockout * 60.0 and Game.team_count == 3 and Game.eliminated.is_empty():
		Game.eliminate_team(Game.TEAM_RED, Game.TEAM_BLUE)
	if not _duel.is_empty():
		_sample_duel(champs)
	if _trace_adv > 0.0 and now >= _trace_next:
		_trace_next = now + _trace_adv
		var alive := [0, 0, 0]
		for c in champs:
			if c.alive:
				alive[c.team] += 1
		if alive[0] != alive[1]:
			var t := 0 if alive[0] > alive[1] else 1
			var l = Game.lanes[0]
			var front := 0.0
			for u in Game.units:
				if is_instance_valid(u) and u.alive and u is Minion and u.team == t:
					front = maxf(front, l.team_progress(t, u.global_position))
			var tw = BotTeamPlan.for_team(t)._front_structure(l)
			var line := "A %5.0f t%d %dv%d call=%s wave s%.0f tower s%.0f hp%.0f |" % [now, t, alive[t], alive[1 - t], BotTeamPlan.for_team(t).objective, front,
				l.team_progress(t, tw.global_position) if tw != null else -1.0, tw.hp if tw != null else -1.0]
			for n in Game.world.get_children():
				if n is BotAI and n.champ != null and is_instance_valid(n.champ) and n.champ.team == t:
					line += " s%.0f hp%.0f %s |" % [l.team_progress(t, n.champ.global_position), 100.0 * n.champ.hp / n.champ.max_hp, n.note if n.champ.alive else "DEAD"]
			for c in champs:
				if c.team != t and c.alive:
					line += " E s%.0f hp%.0f" % [l.team_progress(t, c.global_position), 100.0 * c.hp / c.max_hp]
			print(line)
	if _trace > 0.0 and now >= _trace_next:
		_trace_next = now + _trace
		var line := "T %5.0f" % now
		for n in Game.world.get_children():
			if n is BotAI and n.champ != null and is_instance_valid(n.champ):
				var c = n.champ
				var l = n._lane()
				var minions := 0
				for u in Game.units:
					if is_instance_valid(u) and u.alive and u is Minion and u.team == c.team:
						minions += 1
				var near_d := 99.0
				var low := 999.0
				for u in Game.units:
					if is_instance_valid(u) and u.alive and u is Minion and u.team != c.team:
						near_d = minf(near_d, Game.flat_dist(u.global_position, c.global_position))
						low = minf(low, u.hp)
				line += " | t%d %s L%d hp%3.0f mp%3.0f s%5.1f cs%d m%d r%.1f ad%.0f emin d%.1f low%.0f %s" % [c.team, c.data.display_name.left(6), c.level, 100.0 * c.hp / c.max_hp, 100.0 * c.mana / maxf(c.max_mana, 1.0),
					l.team_progress(0, c.global_position) if l != null else -1.0, c.cs, minions, c.attack_range, c.attack_damage, near_d, low, n.note if c.alive else "DEAD"]
		print(line)
	# What every bot is doing (BotAI.note), as a share of its samples.
	for n in Game.world.get_children():
		if n is BotAI and n.champ != null and is_instance_valid(n.champ):
			var what: String = n.note if n.champ.alive else "dead"
			if n.champ.alive and n.champ.at_fountain():
				what = "base"
			_activity[what] = int(_activity.get(what, 0)) + 1
			_activity_n += 1
	for n in Game.world.get_children():
		if n is JungleAI and n.champ != null:
			var what := "dead"
			var c = n.champ
			if c.alive:
				if c.at_fountain() or c.is_recalling():
					what = "base"
				elif BotTeamPlan.for_team(c.team).has(c):
					what = "objective"
				elif n.gank_target != null:
					what = "gank"
				elif c.attack_target != null and is_instance_valid(c.attack_target) and c.attack_target.is_monster:
					what = "camp_hit"
				elif n.camp != null:
					what = "camp_walk"
				elif Game.nearest_lane(c.global_position) != null and Game.nearest_lane(c.global_position).distance_to(c.global_position) < 6.0:
					what = "lane"
				else:
					what = "walk"
			_jungle_time[what] = int(_jungle_time.get(what, 0)) + 1
	var beacon = Game.reactor()
	if beacon != null and beacon.state == "ready":
		_beacon_open_samples += 1
	var objs := _live_objectives()
	if not objs.is_empty():
		_objective_alive_samples += 1
	# Track major camp spawns for contest keys.
	for c in Game.map_info.get("camps", []):
		if is_instance_valid(c) and c.is_major:
			var alive: bool = c.is_alive()
			if alive and not c.get_meta("was_alive", false):
				c.set_meta("spawns", int(c.get_meta("spawns", 0)) + 1)
			c.set_meta("was_alive", alive)
	# Objective contests: two or more teams near a live objective.
	for o in objs:
		var near := {}
		for c in champs:
			var p: Vector3 = o.pos
			var inside: bool = Game.flat_dist(c.global_position, p) <= CONTEST_DIST or (String(o.key).begins_with("arena") and Game.in_arena(c.global_position))
			if inside:
				near[c.team] = true
		if near.size() >= 2 and not _contested.has(o.key):
			_contested[o.key] = now
			if String(o.key).begins_with("drones") and _first_drone_contest < 0.0:
				_first_drone_contest = now
	# Engaged champions.
	var engaged := []
	for c in champs:
		for k in c.assist_marks:
			if is_instance_valid(k) and k.team != c.team and now - float(c.assist_marks[k]) <= ENGAGED_WINDOW:
				engaged.append(c)
				break
	if engaged.is_empty():
		return
	# Cluster engaged champions by proximity.
	var seen := {}
	for c in engaged:
		if seen.has(c):
			continue
		var group := [c]
		seen[c] = true
		var i := 0
		while i < group.size():
			for o in engaged:
				if not seen.has(o) and Game.flat_dist(o.global_position, group[i].global_position) <= FIGHT_RADIUS:
					seen[o] = true
					group.append(o)
			i += 1
		var teams := {}
		var center := Vector3.ZERO
		for g in group:
			teams[g.team] = true
			center += g.global_position
		if teams.size() < 2:
			continue
		center /= group.size()
		var present := {}
		for o in champs:
			if Game.flat_dist(o.global_position, center) <= FIGHT_RADIUS:
				present[o.team] = int(present.get(o.team, 0)) + 1
		var sides := 0
		for t in present:
			if present[t] >= 2:
				sides += 1
		var is_tf: bool = sides >= 2 and group.size() >= 3
		var at_obj := false
		for o in objs:
			if Game.flat_dist(center, o.pos) <= OBJECTIVE_FIGHT_DIST:
				at_obj = true
		if Game.in_arena(center):
			at_obj = true
		_note_fight(now, center, present, is_tf, at_obj)


func _note_fight(now: float, center: Vector3, present: Dictionary, is_tf: bool, at_obj: bool) -> void:
	var n := 0
	for t in present:
		n += present[t]
	for f in _fights:
		if now - f.end <= MERGE_GAP and Game.flat_dist(f.pos, center) <= MERGE_DIST:
			f.end = now
			f.pos = center
			f.most = maxi(f.most, n)
			f.team_fight = f.team_fight or is_tf
			f.objective = f.objective or at_obj
			return
	_fights.append({"start": now, "end": now, "pos": center, "most": n, "team_fight": is_tf, "objective": at_obj})


func _report(wall_s: float) -> String:
	var minutes: float = Game.match_time / 60.0
	var tfs := _fights.filter(func(f): return f.team_fight)
	var obj_fights := _fights.filter(func(f): return f.objective)
	var obj_tfs := _fights.filter(func(f): return f.objective and f.team_fight)
	var nt := _teams().size()
	var jungle_cs := []
	var jungler_cs := []
	jungle_cs.resize(nt)
	jungle_cs.fill(0)
	jungler_cs.resize(nt)
	jungler_cs.fill(0)
	for u in Game.units:
		if not (is_instance_valid(u) and u.is_champion):
			continue
		jungle_cs[u.team] += int(_monsters.get(u, 0))
		var is_jungler := false
		for n in Game.world.get_children():
			if n is JungleAI and n.champ == u:
				is_jungler = true
		if is_jungler:
			jungler_cs[u.team] += int(_monsters.get(u, 0))

	# Pushing: structures each team lost (towers, lane gates and the core).
	var structures_left := []
	structures_left.resize(nt)
	structures_left.fill(0)
	for u in Game.units:
		if is_instance_valid(u) and u.is_structure and u.hp > 0.0 and u.team < nt:
			structures_left[u.team] += 1

	# Won team fights (one side got 2+ more kills in it) and how many of those
	# the winner turned into a structure within 90 s.
	var won_fights := 0
	var converted := 0
	for f in tfs:
		var k := [0, 0, 0]
		for e in _kill_log:
			if e.t >= f.start - 1.0 and e.t <= f.end + 3.0 and Game.flat_dist(e.pos, f.pos) <= MERGE_DIST:
				k[e.team] += 1
		var w := -1
		for t in nt:
			var others := 0
			for o in nt:
				if o != t:
					others = maxi(others, k[o])
			if k[t] >= others + 2:
				w = t
		if w < 0:
			continue
		won_fights += 1
		for sd in _structure_log:
			if sd.team != w and sd.t >= f.start and sd.t <= f.end + 90.0:
				converted += 1
				break

	var contests := _contest_counts()
	var ts = Game.team_systems
	var deaths_by := {}
	for kind in _deaths_by:
		deaths_by[kind] = _deaths_by[kind].slice(0, nt)
	var jammer_capture_seconds := {}
	for jammer in Game.jammers:
		if jammer.captured:
			jammer_capture_seconds[1 - jammer.team] = snappedf(jammer.capture_time, 0.1)
	_record_pack_lifetime() # Include any pack still alive at the end.
	var summary := {
		"bonds": Game.synergies.fire_counts() if is_instance_valid(Game.synergies) else {},
		"bond_uptime_s": Game.synergies.uptime_seconds() if is_instance_valid(Game.synergies) else {},
		"jammer_capture_seconds": jammer_capture_seconds,
		"sim": "bot_sim_delta" if _delta else ("bot_sim_spire_%dv%d" % [_size, _size] if _spire else "bot_sim_5v5"),
		"map": Game.map_id,
		"team_size": _size,
		"avg_level": _avg_by_team("level"),
		"avg_gold_earned": _avg_by_team("gold_earned"),
		"avg_cs": _avg_by_team("cs"),
		"lane_minions_died": _lane_minions_died.slice(0, Game.team_count),
		"lane_minions_unattended": _lane_minions_unattended.slice(0, Game.team_count),
		"game_minutes": snappedf(minutes, 0.01),
		"calldowns": Game.team_systems.calldown_usage.slice(0, Game.team_count) if Game.team_systems != null else [],
		"wall_seconds": snappedf(wall_s, 0.1),
		"winner": _winner,
		"roster_seed": _roster_seed,
		"swapped": _swap_sides,
		"rotate": _rotate,
		"rosters": _rosters(),
		"inventories": _inventories(),
		"solo_lanes": _solo_lanes.map(func(row): return row.summary()),
		"kills": _kills.slice(0, nt),
		"koi_log": _koi_log,
		"first_camp_kill_s": _first_camp,
		"kill_times": _kill_log.map(func(k): return snappedf(k.t, 1.0)),
		"deaths_by": deaths_by,
		"stray_credited": _stray_credited.slice(0, nt),
		"skirmishes": _fights.size(),
		"team_fights": tfs.size(),
		"objective_fights": obj_fights.size(),
		"objective_team_fights": obj_tfs.size(),
		"objective_contests": contests,
		"objective_contests_total": _contested.size(),
		"first_drone_contest_min": snappedf(_first_drone_contest / 60.0, 0.1) if _first_drone_contest >= 0.0 else -1,
		"jungle_cs": jungle_cs,
		"jungler_cs": jungler_cs,
		"major_camps_taken": _major_kills.slice(0, nt),
		"drone_kills": _drone_kills.slice(0, nt),
		"drone_pack_seconds": _pack_seconds,
		"objective_stalls": _teams().map(func(t): return BotTeamPlan.for_team(t).objective_stalls),
		"drone_packs_taken": ts.packs_taken if ts != null else [],
		"gate_wins": ts.gate_wins if ts != null else [],
		"drone_packs_spawned": ts.drone_packs_spawned if ts != null else 0,
		"jungle_time": _jungle_time,
		"activity_pct": _activity_pct(),
		"reactor_captures": Game.reactor().captures.slice(0, nt) if Game.reactor() != null else [],
		"towers_lost": _towers_lost.slice(0, nt),
		"structures_lost": _structures_lost.slice(0, nt),
		"first_structure_min": snappedf(_first_structure / 60.0, 0.1) if _first_structure >= 0.0 else -1,
		"structures_left": structures_left,
		"kills_converted": _kills_converted(),
		"deaths_outnumbered": _deaths_outnumbered,
		"beacon_open_seconds": snappedf(_beacon_open_samples * SAMPLE, 0.1),
		"won_team_fights": won_fights,
		"won_fights_converted": converted,
		"tower_deaths": _tower_deaths,
	}
	if not _duel.is_empty():
		_duel["minutes"] = snappedf(minutes - _duel.start_min, 0.01)
		summary["final_duel"] = _duel
	if _team_metrics:
		summary["deaths_outnumbered_by_team"] = _outnumbered_by_team.slice(0, nt)
	return ("summary: %.1f min (%.0f s wall), winner %d, kills %s, deaths_by %s, stray_credited %s, %d skirmishes, %d team fights, %d objective fights (%d team fights), %d objective contests %s, jungle CS %s (junglers %s), major camps %s, drone packs %s, gate wins %s, structures lost %s (first at %.1f min), structures left %s"
		% [minutes, wall_s, _winner, str(summary.kills), str(deaths_by), str(summary.stray_credited), _fights.size(), tfs.size(), obj_fights.size(), obj_tfs.size(),
		_contested.size(), str(contests), str(jungle_cs), str(jungler_cs), str(summary.major_camps_taken), str(summary.drone_packs_taken), str(summary.gate_wins), str(summary.structures_lost), _first_structure / 60.0, str(structures_left)]) \
		+ "\nactivity: " + str(summary.activity_pct) \
		+ "\nSIM_JSON " + JSON.stringify(summary) + _write(summary)


## Voyager kills after which the killer's team took an enemy structure
## within 60 s: how often a kill is turned into progress toward the core.
func _kills_converted() -> int:
	var n := 0
	for k in _kill_log:
		for st in _structure_log:
			if st.team != k.team and st.t >= k.t and st.t - k.t <= 60.0:
				n += 1
				break
	return n


## Share of all bot time (percent) by what the bots were doing, largest first.
func _activity_pct() -> Dictionary:
	var keys := _activity.keys()
	keys.sort_custom(func(a, b): return _activity[a] > _activity[b])
	var out := {}
	for k in keys:
		out[k] = snappedf(100.0 * _activity[k] / maxf(1.0, _activity_n), 0.1)
	return out


func _write(summary: Dictionary) -> String:
	if _out == "":
		return ""
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(summary, "  "))
	return ""


## --items: what each champion holds, as {item id: count} (stacks counted).
func _holdings(c) -> Dictionary:
	var out := {}
	var inv = c.inventory
	if inv == null:
		return out
	for i in inv.slots.size():
		var it = inv.slots[i]
		if it != null:
			out[it.id] = int(out.get(it.id, 0)) + maxi(1, inv.count_at(i))
	if inv.ward != null:
		out[inv.ward.id] = int(out.get(inv.ward.id, 0)) + 1
	return out


## Shop.buy emits after each transaction, including multiple buys in one tick.
## Observe before the first bot tick so slot reuse cannot reorder purchases.
func _watch_inventory(node: Node) -> void:
	if node is Champion and not node.inventory_changed.is_connected(_record_inventory):
		node.inventory_changed.connect(_record_inventory)


## Reconcile initial holdings and changes outside the shop using the same snapshot.
func _sample_items() -> void:
	for c in Game.units:
		if not (is_instance_valid(c) and c.is_champion):
			continue
		_record_inventory(c)


func _record_inventory(c) -> void:
	var now := _holdings(c)
	var last: Dictionary = _inv_last.get(c.get_instance_id(), {})
	for id in now:
		for _n in maxi(0, int(now[id]) - int(last.get(id, 0))):
			var it := Shop.get_item(id)
			if not _buys.has(c.get_instance_id()):
				_buys[c.get_instance_id()] = []
			_buys[c.get_instance_id()].append([snappedf(Game.match_time, 0.5), id])
			if _items_path == "":
				continue
			_item_events.append({"t": snappedf(Game.match_time, 0.5), "champ": c.unit_name,
				"class": c.data.champion_class if c.data != null else "", "team": c.team, "ev": "buy", "item": id,
				"tier": it.tier if it != null else "", "cost": it.cost if it != null else 0, "gold_left": c.gold,
				"level": c.level, "earned": int(c.stats.gold_earned)})
	for id in last:
		if _items_path == "":
			break
		for _n in maxi(0, int(last[id]) - int(now.get(id, 0))):
			_item_events.append({"t": snappedf(Game.match_time, 0.5), "champ": c.unit_name,
				"team": c.team, "ev": "gone", "item": id, "gold_left": c.gold})
	_inv_last[c.get_instance_id()] = now


func _write_items() -> void:
	var finals := []
	for c in Game.units:
		if is_instance_valid(c) and c.is_champion:
			finals.append({"champ": c.unit_name, "class": c.data.champion_class if c.data != null else "",
				"team": c.team, "level": c.level, "gold": c.gold, "earned": int(c.stats.gold_earned), "items": _holdings(c)})
	var f := FileAccess.open(_items_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"minutes": Game.match_time / 60.0, "winner": _winner, "events": _item_events, "final": finals}, "  "))


## The Delta: three teams of three (named by --roster, drawn by --roster-seed or
## the default match's), turned _rotate bases round.
func _seat_three_teams(setup: MatchSetup) -> bool:
	var size := MatchSetup.THREE_TEAM_SIZE
	var lineups := [setup.blue_team.slice(0, size), setup.red_team.slice(0, size), setup.green_team.slice(0, size)]
	if _roster_spec != "":
		lineups = _named_teams(_roster_spec)
	elif _roster_seed >= 0:
		var pool := _shuffled_pool()
		lineups = [pool.slice(0, size), pool.slice(size, size * 2), pool.slice(size * 2, size * 3)]
	if lineups.size() != 3 or lineups.any(func(l): return l.size() != size):
		return false
	var seats := [[], [], []]
	for k in 3:
		seats[(k + _rotate) % 3] = lineups[k]
	Game.picked_champion = seats[0][0]
	Game.picked_bot_champions = [[null] + seats[0].slice(1), seats[1], seats[2]]
	return true


## Every Voyager in an order fixed by --roster-seed.
func _shuffled_pool() -> Array:
	var pool: Array = ChampionSelect.find_champions()
	pool.sort_custom(func(a, b): return a.resource_path < b.resource_path)
	var rng := RandomNumberGenerator.new()
	rng.seed = _roster_seed
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool


## --roster-seed: ten different Voyagers, five a side, the same ten for the
## same seed. --swap-sides trades the two teams.
func _pick_random_rosters() -> bool:
	var pool := _shuffled_pool()
	if _size < 1 or pool.size() < _size * 2:
		return false
	if _feature_solo and _feature.size() >= 1:
		# One featured Voyager a seed, the other nine random (no other featured one).
		var solo: String = _feature[_roster_seed % _feature.size()]
		var others := pool.filter(func(d): return not _feature.has(d.resource_path.get_file().get_basename()))
		for d in pool:
			if d.resource_path.get_file().get_basename() == solo:
				others.insert(0, d)
				break
		if others.size() < _size * 2 or others[0].resource_path.get_file().get_basename() != solo:
			return false
		pool = others
	elif _feature.size() >= 2:
		# Featured Voyagers: seed N pits feature[N % n] against feature[N+1 % n].
		var n := _feature.size()
		var want := [_feature[_roster_seed % n], _feature[(_roster_seed + 1) % n]]
		for k in 2:
			for i in pool.size():
				if pool[i].resource_path.get_file().get_basename() == want[k]:
					var slot := 0 if k == 0 else _size
					var tmp3 = pool[slot]
					pool[slot] = pool[i]
					pool[i] = tmp3
					break
	if _lane_policy != "" and _size == 5:
		_seat_trained_laners(pool)
	var a: Array = pool.slice(0, _size)
	var b: Array = pool.slice(_size, _size * 2)
	if _swap_sides:
		var tmp2 := a
		a = b
		b = tmp2
	Game.picked_champion = a[0]
	Game.picked_bot_champions = [[null] + a.slice(1), b, []]
	return true


## --lane-policy: gives both teams' solo lanes (Middle and Bottom) to Voyagers the
## policy trained on, still by --roster-seed. `pool` starts with the two teams.
func _seat_trained_laners(pool: Array) -> void:
	var known: Array = LanePolicyPilot.load_model(_lane_policy).get("voyagers", []).map(func(id): return LanePolicyPilot.roster[id])
	var trained := pool.filter(func(d): return known.has(d))
	if trained.size() < 4:
		return
	for k in 4:
		var seat: int = [1, 2, _size + 1, _size + 2][k]
		var from := pool.find(trained[k])
		var out = pool[seat]
		pool[seat] = trained[k]
		pool[from] = out


## --roster: the two named teams (data file names), five a side or --team-size
## on The Spire. False if a name is unknown or a team is the wrong size.
func _pick_named_rosters() -> bool:
	var teams := _named_teams(_roster_spec)
	if teams.size() != 2 or teams[0].size() != _size or teams[1].size() != _size:
		return false
	Game.picked_champion = teams[0][0]
	Game.picked_bot_champions = [[null] + teams[0].slice(1), teams[1], []]
	return true


## "a,b/c,d" as lists of Voyagers, or an empty list if a name is unknown or
## plays twice.
func _named_teams(spec: String) -> Array:
	var by_name := {}
	for d in ChampionSelect.find_champions():
		by_name[d.resource_path.get_file().get_basename()] = d
	var teams := []
	for side in spec.split("/", false):
		var t := []
		for n in side.split(",", false):
			if not by_name.has(n):
				return []
			t.append(by_name[n])
			by_name.erase(n)
		teams.append(t)
	return teams


## Each team's Voyagers by data file name, e.g. [["beepis", ...], [...]].
func _rosters() -> Array:
	var out := []
	for t in _teams():
		out.append([])
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team < out.size():
			out[u.team].append(u.data.resource_path.get_file().get_basename())
	return out


## What each team's Voyagers hold when the match ends: per team, a list of
## {"voyager": data file name, "items": [item ids, repeats for stacks],
## plus level, K/D/A, CS, gold earned, damage, healing, shielding and CC}.
func _inventories() -> Array:
	var out := []
	for t in _teams():
		out.append([])
	for u in Game.units:
		if not (is_instance_valid(u) and u.is_champion and u.team < out.size()):
			continue
		var ids := []
		var held := _holdings(u)
		for id in held:
			for _n in int(held[id]):
				ids.append(id)
		var row := {"voyager": u.data.resource_path.get_file().get_basename(), "items": ids,
			"level": u.level, "kills": u.kills, "deaths": u.deaths, "assists": u.assists, "cs": u.cs, "cs_near": _cs_near.get(u, 0)}
		var st = u.stats
		if st != null:
			row["gold"] = int(st.gold_earned)
			row["gold_by_source"] = MatchStats.whole_gold(st.gold_by_source)
			row["damage_to_voyagers"] = int(st.damage_to_champions_total())
			row["damage_taken"] = int(MatchStats._sum(st.damage_taken))
			row["damage_to_structures"] = int(st.damage_to_structures)
			row["healing_allies"] = int(st.healing_allies)
			row["shielding_allies"] = int(st.shielding_allies)
			row["cc_seconds"] = snappedf(st.cc_seconds, 0.1)
			row["monsters"] = st.monsters
			row["wards"] = st.wards_placed
		if u.has_meta(&"bot_build_id"):
			row["build_id"] = u.get_meta(&"bot_build_id")
		row["casts"] = u.cast_counts.duplicate()
		row["buys"] = _buys.get(u.get_instance_id(), [])
		out[u.team].append(row)
	return out


## Per team, the average of `key` ("level", "cs" or "gold_earned") over its
## Voyagers at the end of the match, to compare pacing across team sizes.
func _avg_by_team(key: String) -> Array:
	var out := []
	for t in _teams():
		var total := 0.0
		var n := 0
		for u in Game.units:
			if not (is_instance_valid(u) and u.is_champion and u.team == t):
				continue
			n += 1
			if key == "gold_earned":
				total += u.stats.gold_earned if u.stats != null else 0.0
			else:
				total += float(u.get(key))
		out.append(snappedf(total / maxf(n, 1), 0.1))
	return out
