extends Node3D
## Knell: every ability and talent, what stops her, what clients are sent, and
## what her bot does. Run from the project folder:
##   godot --headless --path . res://tests/knell_smoke.tscn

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
	u.cleanse(0.0)
	u.targetable = true
	u.safe_until = 0.0
	u.silence_time = 0.0
	u.stun_time = 0.0
	u.damage_cut_time = 0.0
	u.shield = 0.0
	u.shield_time = 0.0
	u.haste_time = 0.0
	u.sleep_immune_until = 0.0
	u.worth_until = 0.0
	u.last_hit_by = null
	u.max_hp = 2000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	u.stop()


## Everything back to the start: Knell in the middle, her ally at `a`, the
## enemy at `f`, nothing on the ground.
func fresh(a := FAR, f := -FAR) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for u in Game.units.duplicate():
		if u is KitProp:
			u.free()
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)
	c.kit._echo_at = INF
	c.kit._again.clear()
	c.kit.held.clear()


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
		for z in KitZone.active.duplicate():
			if is_instance_valid(z) and not z.is_queued_for_deletion():
				z._process(step)
		t += step


func light() -> KnellKit.Light:
	var all: Array = c.kit.lights()
	return all[0] if not all.is_empty() else null


func candle() -> KnellKit.Candle:
	for u in Game.units:
		if is_instance_valid(u) and u is KnellKit.Candle and u.alive and not u.puppet:
			return u
	return null


func strike(t) -> void:
	var was = Unit.pending_source
	Unit.pending_source = "attack"
	t.take_damage(foe.attack_damage, foe)
	Unit.pending_source = was


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("knell", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("rivet", Game.TEAM_BLUE, FAR)
	foe = voyager("glass", Game.TEAM_RED, -FAR)
	c.ability_power = 100.0
	ranks(1)
	test_data()
	test_toll()
	test_candle()
	test_carry_them()
	test_light()
	test_call_back()
	test_stopped()
	test_living()
	test_talents()
	test_online()
	test_bot()
	print("Knell smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_data() -> void:
	check(c.kit is KnellKit, "her kit file is found")
	check(c.data.champion_class == "Enchanter" and c.data.talents.size() == 4, "class and four talent levels")
	for a in c.data.abilities:
		var text := AbilityText.effect(a, 1)
		check(text != "" and not text.contains("{"), "%s: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(c.data.passive, c)
	check(p.contains("20 m") and p.contains("15%") and p.contains("40 mana"), "the passive's text: " + p)


func test_toll() -> void:
	fresh(Vector3(5, 0, 0), Vector3(-5, 0, 0))
	ally.hp = 1000.0
	c.hp = 1000.0
	check(c.cast("Q", Vector3.ZERO), "Toll rings")
	run(0.3)
	check(near(c.hp, 1070.0) and near(ally.hp, 1000.0), "the ring starts at her: she is healed first (%.1f)" % (c.hp - 1000.0))
	run(0.9)
	check(near(ally.hp - 1000.0, 70.0 * Game.mode_rules().ally_heal_shield_mult), "it heals an ally for 40 + 30%% NRG (%.1f)" % (ally.hp - 1000.0))
	check(near(2000.0 - foe.hp, 100.0), "it deals 60 + 40%% NRG to an enemy (%.1f)" % (2000.0 - foe.hp))
	var now := [ally.hp, foe.hp]
	run(1.0)
	check(ally.hp == now[0] and foe.hp == now[1], "each is reached once")
	fresh(Vector3(7.6, 0, 0))
	ally.hp = 1000.0
	c.cast("Q", Vector3.ZERO)
	run(2.0)
	check(ally.hp == 1000.0, "it ends 6.5 m out")
	fresh(Vector3(3, 0, 0), Vector3(-5, 0, 0))
	c.cast("Q", Vector3.ZERO)
	run(0.2)
	c.die(foe)
	run(1.5)
	check(foe.hp < 2000.0, "the sound already out keeps going when she dies")


func test_candle() -> void:
	fresh(Vector3(5, 0, 0), Vector3(8, 0, 0))
	check(c.cast("W", Vector3(5, 0, 0)), "Candle is set down")
	var w := candle()
	check(w != null and near(w.global_position.x, 5.0, 0.05), "it stands where she aimed")
	run(0.3)
	var before := ally.hp
	ally.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(near(before - ally.hp, 90.0), "an ally beside it takes 10%% less (%.1f)" % (before - ally.hp))
	before = c.hp
	c.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(near(before - c.hp, 100.0), "away from it nothing changes")
	w.take_damage(500.0, foe)
	check(w.alive and w.hp == 3.0, "abilities don't put it out")
	strike(w)
	strike(w)
	check(w.alive and w.hp == 1.0, "two attacks leave it burning")
	strike(w)
	check(not w.alive and candle() == null, "the third puts it out")
	run(0.5)
	before = ally.hp
	ally.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(near(before - ally.hp, 100.0), "its cover ends with it")
	fresh()
	c.cast("W", Vector3(20, 0, 0))
	check(candle() != null and near(candle().global_position.x, 7.0, 0.1), "it lands no farther than 7 m")
	run(5.8)
	check(candle() != null, "it burns for 6 s")
	run(0.4)
	check(candle() == null, "and then burns out")


func test_carry_them() -> void:
	var mult: float = Game.mode_rules().ally_heal_shield_mult
	fresh(Vector3(5, 0, 0))
	check(c.cast("E", ally.global_position), "Carry Them")
	check(near(ally.shield, 125.0 * mult), "it shields for 80 + 45%% NRG (%.1f)" % ally.shield)
	check(near(ally.current_haste_move_pct(), 0.2, 0.01), "and speeds them up by 20%")
	run(0.75)
	check(near(ally.shield, 62.5 * mult, 2.5), "in the dark half of it is gone after 0.75 s (%.1f)" % ally.shield)
	run(0.8)
	check(ally.shield <= 0.0 and c.kit.held.is_empty(), "and all of it after 1.5 s")
	check(near(ally.current_haste_move_pct(), 0.0, 0.01), "the speed ends after 1.5 s")
	# By the Candle.
	fresh(Vector3(5, 0, 0))
	c.cast("W", Vector3(5, 0, 0))
	c.cast("E", ally.global_position)
	run(5.8)
	check(near(ally.shield, 125.0 * mult), "beside her Candle it stays whole")
	run(0.4)
	check(ally.shield <= 0.0, "for 6 s")
	fresh(Vector3(5, 0, 0))
	c.cast("W", Vector3(5, 0, 0))
	c.cast("E", ally.global_position)
	run(0.5)
	ally.global_position.x = 12.0
	run(0.75)
	ally.global_position.x = 5.0
	run(1.0)
	check(near(ally.shield, 62.5 * mult, 3.0), "stepping back in stops the fading (%.1f)" % ally.shield)
	ally.take_damage(20.0, foe, Unit.DMG_TRUE)
	run(0.1)
	check(near(ally.shield, 62.5 * mult - 18.0, 3.5), "damage breaks it as any shield (%.1f)" % ally.shield)
	candle().take_damage(1.0, foe)
	for i in 3:
		strike(candle())
	run(1.6)
	check(ally.shield <= 0.0, "it fades once the Candle is out")
	# By a fallen ally's light, and hers to keep when she dies.
	var third := voyager("oort", Game.TEAM_BLUE, FAR)
	fresh(Vector3(5, 0, 0))
	put(third, Vector3(5, 0, 2))
	third.die(foe)
	run(0.1)
	c.cast("E", ally.global_position)
	run(3.0)
	check(near(ally.shield, 125.0 * mult), "a fallen ally's light holds it too")
	third.revive_now()
	run(1.6)
	check(ally.shield <= 0.0, "until they are back")
	Game.units.erase(third)
	third.free()
	fresh(Vector3(5, 0, 0))
	c.cast("E", ally.global_position)
	c.die(foe)
	run(1.6)
	check(ally.shield <= 0.0, "it fades the same after her death")
	fresh(Vector3(5, 0, 0))
	c.cast("E", ally.global_position)
	ally.die(foe)
	run(0.1)
	check(c.kit.held.is_empty(), "nothing is left on an ally who dies")
	fresh(Vector3(5, 0, 0))
	c.cast("E", ally.global_position)
	ally.apply_stun(1.0)
	run(0.75)
	check(near(ally.shield, 62.5 * mult, 2.5), "a stun changes nothing")
	# On top of another shield.
	fresh(Vector3(5, 0, 0))
	ally.grant_shield(50.0, 3.0, ally)
	c.cast("E", ally.global_position)
	run(1.7)
	check(near(ally.shield, 50.0, 1.0) and near(ally.shield_time, 1.3, 0.1), "a shield they had before stays, for its own time (%.1f, %.1f s)" % [ally.shield, ally.shield_time])
	fresh(Vector3(5, 0, 0))
	c.cast("E", ally.global_position)
	ally.add_shield(200.0, 8.0, ally)
	run(1.7)
	check(near(ally.shield, 200.0, 1.0) and ally.shield_time > 6.0, "one they get after it does too (%.1f)" % ally.shield)
	fresh()
	check(c.cast("E", FAR) and c.shield > 0.0, "with nobody in reach she shields herself")


func test_light() -> void:
	c.level = 6
	fresh(Vector3(12, 0, 0))
	ally.die(foe)
	var z := light()
	check(z != null and near(z.global_position.x, 12.0, 0.1) and z.fallen == ally, "an ally who dies near her leaves a light")
	run(0.1)
	var wait := ally.respawn_left
	c.mana = 100.0
	c.mana_regen = 0.0
	put_near(Vector3(11.5, 0, 0))
	run(STEP)
	check(near(wait - ally.respawn_left, z.wait * 0.15, 0.1), "touching it brings the respawn 15%% closer (%.1f of %.1f s)" % [wait - ally.respawn_left, z.wait])
	check(near(c.mana, 160.0, 0.1), "and gives 40 + 4 per level mana (%.1f)" % (c.mana - 100.0))
	wait = ally.respawn_left
	run(0.5)
	check(near(wait - ally.respawn_left, 0.5, 0.05) and near(c.mana, 160.0, 0.1), "it can be touched once")
	check(light() == z, "it stays for Call Back")
	run(9.5)
	check(light() == null, "it goes out after 10 s")
	fresh(Vector3(21, 0, 0))
	ally.die(foe)
	check(light() == null, "no light from more than 20 m away")
	fresh(Vector3(5, 0, 0))
	c.die(foe)
	ally.die(foe)
	check(light() == null, "no light while she is dead herself")
	fresh(Vector3(5, 0, 0), Vector3(6, 0, 0))
	foe.die(ally)
	check(light() == null, "enemies leave none")
	ally.die(foe)
	run(STEP)
	ally.revive_now()
	run(STEP)
	check(light() == null, "it goes out when they are back")


func put_near(at: Vector3) -> void:
	c.global_position = at
	c._last_pos = at


func test_call_back() -> void:
	ranks(1)
	fresh(Vector3(4, 0, 0), Vector3(-3, 0, 0))
	ally.die(null)
	run(0.1)
	check(c.cast("R", Vector3(4, 0, 0)), "Call Back over a light")
	check(c.kit.is_ringing() and not c.can_cast("Q") and c.pad_locked(), "she stands and rings")
	run(2.3)
	check(not ally.alive and light().rung > 0.9, "nobody is back before 2.5 s")
	run(0.3)
	check(ally.alive and Game.flat_dist(ally.global_position, Vector3(4, 0, 0)) < 0.3, "the ally stands up on that spot")
	check(near(ally.hp / ally.max_hp, 0.35, 0.01) and near(ally.mana / ally.max_mana, 0.3, 0.02), "with 35%% health and 30%% mana (%.2f, %.2f)" % [ally.hp / ally.max_hp, ally.mana / ally.max_mana])
	check(not ally.targetable, "and can't be targeted")
	run(1.1)
	check(ally.targetable, "for 1 s")
	check(light() == null and not c.kit.is_ringing() and c.can_cast("Q"), "she is free again and the light is gone")
	check(c.cooldowns.R > 190.0, "the whole cooldown runs (%.0f)" % c.cooldowns.R)
	check(near(ally.spawn_point.z, 50.0, 0.01), "the next respawn is at the fountain again")
	# Dying again.
	var gold := foe.gold
	ally.die(foe)
	var half := foe.gold - gold
	check(light() != null and light().rested, "their next light can't be rung over yet")
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	check(c.kit.why_not(c.abilities.R, light().global_position) == "Called back too recently" and not c.cast("R", light().global_position), "not twice within 180 s")
	ally.revive_now()
	put(ally, Vector3(4, 0, 0))
	Game.match_time += 21.0
	gold = foe.gold
	ally.die(foe)
	check(near(half * 2.0, foe.gold - gold, 1.5), "dying within 20 s is worth half (%d, then %d)" % [half, foe.gold - gold])
	Game.match_time += 160.0
	run(STEP)
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	check(light() != null and not light().rested and c.cast("R", light().global_position), "after 180 s they can be called again")
	c.kit._stop_ringing()
	ranks(3)
	fresh(Vector3(4, 0, 0))
	ally.die(foe)
	run(0.05)
	ally.respawn_left = 30.0
	run(9.0)
	c.cast("R", Vector3(4, 0, 0))
	run(2.6)
	check(ally.alive and near(ally.hp / ally.max_hp, 0.65, 0.01), "rank 3 gives 65% health, and a light doesn't go out under the bell")
	fresh(Vector3(9, 0, 0))
	ally.die(foe)
	run(STEP)
	check(not c.cast("R", Vector3(9, 0, 0)) and c.cooldowns.R == 0.0, "a light 9 m away is too far, and costs nothing")
	ranks(1)


func ring_up() -> void:
	fresh(Vector3(4, 0, 0), Vector3(6, 0, 0))
	ally.die(foe)
	run(0.05)
	c.cast("R", Vector3(4, 0, 0))
	run(1.0)


func stopped(why: String) -> void:
	run(STEP)
	var full: float = c.cooldown_after_haste(c.abilities.R)
	check(not c.kit.is_ringing() and near(c.cooldowns.R, full * 0.5 - 1.0, 0.3), "%s stops it and returns half the cooldown (%.0f of %.0f)" % [why, c.cooldowns.R, full])
	run(3.0)
	check(not ally.alive, "and nobody stands up")


func test_stopped() -> void:
	ring_up()
	c.apply_stun(0.5)
	stopped("a stun")
	ring_up()
	c.apply_silence(0.5)
	stopped("a silence")
	ring_up()
	c.apply_knockup(0.5)
	stopped("a knock-up")
	ring_up()
	c.apply_fright(foe, 0.5)
	stopped("a fright")
	ring_up()
	Carry.start(c, foe, Carry.INSIDE, 0.5)
	stopped("being swallowed")
	ring_up()
	c.apply_sleep(foe, 0.5)
	stopped("sleep")
	ring_up()
	c.die(foe)
	stopped("her death")
	ring_up()
	ally.revive_now()
	run(STEP)
	check(not c.kit.is_ringing() and c.cooldowns.R < 110.0, "pressing Revive stops it too, with half the cooldown back")
	ring_up()
	c.take_damage(300.0, foe)
	run(1.7)
	check(ally.alive, "damage alone doesn't stop her")
	ring_up()
	c.apply_root(1.0)
	run(1.7)
	check(ally.alive, "a root doesn't either")


func test_living() -> void:
	ranks(1)
	fresh(Vector3(4, 0, 0))
	ally.hp = 500.0
	check(c.cast("R", ally.global_position), "Call Back on a living ally")
	check(near(ally.hp - 500.0, 210.0 * Game.mode_rules().ally_heal_shield_mult), "heals 150 + 60%% NRG (%.1f)" % (ally.hp - 500.0))
	check(not c.kit.is_ringing() and near(c.cooldowns.R, c.cooldown_after_haste(c.abilities.R) * 0.5, 0.5), "at half the cooldown (%.0f)" % c.cooldowns.R)
	# A living ally and a light side by side: the cursor decides.
	var third := voyager("oort", Game.TEAM_BLUE, Vector3(0, 0, 4))
	fresh(Vector3(4, 0, 0))
	put(third, Vector3(0, 0, 4))
	third.hp = 500.0
	ally.die(foe)
	run(0.05)
	c.cast("R", Vector3(0, 0, 3.8))
	check(third.hp > 500.0 and not c.kit.is_ringing(), "the cursor on a living ally heals them")
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	c.cast("R", Vector3(3.8, 0, 0))
	check(c.kit.is_ringing(), "the cursor on the light rings")
	c.kit._stop_ringing()
	Game.units.erase(third)
	third.free()


func test_talents() -> void:
	ranks(1)
	talent(0, 0)
	var plain: AbilityData = c.abilities.Q
	check(near(plain.radius, 6.5, 0.01), "no talent, no change")
	talent(10, 0)
	fresh(Vector3(7.8, 0, 0))
	ally.hp = 1000.0
	c.cast("Q", Vector3.ZERO)
	run(2.0)
	check(ally.hp > 1000.0, "Clear Tone: Toll reaches 1.5 m farther")
	talent(10, 1)
	fresh(Vector3(4, 0, 0))
	c.cast("E", ally.global_position)
	run(2.4)
	check(ally.shield > 0.0, "Firm Grip: the shield takes 1 s longer to fade")
	run(0.2)
	check(ally.shield <= 0.0, "and no more than that")
	talent(15, 0)
	fresh(FAR, Vector3(4, 0, 0))
	c.cast("W", Vector3(3, 0, 0))
	for i in 4:
		strike(candle())
	check(candle() != null and candle().hp == 1.0, "Beeswax: four attacks aren't enough")
	run(8.3)
	check(candle() != null, "and it burns for 8.5 s")
	strike(candle())
	check(candle() == null, "the fifth attack puts it out")
	talent(15, 1)
	fresh(FAR, Vector3(-3, 0, 0))
	c.cast("Q", Vector3.ZERO)
	run(1.4)
	var first := 2000.0 - foe.hp
	run(1.4)
	check(near(2000.0 - foe.hp - first, first * 0.4, 1.0), "Second Toll: 40%% again after 1.5 s (%.1f, then %.1f)" % [first, 2000.0 - foe.hp - first])
	talent(20, 0)
	fresh(Vector3(4, 0, 0))
	c.cast("E", ally.global_position)
	check(near(ally.current_haste_move_pct(), 0.35, 0.01), "Lighter Load: 35% move speed")
	talent(20, 1)
	fresh(Vector3(4, 0, 0))
	ally.hp = 1000.0
	c.cast("W", ally.global_position)
	run(2.0)
	check(near(ally.hp - 1000.0, 80.0, 12.0), "Warm Light: 2%% of max health per second (%.1f in 2 s)" % (ally.hp - 1000.0))
	talent(25, 0)
	fresh(Vector3(4, 0, 0))
	ally.die(foe)
	run(0.05)
	c.cast("R", Vector3(4, 0, 0))
	run(1.6)
	check(not ally.alive, "Louder Bell: not before 1.75 s")
	run(0.2)
	check(ally.alive, "back on their feet in 1.75 s")
	talent(25, 1)
	fresh(Vector3(4, 0, 0))
	ally.die(foe)
	run(0.05)
	c.cast("R", Vector3(4, 0, 0))
	run(2.6)
	foe.global_position = Vector3(5, 0, 0)
	var before := foe.hp
	foe.take_damage(100.0, ally, Unit.DMG_TRUE)
	check(near(before - foe.hp, 130.0), "On Their Feet: 30%% more damage (%.1f)" % (before - foe.hp))
	run(5.1)
	before = foe.hp
	foe.take_damage(100.0, ally, Unit.DMG_TRUE)
	check(near(before - foe.hp, 100.0), "for 5 s")
	talent(0, 0)


func test_online() -> void:
	ranks(1)
	fresh(Vector3(4, 0, 0), Vector3(30, 0, 0))
	ally.die(foe)
	run(0.05)
	c.cast("R", Vector3(4, 0, 0))
	c.cooldowns.W = 0.0
	run(1.0)
	var id_of := func(u): return u.get_instance_id() if u != null and is_instance_valid(u) else 0
	var unit_of := func(id): return instance_from_id(id) if id != 0 else null
	var rows := KitZone.rows(Game.TEAM_RED, id_of)
	check(rows.size() == 1 and rows.values()[0][1] == "light", "the other team sees the light and the ringing")
	var real := light()
	KitZone.apply_rows(rows, self, unit_of)
	var copy: KnellKit.Light = null
	for z in KitZone.active:
		if z.visual_only:
			copy = z
	check(copy != null and copy.fallen == ally and near(copy.rung, real.rung, 0.02) and copy.team == c.team, "a client's light knows who fell and how far the ringing is")
	KitZone.apply_rows({}, self, unit_of)
	var state: Dictionary = c.kit.public_state(Game.TEAM_RED, id_of)
	var client := KnellKit.new()
	client.c = c
	client.apply_public(state, unit_of)
	check(client.is_ringing() and client.move_locked(), "a client knows she is ringing")
	client.apply_public({}, unit_of)
	check(not client.is_ringing(), "and when she stops")
	c.kit._stop_ringing()
	ally.revive_now()
	put(ally, Vector3(4, 0, 0))
	c.cast("E", ally.global_position)
	run(0.75)
	client.apply_public(c.kit.public_state(Game.TEAM_BLUE, id_of), unit_of)
	check(client.held.has(ally) and near(client.held[ally].own, 0.5, 0.05) and not client.held[ally].lit, "a client knows whom she carries and how much is left")
	c.cast("W", Vector3(3, 0, 0))
	var w := candle()
	var made := KnellKit.make_prop("candle")
	made.info = w.info
	check(made is KnellKit.Candle and near(made.reach(), 3.0, 0.01), "a client builds the candle with its circle")
	made.free()
	c.cast("Q", Vector3.ZERO)
	run(0.5)
	rows = KitZone.rows(-1, id_of)
	var ring: KnellKit.Ring = null
	KitZone.apply_rows(rows, self, unit_of)
	for z in KitZone.active:
		if z.visual_only and z is KnellKit.Ring:
			ring = z
	check(ring != null and near(ring.front(), 3.0, 0.3), "a client's ring is as wide as the server's (%.1f)" % (ring.front() if ring != null else -1.0))
	var hurt := foe.hp
	foe.global_position = Vector3(1, 0, 0)
	ring._process(0.5)
	check(foe.hp == hurt, "and does nothing by itself")
	KitZone.apply_rows({}, self, unit_of)


func test_bot() -> void:
	ranks(1)
	talent(0, 0)
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	fresh(Vector3(4, 0, 0))
	ally.die(foe)
	run(0.05)
	check(c.kit.bot(ai, 1.0) and c.kit.is_ringing(), "the bot calls an ally back when nobody is near")
	check(c.kit.bot_urgent(ai), "and does nothing else while it rings")
	c.kit._stop_ringing()
	fresh(Vector3(4, 0, 0), Vector3(8, 0, 0))
	c.cooldowns.Q = 99.0
	c.cooldowns.W = 99.0
	ally.die(foe)
	run(0.05)
	c.kit._bot_call_back(ai)
	check(not c.kit.is_ringing(), "not with an enemy Voyager beside the light")
	fresh(Vector3(10, 0, 0))
	ally.die(foe)
	run(0.05)
	check(c.kit._bot_call_back(ai) and c.move_target != null, "it walks to a light it can reach in time")
	fresh(Vector3(6, 0, 0))
	c.cooldowns.R = 99.0
	ally.die(foe)
	run(0.05)
	check(c.kit._bot_touch(ai, 1.0) and c.move_target != null, "it walks over to touch a light")
	fresh(Vector3(3, 0, 0), Vector3(6, 0, 0))
	ally.take_damage(50.0, foe)
	check(c.kit._bot_candle() and candle() != null, "it sets the candle by an ally in a fight")
	fresh(Vector3(-5, 0, 0), Vector3(6, 0, 0))
	put(c, Vector3.ZERO)
	c.cast("W", Vector3(-5, 0, 0))
	run(0.1)
	for u in [c, ally]:
		u.take_damage(400.0 if u == ally else 900.0, foe)
	check(c.kit._bot_carry(ai) and ally.shield > 0.0 and c.shield <= 0.0, "it carries the ally in candlelight, not the more hurt one in the dark")
	fresh(Vector3(-5, 0, 0), Vector3(6, 0, 0))
	ally.take_damage(1200.0, foe)
	check(c.kit._bot_carry(ai) and ally.shield > 0.0, "with no light about, whoever needs it")
	fresh(Vector3(3, 0, 0), Vector3(4, 0, 0))
	check(c.kit._bot_toll(ai, 1.0), "it tolls with an enemy in reach")
	fresh(Vector3(3, 0, 0), Vector3(5, 0, 0))
	ally.hp = 200.0
	check(c.kit._bot_heal(ai) and ally.hp > 300.0, "it saves an ally about to fall")
	ai.queue_free()
