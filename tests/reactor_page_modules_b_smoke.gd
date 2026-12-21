extends Node
## Exercise the public Reactor hooks with real Champion stats and the match clock.

var failures := 0
var cues := {}


class HiddenVision:
	func is_visible_to(_team, _unit) -> bool:
		return false


func _ready() -> void:
	run()
	print("reactor_page_modules_b_smoke: %s" % ("OK" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _voyager(team: int, x: float) -> Champion:
	var c := TrainingDummy.make(TrainingDummy.Kind.STATIONARY, 0.0)
	c.team = team
	add_child(c)
	c.global_position = Vector3(x, 0, 0)
	_equip(c, "")
	return c


func _equip(c, id: String) -> void:
	c.timed_stats.clear()
	c.reactor_page = {"module": id, "nodes": {}, "strain": ""}
	ReactorPage.state(c).clear()
	c.recalculate_stats()


func _fx(kind, _unit, _pos, info) -> void:
	if kind == "reactor":
		cues[info.id] = cues.get(info.id, 0) + 1


func _out(c, t, ability := false) -> float:
	return ReactorPage.damage_dealt_mult(c, t, 100, Unit.DMG_KINETIC, ability, not ability)


func _in(c, src) -> float:
	return ReactorPage.damage_taken_mult(c, src, 100, Unit.DMG_ENERGY)


func run() -> void:
	Game.match_time = 0.0
	Game.fx.connect(_fx)
	var dummy := TrainingDummy.make_with({"hp": 2400.0})
	check(dummy.reactor_page == ReactorPage.empty_page() and ReactorPage.active(dummy) and dummy.max_hp == 2400.0, "Practice targets start without Reactor bonuses")
	dummy.reactor_page = ReactorPage.empty_page()
	dummy.reactor_page.nodes["plating"] = 1
	dummy.recalculate_stats()
	check(dummy.max_hp == 2400.0 + ReactorPage.rules().find("plating").stats.max_hp, "Explicit dummy pages grant their full stats")
	dummy.free()
	var c := _voyager(Game.TEAM_BLUE, 0)
	var ally := _voyager(Game.TEAM_BLUE, 5)
	var enemy := _voyager(Game.TEAM_RED, 4)
	var other := _voyager(Game.TEAM_RED, 12)
	_equip(c, "kite_jets")
	ReactorPage.on_attack_landed(c, enemy, 0.0)
	check(ReactorPage.move_speed_bonus(c) == 0, "blocked hit does not trigger jets")
	ReactorPage.on_attack_landed(c, ally, 100)
	check(ReactorPage.move_speed_bonus(c) == 0, "friendly hit does not trigger jets")
	ReactorPage.on_attack_landed(c, enemy, 100)
	check(is_equal_approx(ReactorPage.move_speed_bonus(c), 0.4), "jets start at full speed")
	Game.match_time += 0.75
	check(is_equal_approx(ReactorPage.move_speed_bonus(c), 0.2), "jets fade linearly")
	Game.match_time += 0.75
	check(ReactorPage.move_speed_bonus(c) == 0, "jets expire")

	_equip(c, "belt_feed")
	var speed := c.attack_speed
	for i in 8:
		ReactorPage.on_attack_landed(c, enemy, 100)
	check(is_equal_approx(c.attack_speed, speed * 1.36), "belt caps at six stacks")
	ReactorPage.on_attack_landed(c, other, 100)
	check(is_equal_approx(c.attack_speed, speed * 1.06), "new target starts at one stack")
	ReactorPage.on_attack_landed(c, other, 100)
	Game.match_time += 3.0
	ReactorPage.on_attack_landed(c, other, 100)
	check(is_equal_approx(c.attack_speed, speed * 1.06), "belt resets even before timed stats tick")
	Game.match_time += 3.0
	c._tick_relic_state()
	check(is_equal_approx(c.attack_speed, speed), "belt stat expires")

	_equip(c, "sweet_spot")
	c.attack_range = 5.0
	enemy.global_position.x = c.radius + enemy.radius + 4.5
	var before_hit: float = enemy.hp
	enemy.take_damage(100.0, c, Unit.DMG_TRUE)
	check(is_equal_approx(before_hit - enemy.hp, 100.0) and not cues.has("sweet_spot"), "non-attack damage skips Sweet Spot")
	check(is_equal_approx(_out(c, enemy), 1.08) and _out(c, enemy, true) == 1, "outer band boosts attacks only")
	enemy.global_position.x -= 1.0
	check(_out(c, enemy) == 1, "close attack uses both radii")
	enemy.global_position.x += 3.0
	check(_out(c, enemy) == 1, "beyond the edge band gets no bonus")

	enemy.global_position.x = c.attack_range + c.radius + enemy.radius
	check(c.in_attack_range(enemy) and is_equal_approx(_out(c, enemy), 1.08), "maximum reach is inclusive")

	_equip(c, "bulkhead_seal")
	c.hp = c.max_hp * 0.30
	ReactorPage.on_damaged(c, 1, enemy)
	check(_in(c, enemy) == 1, "already low does not trigger seal")
	ReactorPage.on_damaged(c, c.max_hp * 0.10, enemy)
	check(is_equal_approx(_in(c, enemy), 0.88) and is_equal_approx(c.tenacity, 0.2), "threshold grants seal and tenacity")
	Game.match_time += 4.0
	c._tick_relic_state()
	ReactorPage.on_damaged(c, c.max_hp * 0.10, enemy)
	check(_in(c, enemy) == 1 and c.tenacity == 0, "seal expires and stays on cooldown")
	Game.match_time += 56.0
	ReactorPage.on_damaged(c, c.max_hp * 0.10, enemy)
	check(is_equal_approx(_in(c, enemy), 0.88), "seal ready again after 60 seconds")

	_equip(c, "salvage_armor")
	ReactorPage.on_takedown(c, enemy, true)
	ReactorPage.on_epic_kill(c, null)
	ReactorPage.on_respawn(c)
	# Read the page's stats: training dummies keep their Practice Tool values.
	var sb := ReactorPage.stat_bonuses(c, {})
	check(sb.get("max_hp", 0.0) == 50 and sb.get("armor", 0.0) == 4 and sb.get("energy_resist", 0.0) == 4, "assist and epic stats survive respawn")
	for i in 10:
		ReactorPage.on_takedown(c, enemy, false)
	sb = ReactorPage.stat_bonuses(c, {})
	check(sb.get("max_hp", 0.0) == 250 and sb.get("armor", 0.0) == 20 and sb.get("energy_resist", 0.0) == 20, "salvage caps at ten stacks")

	_equip(c, "decoy_beacon")
	ReactorPage.on_ability_hit(enemy, c, null, 100)
	check(_out(enemy, ally) == 1, "an ability does not mark the attacker")
	ReactorPage.on_attack_landed(enemy, c, 100)
	check(is_equal_approx(_out(enemy, ally), 0.94) and is_equal_approx(_out(enemy, ally, true), 0.94)
		and _out(enemy, c) == 1 and _out(other, ally) == 1, "only the marked attacker deals less to allies")
	Game.match_time += 3.0
	check(_out(enemy, ally) == 1, "mark expires without waiting for tick")
	ReactorPage.tick(enemy, 0.25)

	_equip(c, "ablative_entry")
	c.level = 5
	ReactorPage.on_self_moved(c, 4.0, true)
	check(c.shield == 0.0, "utility spells do not trigger Ablative Entry")
	ReactorPage.on_self_moved(c, 2.9)
	check(c.shield == 0, "short move grants no shield")
	ReactorPage.on_self_moved(c, 3.0)
	check(c.shield == 120 and c.shield_time == 3, "three meters grants level-scaled shield")
	c.shield = 0
	ReactorPage.on_self_moved(c, 5.0)
	check(c.shield == 0, "entry cooldown")
	Game.match_time += 10.0
	ReactorPage.on_self_moved(c, 5.0)
	check(c.shield == 120, "entry ready at ten seconds")

	_equip(c, "closing_speed")
	c.velocity = Vector3.LEFT
	check(ReactorPage.move_speed_bonus(c) == 0, "moving away")
	c.velocity = Vector3.RIGHT
	var vision = Game.vision
	Game.vision = HiddenVision.new()
	check(ReactorPage.move_speed_bonus(c) == 0, "hidden enemies do not grant speed")
	Game.vision = vision
	check(is_equal_approx(ReactorPage.move_speed_bonus(c), 0.3), "visible enemy ahead")
	ReactorPage.move_speed_bonus(c)
	enemy.global_position.x = 11
	check(ReactorPage.move_speed_bonus(c) == 0 and cues.get("closing_speed") == 1, "range cutoff and no duplicate cues")

	_equip(c, "go_signal")
	var far := _voyager(Game.TEAM_BLUE, 11)
	var base := ally.move_speed
	ReactorPage.on_ability_hit(c, enemy, null, 0.0)
	check(not cues.has("go_signal"), "zero damage cannot start a fight")
	ReactorPage.on_damaged(enemy, 100, far)
	Game.match_time += 5.0
	ReactorPage.on_attack_landed(c, enemy, 100)
	check(ally.move_speed == base, "distant teammate damage prevents opening signal")
	Game.match_time += 6.0
	ReactorPage.on_ability_hit(c, enemy, null, 100)
	ReactorPage.on_damaged(enemy, 100, c)
	check(is_equal_approx(ally.move_speed, base * 1.25) and not far.timed_stats.has("go_signal")
		and cues.get("go_signal") == 1, "one signal after a quiet window benefits nearby allies")
	Game.match_time += 3.0
	ally._tick_relic_state()
	check(ally.move_speed == base, "signal expires")
	check(cues.size() == 9, "all nine modules emit reactor cues")
	Game.fx.disconnect(_fx)
