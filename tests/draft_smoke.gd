extends Node
## Tests for the champion draft state machine (net/draft.gd), no network.
##   godot --headless --path . res://tests/draft_smoke.tscn
## Runs 5v5 and 3v3v3 drafts with humans and bots and checks the pick order,
## hidden bans, uniqueness, timeouts and a player leaving mid-turn.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _rules: DraftRules
var _pool: Array


func _ready() -> void:
	_rules = load("res://data/draft_rules.tres")
	_pool = ChampionSelect.find_champions()
	_check(_pool.size() >= 15, "enough Voyagers for a 5v5 draft (%d)" % _pool.size())
	_test_spire()
	_test_tournament_delta()
	_test_order()
	_test_all_bots_5v5()
	_test_humans_5v5()
	_test_timeouts()
	_test_tournament_ban_timeout()
	_test_tournament_all_bots()
	_test_leave_mid_turn()
	_test_three_teams()
	_test_double_turn()
	_test_learned_policy()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _new(teams: int, size: int, first := 0) -> Draft:
	var d := Draft.new()
	d.setup(_rules, teams, size, _pool, first, 1234)
	return d


func _run_out(d: Draft, max_seconds := 600.0) -> void:
	var t := 0.0
	while not d.is_done() and t < max_seconds:
		d.tick(0.25)
		t += 0.25


func _all_unique(d: Draft) -> bool:
	var seen := {}
	for row in d.picks():
		for c in row:
			if c == null or seen.has(c.resource_path):
				return false
			seen[c.resource_path] = true
	for row in d.bans:
		for c in row:
			if c != null and seen.has(c.resource_path):
				return false
	return true


func _test_spire() -> void:
	var d := preload("res://net/spire_draft.gd").new()
	d.setup(_rules, 2, 2, _pool, 0, 123)
	var entry: Dictionary = d.seats[0][0]
	entry.reactor_page = {"slot": 1}
	entry.reserved = true
	d.set_human(0, 0, false)
	_check(not entry.reactor_page.is_empty(), "Spire substitute keeps the reserved loadout")
	entry.reserved = false
	d.set_human(0, 0, false)
	_check(entry.reactor_page.is_empty(), "Spire releases the previous player's reactor page")
	d.set_human(0, 0, true)
	d.set_human(0, 1, true)
	d.start()
	var seen := []
	for team in 2:
		for seat in 2:
			seen.append_array(d.choices(team, seat))
	_check(seen.size() == 12 and seen.all(func(c): return seen.count(c) == 1), "Spire offers are disjoint across every seat")
	var mine := d.choices(0, 0)
	var allies := d.choices(0, 1)
	_check(d.lock(0, 0, allies[0]) != "", "a personal pick must come from the seat's own pool")
	d.lock(0, 0, mine[0])
	d.tick(_rules.spire_personal_time - 0.01)
	_check(not d.shared, "the personal phase lasts its full %d seconds" % _rules.spire_personal_time)
	d.tick(0.02)
	_check(d.shared and allies.has(d.picks()[0][1]), "timeout reserves an unchosen seat's personal pick")
	_check(d.time_left == _rules.spire_pool_time, "the team pool has its own clock")
	var free = allies.filter(func(c): return d.is_free(c))[0]
	_check(d.lock(0, 0, free) == "" and d.lock(0, 1, free) != "", "teammates can claim an unused offer exactly once")
	_check(d.state_for_seat(-1, -1).options.is_empty(), "spectators receive no offers")
	var changes := [0]
	d.changed.connect(func(): changes[0] += 1)
	d.tick(0.01)
	_check(changes[0] == 1 and d.confirmed.size() == 3, "bot confirmations refresh the shared draft once")
	d.tick(0.01)
	_check(changes[0] == 1, "confirmed bots stay quiet on later ticks")
	d.lock(0, 1, d.picks()[0][1])
	_check(changes[0] == 2 and d.phase == Draft.PHASE_FINAL, "the last lock announces the final phase once")
	_check(d.time_left == _rules.final_time, "players get the loadout time after The Spire's draft")
	var bots := Draft.new()
	bots.setup(_rules, 2, 5, _pool, 0, 123)
	bots.jammer_enabled = true
	bots._enter_final()
	_check(bots.time_left == _rules.final_time_bots, "a draft with only bots doesn't wait for loadouts")
	bots.set_human(1, 2, true)
	bots._enter_final()
	_check(bots.time_left == _rules.final_time and bots.jammer_left == bots.time_left, "one player is enough, and the Jammer clock runs as long")
	_run_out(d)
	_check(d.is_done() and _all_unique(d), "Spire bots and timeouts complete a unique roster")
	d.start()
	_check(not d.shared and d.confirmed.is_empty() and d.active_slots().size() == 4, "a reused Spire draft starts with four fresh personal picks")


func _test_order() -> void:
	_check(Draft.snake_order(2, 5) == PackedInt32Array([0, 1, 1, 0, 0, 1, 1, 0, 0, 1]), "5v5 snake order is 1-2-2-2-2-1")
	_check(Draft.snake_order(3, 3) == PackedInt32Array([0, 1, 2, 2, 1, 0, 0, 1, 2]), "3v3v3 snake order is A B C C B A A B C")
	var d := _new(2, 5, 1)
	var teams := []
	for tr in d.turns:
		if tr.phase == Draft.PHASE_PICK:
			teams.append([tr.team, tr.slots.size()])
	_check(teams == [[1, 1], [0, 2], [1, 2], [0, 2], [1, 2], [0, 1]], "red first: turns group double picks (%s)" % str(teams))
	_check(d.turns[0].phase == Draft.PHASE_BAN and d.turns[0].slots.size() == 4, "5v5 has one ban turn with 2 bans per team")
	var order: Array = d.state_for(-1).get("order", [])
	_check(order.size() == d.turns.size() and order[0] == [Draft.PHASE_BAN, [0, 0, 1, 1]] and order[1] == [Draft.PHASE_PICK, [1]],
		"spectators get the whole turn order for the broadcast board (%s)" % [order.slice(0, 2)])


func _test_all_bots_5v5() -> void:
	var d := _new(2, 5)
	d.start()
	_run_out(d)
	_check(d.is_done(), "an all-bot 5v5 draft finishes on its own")
	_check(_all_unique(d), "every Voyager appears once")
	var banned := []
	for row in d.bans:
		for c in row:
			if c != null:
				banned.append(c)
	_check(banned.size() == 4, "bot teams cast every ban (%d of 4)" % banned.size())
	var unique := banned.all(func(c): return banned.count(c) == 1)
	_check(unique, "bot bans never repeat a Voyager")
	var policy := LearnedDraft.load_from(_rules.bot_draft_weights)
	if policy != null:
		var ranked: Array = _pool.duplicate()
		ranked.sort_custom(func(a, b) -> bool: return policy.score(a, [], []) > policy.score(b, [], []))
		var strong: Array = ranked.slice(0, _rules.bot_ban_top + 3)
		_check(banned.all(func(c): return strong.has(c)), "bot bans come from the strongest Voyagers in the sims")
	var quiet := _new(2, 5)
	quiet.start()
	quiet.tick(_rules.bot_ban_delay * 0.5)
	_check(quiet.phase == Draft.PHASE_BAN, "bot bans wait %.1f s so the ban phase can be watched" % _rules.bot_ban_delay)
	var off: DraftRules = _rules.duplicate()
	off.bot_ban_top = 0
	var none := Draft.new()
	none.setup(off, 2, 5, _pool, 0, 1234)
	none.start()
	_run_out(none)
	_check(none.is_done() and none.bans.all(func(row): return row.all(func(c): return c == null)), "bot_ban_top 0 turns bot bans off")


## The learned bot draft: the shipped weights load and drive bot picks, a
## strong Voyager is picked far more often, the floor keeps everyone's odds
## above zero, and synergy and counter weights steer later picks.
func _test_learned_policy() -> void:
	_check(_rules.bot_learned_draft, "bots draft with the learned policy by default")
	# Generated by tools/draft_refresh.py and checked by test_draft_refresh.py.
	var refreshed := LearnedDraft.load_from("res://tests/fixtures/draft_refresh.json")
	_check(refreshed != null and refreshed.games == 24
		and is_equal_approx(refreshed.strength.get("parsec", 0.0), 0.1429)
		and not refreshed.synergy.is_empty() and not refreshed.counter.is_empty(),
		"refreshed draft weights include strength, synergy and counters")
	var shipped := LearnedDraft.load_from(_rules.bot_draft_weights)
	_check(shipped != null and not shipped.strength.is_empty(), "learned draft weights load (%s batches)" % (shipped.batches if shipped != null else 0))
	var d := _new(2, 5)
	_check(d._learned != null, "the draft uses them")
	d.start()
	_run_out(d)
	_check(d.is_done() and _all_unique(d), "an all-bot draft with learned weights finishes, every Voyager once")
	var a: ChampionData = _pool[0]
	var b: ChampionData = _pool[1]
	var c: ChampionData = _pool[2]
	var e: ChampionData = _pool[3]
	var p := LearnedDraft.new()
	p.strength = {LearnedDraft.id_of(a): 0.5}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var hits := 0
	for i in 400:
		if p.choose(_pool, [], [], rng) == a:
			hits += 1
	_check(hits > 400 * 3.0 / _pool.size(), "a strong Voyager is picked far more than an even share (%d of 400)" % hits)
	var o := p.odds(_pool, [], [])
	var lowest := 1.0
	for x in o:
		lowest = minf(lowest, x)
	_check(lowest >= p.floor_share / _pool.size() - 0.0001, "every Voyager keeps at least the floor odds")
	var ka := LearnedDraft.id_of(b)
	var kc := LearnedDraft.id_of(c)
	p.synergy = {(ka + "|" + kc) if ka < kc else (kc + "|" + ka): 0.4}
	_check(p.score(c, [b], []) > p.score(c, [], []), "a good pair with a teammate scores higher")
	p.counter = {kc + "|" + LearnedDraft.id_of(e): 0.4}
	_check(p.score(c, [], [e]) > p.score(c, [], []), "countering an enemy pick scores higher")


func _test_humans_5v5() -> void:
	var d := _new(2, 5)
	d.set_human(0, 0, true, 10, "Ryan")
	d.set_human(1, 2, true, 11, "Friend")
	d.start()
	_check(d.phase == Draft.PHASE_BAN, "starts in the ban turn")
	var a: ChampionData = _pool[0]
	var b: ChampionData = _pool[1]
	_check(d.lock(0, 1, a) != "", "a bot seat's player can't ban")
	_check(d.lock(0, 0, a) == "", "blue's first human bans")
	var st := d.state_for(1)
	_check(st.bans[0][0] == "?", "red can't see blue's ban yet")
	_check(d.state_for(0).bans[0][0] == a.resource_path, "blue sees its own ban")
	_check(d.lock(0, 0, a) != "", "blue can't ban the same Voyager twice")
	_check(d.lock(0, 0, b) == "", "blue's second ban goes to the same human")
	_check(d.lock(1, 2, a) == "", "red may ban the same Voyager (bans are blind)")
	_check(d.lock(1, 2, _pool[2]) == "", "red's second ban")
	_check(d.phase == Draft.PHASE_PICK and d.turns[d.turn].team == 0, "picks start once all bans are in, blue first")
	_check(d.state_for(1).bans[0][0] == a.resource_path, "bans are revealed to everyone")
	_check(d.lock(0, 0, a) != "", "a banned Voyager can't be picked")
	_check(d.lock(1, 2, _pool[3]) != "", "red can't pick on blue's turn")
	_check(d.lock(0, 0, _pool[3]) == "", "blue's human picks")
	_check(d.phase == Draft.PHASE_PICK and d.turns[d.turn].team == 1, "red's double turn starts")
	_check(d.hover(1, 2, _pool[4]) == "", "red hovers")
	_check(d.state_for(1).teams[1][2].hover == _pool[4].resource_path, "teammates see the hover")
	_check(d.state_for(0).teams[1][2].hover == "", "enemies don't see the hover")
	_run_out(d)
	_check(d.is_done(), "the rest of the draft finishes")
	_check(d.seats[1][2].pick == _pool[4], "a timed-out human gets their hovered Voyager")
	_check(_all_unique(d), "no Voyager appears twice")


func _test_tournament_ban_timeout() -> void:
	var d := Draft.new()
	d.tournament = true
	d.setup(_rules, 2, 5, _pool, 0, 1234)
	d.set_human(0, 0, true, 10)
	d.set_human(1, 0, true, 11)
	d.start()
	_check(d.lock(0, 0, _pool[0]) == "", "first tournament ban locks")
	d.hover(1, 0, _pool[0])
	var turn_before := d.turn
	d.tick(_rules.tournament_ban_time + 0.1)
	_check(not d.bans[1].has(_pool[0]), "timeout skips an opposing tournament ban")
	_check(d.turn > turn_before and d.reserve[1] == _rules.tournament_reserve,
		"a missed ban moves on at once and leaves the pick reserve full (%.1f s)" % d.reserve[1])


## Watch Bots in a tournament lobby: with no player seated, bots run the
## tournament draft (bans one at a time, picks) and respect fearless locks;
## one human seated still stops every bot (the players draft themselves).
func _test_tournament_all_bots() -> void:
	for teams in [2, 3]:
		var size: int = 5 if teams == 2 else 3
		var d := Draft.new()
		d.tournament = true
		d.fearless = true
		var locks := []
		for t in teams:
			locks.append([_pool[t].resource_path, _pool[t + 5].resource_path])
		d.team_locks = locks
		d.setup(_rules, teams, size, _pool, 0, 1234)
		d.start()
		_run_out(d, 1200.0)
		_check(d.is_done() and _all_unique(d), "an all-bot %d-team tournament draft finishes, every Voyager once" % teams)
		var banned := 0
		for row in d.bans:
			for c in row:
				if c != null:
					banned += 1
		_check(banned > 0, "bots cast tournament bans (%d)" % banned)
		var clean := true
		for t in teams:
			for c in d.picks()[t]:
				if c != null and c.resource_path in locks[t]:
					clean = false
		_check(clean, "bots never pick a Voyager their team played earlier in the series")
	var held := Draft.new()
	held.tournament = true
	held.setup(_rules, 2, 5, _pool, 0, 1234)
	held.set_human(0, 0, true, 10)
	held.start()
	held.tick(_rules.bot_ban_delay * 3.0)
	var any_ban := held.bans.any(func(row): return row.any(func(c): return c != null))
	_check(not any_ban, "with a player seated, tournament bots stay idle")


func _test_tournament_delta() -> void:
	var d := Draft.new()
	d.tournament = true
	d.fearless = true
	d.team_locks = [[], [_pool[0].resource_path], []]
	d.setup(_rules, 3, 3, _pool)
	d.set_human(1, 0, true, 11)
	d.start()
	var order := []
	for step in d.turns:
		var team := "ABC"[int(step.team)]
		order.append(("b" if step.phase == Draft.PHASE_BAN else "p") + team.repeat(step.slots.size()))
	_check(" ".join(order) == "pB bA bB bC bC bB bA pA pCC pB pA pB pA pC", "Delta tournament order")
	_check(d.time_left == 65.0, "fearless pick timer")
	_check(d.hover(1, 0, _pool[0]) != "" and d.lock(1, 0, _pool[0]) != "", "team cannot hover or lock an earlier pick")
	_check(d.state_for(0).team_locks[1].is_empty() and not d.state_for(-1).team_locks[1].is_empty(), "series lock visibility")
	d.tick(70.0)
	_check(d.time_left == 0.0 and d.reserve == [60.0, 55.0, 60.0], "only the active team spends reserve")
	d.tick(60.0)
	_check(d.turn == 0 and d.pick_paused_at_timeout and d.picks()[1][0] == null, "no random pick after timeout")
	d.hover(1, 0, _pool[1])
	d.tick(1.0)
	_check(d.turn == 0 and d.lock(1, 0, _pool[1]) == "", "wait for a manual lock after timeout")
	d.set_human(0, 0, true, 12)
	_check(d.lock(0, 0, _pool[1]) != "", "the opening pick cannot be banned")
	_check(d.lock(0, 0, _pool[0]) == "", "fearless restrictions do not affect bans")
	d.hover(1, 0, _pool[2])
	d.tick(_rules.tournament_ban_time)
	_check(d.bans[1][0] == null, "expired tournament ban skips even with a hover")
	var other := Draft.new()
	other.tournament = true
	other.fearless = true
	other.team_locks = [[_pool[0].resource_path], [], []]
	other.setup(_rules, 3, 3, _pool)
	other.set_human(1, 0, true, 11)
	other.start()
	_check(other.hover(1, 0, _pool[0]) == "", "an opposing team's earlier pick stays legal")
	other.tick(_rules.tournament_pick_time + _rules.tournament_reserve)
	_check(other.picks()[1][0] == _pool[0], "timeout locks a legal hover")
	var stage_one := Draft.new()
	stage_one.tournament = true
	stage_one.setup(_rules, 3, 3, _pool)
	stage_one.set_human(1, 0, true, 11, "Captain")
	var notices := []
	stage_one.pick_paused.connect(func(player_name): notices.append(player_name))
	stage_one.start()
	_check(stage_one.time_left == 65.0, "Stage 1 and fearless series use the same pick timer")
	stage_one.tick(125.0)
	stage_one.tick(1.0)
	_check(notices == ["Captain"] and stage_one.state_for(0).pick_paused, "draft pauses once and names the missing hover")
	_check(stage_one.resume_pick() and stage_one.time_left == 65.0 and stage_one.reserve[1] == 0.0, "referee resume restarts the pick without refilling reserve")


func _test_timeouts() -> void:
	var d := _new(2, 2)
	d.set_human(0, 0, true, 10)
	d.start()
	_check(d.phase == Draft.PHASE_BAN, "2v2 has a ban turn")
	d.tick(_rules.ban_time + 0.1)
	_check(d.phase == Draft.PHASE_PICK, "the ban timer runs out and the ban is skipped")
	d.tick(_rules.pick_time + 0.1)
	_check(d.seats[0][0].pick != null, "a timed-out human with no hover gets a random Voyager")
	_run_out(d)
	_check(d.is_done() and _all_unique(d), "2v2 finishes with unique Voyagers")


func _test_leave_mid_turn() -> void:
	var d := _new(2, 3)
	d.set_human(0, 0, true, 10)
	d.start()
	d.lock(0, 0, _pool[0])
	d.tick(_rules.bot_ban_delay + 0.1)
	_check(d.phase == Draft.PHASE_PICK, "after blue's ban and red's bot ban, picks start")
	_check(d.bans[1][0] != null and d.bans[1][0] != _pool[0], "red's bots ban a different Voyager (%s)" % (d.bans[1][0].display_name if d.bans[1][0] != null else "none"))
	d.set_human(0, 0, false)
	_check(d.seats[0][0].pick != null, "a player leaving on their turn is replaced by a bot that picks at once")


func _test_three_teams() -> void:
	var d := _new(3, 3, 2)
	d.set_human(1, 1, true, 10)
	d.start()
	var first_pick := -1
	for tr in d.turns:
		if tr.phase == Draft.PHASE_PICK:
			first_pick = tr.team
			break
	_check(first_pick == 2, "3v3v3: the chosen team picks first")
	_run_out(d)
	_check(d.is_done(), "3v3v3 draft finishes")
	_check(_all_unique(d), "3v3v3: every Voyager appears once")
	_check(d.picks().size() == 3 and d.picks()[2].size() == 3, "three teams of three picks")


func _test_double_turn() -> void:
	var d := _new(2, 5, 1)
	d.set_human(0, 0, true, 10)
	d.start()
	d.lock(0, 0, _pool[0])
	d.lock(0, 0, _pool[1])
	d.tick(_rules.bot_ban_delay * 1.5 + 0.1)  # red's bots cast both bans
	d.tick(_rules.bot_pick_delay + 0.1)  # red's bot picks first
	_check(d.phase == Draft.PHASE_PICK and d.turns[d.turn].team == 0 and d.turns[d.turn].slots.size() == 2, "blue's double turn after red's first pick")
	var free: ChampionData = null
	for c in _pool:
		if d.is_free(c):
			free = c
			break
	var why := d.lock(0, 0, free)
	_check(why == "", "the human locks in a double turn " + why)
	_check(d.seats[0][0].pick == free, "the human's lock goes to their own seat")
	_check(d.seats[0][1].pick == null and d.turns[d.turn].team == 0, "the teammate bot still has its own pick to make")
