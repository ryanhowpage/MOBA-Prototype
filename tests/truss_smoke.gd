extends Node3D
## Headless test: Truss's kit rules (abilities/truss_kit.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/truss_smoke.tscn
## Turret cap and replacement, minion half damage, Hot Coils, the Keystone
## field (no damage to constructs, double fire rate, instant arming), the
## Blast Wall (first skillshot only, attacks pass, blocks walking while up),
## Tripwire (minions don't set it off, mine cap, one hit breaks it) and Dug
## In (Keystone counts 2, Reinforced Grid raises the cap, losing max health
## never kills). Prints PASS/FAIL lines; exits 1 on any failure.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	return c


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func cast(c: Champion, k: String, at: Vector3) -> void:
	c.cooldowns[k] = 0.0
	c.mana = c.max_mana
	c.stun_time = 0.0
	TrussKit.execute(c, c.abilities[k], at, c.global_position.direction_to(at))


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var t := voyager("truss", Game.TEAM_BLUE, Vector3(-4, 0, 0))
	var foe := voyager("glass", Game.TEAM_RED, Vector3(30, 0, 0))
	foe.hp = 100000.0
	foe.max_hp = 100000.0
	foe.move_speed = 0.0
	t.level = 18
	for k in t.ability_order:
		t.ranks[k] = t.max_rank(k)
		t._refresh_ability(k)
	t.recalculate_stats()

	# Remove Bots detaches the caster before the end-of-frame free.
	var removed_caster := voyager("truss", Game.TEAM_BLUE, Vector3.ZERO)
	TrussKit._drop_keystone(removed_caster, t.abilities.R, Vector3.ZERO)
	var landing := get_child(-1) as Timer
	remove_child(removed_caster)
	landing.timeout.emit()
	check(TrussBuild.of(removed_caster, "pylon").is_empty(), "E119 removed bot leaves no Keystone")
	removed_caster.free()

	# Q: two turrets at once; a third replaces the oldest.
	cast(t, "Q", Vector3(-2, 0, 3))
	await wait(0.05)
	var first: TrussBuild = TrussBuild.of(t, "turret")[0]
	# With the enemy out of offensive cast range, only a spare charge covers the turret.
	var bot := BotAI.new()
	bot.champ = t
	bot.enemy = foe
	var capacity: int = t.abilities["E"].charges
	t.charges["E"] = capacity - 1
	check(not bot._try_abilities(1.0) and TripwireMine.of(t).is_empty(), "Truss saves a Tripwire charge when below capacity")
	t.charges["E"] = capacity
	var placed := bot._try_abilities(1.0)
	var cover := TripwireMine.of(t)
	check(placed and cover.size() == 1 and Game.flat_dist(cover[0].global_position, first.global_position) <= t.abilities["E"].trigger_radius,
		"at full charges the Truss bot places a Tripwire covering its exposed Arc Turret")
	bot.free()
	for mine in cover:
		mine.die(null)

	cast(t, "Q", Vector3(-2, 0, -3))
	cast(t, "Q", Vector3(0, 0, 0))
	await wait(0.05)
	var turrets := TrussBuild.of(t, "turret")
	check(turrets.size() == 2 and not turrets.has(first), "a third turret replaces the oldest (%d standing)" % turrets.size())
	var tur: TrussBuild = turrets.back()
	check(is_equal_approx(tur.max_hp, 350.0), "turret health at rank 4 is 350 (%.0f)" % tur.max_hp)
	var hp0 := tur.hp
	var minion := Minion.new()
	minion.configure("melee", Game.TEAM_RED)
	add_child(minion)
	minion.global_position = Vector3(40, 0, 10)
	tur.take_damage(100.0, minion, Unit.DMG_KINETIC)
	check(absf((hp0 - tur.hp) - 50.0) < 0.5, "minions deal half damage to a turret (%.0f)" % (hp0 - tur.hp))
	hp0 = tur.hp
	tur.take_damage(40.0, foe, Unit.DMG_KINETIC)
	check(absf((hp0 - tur.hp) - 40.0) < 0.5, "Voyagers deal full damage with 0 resists (%.0f)" % (hp0 - tur.hp))

	# Targeting: sight covers bolt range; Voyagers before minions; the
	# Voyager that just hit Truss first; idle camps are never pulled.
	check(tur.sight_radius >= tur.ability.bolt_range, "the turret sees as far as it shoots (%.1f vs %.1f)" % [tur.sight_radius, tur.ability.bolt_range])
	var tp := tur.global_position
	var before := 0.0
	minion.global_position = tp + Vector3(1.5, 0, 0)
	foe.global_position = tp + Vector3(4.5, 0, 0)
	check(TrussKit.bolt_target(tur) == foe, "a Voyager in range comes before a nearer minion")
	var foe2 := voyager("glass", Game.TEAM_RED, tp + Vector3(0, 0, 2.5))
	foe2.max_hp = 100000.0
	foe2.hp = 100000.0
	foe2.move_speed = 0.0
	check(TrussKit.bolt_target(tur) == foe2, "the nearest Voyager is picked")
	t.take_damage(1.0, foe, Unit.DMG_KINETIC)
	check(TrussKit.bolt_target(tur) == foe, "the Voyager that just hit Truss comes first")
	foe.global_position = tp + Vector3(9, 0, 0)
	check(TrussKit.bolt_target(tur) == foe2, "a retaliation target out of range is skipped")
	foe2.queue_free()
	await wait(0.05)
	var camp := Monster.new()
	camp.configure(load("res://data/map/minor_camp.tres"), false)
	add_child(camp)
	camp.global_position = tp + Vector3(-1.5, 0, 0)
	minion.global_position = Vector3(40, 0, 10)
	check(TrussKit.bolt_target(tur) != camp, "an idle jungle camp is never targeted")
	camp.attack_target = t
	check(TrussKit.bolt_target(tur) == camp, "a monster fighting Truss's team is targeted")
	camp.queue_free()
	# Practice Range dummies are enemy Voyagers: the turret shoots them.
	var dummy := TrainingDummy.make(TrainingDummy.Kind.STATIONARY, 0.0)
	add_child(dummy)
	dummy.global_position = tp + Vector3(0, 0, -3)
	dummy.home = dummy.global_position
	check(TrussKit.bolt_target(tur) == dummy, "the turret shoots a Practice Range dummy")
	before = dummy.hp
	TrussKit.fire_bolt(tur, dummy)
	check(dummy.hp < before, "a bolt damages the dummy (%.0f -> %.0f)" % [before, dummy.hp])
	dummy.queue_free()
	foe.global_position = Vector3(30, 0, 0)
	t.last_hit_at = -100.0
	await wait(0.05)

	# Hot Coils: +50% bolt damage.
	foe.global_position = tur.global_position + Vector3(3, 0, 0)
	foe.energy_resist = 0.0
	before = foe.hp
	TrussKit.fire_bolt(tur, foe)
	var plain := before - foe.hp
	t.talent_picks[10] = 1
	t._refresh_ability("Q")
	tur.ability = t.abilities["Q"]
	before = foe.hp
	TrussKit.fire_bolt(tur, foe)
	var hot := before - foe.hp
	check(plain > 1.0 and absf(hot - plain * 1.5) < 1.0, "Hot Coils bolts deal 50%% more (%.0f -> %.0f)" % [plain, hot])
	t.talent_picks.erase(10)
	t._refresh_ability("Q")

	# R: Keystone field.
	cast(t, "R", Vector3(-2, 0, 0))
	await wait(t.abilities["R"].delay + 0.15)
	var pylons := TrussBuild.of(t, "pylon")
	check(pylons.size() == 1, "Keystone lands a pylon")
	check(TrussKit.in_field(t, tur.global_position), "the turret stands in the field")
	hp0 = tur.hp
	tur.take_damage(500.0, foe, Unit.DMG_KINETIC)
	check(tur.hp == hp0, "constructs in the field can't be damaged")
	foe.global_position = tur.global_position + Vector3(4, 0, 0)
	var shots := [0]
	var count_bolts := func(kind, unit, _p, _i):
		if kind == "truss_bolt" and unit == tur:
			shots[0] += 1
	Game.fx.connect(count_bolts)
	await wait(2.05)
	Game.fx.disconnect(count_bolts)
	check(shots[0] >= 4, "turrets in the field fire twice as fast (%d bolts in 2 s)" % shots[0])
	if foe.is_champion:
		foe.cc_by = null
		foe.cc_until = 0.0
		TrussKit.tick_field(pylons[0])
		check(foe.slow_time > 0.0 and foe.cc_by == t, "the Keystone field slow counts as Truss's crowd control (bonds, assists)")
		# After Truss's own stun has run out, the field slow marks again.
		foe.cc_by = t
		foe.cc_was_stun = true
		foe.cc_until = Game.match_time - 0.1
		TrussKit.tick_field(pylons[0])
		check(foe.cc_until > Game.match_time and not foe.cc_was_stun, "after Truss's stun expires the field slow marks again")
		# An active stun is never overwritten by the slow.
		foe.cc_was_stun = true
		foe.cc_until = Game.match_time + 1.0
		TrussKit.tick_field(pylons[0])
		check(foe.cc_was_stun, "the field slow doesn't overwrite an active stun")
	TrussKit.tick_dug_in(t, 1.0)
	check(TrussKit.count_stacks(t) == 4, "Dug In: 2 turrets + Keystone (x2) = 4 stacks, the cap (%d)" % TrussKit.count_stacks(t))

	# E: a mine placed in the field arms at once and can't be broken there.
	cast(t, "E", Vector3(-1, 0, 2))
	await wait(0.05)
	var mines := TripwireMine.of(t)
	check(mines.size() == 1 and mines[0].armed and mines[0].stealthed, "a mine in the field arms (and hides) at once")
	mines[0].take_damage(1.0, foe, Unit.DMG_KINETIC)
	check(mines[0].alive, "a mine in the field can't be broken")
	for p in TrussBuild.of(t, "pylon"):
		p._end(null)
	await wait(0.05)
	mines[0].take_damage(1.0, foe, Unit.DMG_KINETIC)
	check(not is_instance_valid(mines[0]) or not mines[0].alive, "outside the field one attack breaks a mine")

	# Mines: minions walk over them; the cap is 3.
	cast(t, "E", Vector3(10, 0, 10))
	await wait(t.abilities["E"].arm_time + 0.1)
	var m: TripwireMine = TripwireMine.of(t)[0]
	m.blind_time = 0.1
	m._simulate(0.05)
	check(is_equal_approx(m.blind_time, 0.05), "Tripwire counts down a blind")
	m._simulate(0.1)
	check(m.blind_time == 0.0, "Tripwire recovers when the blind expires")
	minion.global_position = m.global_position
	await wait(0.2)
	check(is_instance_valid(m) and m.alive, "a minion doesn't set off a mine")
	minion.queue_free()
	for i in 3:
		cast(t, "E", Vector3(12 + i, 0, -10))
	await wait(0.05)
	check(TripwireMine.of(t).size() == 3, "up to 3 mines stand at once (%d)" % TripwireMine.of(t).size())
	foe.global_position = TripwireMine.of(t)[0].global_position
	foe.max_hp = 2000.0
	foe.hp = 1500.0
	before = foe.hp
	await wait(t.abilities["E"].arm_time + 0.2)
	check(foe.hp < before and foe.slow_time > 0.0, "an enemy Voyager sets off a mine: damage and slow (%.0f -> %.0f, slow %.1f, mines %d)" % [before, foe.hp, foe.slow_time, TripwireMine.of(t).size()])

	# W: Blast Wall.
	for b in TrussBuild.of(t):
		b._end(null)
	t.global_position = Vector3(-10, 0, 5)
	foe.global_position = Vector3(30, 0, 12)
	cast(t, "W", Vector3(-4, 0, 5))
	check(Construct.blast_circles().is_empty(), "no walk circles before the wall rises")
	await wait(t.abilities["W"].delay + 0.1)
	var wall: Construct = Construct.of_kind("blast", t)[0]
	check(not Construct.blast_circles().is_empty(), "the wall blocks walking while it stands")
	check(not Construct.blocks(foe.team, Vector3(-6, 1, 5), Vector3(-2, 1, 5), false, true), "attacks pass the wall")
	check(Construct.blocks(foe.team, Vector3(-2, 1, 5), Vector3(-6, 1, 5)), "the first skillshot stops")
	check(not Construct.blocks(t.team, Vector3(-6, 1, 5), Vector3(-2, 1, 5)), "the next skillshot passes")
	var hop := Construct.clip_blink(Vector3(-6, 0, 5), Vector3(-2, 0, 5))
	check(hop.x < -4.0, "a blink across the wall stops short of it (%.1f)" % hop.x)
	# A nearer wall raised second (another Truss's) still stops blinks and
	# dashes first.
	var near := Construct.new()
	near.kind = "blast"
	near.caster = foe
	near.team = foe.team
	near.ability = t.abilities["W"]
	near.delay = 0.0
	near.duration = 4.0
	near.a = Vector3(-8, 0, 2.5)
	near.b = Vector3(-8, 0, 7.5)
	Game.world.add_child(near)
	await wait(0.1)
	var walls := [wall, near]
	check(is_instance_valid(wall) and Construct.barriers.size() >= 2, "two Blast Walls stand")
	hop = Construct.clip_blink(Vector3(-9.5, 0, 5), Vector3(-2, 0, 5))
	check(hop.x < -8.0, "a blink across two walls stops at the nearer one (%.1f)" % hop.x)
	var dash := Construct.clip_dash(foe.team, Vector3(-9.5, 0, 5), Vector3(-2, 0, 5))
	check(dash.x < -8.0, "a dash across two walls stops at the nearer one (%.1f)" % dash.x)
	for w in walls:
		w._finish()
	await wait(0.05)
	# Online: a client's drawn wall is marked spent by the server's event.
	var drawn := Construct.new()
	drawn.kind = "blast"
	drawn.visual_only = true
	drawn.delay = 0.0
	drawn.a = Vector3(0, 0, 2.5)
	drawn.b = Vector3(0, 0, 7.5)
	Game.world.add_child(drawn)
	# A second Truss's wall crossing it, centers 0.3 m apart.
	var other := Construct.new()
	other.kind = "blast"
	other.visual_only = true
	other.delay = 0.0
	other.a = Vector3(-2.5, 0, 5.3)
	other.b = Vector3(2.5, 0, 5.3)
	Game.world.add_child(other)
	await wait(0.05)
	var ev := FxDirector.describe("truss_wall_spent", null, Vector3(0, 0, 5), {"r": drawn.line_angle()})
	ev = FxDirector.decode(FxDirector.encode(ev, func(_u): return 0), func(_i): return null)
	FxDirector.play(ev)
	check(drawn.spent, "the server's spent event reaches the client's drawn wall")
	check(not other.spent, "a nearby wall at another angle stays unspent")
	other._finish()
	drawn._finish()
	await wait(0.05)
	check(Construct.blast_circles().is_empty(), "the walk block ends with the wall")

	# Placing a turret, wall or Keystone never deals damage. An amplified
	# Truss (Amplifier Array) doesn't sneak any in either.
	foe.hp = foe.max_hp
	foe.hp_regen = 0.0
	foe.global_position = Vector3(-4, 0, 5)
	t.global_position = Vector3(-8, 0, 5)
	t.amplify_time = 30.0
	t.amplify_damage = 40.0
	check(t.amplify_bonus() > 0.0, "Truss is amplified")
	before = foe.hp
	var land := foe.global_position
	cast(t, "W", land)
	await wait(t.abilities["W"].delay + 0.1)
	check(foe.hp == before and foe.slow_time > 0.0 and foe.cc_by == t, "Blast Wall slows without damage (%.0f -> %.0f)" % [before, foe.hp])
	for w in Construct.of_kind("blast", t):
		w._finish()
	t.talent_picks[15] = 1
	t._refresh_ability("W")
	foe.global_position = land
	cast(t, "W", land)
	await wait(t.abilities["W"].delay + 0.1)
	check(foe.hp == before and foe.is_stunned(), "Hard Stop stuns without damage (%.0f -> %.0f)" % [before, foe.hp])
	for w in Construct.of_kind("blast", t):
		w._finish()
	t.talent_picks.erase(15)
	t._refresh_ability("W")
	foe.global_position = land
	cast(t, "R", land)
	await wait(t.abilities["R"].delay + 0.15)
	check(TrussKit.in_field(t, foe.global_position) and foe.hp == before, "Keystone lands without damage (%.0f -> %.0f)" % [before, foe.hp])
	for b in TrussBuild.of(t):
		b._end(null)
	cast(t, "Q", land + Vector3(1, 0, 0))
	var idle: TrussBuild = TrussBuild.of(t, "turret")[0]
	idle._build_left = 0.0
	idle._simulate(0.0)
	check(idle.built and foe.hp == before, "a finished turret deals no damage until its first bolt")
	for b in TrussBuild.of(t):
		b._end(null)
	t.amplify_time = 0.0
	foe.global_position = Vector3(30, 0, 12)

	# Passive: Reinforced Grid raises the cap to 6; losing max health never kills.
	t.talent_picks[25] = 1
	check(int(t.passive_value("cap")) == 6, "Reinforced Grid: Dug In stacks up to 6")
	t.talent_picks.erase(25)
	t.global_position = Vector3(0, 0, -12)
	cast(t, "Q", Vector3(1, 0, -12))
	await wait(0.6)
	check(TrussKit.count_stacks(t) == 1, "a turret nearby gives 1 stack (%d; builds %d, walls %d)" % [TrussKit.count_stacks(t), TrussBuild.of(t).size(), Construct.of_kind("blast", t).size()])
	t.hp = 1.0
	for b in TrussBuild.of(t):
		b._end(null)
	await wait(t.data.passive.stack_duration + 0.5)
	check(t.passive_stacks == 0 and t.alive and t.hp >= 1.0, "a lost stack drops after 2 s without killing (hp %.1f)" % t.hp)

	var ruin := TowerRuin.new()
	ruin.rules = load("res://data/team_rules.tres")
	add_child(ruin)
	ruin.global_position = t.global_position
	Game.pool = TeamPool.new(ruin.rules)
	var income := Shop.rules().passive_gold
	Shop.rules().passive_gold = 0.0
	t.gold = 224
	check(ruin.why_cannot_recapture(t) == "Not enough gold (225)", "the refusal shows Truss's discounted price")
	t.gold = 225
	for i in 4:
		ruin.flips = i
		check(ruin.cost_for(t) == [225, 338, 506, 760][i], "Dug In rounds the cost of flip %d" % (i + 1))
	ruin.flips = 0
	check(ruin.start_recapture(t) and is_equal_approx(t.channel_time, 3.0), "Dug In rebuilds in three seconds without constructs")
	await wait(3.2)
	check(ruin.has_tower() and ruin.paid == 225 and t.gold == 0, "Truss pays 225 and the tower records the discounted payment (wallet %d, paid %d)" % [t.gold, ruin.paid])
	Shop.rules().passive_gold = income

	var base_hp := t.max_hp
	cast(t, "Q", t.global_position)
	await wait(0.6)
	check(t.max_hp > base_hp, "Dug In adds health before death")
	var before_cs := foe.cs
	for build in TrussBuild.of(t, "turret"):
		build.die(foe)
	check(foe.cs == before_cs, "destroying a turret does not award minion score")
	t.die(null)
	check(t.passive_stacks == 0 and is_equal_approx(t.max_hp, base_hp), "Dug In releases its bonus immediately on death")

	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
