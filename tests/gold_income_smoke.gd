extends Node
## Headless test for passive gold and assist gold, on The Spire (1v1 and 3v3,
## single lane) and Relay Prime (5v5). Run from the project folder:
##   godot --headless --path . res://tests/gold_income_smoke.tscn
## 1. Every champion, player and bots, alive or dead, gets ShopRules.passive_gold
##    each passive_gold_interval seconds, with no pool bonus.
## 2. A kill pays the killer kill_gold; enemies who damaged or slowed the victim
##    within assist_window seconds, and allies who healed or shielded them,
##    split assist_gold_share of it. Older help earns nothing.
## 3. A tower last hit still pays the assisters.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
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


## What award_gold leaves the champion: all of it (the pool bonus comes on top).
func _kept(amount: float) -> float:
	return amount


func _zero(cs: Array) -> void:
	for c in cs:
		c.gold = 0
		c.gold_carry = 0.0


func _run(size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	print("\n==== %s, %dv%d" % [MatchSetup.map_name(size), size, size])
	# No bots: nothing but the code under test changes champion gold.
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)
	var r := Shop.rules()
	var blue := _champs(Game.TEAM_BLUE)
	var red := _champs(Game.TEAM_RED)
	var all := blue + red
	# Test the base assist split without bonuses such as Escort Link.
	for c in all:
		c.reactor_page = {}
		c.recalculate_stats()
	_check(blue.size() == size and red.size() == size, "%d Voyagers per team" % size)

	print("\n== Passive gold")
	var dead = red[0]
	dead.die(null)
	dead.respawn_left = 999.0
	_zero(all)
	for c in all:
		c._passive_gold_carry = 0.0
	var earned_before: float = Game.player.stats.gold_earned
	var step := r.passive_gold_interval / 600.0
	var first_coin_tick := ceili(r.passive_gold_interval / r.passive_gold / step)
	for tick in range(1, 601):
		Game._tick_passive_gold(step)
		if tick == first_coin_tick:
			_check(Game.player.gold == 1, "first coin arrives at the configured per-gold time")
	for c in all:
		_check(c.gold == int(r.passive_gold), "%s earned the configured interval total" % c.unit_name)
	_check(is_equal_approx(Game.player.stats.gold_earned - earned_before, r.passive_gold), "earned stats match wallet")
	Game._tick_passive_gold(r.passive_gold_interval * 50.0)
	_check(Game.player.gold == int(r.passive_gold * 51), "no drift across a long tick")
	dead.respawn_left = 0.01
	await _frames(5)

	print("\n== Assist gold")
	var victim = red[red.size() - 1]
	var killer = blue[0]
	victim.hp = victim.max_hp
	victim.assist_marks.clear()
	for c in all:
		c.assist_marks.clear()
	var helpers := []
	if size >= 3:
		var hitter = blue[1]
		var healer = blue[2]
		victim.take_damage(1.0, hitter, Unit.DMG_TRUE)
		Relics.on_support(healer, hitter, "heal")
		helpers = [hitter, healer]
		if size >= 5:
			var slower = blue[3]
			var stale = blue[4]
			victim.mark_cc(slower, 1.0, false)
			victim.note_assist(stale)
			victim.assist_marks[stale] = Game.match_time - r.assist_window - 1.0
			helpers.append(slower)
			_zero([stale])
	victim.take_damage(5.0, killer, Unit.DMG_TRUE)
	_zero(blue)
	var saved_rate := r.passive_gold
	r.passive_gold = 0.0
	var assists_before := []
	for c in blue:
		assists_before.append(c.assists)
	victim.hp = 1.0
	victim.take_damage(9999.0, killer, Unit.DMG_TRUE)
	await _frames(1)
	_check(not victim.alive, "the victim died")
	_check(absf(killer.gold - _kept(r.kill_gold)) <= 1.0, "killer got the kill gold (%d)" % killer.gold)
	_check(killer.assists == assists_before[0], "killer gets no assist for their own kill")
	if helpers.is_empty():
		_check(true, "1v1: no assisters")
	else:
		var share := _kept(r.kill_gold * r.assist_gold_share / helpers.size())
		for i in range(1, blue.size()):
			var c = blue[i]
			var want := share if helpers.has(c) else 0.0
			_check(absf(c.gold - want) <= 1.0 and c.assists == assists_before[i] + (1 if helpers.has(c) else 0),
				"%s: %d gold, %d assist(s) (expected about %d)" % [c.unit_name, c.gold, c.assists - assists_before[i], int(want)])
	_check(victim.assist_marks.is_empty(), "the victim's marks clear on death")

	if size >= 3:
		print("\n== Tower last hit")
		var victim2 = red[0]
		victim2.hp = victim2.max_hp
		victim2.respawn_left = 0.0
		var tower = null
		for u in Game.units:
			if is_instance_valid(u) and u is Tower and u.team == Game.TEAM_BLUE:
				tower = u
				break
		_check(tower != null, "found a blue tower")
		for c in all:
			c.assist_marks.clear()
		# A stun (not damage) earns the assist: damage within 15 s would make
		# it their kill instead (ShopRules.kill_credit_window).
		victim2.mark_cc(blue[1], 1.0, true)
		_zero(blue)
		victim2.hp = 1.0
		victim2.take_damage(9999.0, tower, Unit.DMG_TRUE)
		await _frames(1)
		_check(absf(blue[1].gold - _kept(r.kill_gold * r.assist_gold_share)) <= 1.0,
			"the only Voyager who stunned them gets the whole assist share (%d)" % blue[1].gold)
		_check(blue[0].gold == 0, "a Voyager who didn't fight gets nothing")
	r.passive_gold = saved_rate
