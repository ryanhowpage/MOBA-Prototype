extends Node3D
## Flashpoint: every ability and talent, what stops them, what clients are sent,
## and what their bot does. Run from the project folder:
##   godot --headless --path . res://tests/flashpoint_smoke.tscn

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, by := 0.6) -> bool:
	return absf(a - b) <= by


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.set_physics_process(false)
	put(u, at)
	return u


## Fresh and unhurt at `at`, with nothing on it.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	if u.carry != null:
		u.carry.finish()
	u.cancel_charge()
	u.cleanse(0.0)
	u.cc_immune_time = 0.0
	u.targetable = true
	u.safe_until = 0.0
	u.shield = 0.0
	u.shield_time = 0.0
	u.haste_time = 0.0
	u.last_hit_by = null
	u.max_hp = 2000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	u.velocity = Vector3.ZERO
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	for k in u.charges:
		u.charges[k] = u.abilities[k].charges
	u.stop()


## Everything back to the start: no heat, nothing on the ground, the ally at `a`
## and the enemy at `f`.
func fresh(f := -FAR, a := FAR) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for n in flying():
		n.free()
	c.kit._set_heat(0.0)
	c.kit._idle = 0.0
	c.kit._bolts.clear()
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)


func flying() -> Array:
	return get_children().filter(func(n): return n is Skillshot or n is AreaEffect)


func talent(tier: int, pick: int) -> void:
	c.level = 25
	c.talent_picks.clear()
	if tier > 0:
		c.talent_picks[tier] = pick
	for k in c.ability_order:
		c._refresh_ability(k)


func ranks(n: int) -> void:
	for k in c.ability_order:
		c.ranks[k] = mini(n, 3 if k == "R" else 4)
		c._refresh_ability(k)


func run(seconds: float, step := STEP) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += step
		for u in Game.units.duplicate():
			if is_instance_valid(u) and not u.is_queued_for_deletion():
				u._simulate(step)
		for z in KitZone.active.duplicate() + flying():
			if is_instance_valid(z) and not z.is_queued_for_deletion():
				z._process(step)
		t += step


func zones(kind: String) -> Array:
	return KitZone.active.filter(func(z): return z.kind == kind and not z.visual_only and not z.is_queued_for_deletion())


func hot(heat: float) -> void:
	c.kit._set_heat(heat)
	c.kit._idle = 0.0


func _ready() -> void:
	await get_tree().process_frame
	set_process(false)
	Game.world = self
	Game.match_time = 100.0
	c = voyager("flashpoint", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("ballast", Game.TEAM_BLUE, FAR)
	foe = voyager("ballast", Game.TEAM_RED, -FAR)
	for u in [c, ally, foe]:
		u.set_process(false)
	c.level = 1
	c.ability_power = 0.0
	ranks(1)
	run(STEP)
	for part in [test_heat, test_bigger, test_overheat, test_scorch, test_blaze, test_shield, test_stopped, test_talents, test_text, test_online, test_bot]:
		part.call()
	print("Flashpoint: %s" % ("all passed" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures > 0 else 0)


func test_heat() -> void:
	fresh()
	check(c.cast("Q", Vector3(5, 0, 0)) and c.kit.heat == 25.0, "an ability adds 25 heat")
	run(2.9)
	check(c.kit.heat == 25.0, "it holds for 3 s")
	run(1.1)
	check(near(c.kit.heat, 17.0, 0.4), "then fades by 8 a second (%.1f)" % c.kit.heat)
	run(3.0)
	check(c.kit.heat == 0.0 and near(c.abilities.Q.damage, 85.0, 0.01), "down to nothing")
	hot(90.0)
	c.cast("W", Vector3(5, 0, 0))
	check(c.kit.heat == 100.0, "100 is the most")
	put(foe, Vector3(1, 0, 0))
	c.take_damage(99999.0, foe)
	check(not c.alive and c.kit.heat == 0.0, "death lets it all out")


func test_bigger() -> void:
	fresh()
	check(near(c.abilities.Q.damage, 85.0, 0.01) and near(c.abilities.Q.radius, 2.0, 0.01), "cold, Vent Flare is what it says")
	hot(50.0)
	check(near(c.abilities.Q.damage, 85.0 * 1.096, 1.0) and near(c.abilities.Q.radius, 2.2, 0.03), "half the heat is half the bonus")
	hot(100.0)
	var a := c.abilities
	check(near(a.Q.damage, 102.0, 0.01) and near(a.Q.ap_ratio, 0.72, 0.001) and near(a.Q.radius, 2.4, 0.01), "full heat: 20% more damage and 20% larger")
	check(near(a.W.width, 0.96, 0.001) and near(a.W.cast_range, 10.0, 0.01), "a wider bolt, no longer")
	check(near(a.R.radius, 3.84, 0.01) and near(a.R.damage, 288.0, 0.01) and near(a.R.stun_duration, 1.0, 0.01), "a larger Core Meltdown, the same stun")
	check(near(a.E.damage, 60.0, 0.01), "Heat Shield's shield stays the same")
	put(foe, Vector3(6, 0, 0))
	c.cast("Q", Vector3(6, 0, 0))
	run(0.8)
	check(near(foe.max_hp - foe.hp, 102.0, 1.0), "the flare carries the heat it was cast with (%.0f)" % (foe.max_hp - foe.hp))


func test_overheat() -> void:
	fresh()
	hot(75.0)
	c.cast("W", Vector3(5, 0, 0))
	check(c.hp == c.max_hp and c.kit.overheated(), "the cast that fills it costs nothing")
	check(near(c.kit.owed_health(), 120.0, 0.1), "the health bar shows what the next one costs")
	c.cast("Q", Vector3(5, 0, 0))
	check(near(c.hp, 1880.0, 0.1), "the next one burns 6%% of current health (%.0f)" % c.hp)
	c.hp = 0.5
	c.cooldowns.Q = 0.0
	c.cast("Q", Vector3(5, 0, 0))
	check(c.alive and c.hp > 0.0, "it never kills")
	c.hp = 2000.0
	c.cast("E", Vector3.ZERO)
	check(c.hp == 2000.0 and c.kit.heat == 0.0, "Heat Shield costs no health and lets the heat out")


func test_scorch() -> void:
	fresh()
	c.cast("Q", Vector3(5, 0, 0))
	run(0.6)
	check(zones("scorch").is_empty(), "no mark before the flare goes off")
	run(0.2)
	var marks := zones("scorch")
	check(marks.size() == 1 and near(marks[0].radius, 2.0, 0.01) and near(marks[0].global_position.x, 5.0, 0.01), "a scorch mark as wide as the flare")
	run(3.8)
	check(zones("scorch").size() == 1, "it stays 4 s")
	run(0.3)
	check(zones("scorch").is_empty(), "and no longer")
	hot(100.0)
	c.cooldowns.Q = 0.0
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	check(near(zones("scorch")[0].radius, 2.4, 0.01), "a hot flare leaves a larger one")


func test_blaze() -> void:
	fresh(Vector3(9, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	c.kit._set_heat(0.0)
	c.cast("W", Vector3(9, 0, 0))
	run(0.1)
	check(zones("blaze").is_empty(), "nothing burns before the bolt gets there")
	run(0.5)
	check(zones("blaze").size() == 1 and zones("scorch").is_empty(), "the bolt sets the mark on fire")
	check(near(foe.max_hp - foe.hp, 80.0, 1.0), "and goes on to hit the enemy behind it")
	put(foe, Vector3(5, 0, 0))
	run(3.0)
	check(near(foe.max_hp - foe.hp, 50.0, 11.0), "the fire deals 20 a second (%.0f)" % (foe.max_hp - foe.hp))
	check(zones("blaze").is_empty(), "for 3 s")
	fresh(Vector3(0, 0, 9))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	c.cast("W", Vector3(0, 0, 9))
	run(0.7)
	check(zones("blaze").is_empty(), "a bolt that passes beside it does nothing")
	fresh(Vector3(1.3, 0, 0))
	c.cast("Q", Vector3(0.1, 0, 0))
	run(0.8)
	c.cast("W", Vector3(5, 0, 0))
	check(zones("blaze").size() == 1, "a bolt fired from inside the mark counts")
	fresh(Vector3(2, 0, 0))
	c.cast("Q", Vector3(7, 0, 0))
	run(0.8)
	c.cast("W", Vector3(7, 0, 0))
	run(0.7)
	check(zones("blaze").is_empty(), "a bolt someone stops on the way doesn't")
	fresh()
	hot(100.0)
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	c.cast("W", Vector3(9, 0, 0))
	run(0.5)
	put(foe, Vector3(5, 0, 0))
	run(0.5)
	check(near(foe.max_hp - foe.hp, 12.0, 0.6), "a hot bolt lights a hotter fire (%.1f a tick)" % (foe.max_hp - foe.hp))


func test_shield() -> void:
	fresh(Vector3(2.0, 0, 0), Vector3(-1.5, 0, 0))
	c.cast("E", Vector3.ZERO)
	check(near(c.shield, 60.0, 0.5) and near(c.shield_time, 2.5, 0.01), "60 shield for 2.5 s")
	run(0.4)
	check(near(foe.global_position.x, 3.0, 0.15), "with no heat it pushes 1 m (%.2f)" % (foe.global_position.x - 2.0))
	check(near(ally.global_position.x, -1.5, 0.05) and foe.hp == foe.max_hp, "allies stay put and it hurts nobody")
	check(near(c.cooldowns.E, 13.6, 0.05), "14 s cooldown")
	fresh(Vector3(3.8, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.4)
	check(near(foe.global_position.x, 3.8, 0.05), "a cold ring doesn't reach 3.8 m")
	fresh(Vector3(3.8, 0, 0))
	hot(100.0)
	check(near(c.abilities.E.radius, 4.0, 0.01), "the aim ring grows with heat")
	c.cast("E", Vector3.ZERO)
	run(0.5)
	check(near(foe.global_position.x, 7.3, 0.2), "a full one does, and pushes 3.5 m (%.2f)" % (foe.global_position.x - 3.8))
	check(c.kit.heat == 0.0 and near(c.abilities.Q.damage, 85.0, 0.01), "all the heat is gone")


func test_stopped() -> void:
	fresh(Vector3(6, 0, 0))
	c.cast("Q", Vector3(6, 0, 0))
	run(0.3)
	put(foe, Vector3(6, 0, 0))
	c.take_damage(99999.0, foe)
	run(0.6)
	check(foe.hp < foe.max_hp and zones("scorch").size() == 1, "a flare lands although Flashpoint died")
	fresh()
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	c.cast("W", Vector3(9, 0, 0))
	run(0.5)
	c.take_damage(99999.0, foe)
	put(foe, Vector3(5, 0, 0))
	run(1.0)
	check(foe.hp < foe.max_hp, "the fire outlives them")
	fresh()
	hot(60.0)
	c.apply_stun(1.0)
	check(not c.cast("E", Vector3.ZERO) and c.kit.heat == 60.0, "a stun stops the cast and keeps the heat")


func test_talents() -> void:
	talent(10, 0)
	check(near(c.abilities.Q.delay, 0.4, 0.001), "Quick Vent")
	fresh()
	c.cast("Q", Vector3(5, 0, 0))
	run(0.5)
	check(zones("scorch").size() == 1, "its mark comes sooner too")
	talent(10, 1)
	fresh(Vector3(5, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.75)
	check(foe.burn_time > 0.0 and near(foe.burn_dps * 3.0, 34.0, 1.0), "Lingering Flame burns for 40%")
	talent(15, 0)
	fresh(Vector3(9, 0, 0), Vector3(-30, 0, 0))
	var other := voyager("rime", Game.TEAM_RED, Vector3(3, 0, 0))
	other.set_process(false)
	c.cast("Q", Vector3(6, 0, 0))
	run(0.8)
	c.cast("W", Vector3(9, 0, 0))
	run(0.7)
	check(other.hp < other.max_hp and foe.hp < foe.max_hp and zones("blaze").size() == 1, "Superheated Bolt goes through the first enemy, over the mark and into the next")
	other.free()
	talent(15, 1)
	fresh(Vector3(5, 0, 0))
	c.cast("W", Vector3(5, 0, 0))
	run(0.4)
	check(foe.slow_time > 0.0 and foe.wounded_time > 0.0, "Searing Bolt slows and cuts healing")
	put(foe, Vector3(-20, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	c.cooldowns.W = 0.0
	c.cast("W", Vector3(9, 0, 0))
	run(0.5)
	put(foe, Vector3(5, 0, 0))
	run(0.6)
	check(foe.hp < foe.max_hp and foe.slow_time <= 0.0, "the fire doesn't")
	talent(20, 0)
	fresh()
	c.cast("E", Vector3.ZERO)
	check(near(c.current_haste_move_pct(), 0.35, 0.001), "Cooling Vent")
	talent(20, 1)
	fresh()
	c.cast("E", Vector3.ZERO)
	check(near(c.cooldowns.E, 14.0, 0.01), "Thermal Feedback refunds nothing without heat")
	fresh()
	hot(50.0)
	c.cast("E", Vector3.ZERO)
	check(near(c.cooldowns.E, 12.0, 0.01), "2 s for half of it")
	fresh()
	hot(100.0)
	c.cast("E", Vector3.ZERO)
	check(near(c.cooldowns.E, 10.0, 0.01), "and 4 s for all of it")
	talent(25, 0)
	fresh()
	c.cast("R", Vector3(5, 0, 0))
	check(c.can_cast("R") and c.cast("R", Vector3(5, 0, 0)) and c.kit.heat == 50.0, "Chain Reaction holds two, and each adds heat")
	talent(25, 1)
	fresh()
	hot(100.0)
	check(near(c.abilities.R.radius, 4.2 * 1.2, 0.01) and near(c.abilities.R.stun_duration, 1.5, 0.01), "Total Meltdown grows with heat too")
	talent(0, 0)


func test_text() -> void:
	fresh()
	var said := []
	for a in c.data.abilities:
		said.append(AbilityText.effect(a, 0, false))
	said.append(AbilityText.passive_text(c.data.passive, null))
	for line: String in said:
		check(line != "" and not "{" in line and not "}" in line, "a full sentence: %s" % line)
	check("80 / 115 / 150 / 185 (+50% NRG)" in said[1] and "20 / 30 / 40 / 50 (+12% NRG)" in said[1], "Plasma Bolt's numbers")
	check("60 / 85 / 110 / 135 (+25% NRG)" in said[2] and "2 to 4 m" in said[2] and "1 to 3.5 m" in said[2], "Heat Shield's numbers")


func test_online() -> void:
	fresh()
	hot(100.0)
	var there := Champion.new()
	there.apply_data(c.data, Game.TEAM_RED)
	add_child(there)
	there.set_process(false)
	for k in there.ability_order:
		there.ranks[k] = 1
		there._refresh_ability(k)
	var sent = bytes_to_var(var_to_bytes(c.kit.public_state(Game.TEAM_RED, func(_u): return 0)))
	there.kit.apply_public(sent, func(_i): return null)
	check(there.kit.heat == 100.0 and near(there.abilities.Q.radius, 2.4, 0.01) and there.kit.gauge()[2] == "Overheated", "clients see the heat, and it grows their aim circles")
	hot(37.5)
	there.kit.apply_public(c.kit.public_state(Game.TEAM_RED, func(_u): return 0), func(_i): return null)
	check(there.kit.gauge()[2] == "Heat 37", "and the bar follows")
	there.free()
	c.cooldowns.Q = 0.0
	c.cast("Q", Vector3(5, 0, 0))
	run(0.8)
	check(FlashpointKit.make_zone("scorch") is FlashpointKit.Scorch and FlashpointKit.make_zone("blaze") is FlashpointKit.Blaze, "clients build both kinds of ground")


func test_bot() -> void:
	ranks(4)
	c.level = 12
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	fresh(Vector3(2.5, 0, 0))
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and c.cooldowns.E > 0.0, "a bot uses Heat Shield on someone 2.5 m away")
	fresh(Vector3(4.5, 0, 0))
	check(not c.kit._bot_vent(ai), "not on someone 4.5 m away")
	hot(75.0)
	check(c.kit._bot_vent(ai) and c.kit.heat == 0.0, "unless it has 75 heat")
	fresh(Vector3(4.5, 0, 0))
	c.cast("Q", foe.global_position)
	check(c.kit.bot(ai, 1.0) and c.cooldowns.W == 0.0, "it keeps the bolt while a flare is on its way")
	run(0.8)
	check(c.kit.bot(ai, 1.0) and c.cooldowns.W > 0.0, "then fires over the mark")
	run(0.4)
	check(zones("blaze").size() == 1, "and the ground burns")
	fresh(Vector3(4.5, 0, 0))
	check(not c.kit.bot(ai, 1.0), "otherwise it plays like any mage")
	ai.free()
