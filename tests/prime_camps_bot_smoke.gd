extends Node
## Headless test for jungle bots on Relay Prime's new camps. Run from the
## project folder:
##   godot --headless --path . res://tests/prime_camps_bot_smoke.tscn
## Plays a 5v5 with one blue jungle bot and checks that it knows each new
## camp kind (Overclock Sentinel, Raider pack, Scrap scouts) by its CampData
## file, routes to them with the bot_tuning camp bonus (the Sentinel buff
## first), leaves the Sentinel alone while it still holds most of the
## Overclock buff, and clears a camp of each kind on its own side. A camp
## file that hasn't landed yet is stood in for by minor_camp.tres under that
## file's path, at a plain camp's spot until the map places the kind. Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 8.0
const KINDS := ["overclock_sentinel_camp", "raider_pack_camp", "scrap_scouts_camp"]

var _failures := 0
var _jungler = null
## Monsters of the camp under test that the jungle bot killed.
var _kills := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


## The camp's data from its file, or minor_camp.tres standing in under that path.
func _camp_data(kind: String) -> CampData:
	var path := "res://data/map/%s.tres" % kind
	if ResourceLoader.exists(path):
		return load(path)
	print("INFO  %s.tres not on this branch yet: minor_camp.tres stands in" % kind)
	var d: CampData = load("res://data/map/minor_camp.tres").duplicate()
	d.take_over_path(path)
	return d


func _make_camp(kind: String, pos: Vector3) -> JungleCamp:
	var c := ThreeLaneMap._camp(get_tree().current_scene, pos, _camp_data(kind), false)
	c.model_id = c.data.model_id
	return c


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	var champions := ChampionSelect.find_champions()
	var pick: ChampionData = null
	for d in champions:
		if d.champion_class in ["Fighter", "Marksman", "Assassin"] and d != Game.picked_champion:
			pick = d
			break
	Game.picked_bot_champions = [[null, pick], []]
	Game.picked_bot_lanes = [[MatchSetup.LANE_AUTO, MatchSetup.LANE_JUNGLE, 0, 1, 2], []]
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	for n in get_tree().root.find_children("*", "", true, false):
		if n is JungleAI and n.champ.team == Game.TEAM_BLUE:
			_jungler = n
	_check(_jungler != null, "blue has a jungle bot")
	if _jungler == null:
		return
	Game.player.set_process(false)
	Game.unit_died.connect(_on_died)
	var champ = _jungler.champ
	var tune: BotTuning = _jungler.tune

	# Its own side's camp nearest its fountain: the test camps go there.
	var spot := Vector3.ZERO
	var best := INF
	for c in Game.map_info.get("camps", []):
		if c.is_major or not _jungler._own_side(c.global_position):
			continue
		var d := Game.flat_dist(c.global_position, champ.spawn_point)
		if d < best:
			best = d
			spot = c.global_position
	_check(best < INF, "found a camp spot on blue's side")

	print("\n== Camp kinds and routing")
	var plain := ThreeLaneMap._camp(get_tree().current_scene, spot, load("res://data/map/minor_camp.tres"), false)
	_check(JungleAI.camp_kind(plain) == "minor_camp" and _jungler.camp_bonus(plain) == 0.0, "a plain minor camp gets no bonus")
	var typed := {}
	for k in KINDS:
		typed[k] = _make_camp(k, spot)
	if champ.level < tune.camp_bonus_level:
		_check(_jungler.camp_bonus(typed["overclock_sentinel_camp"]) == 0.0, "no camp bonus before level %d: the opening clears the nearest camps" % tune.camp_bonus_level)
	if champ.level < tune.buff_camp_level:
		_check(not _jungler._can_take(typed["overclock_sentinel_camp"]), "leaves the Sentinel alone before level %d" % tune.buff_camp_level)
	# Strong enough for any camp (no balance check here): level 9.
	while champ.level < 9:
		champ.gain_xp(200.0)
	for k in KINDS:
		_check(JungleAI.camp_kind(typed[k]) == k, "%s is known by its file" % k)
		_check(is_equal_approx(_jungler.camp_bonus(typed[k]), float(tune.camp_bonus.get(k, 0.0))), "%s gets its bot_tuning bonus (%.1f s)" % [k, _jungler.camp_bonus(typed[k])])
	var sentinel: JungleCamp = typed["overclock_sentinel_camp"]
	# Compare the bonuses alone by making every test camp due now.
	for c in typed.values() + [plain]:
		c._timer = 0.0
		c.known_spawn_at.fill(0.0)
	_check(_jungler._route_cost(sentinel) < _jungler._route_cost(plain), "the Sentinel routes ahead of a plain camp at the same spot")
	for k in KINDS:
		if k != "overclock_sentinel_camp":
			_check(_jungler._route_cost(sentinel) < _jungler._route_cost(typed[k]), "the Sentinel routes ahead of %s" % k)

	print("\n== Overclock buff")
	if "overclock_time" in champ and sentinel.data.get("buff_id") == "overclock":
		champ.overclock_time = tune.buff_camp_hold_seconds + 30.0
		_check(not _jungler._can_take(sentinel), "skips the Sentinel while it holds most of the buff")
		champ.overclock_time = tune.buff_camp_hold_seconds - 5.0
		_check(_jungler._can_take(sentinel), "goes back for the Sentinel once the buff is running low")
		champ.overclock_time = 0.0
	else:
		print("INFO  the Overclock buff isn't on this branch yet: buff checks skipped")
		_check(_jungler._can_take(sentinel), "the Sentinel is takeable without the buff")
	for c in typed.values():
		c.queue_free()
	plain.queue_free()

	print("\n== Clearing each kind")
	_bench_enemies()
	# Only the camp under test is in the jungle: the others are taken out.
	var originals: Array = Game.map_info["camps"]
	for c in originals:
		for m in c.monsters:
			if is_instance_valid(m):
				m.queue_free()
		c.monsters = []
		c.set_process(false)
	Engine.time_scale = SPEED
	for k in KINDS:
		# Where the map places this kind on blue's side, once it does.
		var at := spot
		for o in originals:
			if JungleAI.camp_kind(o) == k and _jungler._own_side(o.global_position):
				at = o.global_position
				print("INFO  %s placed by the map at (%.0f, %.0f)" % [k, at.x, at.z])
		var c := _make_camp(k, at)
		Game.map_info["camps"] = [c]
		champ.hp = champ.max_hp
		_kills = 0
		await _wait(0.5)
		c._timer = 0.1
		var t0 := Game.match_time
		while Game.match_time - t0 < 60.0 and (c.monsters.is_empty() or c.is_alive()):
			await _wait(1.0)
			champ.hp = maxf(champ.hp, champ.max_hp * 0.8)
		var n: int = c.data.count
		_check(not c.monsters.is_empty() and not c.is_alive() and _kills >= n, "jungle bot clears the %s (%d of %d monsters, %.0f s)" % [k, _kills, n, Game.match_time - t0])
		c.set_process(false)
		c.queue_free()
		await _wait(1.0)
	Game.map_info["camps"] = originals
	await _check_koi()


func _check_koi() -> void:
	var koi: PrismKoiCamp = Game.map_info.koi[Game.TEAM_BLUE]
	var champ: Champion = _jungler.champ
	# Start the objective phase just before the first public spawn. Keep the
	# real camp timer, AI decisions, movement and combat running from here.
	Game.match_time = koi.data.first_spawn_seconds - 8.0
	koi._timer = koi.data.first_spawn_seconds - Game.match_time
	koi.known_spawn_at.fill(koi.data.first_spawn_seconds)
	koi.set_process(true)
	champ.global_position = koi.global_position.move_toward(Vector3.ZERO, 20.0)
	champ.hp = champ.max_hp
	champ.mana = champ.max_mana
	champ.stop()
	var active := _make_camp("major_camp", champ.global_position)
	active._spawn()
	Game.vision.rebuild()
	_jungler.camp = active
	_check(_jungler._weakest(active.monsters) != null, "the jungler sees its active camp")
	_check(not _jungler._river_objective(1.0) and _jungler.camp == active, "the upcoming Koi does not interrupt an active clear")
	_jungler.camp = null
	for monster in active.monsters:
		monster.queue_free()
	active.queue_free()
	var rallied := false
	var arrived := false
	var deadline := koi.data.first_spawn_seconds + 5.0
	while Game.match_time <= deadline:
		rallied = rallied or (_jungler._river_target == koi and Game.match_time < koi.data.first_spawn_seconds)
		arrived = arrived or Game.flat_dist(champ.global_position, koi.global_position) <= 4.0
		await get_tree().process_frame
	_check(rallied and arrived, "the jungler rallies before spawn and reaches its Prism Koi by 3:20")
	while Game.match_time < deadline + 40.0 and koi.owner_team == -1:
		await get_tree().process_frame
	_check(koi.owner_team == champ.team and not koi.is_alive(), "the jungler secures its team's Prism Koi")
	if koi.owner_team == champ.team:
		_check(not _jungler._koi_due(koi), "the freshly cleared Koi is not due")
		var far: PrismKoiCamp = Game.map_info.koi[Game.TEAM_RED]
		champ.global_position = far.global_position
		Game.vision.rebuild()
		far.known_spawn_at[champ.team] = Game.match_time + _jungler.tune.koi_rally_lead
		_check(_jungler._safe_koi() != far, "the jungler skips a far-side Koi before it spawns")
		_jungler._river_target = koi
		_jungler._river_deadline = INF
		_jungler._river_objective(0.0)
		_check(_jungler._river_retry_at.get(koi, 0.0) > Game.match_time and _jungler._river_target == null, "aborting a risky Koi defers another attempt")
		Game.match_time = koi.known_spawn_at[champ.team] - _jungler.tune.koi_rally_lead
		_check(_jungler._koi_due(koi), "the same spot becomes due before its known respawn")


## Parks the enemy Voyagers at their fountain and stops them, so the timed
## clears and the Koi chase test the jungler alone. Left running, red bots
## sometimes walk into the river mid-chase and the jungler rightly backs off
## (its danger check), which failed this test at random.
func _bench_enemies() -> void:
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and u.team != _jungler.champ.team:
			u.set_process(false)
			u.global_position = Game.map_info[u.team]["fountain"]
	Game.vision.rebuild()


func _on_died(u, killer) -> void:
	if u.is_monster and killer != null and is_instance_valid(killer) and _jungler != null and killer == _jungler.champ:
		_kills += 1
