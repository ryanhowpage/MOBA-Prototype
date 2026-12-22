extends Node
## Headless test for kill streak bounties and comeback XP (data/bounty_rules.tres),
## on The Spire (1v1, 3v3) and Relay Prime (5v5). Run from the project folder:
##   godot --headless --path . res://tests/bounty_smoke.tscn
## 1. Kills in a row raise a champion's bounty by the table; a death clears it.
## 2. Ending a streak pays the killer kill gold plus the bounty, assisters split
##    assist_share of it on top of their assist gold, and the kill feed says
##    "shut down ... (+N bounty)".
## 3. A tower last hit on a streaker still pays the assisters their share.
## 4. Comeback XP: a killer and assisters far enough below the victim, on a team
##    that is behind, earn the bonus; a team that is ahead doesn't.
## 5. Bots weigh bounties when they pick a target and need better odds less.
## 6. The Tab scoreboard draws a champion with a bounty.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_check_table()
	for size in [1, 3, 5]:
		await _run(size)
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
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			out.append(u)
	return out


func _kept(amount: float) -> float:
	return amount


func _zero(cs: Array) -> void:
	for c in cs:
		c.gold = 0
		c.gold_carry = 0.0


## Lets XP be measured without level-ups getting in the way.
func _xp_base(cs: Array) -> void:
	for c in cs:
		c.xp = -100000.0


func _xp_gained(c) -> float:
	return c.xp + 100000.0


func _check_table() -> void:
	print("\n== Bounty table")
	var b := BountyRules.get_rules()
	_check(b.resource_path == BountyRules.PATH, "rules load from data/bounty_rules.tres")
	_check(b.bounty_for(0) == 0 and b.bounty_for(b.start_streak - 1) == 0, "no bounty below %d kills" % b.start_streak)
	_check(b.bounty_for(b.start_streak) == b.base_bounty, "%d kills: %d" % [b.start_streak, b.base_bounty])
	_check(b.bounty_for(b.start_streak + 1) == b.base_bounty + b.bounty_per_kill, "one more kill: +%d" % b.bounty_per_kill)
	_check(b.bounty_for(50) == b.max_bounty, "capped at %d" % b.max_bounty)
	_check(b.comeback_share(b.comeback_min_gap - 1) == 0.0, "no comeback XP below a %d level gap" % b.comeback_min_gap)
	_check(is_equal_approx(b.comeback_share(b.comeback_min_gap), b.comeback_xp_per_level * b.comeback_min_gap), "comeback share grows per level")
	_check(is_equal_approx(b.comeback_share(30), b.comeback_xp_max), "comeback share capped at %d%%" % int(b.comeback_xp_max * 100))


## Kills `victim` with a last hit from `killer`.
func _kill(victim, killer) -> void:
	victim.hp = 1.0
	victim.shield = 0.0
	victim.take_damage(99999.0, killer, Unit.DMG_TRUE)
	await _frames(1)


func _revive(cs: Array) -> void:
	for c in cs:
		if not c.alive:
			c.respawn_left = 0.01
	await _frames(4)
	for c in cs:
		c.hp = c.max_hp
		c.assist_marks.clear()


func _run(size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	print("\n==== %s, %dv%d" % [MatchSetup.map_name(size), size, size])
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)
	# Exact gold checks: no Reactor pages (Escort Link adds assist gold).
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	var r := Shop.rules()
	var saved_rate := r.passive_gold
	r.passive_gold = 0.0
	var b := BountyRules.get_rules()
	var lv := LevelingRules.get_rules()
	var blue := _champs(Game.TEAM_BLUE)
	var red := _champs(Game.TEAM_RED)
	var all := blue + red
	_check(blue.size() == size and red.size() == size, "%d Voyagers per team" % size)
	for c in all:
		c.level = 5
		c.bounty = 0

	print("\n== A streak builds a bounty")
	var streaker = red[0]
	for i in b.start_streak + 1:
		var v = blue[i % blue.size()]
		await _kill(v, streaker)
		await _revive(all)
	var want := b.bounty_for(b.start_streak + 1)
	_check(streaker.bounty == want, "%d kills in a row: bounty %d (got %d)" % [b.start_streak + 1, want, streaker.bounty])

	print("\n== Ending the streak")
	var killer = blue[0]
	var helpers := []
	for c in all:
		c.assist_marks.clear()
	if size >= 3:
		streaker.take_damage(1.0, blue[1], Unit.DMG_TRUE)
		streaker.take_damage(1.0, blue[2], Unit.DMG_TRUE)
		helpers = [blue[1], blue[2]]
	streaker.take_damage(1.0, killer, Unit.DMG_TRUE)
	_zero(all)
	var bounty: int = streaker.bounty
	await _kill(streaker, killer)
	_check(not streaker.alive, "the streaker died")
	_check(streaker.bounty == 0, "their bounty cleared")
	_check(streaker.last_shutdown == bounty, "shutdown recorded (%d)" % streaker.last_shutdown)
	_check(absf(killer.gold - _kept(r.kill_gold + bounty)) <= 1.0,
		"killer got kill gold + bounty: %d (expected about %d)" % [killer.gold, int(_kept(r.kill_gold + bounty))])
	_check(killer.bounty == 0, "one kill starts no bounty for the killer")
	if not helpers.is_empty():
		var share := _kept((r.kill_gold * r.assist_gold_share + bounty * b.assist_share) / helpers.size())
		for h in helpers:
			_check(absf(h.gold - share) <= 1.0, "%s got assist gold + bounty share: %d (expected about %d)" % [h.unit_name, h.gold, int(share)])
	var feed := get_tree().root.find_children("*", "KillFeed", true, false)
	if feed.is_empty():
		_check(false, "found the kill feed")
	else:
		var labels: Array = feed[0].get_children().filter(func(n): return n is Label and not n.is_queued_for_deletion())
		var last: String = labels[-1].text if not labels.is_empty() else ""
		_check(last.contains("Shut Down") and last.contains("+%d Bounty" % bounty), "kill feed: \"%s\"" % last)

	print("\n== Scoreboard shows bounties")
	await _revive(all)
	red[0].bounty = b.max_bounty
	var boards := get_tree().root.find_children("*", "Scoreboard", true, false)
	_check(not boards.is_empty(), "found the scoreboard")
	if not boards.is_empty():
		# Hold Tab, as a player would.
		Input.action_press("scoreboard")
		await _frames(3)
		_check(boards[0].visible, "holding Tab shows the scoreboard with a %d bounty row" % b.max_bounty)
		Input.action_release("scoreboard")
		await _frames(1)

	if size >= 3:
		print("\n== Tower last hit on a streaker")
		var v2 = red[1]
		v2.bounty = b.base_bounty
		var tower = null
		for u in Game.units:
			if is_instance_valid(u) and u is Tower and u.team == Game.TEAM_BLUE and u.alive:
				tower = u
				break
		for c in all:
			c.assist_marks.clear()
		# A stun earns the assist; damage within 15 s would make it their kill.
		v2.mark_cc(blue[1], 1.0, true)
		_zero(all)
		await _kill(v2, tower)
		_check(absf(blue[1].gold - _kept(r.kill_gold * r.assist_gold_share + b.base_bounty * b.assist_share)) <= 1.0,
			"the assister gets assist gold + bounty share (%d)" % blue[1].gold)
		_check(v2.last_shutdown == b.base_bounty, "counts as a shutdown")
		await _revive(all)

	print("\n== Comeback XP")
	# Blue far behind: every blue level 3, every red level 3 + gap.
	var gap := b.comeback_min_gap + 1
	for c in blue:
		c.level = 3
	for c in red:
		c.level = 3 + gap
	var victim = red[red.size() - 1]
	var kill_xp: float = lv.kill_xp_base + lv.kill_xp_per_level * victim.level
	for c in all:
		c.assist_marks.clear()
	helpers = []
	if size >= 3:
		victim.take_damage(1.0, blue[1], Unit.DMG_TRUE)
		helpers = [blue[1]]
	_xp_base(blue)
	await _kill(victim, blue[0])
	var bonus: float = kill_xp * b.comeback_share(gap)
	_check(absf(_xp_gained(blue[0]) - (kill_xp + bonus)) <= 0.5,
		"killer %d levels behind got %d XP (kill %d + comeback %d)" % [gap, int(_xp_gained(blue[0])), int(kill_xp), int(bonus)])
	for h in helpers:
		_check(absf(_xp_gained(h) - bonus) <= 0.5, "%s (assist) got the comeback bonus: %d XP" % [h.unit_name, int(_xp_gained(h))])
	if size >= 3:
		_check(_xp_gained(blue[2]) == 0.0, "a teammate who didn't help gets none")
	await _revive(all)

	# A team that is ahead on average gets no bonus, even for a low-level champion.
	if size >= 3:
		for c in blue:
			c.level = 12
		blue[0].level = 3
		for c in red:
			c.level = 3 + gap
		for c in all:
			c.assist_marks.clear()
		_xp_base(blue)
		await _kill(victim, blue[0])
		kill_xp = lv.kill_xp_base + lv.kill_xp_per_level * victim.level
		_check(absf(_xp_gained(blue[0]) - kill_xp) <= 0.5, "no comeback XP when your team is ahead (%d XP)" % int(_xp_gained(blue[0])))
		await _revive(all)
	# Even levels: nothing extra.
	for c in all:
		c.level = 6
	_xp_base(blue)
	await _kill(victim, blue[0])
	kill_xp = lv.kill_xp_base + lv.kill_xp_per_level * victim.level
	_check(absf(_xp_gained(blue[0]) - kill_xp) <= 0.5, "even levels: just the kill XP")
	await _revive(all)

	print("\n== Bots value bounties")
	var bot := BotAI.new()
	bot.champ = blue[0]
	bot.tune = BotTuning.get_rules()
	red[0].bounty = 0
	_check(bot._bounty_weight(red[0]) == 0.0, "no bounty: no weight")
	red[0].bounty = b.max_bounty
	_check(is_equal_approx(bot._bounty_weight(red[0]), 1.0), "largest bounty: full weight")
	bot.free()
	r.passive_gold = saved_rate
