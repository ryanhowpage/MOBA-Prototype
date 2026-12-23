extends Node3D
## Torpor: every ability and talent, death and a stun in the middle of each,
## what clients are sent, and that her bot plays the kit.

const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion
var other: Champion


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(got: float, want: float, tol := 0.6) -> bool:
	return absf(got - want) <= tol


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50 if team == Game.TEAM_BLUE else -50)
	u.set_physics_process(false)
	u.set_process(false)
	clear(u, at)
	return u


func clear(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_at(at, 1.0, 1.0, 0.0)
	u.cancel_dash()
	u.global_position = at
	u.cleanse(0.0)
	u.sleep_immune_until = 0.0
	u.last_hit_by = null
	u.max_hp = 4000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.shield = 0.0
	u.shield_time = 0.0
	u.armor = 0.0
	u.energy_resist = 0.0
	u.tenacity = 0.0
	u.targetable = true
	u.stop()


func reset(at_foe := Vector3(4, 0, 0)) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for n in get_children():
		if n is ConeEffect:
			n.free()
	clear(c, Vector3.ZERO)
	clear(ally, Vector3(-4, 0, 0))
	clear(foe, at_foe)
	clear(other, Vector3(30, 0, 30))
	var k: TorporKit = c.kit
	k.dust.clear()
	k.drowsy.clear()
	k.rested.clear()
	k.cocoons.clear()
	k.glide = null
	for key in c.ability_order:
		c.cooldowns[key] = 0.0
		c._refresh_ability(key)
	c.talent_picks.clear()
	relearn()


func relearn() -> void:
	for key in c.ability_order:
		c._refresh_ability(key)
		c.mana = c.max_mana


## Picks option `i` (0 or 1) of the talent tier at `level`.
func learn(level: int, i: int) -> void:
	c.talent_picks[level] = i
	relearn()


func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in [c, ally, foe, other]:
			u._simulate(STEP)
		for z in KitZone.active.duplicate():
			z._process(STEP)
		for n in get_children():
			if n is ConeEffect:
				n._process(STEP)
		t += STEP


func dust(n: int, on: Champion = foe) -> void:
	for i in n:
		c.kit.add_dust(on)


func lost(u: Champion, what: Callable) -> float:
	var before := u.hp
	what.call()
	return before - u.hp


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("torpor", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-4, 0, 0))
	foe = voyager("glass", Game.TEAM_RED, Vector3(4, 0, 0))
	other = voyager("glass", Game.TEAM_RED, Vector3(30, 0, 30))
	for key in c.ability_order:
		c.ranks[key] = 1
	reset()
	test_text()
	test_wing_dust()
	test_wingbeat()
	test_cocoon()
	test_drift()
	test_long_winter()
	test_talents()
	test_cut_short()
	test_bot()
	test_online() # Last: a ClientWorld turns this machine into a client.
	print("Torpor smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_text() -> void:
	check(c.kit is TorporKit, "she runs her own kit")
	for key in c.ability_order:
		var text := AbilityText.describe(c.data.abilities[c.ability_order.find(key)], null, 1)
		print("  %s: %s" % [key, text])
		check(text != "" and not "{" in text, key + " has a full tooltip")
	var p := AbilityText.passive_text(c.data.passive, c)
	print("  P: " + p)
	check(not "{" in p and "40" in p, "the passive's text has its numbers")


func test_wing_dust() -> void:
	reset()
	c.kit.attack_landed(foe, 10.0)
	check(c.kit.dust[foe].n == 1, "an attack leaves dust")
	run(6.1)
	check(not c.kit.dust.has(foe), "dust wears off after 6 s")
	dust(2)
	check(not foe.is_slowed(), "two dusts do nothing yet")
	dust(1)
	check(foe.is_slowed() and near(foe.slow_pct, 0.25, 0.001) and not foe.is_asleep(), "the third dust slows first")
	run(1.02)
	check(foe.is_asleep() and near(foe.sleep_time, 1.25, 0.04), "then sleep for 1.25 s (%.2f)" % foe.sleep_time)
	Unit.pending_source = "dot"
	foe.take_damage(5.0, ally)
	Unit.pending_source = null
	check(foe.is_asleep(), "damage already ticking doesn't wake")
	c.ability_power = 100.0
	var want := c.kit.pnum("wake") + 20.0
	var got := lost(foe, func(): foe.take_damage(10.0, ally, Unit.DMG_TRUE))
	check(not foe.is_asleep() and near(got, 10.0 + want), "the waking hit adds %.0f (%.1f)" % [want, got])
	check(near(lost(foe, func(): foe.take_damage(10.0, ally, Unit.DMG_TRUE)), 10.0), "only the waking hit")
	dust(3)
	check(not c.kit.dust.has(foe) and not c.kit.drowsy.has(foe), "no new dust for 12 s")
	run(12.0)
	dust(1)
	check(c.kit.dust.has(foe), "dust works again after 12 s")
	c.recalculate_stats()
	reset()
	foe.apply_sleep(ally, 0.1)
	run(0.2)
	dust(3)
	check(c.kit.dust[foe].n == 2 and not c.kit.drowsy.has(foe), "the last dust waits while they can't sleep again")
	run(3.0)
	dust(1)
	run(1.1)
	check(foe.is_asleep(), "and works once they can")
	reset()
	foe.tenacity = 0.4
	dust(3)
	run(1.02)
	check(foe.is_asleep() and foe.sleep_time < 1.0, "tenacity shortens sleep (%.2f)" % foe.sleep_time)
	foe.cleanse(0.0)
	check(not foe.is_asleep(), "removing stuns removes sleep")
	reset()
	dust(3)
	run(1.02)
	run(1.3)
	check(not foe.is_asleep() and near(foe.hp, foe.max_hp, 0.01), "sleeping it off costs nothing")


func test_wingbeat() -> void:
	reset()
	other.global_position = Vector3(4, 0, 4)
	c.ability_power = 0.0
	var got := lost(foe, func():
		check(c.cast("Q", foe.global_position), "Wingbeat casts")
		run(0.1))
	check(near(got, 65.0, 1.0), "it deals 65 (%.1f)" % got)
	check(foe.is_slowed() and near(foe.slow_pct, 0.25, 0.001), "and slows by 25%")
	check(c.kit.dust.has(foe) and c.kit.dust[foe].n == 1, "and dusts")
	check(near(other.hp, other.max_hp, 0.01), "an enemy outside the cone is safe")
	c.recalculate_stats()


func test_cocoon() -> void:
	reset()
	ally.hp = 1000.0
	check(c.cast("W", ally.global_position), "Cocoon casts")
	var given := ally.shield
	check(near(given, 90.0, 1.0), "it shields for 90 (%.1f)" % given)
	ally.take_damage(40.0, foe, Unit.DMG_TRUE)
	var before := ally.hp
	run(2.9)
	check(near(ally.hp, before, 0.01), "no healing before it ends")
	run(0.2)
	check(near(ally.hp - before, (given - 40.0) * 0.5, 1.0) and ally.shield <= 0.0, "half of what is left heals (%.1f)" % (ally.hp - before))
	reset()
	ally.hp = 1000.0
	c.cast("W", ally.global_position)
	ally.take_damage(120.0, foe, Unit.DMG_TRUE)
	before = ally.hp
	run(3.2)
	check(near(ally.hp, before, 0.01) and c.kit.cocoons.is_empty(), "a broken cocoon heals nothing")
	reset()
	ally.hp = 1000.0
	c.cast("W", ally.global_position)
	run(0.5)
	ally.grant_shield(500.0, 5.0, ally)
	before = ally.hp
	run(2.7)
	check(near(ally.hp - before, given * 0.5, 1.0), "a bigger shield from someone else doesn't raise the heal (%.1f)" % (ally.hp - before))
	reset()
	ally.global_position = Vector3(-20, 0, 0)
	c.cast("W", ally.global_position)
	check(c.shield > 0.0 and ally.shield <= 0.0, "with nobody in range it wraps her")


func test_drift() -> void:
	reset(Vector3(3, 0, 0.5))
	other.global_position = Vector3(3, 0, 5)
	ally.global_position = Vector3(8, 0, 0)
	check(c.cast("E", Vector3(6, 0, 0)), "Drift casts")
	check(c.dashing, "she glides")
	run(1.2)
	check(not c.dashing and near(c.global_position.x, 6.0, 0.3), "she lands 6 m away (%.1f)" % c.global_position.x)
	check(c.kit.dust.has(foe) and c.kit.dust[foe].n == 1, "who she passes over is dusted once")
	check(not c.kit.dust.has(other), "who she doesn't isn't")
	check(ally.is_hasted() if ally.has_method("is_hasted") else ally.current_move_speed() > ally.move_speed * 1.15, "the ally by her landing speeds up")
	run(2.1)
	check(ally.current_move_speed() < ally.move_speed * 1.05, "for 2 s")
	reset()
	ally.global_position = Vector3(-4, 0, 0)
	c.cast("E", Vector3(6, 0, 0))
	run(1.2)
	check(ally.current_move_speed() < ally.move_speed * 1.05, "an ally out of reach doesn't")


func test_long_winter() -> void:
	reset()
	other.global_position = Vector3(12, 0, 0)
	check(c.cast("R", foe.global_position), "Long Winter casts")
	run(0.7)
	check(not foe.is_slowed(), "nothing during the warning")
	run(0.2)
	check(foe.is_slowed() and near(foe.slow_pct, 0.2, 0.001), "then the snow slows by 20%")
	run(1.2)
	check(not foe.is_asleep(), "1.3 s inside is not enough")
	run(0.25)
	check(foe.is_asleep() and near(foe.sleep_time, 1.75, 0.15), "1.5 s inside puts them to sleep (%.2f)" % foe.sleep_time)
	check(not other.is_asleep() and not other.is_slowed(), "outside is safe")
	c.ability_power = 100.0
	var got := lost(foe, func(): foe.take_damage(10.0, ally, Unit.DMG_TRUE))
	check(near(got, 10.0 + 120.0 + 50.0, 1.0), "waking them deals 120 + 50%% NRG (%.1f)" % got)
	c.recalculate_stats()
	run(2.0)
	check(KitZone.active.is_empty() or KitZone.active[0].is_queued_for_deletion(), "the snow ends")
	check(not foe.is_asleep(), "and doesn't take them twice")
	# Walking out in time, then back in: the time adds up.
	reset()
	c.cast("R", foe.global_position)
	run(1.75)
	foe.global_position = Vector3(20, 0, 0)
	run(0.4)
	check(not foe.is_asleep() and not foe.is_slowed(), "leaving keeps them awake")
	foe.global_position = Vector3(4, 0, 0)
	run(0.6)
	check(foe.is_asleep(), "the time inside adds up")


func test_talents() -> void:
	reset(Vector3(4, 0, 0).rotated(Vector3.UP, deg_to_rad(38)))
	c.cast("Q", Vector3(4, 0, 0))
	run(0.1)
	check(near(foe.hp, foe.max_hp, 0.01), "38° is outside Wingbeat")
	reset(foe.global_position)
	learn(10, 0)
	c.cast("Q", Vector3(4, 0, 0))
	run(0.1)
	check(foe.hp < foe.max_hp - 10.0, "Wide Wings reaches it")
	reset()
	learn(10, 1)
	dust(1)
	run(8.5)
	check(c.kit.dust.has(foe), "Fine Dust lasts longer than 8.5 s")
	run(0.6)
	check(not c.kit.dust.has(foe), "and is gone after 9 s")
	reset()
	learn(15, 0)
	run(20.0)
	c.mana = c.max_mana
	check(c.cast("W", ally.global_position), "Double Weave: first Cocoon")
	run(0.3)
	check(c.cast("W", c.global_position) and c.shield > 0.0, "and a second right after")
	reset()
	learn(15, 1)
	c.cooldowns["W"] = 0.0
	ally.hp = 1000.0
	c.cast("W", ally.global_position)
	var given := ally.shield
	run(3.1)
	check(near(ally.hp - 1000.0, given * 0.8, 1.0), "Warm Silk heals 80%% (%.1f of %.1f)" % [ally.hp - 1000.0, given])
	reset(Vector3(30, 0, 0))
	learn(20, 0)
	c.cast("E", Vector3(20, 0, 0))
	run(1.5)
	check(near(c.global_position.x, 8.5, 0.3), "Long Glide reaches 8.5 m (%.1f)" % c.global_position.x)
	reset()
	learn(20, 1)
	dust(3)
	run(1.02)
	check(near(foe.sleep_time, 1.65, 0.04), "Deep Sleep lasts 1.65 s (%.2f)" % foe.sleep_time)
	reset()
	learn(25, 0)
	c.cast("R", foe.global_position)
	run(2.05)
	check(foe.is_asleep(), "Hard Winter needs only 1.2 s")
	reset(Vector3(4, 0, 0))
	learn(25, 1)
	other.global_position = Vector3(4, 0, 5.3 + foe.radius)
	c.cast("R", foe.global_position)
	run(1.0)
	check(other.is_slowed(), "Whiteout Moths reaches 5.5 m")


## Death and a stun in the middle of each one.
func test_cut_short() -> void:
	reset()
	dust(3)
	c.die(foe)
	run(1.1)
	check(foe.is_asleep(), "dust that has gone off works after she dies")
	foe.take_damage(10.0, ally)
	check(not foe.is_asleep(), "and waking them is safe")
	reset()
	ally.hp = 1000.0
	c.cast("W", ally.global_position)
	c.die(foe)
	run(3.1)
	check(ally.hp > 1040.0, "a cocoon outlives her")
	reset()
	c.cast("W", ally.global_position)
	ally.die(foe)
	run(3.1)
	check(c.kit.cocoons.is_empty(), "a cocoon on someone who died ends")
	reset(Vector3(5, 0, 0))
	c.cast("E", Vector3(6, 0, 0))
	run(0.1)
	c.apply_stun(1.0)
	c.cancel_dash()
	run(0.2)
	check(c.kit.glide == null and not c.kit.dust.has(foe), "a stun stops the glide")
	reset(Vector3(5, 0, 0))
	c.cast("E", Vector3(6, 0, 0))
	run(0.1)
	c.die(foe)
	run(0.5)
	check(c.kit.glide == null and not c.kit.dust.has(foe), "so does death")
	reset()
	c.cast("R", foe.global_position)
	run(0.3)
	c.apply_stun(2.0)
	run(1.0)
	c.die(foe)
	run(1.1)
	check(foe.is_asleep(), "the snow keeps falling when she is stunned or dead")
	reset()
	c.cast("R", foe.global_position)
	run(1.5)
	foe.die(c)
	run(1.0)
	check(not foe.alive, "a death in the snow is safe")
	reset()
	dust(2)
	foe.die(c)
	run(0.1)
	check(c.kit.dust.is_empty(), "the dead carry no dust")


func test_online() -> void:
	reset()
	other.global_position = Vector3(5, 0, 1)
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe, other]:
		u.set_meta("net_id", id)
		var copy := voyager(u.data.id(), u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	dust(2)
	c.cast("R", foe.global_position)
	run(1.5)
	var sent: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	var told := []
	var listen := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind == "kit":
			told.append(FxDirector.encode(FxDirector.describe(kind, unit, pos, info), server._id_of))
	Game.fx.connect(listen)
	dust(1)
	Game.fx.disconnect(listen)
	check(told.size() == 1 and told[0].st == "passive:torpor" and told[0].pe == "passive" and told[0].u == 3, "the third dust is told: %s" % [told])
	run(1.0)
	var later: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	client._apply_kits(sent)
	var on: Dictionary = units[1].kit.marks()
	check(on.size() == 1 and on.has(units[3]) and on[units[3]][0] == 2, "dust counts arrive: %s" % [on.values()])
	var snow := KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())
	check(snow.size() == 1 and snow[0] is TorporKit.SnowZone and near(snow[0].radius, 4.5, 0.01) and snow[0].snowing(), "the snow arrives")
	check(snow.size() == 1 and near(snow[0].sleepy().get(units[3], 0.0), 0.5, 0.06), "and how sleepy each one is")
	client._apply_kits(later)
	check(units[3].is_asleep(), "sleep arrives")
	client._apply_kits({})
	check(units[1].kit.marks().is_empty() and snow[0].is_queued_for_deletion() and not units[3].is_asleep(), "everything clears")
	client.free()
	server.free()
	for u in units.values():
		Game.units.erase(u)
		u.free()


func test_bot() -> void:
	reset()
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_process(false)
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and c.cooldowns["Q"] > 0.0, "her bot beats its wings at an enemy in reach")
	reset()
	foe.apply_slow(0.3, 3.0)
	other.global_position = Vector3(5, 0, 1)
	check(c.kit.bot(ai, 1.0) and KitZone.active.size() == 1, "it calls the snow on slowed enemies")
	reset()
	ally.hp = ally.max_hp * 0.4
	foe.global_position = Vector3(-3, 0, 0)
	foe.attack_target = ally
	ally.last_hit_by = foe
	ally.assist_marks[foe] = Game.match_time
	check(c.kit.bot(ai, 1.0) and ally.shield > 0.0, "it wraps an ally under attack")
	reset()
	foe.apply_sleep(c, 3.0)
	c.cooldowns["R"] = 60.0
	c.cooldowns["E"] = 60.0
	c.cooldowns["W"] = 60.0
	c.kit.bot(ai, 1.0)
	check(c.cooldowns["Q"] <= 0.0 and foe.is_asleep(), "it doesn't wake a sleeper with Wingbeat")
	run(2.75)
	check(c.kit.bot(ai, 1.0) and c.cooldowns["Q"] > 0.0, "until they are about to wake: then the gust pays the bonus")
	reset(Vector3(2, 0, 0))
	for key in ["Q", "W", "R"]:
		c.cooldowns[key] = 60.0
	check(c.kit.bot(ai, 0.3) and c.dashing and c._dash_target.x < 0.0, "it drifts away when hurt")
	ai.free()
