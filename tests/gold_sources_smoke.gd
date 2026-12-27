extends Node
## Headless test for where gold comes from (Game.award_gold's sources), on
## Relay Prime. Run from the project folder:
##   godot --headless --path . res://tests/gold_sources_smoke.tscn
## 1. Last hits, a kill, a bounty, an assist, a tower, a ward, base and item
##    income each land under their own source.
## 2. Every source has a line in MatchStats.GOLD_SOURCES, and each Voyager's
##    sources add up to gold_earned, also after bots have played on.
## 3. The team pool records its own gains, and result rows carry the sources.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _from(c, source: String) -> float:
	return c.stats.gold_by_source.get(source, 0.0)


func _sum(sources: Dictionary) -> float:
	var total := 0.0
	for key in sources:
		total += sources[key]
	return total


func _find(kind: Callable):
	for u in Game.units:
		if is_instance_valid(u) and u.alive and kind.call(u):
			return u
	return null


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var blue := Game.units.filter(func(u) -> bool: return u.is_champion and u.team == Game.TEAM_BLUE)
	var red := Game.units.filter(func(u) -> bool: return u.is_champion and u.team == Game.TEAM_RED)
	var me = blue[0]
	var helper = blue[1]
	for c in blue + red:
		c.reactor_page = {}
		c.recalculate_stats()
		c.assist_marks.clear()

	print("\n== A kill")
	var econ := Shop.rules()
	var victim = red[0]
	victim.bounty = 200
	victim.assist_marks[helper] = Game.match_time
	victim.die(me)
	_check(is_equal_approx(_from(me, "kill"), econ.kill_gold), "kill gold is under kill")
	_check(is_equal_approx(_from(me, "bounty"), 200.0), "the bounty is under bounty")
	_check(_from(helper, "assist") > 0.0 and _from(helper, "kill") == 0.0, "the helper's share is under assist")

	print("\n== Last hits")
	# Only what a victim is decides its source, so these never join the match.
	for part in [["minion", Minion], ["camp", Monster], ["leviathan", RelayBeast], ["drone", SalvageDrone], ["ward", Unit], ["pet", Unit]]:
		var target = part[1].new()
		target.is_ward = part[0] == "ward"
		target.is_pet = part[0] == "pet"
		var camp: JungleCamp = JungleCamp.new() if part[0] == "camp" else null
		if camp != null:
			target.camp = camp
		_check(Game.last_hit_kind(target) == part[0], "a last hit there counts under %s" % part[0])
		target.free()
		if camp != null:
			camp.free()
	var tower = _find(func(u) -> bool: return u is Tower and u.team == Game.TEAM_RED)
	var share := _from(helper, "structure")
	var hit := _from(me, "structure")
	var worth: float = tower.gold_value
	tower.die(me)
	_check(is_equal_approx(_from(me, "structure") - hit, worth), "a tower's last hit is under structure")
	_check(is_equal_approx(_from(helper, "structure") - share, worth), "a teammate's share of a tower is under structure")

	print("\n== Income")
	me.stats.gold_by_source.erase("passive")
	me._passive_gold_carry = 0.0
	for i in 100:
		me.accrue_passive_gold(0.3)
		me.accrue_passive_gold(0.1, true)
	_check(absf(_from(me, "item") - 10.0) <= 1.0 and is_equal_approx(_from(me, "passive") + _from(me, "item"), 40.0),
		"base and item income are told apart (%.1f and %.1f)" % [_from(me, "passive"), _from(me, "item")])

	print("\n== Team pool")
	var bonus: float = Game.pool.gained[Game.TEAM_BLUE].get("bonus", 0.0)
	Game.award_gold(me, 1000.0, true, "minion")
	_check(is_equal_approx(Game.pool.gained[Game.TEAM_BLUE].bonus - bonus, 1000.0 * Game.rules.pool_bonus), "the pool's bonus is recorded")
	Game.pool.add(Game.TEAM_BLUE, 25.0, "drone")
	_check(Game.pool.gained[Game.TEAM_BLUE].drone == 25.0, "a drone drop is recorded")

	print("\n== A minute of bots")
	Engine.time_scale = 4.0
	var until := Game.match_time + 60.0
	while Game.match_time < until and not Game.game_over:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	# The income erased above is missing from the sum.
	var rows := MatchStats.summary_rows(-1)
	for c in blue + red:
		for key in c.stats.gold_by_source:
			_check(MatchStats.GOLD_SOURCES.has(key), "%s is a listed source" % key)
		_check(_from(c, "other") == 0.0, "%s has no unexplained gold" % c.unit_name)
		if c != me:
			_check(absf(_sum(c.stats.gold_by_source) - c.stats.gold_earned) < 0.01, "%s's sources add up to %.1f" % [c.unit_name, c.stats.gold_earned])
	_check(rows.all(func(r) -> bool: return r.gold_by_source.get("passive", 0) > 0), "every result row carries its sources")
