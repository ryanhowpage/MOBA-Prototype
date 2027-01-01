extends Node
## Headless test for the Meridian and Mirage reworks (BETA). Run from the
## project folder:
##   godot --headless --path . res://tests/meridian_mirage_rework_smoke.tscn
## 1. Pace: Meridian's bonus move speed as points; his move speed grows a
##    little per level.
## 2. Toll: an enemy Voyager on Meridian's lines takes energy damage at once,
##    then once a second, however many of his lines overlap.
## 3. Waypoint: blinking leaves a marker; both ends shockwave (an enemy hit by
##    both takes the second at half) and a route joins them.
## 4. Prime Meridian: enemies on the line take a burst once, after its delay.
## 5. Mirage's Double: the decoy taunts nearby enemy Voyagers, attacks them
##    for a share of the ally's Kinetic, deals Feedback to whoever hits it,
##    and its kills credit Mirage. Shimmer's decoy is armed the same way.
## 6. Tooltips mention the new parts and use the player-facing stat names.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var meridian
var mirage
var ally
var red_a
var red_b


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.stop()
	u.knocked = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.slow_pct = 0.0
	u.haste_time = 0.0
	u.taunt_time = 0.0
	u.taunt_by = null
	u.attack_target = null
	u.hp = u.max_hp
	u.shield = 0.0
	u.root_until = Game.match_time + 30.0


func _ready_all(c) -> void:
	c.mana = c.max_mana
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var mer_data: ChampionData = load("res://data/meridian.tres")
	setup.blue_team = [mer_data, load("res://data/mirage.tres"), load("res://data/flashpoint.tres")]
	setup.red_team = [load("res://data/coil.tres"), load("res://data/bloom.tres"), load("res://data/magnetar.tres")]
	Game.picked_champion = mer_data
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	meridian = _champ(Game.TEAM_BLUE, "meridian.tres")
	mirage = _champ(Game.TEAM_BLUE, "mirage.tres")
	ally = _champ(Game.TEAM_BLUE, "flashpoint.tres")
	red_a = _champ(Game.TEAM_RED, "coil.tres")
	red_b = _champ(Game.TEAM_RED, "bloom.tres")
	_check(meridian != null and mirage != null and ally != null and red_a != null and red_b != null, "Voyagers spawned")
	if meridian == null or mirage == null or ally == null or red_a == null or red_b == null:
		return
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	_pace_level_one()
	for c in [meridian, mirage, ally]:
		for i in 10:
			c.gain_xp(c.xp_to_next())
		c.skill_points = 20
		for k in c.ability_order:
			while c.order_level_ability(k):
				pass
	await _pace()
	await _toll()
	await _waypoint()
	await _prime_meridian()
	await _double()
	_shimmer()
	_tooltips()
	_bot_decisions()


func _pace_level_one() -> void:
	print("\n== Pace at level 1")
	_check(meridian.uses_pace() and not mirage.uses_pace(), "only Meridian's kit uses Pace")
	_check(absf(meridian.move_speed - meridian.data.move_speed) < 0.001, "level 1 move speed is the base (%.3f)" % meridian.move_speed)
	_check(meridian.pace() < 0.5, "level 1, no items: 0 Pace (%.1f)" % meridian.pace())


func _pace() -> void:
	print("\n== Pace")
	_place(meridian, Vector3(-20, 0, 20))
	meridian.root_until = 0.0
	await _frames()
	var grow: float = meridian.data.move_speed_per_level * float(meridian.level - 1)
	_check(absf(meridian.move_speed - meridian.data.move_speed - grow) < 0.001, "level %d move speed grows by %.3f" % [meridian.level, grow])
	_check(absf(meridian.pace() - grow * 100.0) < 1.0, "the growth counts as Pace (%.1f)" % meridian.pace())
	meridian.apply_haste(0.2, 0.0, 2.0)
	var hasted: float = meridian.pace()
	_check(hasted > grow * 100.0 + 50.0, "a 20%% haste adds Pace (%.1f)" % hasted)
	meridian.haste_time = 0.0
	meridian.apply_slow(0.9, 1.0)
	_check(meridian.pace() >= 0.0, "a slow never takes Pace below 0 (%.1f)" % meridian.pace())
	meridian.slow_time = 0.0
	meridian.slow_pct = 0.0
	var a: AbilityData = meridian.abilities["W"]
	var base := AbilityRunner.scaled_damage(meridian, a)
	meridian.apply_haste(0.2, 0.0, 2.0)
	var fast := AbilityRunner.scaled_damage(meridian, a)
	_check(fast > base + 10.0, "Waypoint's shockwave scales with Pace (%d -> %d)" % [int(base), int(fast)])
	meridian.haste_time = 0.0


func _toll() -> void:
	print("\n== Toll")
	var o := Vector3(-10, 0, -10)
	_place(meridian, o + Vector3(0, 0, 6))
	_place(red_a, o + Vector3(3, 0, 0))
	var l1 := AbilityRunner.make_line(meridian, meridian.abilities["Q"], o, o + Vector3(6, 0, 0), "route")
	l1.duration = 3.0
	var l2 := AbilityRunner.make_line(meridian, meridian.abilities["Q"], o + Vector3(3, 0, -2), o + Vector3(3, 0, 2), "route")
	l2.duration = 3.0
	var hp0: float = red_a.hp
	Game.world.add_child(l1)
	Game.world.add_child(l2)
	await _wait(0.3)
	var first: float = hp0 - red_a.hp
	_check(first > 0.0, "an enemy on his route is tolled at once (%d)" % int(first))
	var expect := RouteToll.amount(meridian, meridian.data.passive)
	_check(first <= expect + 1.0, "two overlapping lines toll once, not twice (%d, one tick %d before resists)" % [int(first), int(expect)])
	await _wait(0.4)
	_check(absf((hp0 - red_a.hp) - first) < 4.0, "no second tick within the second (%d)" % int(hp0 - red_a.hp))
	await _wait(0.6)
	_check(hp0 - red_a.hp > first + 1.0, "a second tick after a second (%d total)" % int(hp0 - red_a.hp))
	var on_ally: float = ally.hp
	_place(ally, o + Vector3(1, 0, 0))
	on_ally = ally.hp
	await _wait(1.1)
	_check(absf(ally.hp - on_ally) < 0.01, "allies on his lines are never tolled")
	l1.queue_free()
	l2.queue_free()
	_place(ally, Vector3(30, 0, 30))
	await _frames()


func _waypoint() -> void:
	print("\n== Waypoint")
	var a: AbilityData = meridian.abilities["W"]
	# Toll off here, so only the shockwaves count.
	var toll_was: float = meridian.data.passive.toll_damage
	meridian.data.passive.toll_damage = 0.0
	var o := Vector3(-2, 0, 4)
	_place(meridian, o)
	meridian.root_until = 0.0
	_place(red_a, o + Vector3(0.5, 0, 0))
	_place(red_b, o + Vector3(30, 0, -30))
	_ready_all(meridian)
	var dest := o + Vector3(6, 0, 0)
	_check(meridian.cast("W", dest), "Waypoint places a marker")
	await _wait(0.4)
	_check(meridian._waypoint != null and is_instance_valid(meridian._waypoint), "the marker stands")
	if meridian._waypoint == null:
		return
	var at: Vector3 = meridian._waypoint.global_position
	_place(red_b, at + Vector3(0.5, 0, 0))
	_place(meridian, o)
	meridian.root_until = 0.0
	var hp_a: float = red_a.hp
	var hp_b: float = red_b.hp
	_check(meridian.cast("W", at), "recasting blinks to it")
	await _wait(0.15)
	_check(Game.flat_dist(meridian.global_position, at) < 0.6, "Meridian is at the waypoint")
	var markers := Game.world.get_children().filter(func(c): return c is Construct and c.kind == "waypoint" and c.caster == meridian)
	_check(markers.size() >= 1 and Game.flat_dist(markers[0].global_position, o) < 0.6, "a marker is left where he stood")
	var routes: Array = LineHazard.live.filter(func(l): return is_instance_valid(l) and l.caster == meridian and l.look == "route")
	_check(routes.size() == 1, "a route joins the two points")
	await _wait(a.delay + 0.3)
	var single: float = hp_a - red_a.hp
	_check(red_a.hp < hp_a, "the left-behind marker's shockwave hits (%d)" % int(single))
	_check(red_b.hp < hp_b, "the waypoint's shockwave hits (%d)" % int(hp_b - red_b.hp))
	_check(red_a.slow_time > 0.0 or red_a.slow_pct > 0.0, "the shockwave slows")
	# Both shockwaves on one enemy: the second lands at half.
	_ready_all(meridian)
	meridian._recast_until.clear()
	var p := Vector3(14, 0, 4)
	_place(meridian, p)
	meridian.root_until = 0.0
	_place(red_b, Vector3(30, 0, -30))
	_check(meridian.cast("W", p + Vector3(1.5, 0, 0)), "a short waypoint is placed")
	await _wait(0.4)
	_place(red_a, p + Vector3(0.75, 0, 0))
	_place(meridian, p)
	meridian.root_until = 0.0
	hp_a = red_a.hp
	var recast := false
	if meridian._waypoint != null:
		recast = meridian.cast("W", meridian._waypoint.global_position)
	_check(recast, "the short waypoint is recast")
	await _wait(a.delay + 0.3)
	var both: float = hp_a - red_a.hp
	_check(both >= single * 1.4 and both <= single * 1.6, "caught by both, the second lands at half (%d; one wave alone was %d)" % [int(both), int(single)])
	meridian.data.passive.toll_damage = toll_was
	for l in LineHazard.live.duplicate():
		if is_instance_valid(l) and l.caster == meridian:
			l.queue_free()
	await _frames()


func _prime_meridian() -> void:
	print("\n== Prime Meridian")
	var a: AbilityData = meridian.abilities["R"]
	# Toll off here, so only the burst counts.
	var toll_was: float = meridian.data.passive.toll_damage
	meridian.data.passive.toll_damage = 0.0
	var o := Vector3(-6, 0, -4)
	_place(meridian, o)
	meridian.root_until = 0.0
	_place(red_a, o + Vector3(6, 0, 0))
	_place(red_b, o + Vector3(6, 0, 3))
	_ready_all(meridian)
	var burst := AbilityRunner.line_burst_damage(meridian, a)
	_check(burst > 0.0, "the burst has damage (%d before resists)" % int(burst))
	var hp0: float = red_a.hp
	_check(meridian.cast("R", red_a.global_position), "Prime Meridian casts")
	await _wait(0.25)
	var early: float = hp0 - red_a.hp
	await _wait(a.line_burst_delay + 0.3)
	var total: float = hp0 - red_a.hp
	_check(total - early > burst * 0.3, "enemies on the line take the burst after its delay (%d)" % int(total - early))
	var after: float = red_a.hp
	await _wait(0.6)
	_check(after - red_a.hp < burst * 0.3, "the burst lands once")
	meridian.data.passive.toll_damage = toll_was
	for l in LineHazard.live.duplicate():
		if is_instance_valid(l) and l.caster == meridian:
			l.queue_free()
	await _frames()


func _double() -> void:
	print("\n== Double")
	var a: AbilityData = mirage.abilities["W"]
	var o := Vector3(10, 0, -6)
	_place(mirage, o + Vector3(-3, 0, 0))
	_place(ally, o)
	_place(red_a, o + Vector3(2.0, 0, 1.0))
	_place(red_b, o + Vector3(30, 0, 30))
	_place(meridian, Vector3(-30, 0, 30))
	_ready_all(mirage)
	_check(mirage.cast("W", ally.global_position), "Double casts on an ally")
	await _wait(0.3)
	var decoys := get_tree().root.find_children("*", "Decoy", true, false).filter(func(d): return is_instance_valid(d) and d.alive and d.maker == mirage)
	_check(decoys.size() == 1, "the decoy knows its maker")
	if decoys.is_empty():
		return
	var d: Decoy = decoys[0]
	_check(absf(d.attack_damage - ally.attack_damage * a.decoy_attack_share) < 0.5, "it attacks for %d%% of the ally's Kinetic (%d)" % [roundi(a.decoy_attack_share * 100.0), int(d.attack_damage)])
	var near: bool = Game.flat_dist(red_a.global_position, d.global_position) <= a.taunt_radius + red_a.radius
	_check(not near or red_a.taunt_by == d, "an enemy Voyager within %.1f m is taunted onto it" % a.taunt_radius)
	_check(d.feedback > 0.0, "it carries Feedback (%d)" % int(d.feedback))
	# Feedback: an enemy hitting it takes energy damage, at most once per interval.
	red_a.taunt_time = 0.0
	red_a.taunt_by = null
	red_a.attack_target = null
	red_a.root_until = Game.match_time + 30.0
	await _wait(a.feedback_interval + 0.1)
	var hp0: float = red_a.hp
	red_a.shield = 0.0
	d.take_damage(10.0, red_a, Unit.DMG_KINETIC)
	var fb: float = hp0 - red_a.hp
	_check(fb > 0.0, "an enemy hitting it takes Feedback (%d)" % int(fb))
	d.take_damage(10.0, red_a, Unit.DMG_KINETIC)
	_check(absf((hp0 - red_a.hp) - fb) < 1.0, "Feedback lands once per %.1f s per enemy" % a.feedback_interval)
	# It attacks enemy Voyagers in range, never chasing.
	_place(red_a, d.global_position + Vector3(minf(d.attack_range, 3.0), 0, 0))
	await _wait(0.1)
	_check(d.attack_target == red_a or d.attack_target == null and not d.in_attack_range(red_a), "it targets the enemy Voyager in range")
	# Kills credit Mirage.
	_check(red_a.kill_credit_for(d) == mirage, "a decoy's kill credits Mirage")
	d.vanish()
	await _frames()


func _shimmer() -> void:
	print("\n== Shimmer")
	var dw = mirage._ranked_decoy_ability()
	_check(dw != null and dw.kind == "decoy", "Shimmer arms its decoy with Double at its current rank")


func _tooltips() -> void:
	print("\n== Tooltips")
	var bad := ["attack damage", "ability power", " AD", " AP", "armor", "magic resist"]
	for c in [meridian, mirage]:
		var p: PassiveData = c.data.passive
		print("  %s passive: %s" % [c.data.display_name, p.description])
		for k in ["Q", "W", "E", "R"]:
			var a: AbilityData = c.data.abilities["QWER".find(k)]
			var txt := AbilityText.effect(a, int(c.ranks.get(k, 1)))
			print("  %s %s: %s" % [c.data.display_name, a.display_name, txt])
			for b in bad:
				_check(not (b in txt), "%s %s has no \"%s\"" % [c.data.display_name, a.display_name, b.strip_edges()])
	var w := AbilityText.effect(meridian.data.abilities[1], 1)
	_check("Pace" in w and "shockwave" in w.to_lower(), "Waypoint's text names the shockwave and Pace")
	var r := AbilityText.effect(meridian.data.abilities[3], 1)
	_check("Pace" in r, "Prime Meridian's text names Pace")
	var dt := AbilityText.effect(mirage.data.abilities[1], 1)
	_check("taunt" in dt.to_lower() and "energy damage" in dt, "Double's text names the taunt and Feedback")
	_check(dt.count("aunt") == 1, "Double's taunt is described once")

func _bot_decisions() -> void:
	# On the lane, with open plating toward home.
	var origin := Vector3(-8, 0, 11)
	_place(meridian, origin)
	meridian.root_until = 0.0
	_ready_all(meridian)
	var direction: Vector3 = (meridian.spawn_point - origin).normalized()
	var dest := origin + direction * 6.0
	_check(meridian.cast("W", dest), "Meridian sets an escape marker")
	var bot := BotAI.new()
	bot.champ = meridian
	bot._retreat()
	_check(Game.flat_dist(meridian.global_position, dest) < 0.5, "retreat uses the Waypoint toward home")
	bot.free()

	_place(mirage, origin)
	_place(meridian, origin + Vector3.LEFT * 10.0)
	_place(ally, origin + Vector3.RIGHT * 5.5)
	_place(red_a, ally.global_position + Vector3.RIGHT)
	ally.hp = ally.max_hp * 0.3
	ally.assist_marks[red_a] = Game.match_time
	_ready_all(mirage)
	for slot in ["Q", "W", "E"]:
		mirage.cooldowns[slot] = 30.0
	bot = BotAI.new()
	bot.champ = mirage
	_check(bot._try_support(), "Mirage spends Oasis to save a wounded ally under fire")
	var covered := false
	for child in Game.world.get_children():
		if child is VisionDome and child.caster == mirage:
			covered = Game.flat_dist(child.global_position, ally.global_position) <= child.radius
	_check(covered, "Oasis covers the wounded ally beyond Mirage's own dome radius")
	bot.free()
