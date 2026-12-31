extends Node3D

var c: Champion
var ally: Champion
var foe: Champion
var failures := 0

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	return u

func pick(level: int, option: int) -> void:
	c.talent_picks[level] = option
	for k in c.ability_order:
		c._refresh_ability(k)

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("launchpad", Game.TEAM_BLUE)
	ally = voyager("glass", c.team)
	foe = voyager("glass", Game.TEAM_RED)
	c.max_hp = c.data.max_hp + 100
	foe.armor = 0
	foe.max_hp = 5000
	foe.hp = foe.max_hp
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	test_pickup_interruptions()
	test_trench()
	test_pad()
	test_ignition()
	test_countdown()
	test_network_state()
	test_barrier_and_expiry()
	print("Launchpad smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))

func test_pickup_interruptions() -> void:
	var other := voyager("launchpad", c.team)
	other.launchpad.cast(other, other.abilities.R, Vector3.RIGHT * 5, Vector3.RIGHT)
	var own_countdown := other.launchpad.countdown
	LaunchpadKit.launch(c, other, Vector3.RIGHT * 4, c.abilities.W)
	check(other.pad_flight.is_empty() and other.launchpad.countdown == own_countdown and not own_countdown.is_queued_for_deletion(), "an allied pad preserves another Launchpad's countdown")
	other.launchpad.cancel_countdown()
	other.free()
	var quasar := voyager("quasar", c.team)
	quasar.beam_channel_left = 1.0
	LaunchpadKit.launch(c, quasar, Vector3.RIGHT * 4, c.abilities.W)
	check(not quasar.pad_flight.is_empty() and quasar.beam_channel_left == 0.0, "pad pickup ends a beam channel")
	quasar.free()
	var lagrange := voyager("lagrange", c.team)
	lagrange.orbit_windup = 1.0
	lagrange.orbit_ability = lagrange.abilities.R
	lagrange.cooldowns.R = 50.0
	LaunchpadKit.launch(c, lagrange, Vector3.RIGHT * 4, c.abilities.R)
	check(not lagrange.pad_flight.is_empty() and lagrange.orbit_windup == 0.0 and is_equal_approx(lagrange.cooldowns.R, 50.0 * (1.0 - lagrange.abilities.R.windup_refund)), "group launch interrupts orbit windup with its usual refund")
	lagrange.free()

func trench() -> LaunchpadTrenchKit.Trench:
	var all: Array = c.kit.trenches()
	return all.back() if not all.is_empty() else null

func clear_trenches() -> void:
	for z in KitZone.active.duplicate():
		z.free()

func lay(dir := Vector3.RIGHT) -> LaunchpadTrenchKit.Trench:
	clear_trenches()
	c.cooldowns.Q = 0.0
	c.mana = c.max_mana
	check(c.cast("Q", c.position + dir * 4), "Flame Trench is laid")
	return trench()

func test_trench() -> void:
	var a: AbilityData = c.abilities.Q
	check(c.kit is LaunchpadTrenchKit, "his kit file is found")
	c.position = Vector3.ZERO
	foe.position = Vector3.RIGHT * 6
	var hp := foe.hp
	var z := lay()
	check(is_equal_approx(hp - foe.hp, 65), "it deals 60 (+5%% bonus health) (%.1f)" % (hp - foe.hp))
	check(is_equal_approx(foe.proximity_slows.get(z, 0.0), 0.3) and foe.is_slowed(), "and slows enemies on it by 30%")
	check(z.touches(Vector3.RIGHT * (c.radius + 5.9), 0) and not z.touches(Vector3.RIGHT * (c.radius + 6.1), 0) and not z.touches(Vector3.LEFT, 0), "6 m long, in front of him")
	check(z.touches(Vector3(3, 0, 0.74), 0) and not z.touches(Vector3(3, 0, 0.76), 0), "and 1.5 m wide")
	hp = foe.hp
	z._process(1.0)
	check(foe.hp == hp and not foe.stun_time > 0, "standing on it only slows")
	foe.position = Vector3(3, 0, 3)
	z._process(0.1)
	check(not foe.proximity_slows.has(z), "stepping off ends the slow")
	foe.position = Vector3(3, 0, 0)
	z._process(0.1)
	foe.stun_time = 0
	z._process(2.7)
	check(not z.is_queued_for_deletion(), "it burns for 4 s")
	z._process(0.2)
	check(z.is_queued_for_deletion(), "and no longer")
	clear_trenches()
	check(foe.proximity_slows.is_empty(), "the slow goes with it")
	# Over it.
	ally.position = Vector3(3, 0, -3)
	foe.position = Vector3(3, 0, 5)
	z = lay()
	hp = foe.hp
	LaunchpadKit.launch(c, ally, Vector3(3, 0, 4), c.abilities.W)
	for i in 7:
		LaunchpadKit.tick_flight(ally, 0.1)
		if ally.pad_flight.is_empty():
			break
	check(is_equal_approx(hp - foe.hp, 43), "an ally launched over it lands with 40 (+3%% bonus health) (%.1f)" % (hp - foe.hp))
	hp = foe.hp
	LaunchpadKit.launch(c, ally, Vector3(7, 0, 6), c.abilities.W)
	LaunchpadKit.tick_flight(ally, 2)
	check(foe.hp == hp, "not one whose flight stays clear of it")
	foe.position = Vector3(5, 0, 0)
	hp = foe.hp
	LaunchpadKit.launch(c, c, Vector3(6, 0, 0), c.abilities.E)
	LaunchpadKit.tick_flight(c, 1)
	check(is_equal_approx(hp - foe.hp, 43 + 76), "he does too, on top of Ignition (%.1f)" % (hp - foe.hp))
	foe.knocked = false
	c.position = Vector3.ZERO
	ally.position = Vector3(3, 0, -3)
	LaunchpadKit.launch(c, ally, Vector3(3, 0, 4), c.abilities.W)
	LaunchpadKit.tick_flight(ally, 0.5)
	c.die(foe)
	foe.position = Vector3(3, 0, 4)
	hp = foe.hp
	LaunchpadKit.tick_flight(ally, 0.2)
	check(foe.hp < hp, "a rider still lands with it after his death")
	check(not z.is_queued_for_deletion(), "and the trench burns on")
	c.revive_now()
	c.position = Vector3.ZERO
	z = lay()
	c.apply_stun(1.0)
	z._process(1.0)
	check(not z.is_queued_for_deletion(), "a stun doesn't put it out")
	c.stun_time = 0
	ally.position = Vector3(3, 0, -3)
	LaunchpadKit.launch(c, ally, Vector3(3, 0, 4), c.abilities.W)
	LaunchpadKit.tick_flight(ally, 0.5)
	ally.alive = false
	hp = foe.hp
	LaunchpadTrenchKit.landed(ally.pad_flight, ally)
	check(foe.hp == hp, "a rider who died on the way brings nothing")
	ally.alive = true
	ally.pad_flight = {}
	ally.knocked = false
	# What a client gets.
	var id_of := func(u): return u.get_instance_id() if u != null and is_instance_valid(u) else 0
	var unit_of := func(id): return instance_from_id(id) if id != 0 else null
	KitZone.apply_rows(KitZone.rows(-1, id_of), self, unit_of)
	var copies := KitZone.active.filter(func(k): return k.visual_only)
	check(copies.size() == 1 and copies[0] is LaunchpadTrenchKit.Trench and is_equal_approx(copies[0].width(), 1.5) and is_equal_approx(copies[0].radius, 3) and copies[0].dir.is_equal_approx(Vector3.RIGHT), "a client gets the same strip")
	foe.position = Vector3(3, 0, 0)
	foe.proximity_slows.clear()
	copies[0]._process(0.5)
	check(foe.proximity_slows.is_empty(), "which does nothing by itself")
	KitZone.apply_rows({}, self, unit_of)
	# Talents.
	pick(10, 0)
	z = lay()
	check(z.touches(Vector3.RIGHT * (c.radius + 6.9), 0), "Long Trench: 7 m")
	pick(10, 1)
	z = lay()
	hp = foe.hp
	z._process(0.5)
	z._process(0.5)
	check(is_equal_approx(hp - foe.hp, 20), "Hot Trench burns for 20 a second (%.1f)" % (hp - foe.hp))
	var text := AbilityText.effect(c.data.abilities[0], 1)
	check(text.contains("6 m long and 1.5 m wide") and text.contains("30%") and not text.contains("{"), text)
	# Bots burn the way before they launch along it.
	clear_trenches()
	c.cooldowns.Q = 0.0
	c.cooldowns.W = 0.0
	c.mana = c.max_mana
	check(c.kit.bot_lay(Vector3.RIGHT * 5, "W") and trench() != null, "the bot burns the way to its next pad")
	c.cooldowns.Q = 0.0
	check(not c.kit.bot_lay(Vector3.RIGHT * 5, "W"), "once")
	clear_trenches()
	c.cooldowns.Q = 0.0
	c.mana = c.max_mana
	foe.slow_time = 0.0
	c.talent_picks.clear()
	for k in c.ability_order:
		c._refresh_ability(k)

func test_pad() -> void:
	pick(15, 0)
	check(c.abilities.W.charges == 2 and c.charges_ready("W") == 2, "Second Pad grants two charges")
	var where := Vector3.LEFT * 5
	check(c.cast("W", where) and c.cast("W", where) and not c.can_cast("W"), "two casts spend independent charges")
	c.cooldowns.W = 0.0
	pick(15, 1)
	ally.position = Vector3.RIGHT
	foe.position = Vector3.BACK
	ally.move_target = Vector3.RIGHT * 4
	c.launchpad.cast(c, c.abilities.W, Vector3.ZERO, Vector3.BACK)
	var pad := LaunchpadZone.active.back() as LaunchpadZone
	pad._process(0.1)
	check(c.pad_flight.is_empty() and not ally.pad_flight.is_empty() and ally.targetable and not ally.can_cast("Q"), "pad launches only ally and locks actions")
	ally.order_move(Vector3.LEFT * 10)
	ally.order_attack(foe)
	check(ally.move_target == null and ally.attack_target == null, "rider ignores new move and attack orders")
	check(is_equal_approx(ally.shield, 64) and foe.proximity_slows.get(pad) == 0.2, "Pad Shield and enemy slow")
	LaunchpadKit.tick_flight(ally, 0.6)
	check(ally.position.is_equal_approx(Vector3.RIGHT * 4), "short move order limits flight")
	check_passive(ally)
	ally.order_move(Vector3.FORWARD * 3)
	check(ally.move_target != null, "move input resumes on landing")
	ally.position = Vector3.ZERO
	foe.position = Vector3.RIGHT * 10
	pad.tick_pad()
	check(ally.pad_flight.is_empty() and not foe.proximity_slows.has(pad), "each ally launches once and leaving removes slow")
	ally.move_target = null
	ally.attack_target = foe
	check(pad.launch_offset(ally).is_equal_approx(Vector3.BACK * 8), "idle rider uses cast direction")
	var bot := BotAI.new()
	bot.enemy = foe
	ally.set_meta("route_bot", weakref(bot))
	check(pad.launch_offset(ally).is_equal_approx(Vector3.RIGHT * 8), "bot launches toward its target at most eight metres")
	ally.remove_meta("route_bot")
	bot.free()
	pad._process(7.9)
	check(pad.is_queued_for_deletion(), "pad expires at eight seconds")

func check_passive(rider: Champion) -> void:
	check(is_equal_approx(rider.damage_cut, 0.2) and is_equal_approx(rider.damage_cut_time, 2) and is_equal_approx(rider.pad_attack_until, Game.match_time + 2), "landing protects rider for two seconds")
	foe._slow_durations.clear()
	foe.slow_time = 0
	rider._deliver_attack(foe, 1, true, [], false, false)
	check(rider.pad_passive == null and is_equal_approx(foe.slow_pct, 0.2) and is_equal_approx(foe.slow_time, 1), "next released attack spends landing slow")
	check(foe.cc_by == rider, "landing slow counts as crowd control")
	# A hit that deals nothing (parried, shielded to zero) keeps the slow for later.
	foe._slow_durations.clear()
	foe.slow_time = 0
	rider.pad_passive = rider.data.passive
	rider.pad_attack_until = Game.match_time + 2
	rider._deliver_attack(foe, 0, true, [], false, false)
	check(foe.slow_time <= 0, "a hit that deals no damage does not slow")
	rider.pad_passive = null

func test_ignition() -> void:
	foe.position = Vector3.RIGHT * 7
	c.launchpad.cast(c, c.abilities.E, Vector3.RIGHT * 20, Vector3.RIGHT)
	var hp := foe.hp
	c.apply_stun(2)
	LaunchpadKit.tick_flight(c, 0.25)
	check(is_equal_approx(c.position.x, 3.5) and c.stun_time <= 0 and c.targetable, "flight remains targetable and ignores hostile CC")
	LaunchpadKit.tick_flight(c, 0.25)
	check(is_equal_approx(c.position.x, 7) and is_equal_approx(hp - foe.hp, 76) and is_equal_approx(foe.airborne_until - Game.match_time, 0.75), "Ignition range damage and knock-up")
	check_passive(c)
	pick(20, 0)
	check(c.abilities.E.cast_range == 9, "Booster adds two metres")
	pick(20, 1)
	check(c.abilities.E.launch_knockup == 1, "Heavy Touchdown lengthens knock-up")

func test_countdown() -> void:
	c.position = Vector3.ZERO
	c.cc_immune_time = 0
	ally.position = Vector3.RIGHT * 4
	c.mana = c.max_mana
	var mana := c.mana
	check(c.cast("R", Vector3.RIGHT * 20), "countdown cast accepted")
	c.apply_stun(1)
	if is_instance_valid(c.launchpad.countdown):
		c.launchpad.countdown._process(0.1)
	check(c.launchpad.countdown == null and c.mana == mana - 100 and c.cooldowns.R > 0, "CC spends cooldown and mana")
	c.stun_time = 0
	c.launchpad.cast(c, c.abilities.R, Vector3.RIGHT * 20, Vector3.RIGHT)
	var timer := c.launchpad.countdown
	c.apply_slow(0.3, 1)
	timer._process(0.05)
	c._simulate(0.0)
	check(c.launchpad.countdown == timer, "a slow does not cancel the countdown")
	c._slow_durations.clear()
	c.slow_time = 0
	c.slow_pct = 0
	timer._process(0.8)
	ally.position = Vector3.RIGHT * 5.5
	check(c.pad_flight.is_empty() and not c.can_cast("Q"), "countdown holds caster")
	timer._process(0.21)
	check(ally.pad_flight.is_empty() and not c.pad_flight.is_empty(), "ally outside five metres avoids lift")
	LaunchpadKit.tick_flight(c, 1.25)
	check(is_equal_approx(c.position.x, 15), "base landing range")
	c.position = Vector3.ZERO
	pick(25, 0)
	check(c.abilities.R.cast_range == 18, "Heavy Lift range")
	pick(25, 1)
	c.launchpad.cast(c, c.abilities.R, Vector3.RIGHT * 12, Vector3.RIGHT)
	c.launchpad.countdown._process(1)
	var impact := LaunchpadZone.active.back() as LaunchpadZone
	check(not ally.pad_flight.is_empty() and c.abilities.R.field_radius == 7, "Wide Stack includes distant ally")
	foe.position = Vector3.RIGHT * 15.9
	var hp := foe.hp
	var outside := voyager("glass", foe.team)
	outside.position = Vector3.RIGHT * 16.1
	var outside_hp := outside.hp
	LaunchpadKit.tick_flight(c, 1.24)
	check(not c.pad_flight.is_empty(), "still airborne before 1.25 seconds")
	LaunchpadKit.tick_flight(c, 0.02)
	LaunchpadKit.tick_flight(ally, 1.25)
	impact._process(1.25)
	check(ally.position.distance_to(c.position) > 0.5 and is_equal_approx(hp - foe.hp, 158) and is_equal_approx(foe.airborne_until - Game.match_time, 1), "spread landing and four metre touchdown")
	check(outside.hp == outside_hp and outside.airborne_until <= Game.match_time, "targets beyond four metres avoid touchdown")
	check_passive(ally)

func test_network_state() -> void:
	var server := DedicatedServer.new()
	var client := ClientWorld.new()
	var replica := voyager("glass", c.team)
	replica.puppet = true
	replica.position = Vector3.BACK * 18
	ally.set_meta("net_id", 42)
	c.position = Vector3.ZERO
	ally.position = Vector3.RIGHT
	c.launchpad.cast(c, c.abilities.W, Vector3.ZERO, Vector3.RIGHT)
	var pad := LaunchpadZone.active.back() as LaunchpadZone
	pad._process(0.25)
	c.launchpad.cast(c, c.abilities.R, Vector3.RIGHT * 10, Vector3.RIGHT)
	var countdown := c.launchpad.countdown
	var enemy_view := server._launchpad_state(foe.team)
	check(enemy_view.zones.has(countdown.get_instance_id()) and server._zone_effect(countdown).all and countdown.show_all, "countdown broadcasts to both teams")
	var state := server._launchpad_state(c.team)
	var id := pad.get_instance_id()
	check(state.zones[id].used == [42] and is_equal_approx(state.zones[id].left, 7.75), "snapshot carries pad timer and rider id")
	client._units = {42: replica}
	client._apply_launchpad(state)
	var remote = client._pad_zones[id]
	check(remote.visual_only and remote.used.has(42) and replica.pad_locked(), "late snapshot reconstructs pad and flight lock")
	client._apply_launchpad({"riders": {}, "zones": {}})
	check(remote.is_queued_for_deletion() and not replica.pad_locked(), "authoritative removal clears client lock and zone")
	c.launchpad.cancel_countdown()
	client.free()
	server.free()

func test_barrier_and_expiry() -> void:
	var wall := Construct.new()
	wall.kind = "blast"
	wall.team = c.team
	wall.a = Vector3(3, 0, -5)
	wall.b = Vector3(3, 0, 5)
	wall._up = true
	Construct.barriers.append(wall)
	c.position = Vector3.ZERO
	c.launchpad.cast(c, c.abilities.E, Vector3.RIGHT * 7, Vector3.RIGHT)
	LaunchpadKit.tick_flight(c, 0.5)
	check(c.position.x > 0 and c.position.x < 3, "Blast Wall blocks the launch")
	Construct.barriers.erase(wall)
	wall.free()
	Game.match_time += 2.01
	c._tick_status(2.01)
	foe._slow_durations.clear()
	foe.slow_time = 0
	c._deliver_attack(foe, 1, true, [], false, false)
	check(c.damage_cut == 0 and foe.slow_time == 0, "both passive effects expire after two seconds")
