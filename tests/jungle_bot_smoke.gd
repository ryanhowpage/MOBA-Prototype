extends Node
## Headless test for bot lineups and the jungle bot. Run from the project folder:
##   godot --headless --fixed-fps 15 --path . res://tests/jungle_bot_smoke.tscn
## Checks that MatchSetup.lineup_for() applies bot champion picks (swapping
## instead of duplicating), that the select screen's Bots rows feed those
## picks and lanes through, then plays a 5v5 with a picked champion and lane
## for bots on both teams (one jungle bot per team) and checks that the
## jungle bots get JungleAI, clear camps for gold and XP, stay off the lanes
## while camps are up, and take the major camps and spend their relay cells once strong enough.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
## jungle bot -> monsters it killed
var _kills := {}
## Major camp monsters killed by champions over the whole run.
var _majors_killed := 0
## Channels the jungle bots started, by label ("Salvaging", "Planting", ...).
var _channels := {}
var _cells_stored := 0
var _cells_spent := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	# Advance on the simulation clock. Wall time varies with the cost of each frame.
	await get_tree().create_timer(game_seconds).timeout


## Whether a champion's class can clear camps fast enough for the jungle checks.
func _can_jungle(d: ChampionData) -> bool:
	return not d.champion_class in ["Enchanter", "Warden"]


func _names(list: Array) -> String:
	return ", ".join(list.map(func(d): return d.display_name))


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var champions := ChampionSelect.find_champions()

	print("\n== Lineup picks")
	var red := setup.roster_for(Game.TEAM_RED, null, 5)
	var outsider: ChampionData = null
	# Low-damage classes can't solo a major camp by 9:00, so the jungle picks skip them.
	for d in champions:
		if _can_jungle(d) and MatchSetup._find(red, d) < 0 and MatchSetup._find(setup.roster_for(Game.TEAM_BLUE, null, 5), d) < 0:
			outsider = d
			break
	var picked := setup.lineup_for(Game.TEAM_RED, null, 5, [null, outsider])
	_check(picked[1] == outsider and picked[0] == red[0], "a bot pick replaces that slot (%s)" % _names(picked))
	picked = setup.lineup_for(Game.TEAM_RED, null, 5, [null, null, red[0]])
	_check(picked[2] == red[0] and picked[0] == red[2], "picking a teammate's Voyager swaps them (%s)" % _names(picked))
	var me: ChampionData = setup.blue_team[0]
	picked = setup.lineup_for(Game.TEAM_BLUE, me, 5, [null, me])
	_check(picked[0] == me and MatchSetup._find(picked.slice(1), me) < 0, "a bot can't take the player's Voyager (%s)" % _names(picked))

	var copy = ResourceLoader.load(me.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	var deck := [me, outsider]
	var randomized := setup.match_lineups([0, 1], copy, 1, [], deck, true)
	_check(randomized[0][0] == copy and randomized[1][0] == outsider, "random bots exclude another resource instance of the player pick")

	print("\n== Select screen")
	Game.picked_random_bots = true
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	var select := ChampionSelect.new()
	select.setup = setup
	add_child(select)
	await get_tree().process_frame
	select._set_team_size(5)
	await get_tree().process_frame
	var toggles := select.find_children("*", "CheckBox", true, false).filter(func(b): return b.text == "Random Bot Voyagers")
	_check(toggles.size() == 1 and toggles[0].button_pressed and select._bot_controls[1][0].champ.disabled, "random bots start selected and disable manual picks")
	toggles[0].button_pressed = false
	_check(not select.random_bots and not select._bot_controls[1][0].champ.disabled, "turning off random bots restores the picker")
	Game.picked_random_bots = false
	var rows: int = select._bot_controls[0].size() + select._bot_controls[1].size()
	_check(rows == 10 and select._bot_controls[0][0] == null, "5v5 shows a bot picker for every slot but yours (%d)" % rows)
	var lane_btn: OptionButton = select._bot_controls[1][3]["lane"]
	_check(lane_btn.visible, "lane pickers show in 5v5")
	var jungle_i := MatchSetup.LANE_CHOICES.keys().find(MatchSetup.LANE_JUNGLE)
	lane_btn.select(jungle_i)
	lane_btn.item_selected.emit(jungle_i)
	var champ_btn: OptionButton = select._bot_controls[1][3]["champ"]
	var oi := champions.find(outsider) + 1
	champ_btn.select(oi)
	champ_btn.item_selected.emit(oi)
	_check(select.bot_champions[1][3] == outsider and select.bot_lanes[1][3] == MatchSetup.LANE_JUNGLE, "picks land in bot_champions / bot_lanes")
	_check(champ_btn.text.contains(outsider.display_name) and lane_btn.text.ends_with("Jungle"), "the bot's dropdowns show the pick and lane")
	select._set_team_size(3)
	await get_tree().process_frame
	_check(select._spire != null and select._bot_controls[1].is_empty(), "below 5v5 The Spire deals its own teams, without lane pickers")
	select.queue_free()

	print("\n== 5v5 with picked bots")
	# Blue slot 1 and red slot 3 jungle, with picked champions; red slot 0 top.
	var bi := (champions.find(outsider) + 3) % champions.size()
	while not _can_jungle(champions[bi]) or champions[bi] == outsider:
		bi = (bi + 1) % champions.size()
	var blue_jungler: ChampionData = champions[bi]
	Game.picked_champion = me
	Game.picked_team_size = 5
	Game.picked_bot_champions = [[null, blue_jungler], [null, null, null, outsider]]
	Game.picked_bot_lanes = [[MatchSetup.LANE_AUTO, MatchSetup.LANE_JUNGLE, 1, 2, 0], [0, 1, 2, MatchSetup.LANE_JUNGLE, 2]]
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	var junglers: Array = []
	var lane_bots := 0
	for n in get_tree().root.find_children("*", "", true, false):
		if n is JungleAI:
			junglers.append(n)
		elif n is BotAI:
			lane_bots += 1
	_check(junglers.size() == 2 and lane_bots == 7, "one jungle bot per team, the rest lane (%d jungle, %d lane)" % [junglers.size(), lane_bots])
	var by_team := {}
	for j in junglers:
		by_team[j.champ.team] = j
	_check(by_team.has(0) and by_team[0].champ.data == blue_jungler, "blue's jungle bot plays the picked Voyager (%s)" % (by_team[0].champ.data.display_name if by_team.has(0) else "-"))
	_check(by_team.has(1) and by_team[1].champ.data == outsider, "red's jungle bot plays the picked Voyager (%s)" % (by_team[1].champ.data.display_name if by_team.has(1) else "-"))
	for j in junglers:
		_kills[j.champ] = 0
	Game.unit_died.connect(_on_died)
	Game.team_systems.cell_stored.connect(func(_t, _kind, _n, kept): _cells_stored += int(kept))
	Game.team_systems.cell_spent.connect(func(_who, _action): _cells_spent += 1)
	Game.fx.connect(_on_fx)
	Game.player.set_process(false)

	# Sample where the jungle bots are while camps are up (from 1:05 to 2:30).
	await _wait(65.0)
	var in_jungle := {}
	var samples := 0
	for i in 17:
		await _wait(5.0)
		samples += 1
		for j in junglers:
			var c = j.champ
			if OS.has_environment("JUNGLE_TRACE"):
				print("TRACE t=%.0f %s hp=%.0f/%.0f lvl=%d gold=%d pos=(%.0f,%.0f) camp=%s tgt=%s recall=%s chan=%s fountain=%s kills=%d near=%s" % [Game.match_time, c.data.display_name, c.hp, c.max_hp, c.level, c.gold, c.global_position.x, c.global_position.z, str(j.camp.global_position) if j.camp != null and is_instance_valid(j.camp) else "-", c.attack_target.unit_name if c.attack_target != null and is_instance_valid(c.attack_target) else "-", c.is_recalling(), c.is_channeling(), c.at_fountain(), _kills[c], str(Game.enemies_of(c.team).filter(func(e): return Game.flat_dist(e.global_position, c.global_position) < 9.0 and e.attack_target == c).map(func(e): return e.unit_name))])
			if not c.alive or c.at_fountain():
				continue
			var l = Game.nearest_lane(c.global_position)
			if l == null or l.distance_to(c.global_position) > l.width * 0.5 + 1.0:
				in_jungle[c] = in_jungle.get(c, 0) + 1
	for j in junglers:
		var c = j.champ
		_check(in_jungle.get(c, 0) >= samples / 2, "%s jungle bot spends its time off the lanes (%d of %d samples)" % ["blue" if c.team == Game.TEAM_BLUE else "red", in_jungle.get(c, 0), samples])
	# Checked at 5:00: at 4:30 a slow clearer such as Accretor sat right on
	# the level 3/4 line and passed or failed by frame timing alone (both
	# before and after the Dec 7 minion collision change).
	await _wait(150.0)
	for j in junglers:
		var c = j.champ
		var side := "blue" if c.team == Game.TEAM_BLUE else "red"
		_check(_kills[c] >= 6, "%s jungle bot (%s) killed monsters (%d)" % [side, c.data.display_name, _kills[c]])
		_check(c.level >= 4, "%s jungle bot leveled up from camps (level %d)" % [side, c.level])
	# Keep playing to 9:00 for the major camps (level 4+ and strong enough alone).
	for j in junglers:
		print("INFO  %s jungle bot could solo a major camp at 5:00: %s" % ["blue" if j.champ.team == 0 else "red", j._can_clear([], Game.map_info["layout"].major_camp)])
	await _wait(240.0)
	for j in junglers:
		print("INFO  %s jungle bot could solo a major camp at 9:00: %s (level %d)" % ["blue" if j.champ.team == 0 else "red", j._can_clear([], Game.map_info["layout"].major_camp), j.champ.level])
	# Junglers reach solo strength around 9:00 (level 5), so a major is
	# sometimes still up then. Play on up to 90 s more for the first one, and
	# give the bot 20 s to pick up its drop.
	var extra := 0.0
	while _majors_killed == 0 and extra < 90.0:
		await _wait(5.0)
		extra += 5.0
	if extra > 0.0 and _majors_killed > 0:
		print("INFO  first major camp fell %d s after 9:00" % int(extra))
	# A cell stored just before 9:00 gets 30 s for its bot to spend it.
	if _stored_cells() > 0:
		await _wait(30.0)
	var majors_taken := 0
	for c in Game.map_info["camps"]:
		if c.is_major and not c.is_alive():
			majors_taken += 1
	# A camp taken early has respawned by 9:00, so count kills over the run too.
	_check(majors_taken >= 1 or _majors_killed > 0 or Game.team_systems.team_beacons(0).size() + Game.team_systems.team_beacons(1).size() > 0, "a major camp was taken (%d down, %d killed, %d beacons)" % [majors_taken, _majors_killed, Game.team_systems.team_beacons(0).size() + Game.team_systems.team_beacons(1).size()])
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion:
			var p: Vector3 = u.global_position
			if absf(p.x) > Game.map_half.x + 0.01 or absf(p.z) > Game.map_half.y + 0.01 or not is_finite(u.hp):
				_check(false, "%s is off the map or has broken health" % u.unit_name)
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			print("INFO  %s %s level %d, %d gold" % ["blue" if u.team == 0 else "red", u.data.display_name, u.level, u.gold])
	print("INFO  jungle bot channels: %s" % str(_channels))
	_check(_cells_stored > 0 or majors_taken == 0, "a major camp's relay cell is stored for the team that cleared it (%d)" % _cells_stored)
	_check(_cells_spent > 0 or _cells_stored == 0, "the bots spend the cells they earn (%d of %d)" % [_cells_spent, _cells_stored])
	var ganks := 0
	for j in junglers:
		ganks += 1 if j._next_gank_at > 0.0 else 0
	print("INFO  jungle bots that ganked at least once: %d" % ganks)
	_check_camp_utility(load("res://data/magnetar.tres"), "E")
	_check_camp_utility(load("res://data/rover.tres"), "W")


func _check_camp_utility(data: ChampionData, key: String) -> void:
	var c := Champion.new()
	c.apply_data(data, Game.TEAM_BLUE)
	Game.world.add_child(c)
	c.order_level_ability(key)
	var monster := Monster.new()
	monster.configure(load("res://data/map/minor_camp.tres"), false)
	Game.world.add_child(monster)
	monster.global_position = c.global_position + Vector3.RIGHT
	var brain := JungleAI.new()
	brain.champ = c
	var ability: AbilityData = c.abilities[key]
	var mana_before := c.mana
	_check(c.can_cast(key) and brain._wave_in_range(ability, monster, 1.0), "%s is ready and the monster is in range" % ability.display_name)
	var cast := brain._cast_on_monster(monster)
	_check(not cast and c.mana == mana_before and c.cooldowns[key] == 0.0, "%s stays ready after the jungle bot considers a camp" % ability.display_name)
	brain.free()
	monster.free()
	c.free()


func _on_fx(kind: String, unit, _pos, info: Dictionary) -> void:
	if kind == "channel_start" and _kills.has(unit):
		var l: String = info.get("label", "")
		_channels[l] = _channels.get(l, 0) + 1


func _on_died(u, killer) -> void:
	if u.is_monster and killer != null and _kills.has(killer):
		_kills[killer] += 1
	if u.is_monster and killer != null and is_instance_valid(killer) and killer.is_champion \
			and u.get("camp") != null and is_instance_valid(u.camp) and u.camp is JungleCamp and u.camp.is_major:
		_majors_killed += 1


func _stored_cells() -> int:
	var n := 0
	for t in Game.teams():
		for kind in TeamCells.KINDS:
			n += TeamCells.stored(t, kind)
	return n
