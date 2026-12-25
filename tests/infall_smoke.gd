extends Node3D
## Infall: every ability and talent, what happens when she dies or is stopped in
## the middle of one, what clients are sent, and how a bot plays her.

## The spot is in fog, but the target still counts as seen until the next
## look around, as right after a blink.
class Fog extends Node:
	var serial := 0

	func is_visible_to(_team: int, _u) -> bool:
		return true

	func point_seen(_team: int, _p: Vector2, _pad := 0.0) -> bool:
		return false


const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var k: InfallKit
var ally: Champion
var foe: Champion
var foe2: Champion


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, slack := 0.5) -> bool:
	return absf(a - b) <= slack


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.set_physics_process(false)
	u.set_process(false)
	u.spawn_point = Vector3(0, 0, 50 if team == Game.TEAM_BLUE else -50)
	u.global_position = at
	return u


## Everyone whole, unarmored and where the test wants them.
func set_up(foe_at := Vector3(2, 0, 0), foe2_at := Vector3(30, 0, 0), ally_at := Vector3(-30, 0, 0)) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for row in [[c, Vector3.ZERO], [ally, ally_at], [foe, foe_at], [foe2, foe2_at]]:
		var u: Champion = row[0]
		if not u.alive:
			u.revive_at(row[1], 1.0, 1.0, 0.0)
		u.cleanse(0.0)
		u.cc_immune_time = 0.0
		u.knocked = false
		u.dashing = false
		u.stasis_time = 0.0
		u.safe_until = 0.0
		u.targetable = true
		u.max_hp = 2000.0
		u.hp = 2000.0
		u.shield = 0.0
		u.armor = 0.0
		u.energy_resist = 0.0
		u.ability_power = 0.0
		u.hp_regen = 0.0
		u.heal_cuts.clear()
		u.global_position = row[1]
		u.stop()
		for key in u.cooldowns:
			u.cooldowns[key] = 0.0
	k._clear()
	k._burn_in = 99.0
	k.ring = null
	k._ring_at = -1.0


func run(seconds: float, who: Array = []) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in (who if not who.is_empty() else [c]):
			u._simulate(STEP)
		for z in KitZone.active.duplicate():
			if not z.is_queued_for_deletion():
				z._process(STEP)
		t += STEP


## Gives her talent `name` alone, or none.
func talent(display_name := "") -> void:
	c.talent_picks.clear()
	for tier in c.data.talents:
		for i in tier.options.size():
			if tier.options[i].display_name == display_name:
				c.talent_picks[tier.level] = i
	for key in c.ability_order:
		c._refresh_ability(key)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("infall", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-30, 0, 0))
	foe = voyager("glass", Game.TEAM_RED, Vector3(2, 0, 0))
	foe2 = voyager("glass", Game.TEAM_RED, Vector3(30, 0, 0))
	k = c.kit
	for key in c.ability_order:
		c.ranks[key] = 1
	talent()
	test_data()
	test_costs()
	test_disc()
	test_tear_off()
	test_slow_clock()
	test_drop_in()
	test_ring()
	test_stopped()
	test_online()
	test_bot()
	print("Infall smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_data() -> void:
	check(c.max_mana == 0.0 and c.data.max_mana == 0.0, "she has no mana")
	check(c.data.abilities.all(func(a): return a.is_kit() and a.mana_cost == 0.0), "her kit file runs all four abilities")
	var text := VoyagerKit.text_of(c.data.abilities[0])
	check("75 / 115 / 155 / 195" in text and "60% NRG" in text and not "{" in text, "Tear Off's tooltip: " + text)
	check(c.data.abilities.all(func(a): return a.cost_label == "{cost%} Health"), "every ability says what it costs")
	text = VoyagerKit.text_of(c.data.abilities[1])
	check("30% / 35% / 40% / 45%" in text and not "{" in text, "Slow Clock's tooltip: " + text)
	text = AbilityText.passive_text(c.data.passive)
	check("8 (+2 per level) (+8% NRG)" in text and "within 3 m" in text and "60%" in text and not "{" in text, "Hot Disc's text: " + text)
	var r: AbilityData = c.data.abilities[3].at_rank(3)
	check(is_equal_approx(r.damage, 350.0) and is_equal_approx(r.cooldown, 80.0), "Point Of No Return at rank 3")


func test_costs() -> void:
	for row in [["Q", 0.04], ["W", 0.05], ["E", 0.05], ["R", 0.08]]:
		set_up(Vector3(20, 0, 0))
		c.hp = 1000.0
		check(c.cast(row[0], Vector3(1, 0, 0)) and near(1000.0 - c.hp, 1000.0 * row[1], 0.01), "%s costs %d%% of current health" % [row[0], row[1] * 100])
		check(c.last_hit_at < Game.match_time - 0.5 or c.last_hit_by == null, "%s's cost is not a hit" % row[0])
		set_up(Vector3(20, 0, 0))
		c.hp = 1.0
		check(c.cast(row[0], Vector3(1, 0, 0)) and c.alive and is_equal_approx(c.hp, 1.0), "%s never takes her last health" % row[0])


func test_disc() -> void:
	set_up(Vector3(3, 0, 0), Vector3(5, 0, 0))
	c.level = 1
	c.hp = 1000.0
	k._burn_in = 0.0
	run(0.99)
	check(near(2000.0 - foe.hp, 8.0, 0.1), "Hot Disc burns for 8 a second at level 1 (%.2f)" % (2000.0 - foe.hp))
	check(is_equal_approx(foe2.hp, 2000.0), "and not past 3 m")
	check(near(c.hp - 1000.0, 4.8, 0.1), "it heals 60%% of that from a Voyager (%.2f)" % (c.hp - 1000.0))
	set_up(Vector3(3, 0, 0))
	c.level = 11
	c.ability_power = 100.0
	k._burn_in = 0.0
	run(0.99)
	check(near(2000.0 - foe.hp, 36.0, 0.1), "28 + 8%% NRG at level 11 (%.2f)" % (2000.0 - foe.hp))
	c.level = 1
	set_up(Vector3(20, 0, 0))
	var m := Minion.new()
	m.team = Game.TEAM_RED
	add_child(m)
	m.set_process(false)
	m.global_position = Vector3(2, 0, 0)
	m.max_hp = 1000.0
	m.hp = 1000.0
	m.armor = 0.0
	m.energy_resist = 0.0
	c.hp = 1000.0
	k._burn_in = 0.0
	run(0.99)
	check(near(1000.0 - m.hp, 8.0, 0.1) and near(c.hp - 1000.0, 1.6, 0.05), "it heals 20%% from a minion (%.2f)" % (c.hp - 1000.0))
	Game.units.erase(m)
	m.free()
	set_up(Vector3(3.9, 0, 0))
	k._burn_in = 0.0
	run(0.2)
	check(is_equal_approx(foe.hp, 2000.0), "3.9 m is out of reach")
	talent("Wide Disc")
	k._burn_in = 0.0
	run(0.2)
	check(foe.hp < 2000.0, "Wide Disc reaches 3.5 m")
	talent()


func test_tear_off() -> void:
	set_up(Vector3(3, 0, 0), Vector3(-2, 0, 0))
	c.hp = 1000.0
	c.ability_power = 100.0
	c.cast("Q", Vector3(3, 0, 0))
	check(near(2000.0 - foe.hp, 135.0, 0.1), "Tear Off hits for 75 + 60%% NRG (%.1f)" % (2000.0 - foe.hp))
	check(is_equal_approx(foe2.hp, 2000.0), "behind her is safe")
	check(near(c.hp, 1000.0, 0.01), "a Voyager hit returns the cost")
	set_up(Vector3(2, 0, 2.6))
	c.cast("Q", Vector3(4, 0, 0))
	check(foe.hp < 2000.0, "52 degrees off is inside the arc")
	set_up(Vector3(-0.8, 0, 2.6))
	c.cast("Q", Vector3(4, 0, 0))
	check(is_equal_approx(foe.hp, 2000.0), "107 degrees off is not")
	set_up(Vector3(4.9, 0, 0))
	c.cast("Q", Vector3(4, 0, 0))
	check(is_equal_approx(foe.hp, 2000.0) and near(c.hp, 1920.0, 0.01), "4.9 m is out of reach and the cost is gone")
	talent("Thin Strip")
	set_up(Vector3(4.9, 0, 0))
	c.cast("Q", Vector3(4, 0, 0))
	check(foe.hp < 2000.0, "Thin Strip reaches it")
	talent("Paid In Full")
	set_up(Vector3(3, 0, 0))
	c.hp = 1000.0
	c.cast("Q", Vector3(4, 0, 0))
	check(near(c.hp, 1060.0, 0.1), "Paid In Full heals 3%% of max health on top (%.1f)" % c.hp)
	set_up(Vector3(20, 0, 0))
	c.hp = 1000.0
	c.cast("Q", Vector3(4, 0, 0))
	check(near(c.hp, 960.0, 0.1), "but only on a hit")
	talent()


func test_slow_clock() -> void:
	set_up(Vector3(20, 0, 0))
	c.cast("W", Vector3.ZERO)
	c.hp = 2000.0
	c.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(near(c.hp, 1930.0, 0.1) and near(k.owed_health(), 30.0, 0.1), "30%% of a hit is put off (%.1f, owes %.1f)" % [c.hp, k.owed_health()])
	c.armor = 100.0
	c.take_damage(100.0, foe, Unit.DMG_KINETIC)
	check(near(c.hp, 1895.0, 0.1) and near(k.owed_health(), 45.0, 0.2), "what it owes counts her resists (%.1f, owes %.1f)" % [c.hp, k.owed_health()])
	run(2.9)
	check(near(c.hp, 1895.0, 0.1), "nothing is collected while the clock runs")
	run(2.6)
	check(near(c.hp, 1872.5, 4.0), "half of it is gone 2.5 s later (%.1f)" % c.hp)
	run(3.0)
	check(near(c.hp, 1850.0, 0.2) and k.owed_health() == 0.0, "all of it after 5 s, and no more (%.1f)" % c.hp)
	c.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(near(c.hp, 1750.0, 0.2), "without the clock a hit lands whole")

	set_up(Vector3(20, 0, 0))
	c.cast("W", Vector3.ZERO)
	c.hp = 2000.0
	c.take_damage(500.0, foe, Unit.DMG_TRUE)
	k.takedown(foe)
	run(9.0)
	check(near(c.hp, 1650.0, 0.1), "a takedown wipes what is left (%.1f)" % c.hp)

	set_up(Vector3(20, 0, 0))
	c.cast("W", Vector3.ZERO)
	c.hp = 100.0
	c.take_damage(120.0, foe, Unit.DMG_TRUE)
	check(c.alive, "the clock can carry her past a hit")
	var killer := []
	var listen := func(u, by): if u == c: killer.append(by)
	Game.unit_died.connect(listen)
	run(9.0)
	Game.unit_died.disconnect(listen)
	check(not c.alive and killer == [foe], "what she owes can kill her, and the one who dealt it gets the kill")
	check(k.owed_health() == 0.0 and k.clock_left == 0.0, "death settles the account")

	set_up(Vector3(20, 0, 0))
	c.enter_stasis(1.0)
	k.clock_left = 3.0
	c.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(k.owed_health() == 0.0, "a hit that does nothing leaves no debt")
	c.stasis_time = 0.0

	set_up(Vector3(20, 0, 0))
	talent("Long Second")
	c.cast("W", Vector3.ZERO)
	run(3.5)
	check(k.clock_left > 0.0, "Long Second runs 4 s")
	run(0.6)
	check(k.clock_left == 0.0, "and then stops")
	talent()
	c.ranks["W"] = 4
	c._refresh_ability("W")
	set_up(Vector3(20, 0, 0))
	c.cast("W", Vector3.ZERO)
	c.hp = 2000.0
	c.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(near(c.hp, 1945.0, 0.1), "45% at rank 4")
	c.ranks["W"] = 1
	c._refresh_ability("W")


func test_drop_in() -> void:
	set_up(Vector3(5, 0, 1.5), Vector3(5, 0, 4))
	c.ability_power = 100.0
	c.cast("E", Vector3(9, 0, 0))
	run(0.1)
	check(c.dashing and is_equal_approx(foe.hp, 2000.0), "she is on her way first")
	run(0.6)
	check(near(c.global_position.x, 5.0, 0.1), "Drop In goes 5 m at most (%.2f)" % c.global_position.x)
	check(near(2000.0 - foe.hp, 105.0, 0.2), "it hits for 60 + 45%% NRG where she lands (%.1f)" % (2000.0 - foe.hp))
	check(near(foe.slow_pct, 0.35, 0.001) and foe.slow_time > 0.5, "and slows by 35%")
	check(is_equal_approx(foe2.hp, 2000.0), "4 m away is safe")
	talent("Free Fall")
	set_up(Vector3(20, 0, 0))
	c.cast("E", Vector3(9, 0, 0))
	run(0.8)
	check(near(c.global_position.x, 7.0, 0.1), "Free Fall goes 7 m (%.2f)" % c.global_position.x)
	talent("Hard Fall")
	set_up(Vector3(3, 0, 1))
	c.cast("E", Vector3(3, 0, 0))
	run(0.6)
	check(near(foe.slow_pct, 0.55, 0.001), "Hard Fall slows by 55%% (%.2f)" % foe.slow_pct)
	talent()


func ring_with(foe_at: Vector3) -> void:
	set_up(foe_at)
	c.ability_power = 100.0
	c.cast("R", Vector3.ZERO)
	run(0.1)


func test_ring() -> void:
	ring_with(Vector3(4, 0, 0))
	check(KitZone.active.size() == 1 and is_equal_approx(k.ring.radius, 5.0) and k.ring.always_seen, "a 5 m ring both teams see")
	foe.global_position = Vector3(5.2, 0, 0)
	run(0.1)
	check(near(2000.0 - foe.hp, 210.0, 0.2), "walking out costs 150 + 60%% NRG (%.1f)" % (2000.0 - foe.hp))
	check(near(foe.slow_pct, 0.5, 0.001) and not foe.is_stunned(), "and slows by 50%")
	foe.global_position = Vector3(3, 0, 0)
	run(0.1)
	foe.global_position = Vector3(6, 0, 0)
	run(0.1)
	check(near(2000.0 - foe.hp, 210.0, 0.2), "only once")
	foe2.global_position = Vector3(3, 0, 0)
	run(0.1)
	var told := []
	var listen := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind == "kit" and info.name == "r_cross":
			told.append([unit, pos])
	Game.fx.connect(listen)
	var fog := Fog.new()
	Game.vision = fog
	foe2.global_position = Vector3(20, 0, 0)
	run(0.1)
	Game.vision = null
	fog.free()
	Game.fx.disconnect(listen)
	check(foe2.hp < 2000.0, "blinking out counts, for each Voyager")
	check(told.size() == 2 and told[0][0] == foe2 and told[1][0] == null and told[1][1].x < 8.0, "gone from sight, her team sees the ring tear, not where they are: %s" % [told])

	ring_with(Vector3(4, 0, 0))
	ally.global_position = Vector3(1, 0, 0)
	run(0.1)
	ally.global_position = Vector3(9, 0, 0)
	run(0.1)
	check(is_equal_approx(ally.hp, 2000.0), "her own team walks out freely")
	foe.knock_to(Vector3(8, 0, 0), 20.0)
	run(0.5, [c, foe])
	check(foe.global_position.x > 7.0 and is_equal_approx(foe.hp, 2000.0), "a shove by her team doesn't count (%.1f m)" % foe.global_position.x)
	foe.global_position = Vector3(3, 0, 0)
	run(0.3)
	foe.global_position = Vector3(7, 0, 0)
	run(0.1)
	check(foe.hp < 2000.0, "but walking back in and out does")

	ring_with(Vector3(4, 0, 0))
	foe.start_dash(Vector3(8, 0, 0), 20.0)
	run(0.4, [c, foe])
	check(foe.hp < 2000.0, "dashing out counts")

	ring_with(Vector3(4, 0, 0))
	foe.apply_fright(ally, 1.0, Vector3.RIGHT)
	run(0.9, [c, foe])
	check(foe.global_position.x > 5.0 and is_equal_approx(foe.hp, 2000.0), "being frightened out doesn't count")

	set_up(Vector3(9.5, 0, 0))
	c.level = 1
	c.cast("R", Vector3.ZERO)
	foe.global_position = Vector3(-4.5, 0, 0)
	c.global_position = Vector3(4, 0, 0)
	k._burn_in = 0.0
	run(0.99)
	check(near(2000.0 - foe.hp, 16.0, 0.1), "inside the ring Hot Disc reaches everyone, twice as hot (%.1f)" % (2000.0 - foe.hp))
	run(3.2)
	check(KitZone.active.filter(func(z): return not z.is_queued_for_deletion()).is_empty(), "it is gone after 4 s")
	var left := foe.hp
	foe.global_position = Vector3(-20, 0, 0)
	run(0.3)
	check(is_equal_approx(foe.hp, left), "and leaving then is free")

	talent("Wider Ring")
	ring_with(Vector3(6, 0, 0))
	check(is_equal_approx(k.ring.radius, 6.5), "Wider Ring is 6.5 m")
	talent("No Way Out")
	ring_with(Vector3(4, 0, 0))
	foe.global_position = Vector3(6, 0, 0)
	run(0.05)
	check(foe.is_stunned() and near(foe.stun_time, 0.75, 0.1), "No Way Out stuns for 0.75 s (%.2f)" % foe.stun_time)
	talent()


## Death and a stun in the middle of each ability.
func test_stopped() -> void:
	set_up(Vector3(5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	c.apply_stun(1.0)
	run(0.5)
	check(foe.hp < 2000.0, "a stun on the way doesn't stop the fall, like every dash")
	set_up(Vector3(5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	c.knock_to(Vector3(0, 0, -3), 20.0)
	run(0.6)
	check(not c.dashing and is_equal_approx(foe.hp, 2000.0), "a shove does: she never lands")
	set_up(Vector3(5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	c.die(foe)
	var hurt := foe.hp
	run(0.6)
	check(is_equal_approx(foe.hp, hurt), "nor when she dies on the way (%.1f at %s)" % [foe.hp, c.global_position])
	set_up(Vector3(20, 0, 0))
	c.cast("W", Vector3.ZERO)
	c.take_damage(400.0, foe, Unit.DMG_TRUE)
	c.apply_stun(1.0)
	run(1.0)
	check(k.clock_left > 1.5 and k.owed_health() > 100.0, "a stun doesn't stop the clock")
	c.die(foe)
	check(k.owed_health() == 0.0, "death does")
	c.revive_at(Vector3.ZERO, 1.0, 1.0, 0.0)
	var whole := c.hp
	run(6.0)
	check(c.hp >= whole, "she comes back owing nothing")
	ring_with(Vector3(4, 0, 0))
	c.die(foe)
	k._burn_in = 0.0
	run(0.5)
	check(is_equal_approx(foe.hp, 2000.0), "her disc goes out with her")
	foe.global_position = Vector3(8, 0, 0)
	run(0.1)
	check(foe.hp < 2000.0, "her ring still holds")


func test_online() -> void:
	set_up(Vector3(4, 0, 0))
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe, foe2]:
		u.set_meta("net_id", id)
		var copy := voyager(u.data.id(), u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	_register()
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(c.team))))
	check(units[1].kit.clock_left == 0.0, "nothing to say while nothing happens")
	c.cast("W", Vector3.ZERO)
	c.take_damage(100.0, foe, Unit.DMG_TRUE)
	c.cast("R", Vector3.ZERO)
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(team))))
		check(units[1].kit.clock_left > 2.5 and near(units[1].kit.owed_health(), 30.0, 1.0), "team %d sees the clock and what she owes (%.2f, %.1f)" % [team, units[1].kit.clock_left, units[1].kit.owed_health()])
	var rings := KitZone.active.filter(func(z): return z is InfallRing and z.visual_only and not z.is_queued_for_deletion())
	check(rings.size() == 1 and is_equal_approx(rings[0].radius, 5.0) and rings[0].caster == units[1], "clients get her ring")
	k._clear()
	k.ring.finish()
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(c.team))))
	check(units[1].kit.clock_left == 0.0 and units[1].kit.owed_health() == 0.0, "and both clear")
	client.free()
	server.free()
	for u in units.values():
		Game.units.erase(u)
		u.free()
	_register()


## A ClientWorld starts and ends with an empty match: put the real units back.
func _register() -> void:
	for u in [c, ally, foe, foe2]:
		if not u in Game.units:
			Game.units.append(u)


## A stand-in for BotAI: only what the kit asks of it.
class Mind extends RefCounted:
	var enemy = null
	var odds := 1.5
	func _enemy_valid() -> bool: return enemy != null
	func _predict(_s: float) -> Vector3: return enemy.global_position
	func _in_enemy_tower_range(_p: Vector3, _r: float) -> bool: return false
	func _odds_at(_p: Vector3, _r := 12.0, _t := -1) -> float: return odds


func test_bot() -> void:
	var ai := Mind.new()
	ai.enemy = foe
	set_up(Vector3(3, 0, 0))
	check(k.bot(ai, 1.0) and c.cooldowns["Q"] > 0.0, "a bot tears at a Voyager in reach (seen %s, can %s, foes %s)" % [Game.can_see(c.team, foe), c.can_cast("Q"), k.enemies().size()])
	check(not k.bot(ai, 1.0), "and does nothing while that is all there is")
	set_up(Vector3(3, 0, 0), Vector3(0, 0, 3))
	k._hurt_by = {foe: Game.match_time, foe2: Game.match_time}
	check(k.bot(ai, 1.0) and k.clock_left > 0.0, "two on her: Slow Clock")
	check(k.bot(ai, 1.0) and is_instance_valid(k.ring), "two within 4 m: Point Of No Return")
	set_up(Vector3(5.5, 0, 0))
	check(k.bot(ai, 1.0) and c.dashing, "a fight worth taking: Drop In")
	set_up(Vector3(5.5, 0, 0))
	ai.odds = 0.6
	check(not k.bot(ai, 1.0), "a bad fight: she stays")
