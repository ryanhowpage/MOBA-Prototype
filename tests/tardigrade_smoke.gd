extends Node3D
## Tardigrade's kit: every ability and talent, what ends each one early, and
## what clients are sent.

const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var kit: TardigradeKit
var ally: Champion
var foe: Champion
var foe2: Champion


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.set_process(false)
	u.spawn_point = Vector3(0, 0, 60)
	u.global_position = at
	return u


## Runs everyone's rules and the zones for `seconds`.
func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - STEP * 0.5:
		Game.match_time += STEP
		for u in [c, ally, foe, foe2]:
			u._simulate(STEP)
		for n in get_children():
			if (n is AreaEffect or n is KitZone) and not n.is_queued_for_deletion():
				n._process(STEP)
		t += STEP


## Everyone healthy, still and out of the way but `c`, his spells ready.
func fresh(rank := 1, picks := {}) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for u in [c, ally, foe, foe2]:
		if not u.alive:
			u.revive_at(Vector3.ZERO, 1.0, 1.0)
		if u.kit is TardigradeKit:
			u.kit._drop_all()
			u.kit.husk = 0.0
		if u.carry != null:
			u.carry.finish()
		u.cancel_dash()
		u.cleanse(0.0)
		u.knocked = false
		u.airborne_until = 0.0
		u.root_until = 0.0
		u.shield = 0.0
		u.targetable = true
		u.max_hp = 2000.0
		u.hp = 2000.0
		u.armor = 0.0
		u.energy_resist = 0.0
		u.last_hit_by = null
		u.stop()
	c.passive_cooldown_left = 0.0
	c.talent_picks = picks
	for k in c.ability_order:
		c.ranks[k] = rank
		c.cooldowns[k] = 0.0
		c._refresh_ability(k)
	c.mana = c.max_mana
	c._recast_until.clear()
	c.global_position = Vector3.ZERO
	ally.global_position = Vector3(-30, 0, 0)
	foe.global_position = Vector3(30, 0, 0)
	foe2.global_position = Vector3(30, 0, 5)
	for u in [c, ally, foe, foe2]:
		u._last_pos = u.global_position


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("tardigrade", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-30, 0, 0))
	foe = voyager("glass", Game.TEAM_RED, Vector3(30, 0, 0))
	foe2 = voyager("keel", Game.TEAM_RED, Vector3(30, 0, 5))
	kit = c.kit
	Game.match_time = 100.0
	test_data()
	test_dry_spell()
	test_hang_on()
	test_soak()
	test_belly_flop()
	test_puddle()
	test_cannonball()
	test_talents()
	test_cut_short()
	test_text()
	test_bot()
	test_online()
	print("Tardigrade smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func near(a: float, b: float, slack := 0.01) -> bool:
	return absf(a - b) <= slack * maxf(1.0, absf(b))


func test_data() -> void:
	var d := c.data
	check(kit != null and d.champion_class == "Tank" and d.secondary_class == "Fighter" and d.faction == "Home", "a Tank and Fighter of The Star Command")
	check(d.max_hp == 720.0 and d.hp_per_level == 112.0 and d.armor == 34.0 and d.armor_per_level == 4.7 and d.move_speed == 3.55 and d.attack_damage == 57.0 and d.attack_range == 1.5, "the approved stats")
	var want := {"Q": [[60, 95, 130, 165], [13, 12, 11, 10], 45], "E": [[50, 80, 110, 140], [14, 13, 12, 11], 45], "W": [[0, 0, 0, 0], [17, 16, 15, 14], 55], "R": [[150, 250, 350], [110, 95, 80], 100]}
	for a in d.abilities:
		var row: Array = want[a.key]
		var ok: bool = a.mana_cost == row[2]
		for i in row[0].size():
			var at: AbilityData = a.at_rank(i + 1)
			ok = ok and near(at.damage, row[0][i]) and near(at.cooldown, row[1][i])
		check(ok, "%s has its damage, cooldown and mana at every rank" % a.display_name)
	check(near(d.abilities[1].at_rank(4).num("heal"), 140.0) and near(d.abilities[0].at_rank(4).slow_pct, 0.4), "Soak's heal and Hang On's slow grow")


func test_dry_spell() -> void:
	fresh()
	foe.global_position = Vector3(2, 0, 0)
	c.hp = 10.0
	c.take_damage(500.0, foe)
	check(c.alive and kit.husk > 2.9 and near(c.hp, 600.0), "a killing blow leaves a ball with 30%% of max health (%.0f)" % c.hp)
	check(c.targetable and not c.can_cast("Q") and c.pad_locked(), "the ball can be hit and can't act")
	c.order_move(Vector3(-10, 0, 0))
	foe.global_position = Vector3(30, 0, 0)
	c.heal(300.0, ally)
	run(0.5)
	check(near(c.hp, 600.0) and Game.flat_dist(c.global_position, Vector3.ZERO) < 0.05, "it doesn't move, and healing doesn't raise its health (%.0f)" % c.hp)
	c.take_damage(100.0, foe)
	c.knock_to(Vector3(0, 0, 8), 12.0)
	run(0.5)
	check(near(c.hp, 500.0) and Game.flat_dist(c.global_position, Vector3.ZERO) < 0.05, "damage counts and a shove doesn't budge it (%.0f)" % c.hp)
	run(1.95)
	check(kit.husk > 0.0, "still a ball just before 3 s")
	run(0.1)
	check(kit.husk == 0.0 and near(c.hp, 500.0) and c.alive and not c.pad_locked(), "after 3 s he uncurls with 25%% of max health (%.0f)" % c.hp)
	check(near(c.passive_cooldown_left, 237.0, 0.02), "Dry Spell waits 240 s (%.1f left)" % c.passive_cooldown_left)
	c.take_damage(5000.0, foe)
	check(not c.alive, "a killing blow during the wait kills him")
	fresh()
	c.hp = 10.0
	c.take_damage(500.0, foe)
	var died := []
	var hear := func(u, killer): died.append([u, killer])
	Game.unit_died.connect(hear)
	c.take_damage(700.0, foe2)
	Game.unit_died.disconnect(hear)
	check(not c.alive and died == [[c, foe2]] and kit.husk == 0.0, "breaking the ball kills him, and whoever broke it gets the kill")
	run(0.5)
	c.revive_at(Vector3(1, 0, 1), 0.5, 0.5)
	check(c.alive and not c.pad_locked() and near(c.hp, c.max_hp * 0.5), "a revive works on him as usual")
	for row in [[1, 240.0], [7, 210.0], [13, 180.0]]:
		c.level = row[0]
		check(kit.dry_cooldown() == row[1], "%d s at level %d" % [row[1], row[0]])
	c.level = 1


func test_hang_on() -> void:
	fresh(2)
	foe.global_position = Vector3(3.5, 0, 0)
	foe2.global_position = Vector3(4.5, 0, 0)
	var hits := []
	var count := func(kind: String, unit, _pos, info: Dictionary) -> void:
		if kind == "hit" and unit == foe:
			hits.append(info.amount)
	Game.fx.connect(count)
	check(c.cast("Q", Vector3(8, 0, 0)) and c.dashing, "Hang On lunges")
	run(0.4)
	check(kit.held == foe and c.carry != null and c.carry.mode == Carry.CLING and c.carry.host == foe, "he grabs the first enemy Voyager he reaches")
	check(foe.is_slowed() and not c.pad_locked() and c.can_cast("W"), "the slow is on, and he can still fight")
	foe.global_position += Vector3(0, 0, 9)
	run(STEP)
	check(Game.flat_dist(c.global_position, foe.global_position) < 1.5, "a blink takes him along")
	c.attack_target = null
	c.order_move(Vector3(-20, 0, 0))
	run(0.2)
	check(kit.held == foe, "a move order doesn't shake him off")
	c.attack_target = null
	run(1.0)
	check(kit.held == null and c.carry == null and not c.can_cast("Q"), "he lets go after 1.25 s")
	var want := 95.0 + 0.04 * 2000.0
	Game.fx.disconnect(count)
	var total: float = hits.reduce(func(sum, x): return sum + x, 0.0)
	check(hits.size() == 5 and near(total, want), "five scratches deal %.0f over the hold (%d: %.1f)" % [want, hits.size(), total])
	check(foe2.hp == foe2.max_hp, "nobody else is scratched")
	fresh()
	foe.global_position = Vector3(2.5, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.4)
	check(c.can_cast("Q") and c.cast("Q", Vector3(9, 0, 0)) and kit.held == null and not c.can_cast("Q"), "a second press lets go early")
	fresh()
	c.cast("Q", Vector3(9, 0, 0))
	run(0.6)
	check(kit.held == null and not kit.lunging and near(c.global_position.x, 4.5, 0.02), "with nobody there he lands 4.5 m on")
	fresh()
	foe.global_position = Vector3(2.5, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.4)
	foe.targetable = false
	run(STEP * 2)
	check(kit.held == null, "an untargetable enemy slips out")
	fresh()
	foe.global_position = Vector3(2.5, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.4)
	c.cast("E", Vector3(0, 0, 4))
	check(kit.held == null and c.dashing, "Belly Flop lets go and hops")


func test_soak() -> void:
	fresh(1)
	c.hp = 1000.0
	var rest := idle_gain()
	check(c.cast("W", Vector3.ZERO), "Soak starts")
	var before := c.hp
	c.take_damage(100.0, foe)
	check(near(before - c.hp, 85.0), "15%% less damage (%.1f)" % (before - c.hp))
	c.hp = 1000.0
	c.order_move(Vector3(3, 0, 0))
	run(1.0)
	check(c.global_position.x > 1.0, "he can walk while he drinks")
	run(1.1)
	var gain := c.hp - 1000.0 - rest
	check(near(gain, 130.0, 0.03) and kit.soak == 0.0, "it heals 50 and 8%% of missing health over 2 s (%.1f)" % gain)
	before = c.hp
	c.take_damage(100.0, foe)
	check(near(before - c.hp, 100.0), "and then hits are whole again")


## What he gets back by himself in the 2.1 s the drinking tests take.
func idle_gain() -> float:
	run(2.1)
	var got := c.hp - 1000.0
	c.hp = 1000.0
	return got


func test_belly_flop() -> void:
	fresh(3)
	foe.global_position = Vector3(5.5, 0, 0)
	foe2.global_position = Vector3(5, 0, 3.4)
	check(c.cast("E", Vector3(9, 0, 0)), "Belly Flop starts")
	run(0.3)
	check(foe.hp == foe.max_hp, "nothing lands while he is in the air")
	run(0.3)
	check(near(c.global_position.x, 5.0, 0.02), "he hops 5 m at most (%.2f)" % c.global_position.x)
	check(near(foe.max_hp - foe.hp, 110.0 + 60.0) and near(foe.slow_pct, 0.25), "it deals 110 and 3%% of max health and slows (%.1f)" % (foe.max_hp - foe.hp))
	check(foe2.hp == foe2.max_hp and c.shield == 0.0, "nobody outside 2 m is hit, and there is no shield")


func test_puddle() -> void:
	fresh(1)
	c.cast("E", Vector3(4, 0, 0))
	run(0.3)
	check(kit.puddles().is_empty(), "no puddle before he lands")
	run(0.3)
	var z: TardigradeKit.Puddle = kit.puddle()
	check(z != null and near(z.radius, 2.0) and near(z.global_position.x, 4.0, 0.02), "he lands in a 2 m puddle")
	c.hp = 1000.0
	var rest := idle_gain()
	c.cast("W", Vector3.ZERO)
	c.global_position.x = -6.0
	run(2.1)
	var gain := c.hp - 1000.0 - rest
	check(near(gain, 130.0 * 1.3, 0.03), "Soak started in it heals 30%% more, wherever he drinks (%.1f)" % gain)
	run(0.5)
	check(kit.puddles().size() == 1, "it lies there for 5 s")
	run(0.5)
	check(kit.puddles().is_empty(), "and dries up")
	fresh(1)
	c.cast("E", Vector3(4, 0, 0))
	run(0.6)
	c.global_position = Vector3.ZERO
	c.cast("R", Vector3(9, 0, 0))
	run(0.1)
	check(kit.slick == 0.0, "Cannonball starts dry")
	run(0.8)
	check(near(kit.slick, 0.25) and near(kit.roll_speed(), lerpf(3.6, 7.0, kit.roll_age / 3.0) * 1.25, 0.01), "and is 25% faster once it has been through")
	run(1.0)
	check(near(kit.slick, 0.25) and kit.puddle() == null, "for the rest of the roll")
	kit._stop_roll(false)
	run(0.1)
	c.cooldowns["R"] = 0.0
	c.mana = c.max_mana
	c.cast("R", Vector3(90, 0, 0))
	run(0.1)
	check(kit.slick == 0.0, "the next roll starts dry again")
	fresh(1)
	c.cast("E", Vector3(4, 0, 0))
	run(0.1)
	c.apply_stun(0.5)
	run(1.0)
	check(kit.puddles().is_empty(), "a hop that is stopped leaves none")
	fresh(1)
	c.passive_cooldown_left = 99.0
	c.cast("E", Vector3(4, 0, 0))
	run(0.6)
	c.die(foe)
	run(1.0)
	check(kit.puddles().size() == 1, "it stays when he dies")
	var id_of := func(u): return u.get_instance_id() if u != null and is_instance_valid(u) else 0
	KitZone.apply_rows(KitZone.rows(-1, id_of), self, func(id): return instance_from_id(id) if id != 0 else null)
	var copies := KitZone.active.filter(func(k): return k.visual_only)
	check(copies.size() == 1 and copies[0] is TardigradeKit.Puddle and near(copies[0].radius, 2.0), "a client gets it too")
	fresh(1)


func test_cannonball() -> void:
	fresh(1)
	foe.global_position = Vector3(5, 0, 0.3)
	check(c.cast("R", Vector3(9, 0, 0)) and c.pad_locked() and not c.can_cast("Q"), "he curls up and rolls")
	c.hp = 2000.0
	c.take_damage(100.0, foe)
	check(near(c.hp, 1950.0), "half damage while rolling (%.0f)" % c.hp)
	var x0 := c.global_position.x
	run(0.5)
	var slow := c.global_position.x - x0
	run(1.0)
	x0 = c.global_position.x
	run(0.5)
	check(c.global_position.x - x0 > slow * 1.2, "he speeds up (%.2f m, then %.2f m)" % [slow, c.global_position.x - x0])
	check(foe.global_position.z > 1.0 and foe.hp == foe.max_hp, "an enemy in the way is shoved aside unhurt (%.2f)" % foe.global_position.z)
	c.hp = 10.0
	foe2.global_position = c.global_position + Vector3(4, 0, 2.5)
	run(1.1)
	check(not kit.rolling and near(c.global_position.x, 16.0, 0.04), "he stops after 3 s and 16 m (%.2f)" % c.global_position.x)
	fresh(2)
	foe.global_position = Vector3(6, 0, 2)
	c.cast("R", Vector3(9, 0, 0))
	run(1.1)
	check(c.can_cast("R") and c.cast("R", Vector3.ZERO), "a second press uncurls him")
	run(0.1)
	check(near(foe.max_hp - foe.hp, 250.0 + 120.0) and foe.is_stunned() and foe.airborne_until > Game.match_time, "everyone within 3 m is hit and knocked up (%.0f)" % (foe.max_hp - foe.hp))
	check(not c.pad_locked() and not c.can_cast("R"), "and he is himself again")
	fresh()
	c.cast("R", Vector3(9, 0, 0))
	c.hp = 10.0
	c.take_damage(500.0, foe)
	check(not c.alive and not kit.rolling, "Dry Spell never saves him while he rolls")
	fresh()
	c.passive_cooldown_left = 99.0
	c.global_position = Vector3(Game.map_half.x - 3.0, 0, 0)
	foe.global_position = c.global_position + Vector3(2, 0, 2)
	c.cast("R", Vector3(Game.map_half.x + 9.0, 0, 0))
	run(1.4)
	check(not kit.rolling and foe.hp < foe.max_hp, "the edge of the map stops him, and he opens up there")


func test_talents() -> void:
	fresh(1, {10: 0})
	foe.global_position = Vector3(6.4, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.5)
	check(kit.held == foe, "Long Claws reaches 1 m farther")
	fresh(1, {10: 1})
	foe.global_position = Vector3(2.5, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.2)
	c.attack_target = null
	check(near(c.carry.total, 1.5), "Hooked Claws holds 1.5 s")
	fresh(1, {15: 0})
	c.hp = 1000.0
	var rest := idle_gain()
	c.cast("W", Vector3.ZERO)
	run(2.1)
	check(near(c.hp - 1000.0 - rest, 50.0 + 120.0, 0.03), "Deep Drink heals 12%% of missing health (%.1f)" % (c.hp - 1000.0 - rest))
	fresh(1, {15: 1})
	c.cast("E", Vector3(3, 0, 0))
	run(0.6)
	check(near(c.shield, 120.0), "Full Belly shields him for 6%% of max health (%.0f)" % c.shield)
	run(2.6)
	check(c.shield == 0.0, "for 2.5 s")
	fresh(1, {20: 0})
	foe.global_position = Vector3(3, 0, 2.9)
	c.cast("E", Vector3(3, 0, 0))
	run(0.6)
	check(foe.hp < foe.max_hp and near(kit.puddle().radius, 2.75), "Splash Zone lands 0.75 m wider, puddle and all")
	fresh(1, {20: 1})
	c.cast("W", Vector3.ZERO)
	c.hp = 1000.0
	c.take_damage(100.0, foe)
	check(near(c.hp, 925.0), "Thick Hide blocks 25%% (%.0f)" % (1000.0 - c.hp))
	fresh(1, {25: 0})
	c.hp = 10.0
	c.take_damage(500.0, foe)
	run(3.1)
	check(near(c.hp, 900.0), "Tough As Moss uncurls him with 45%% (%.0f)" % c.hp)
	fresh(1, {25: 1})
	c.cast("R", Vector3(9, 0, 0))
	run(0.1)
	check(near(kit.roll_speed(), 3.6 * 1.2, 0.05), "Downhill rolls 20%% faster (%.2f)" % kit.roll_speed())
	run(3.6)
	check(kit.rolling, "and is still rolling after 3.7 s")
	run(0.4)
	check(not kit.rolling, "but not after 4 s")


## A stun or a death in the middle of each ability leaves nothing behind.
func test_cut_short() -> void:
	for end in ["stun", "death", "stasis"]:
		for key in ["Q", "hold", "W", "E", "R", "ball"]:
			fresh()
			c.passive_cooldown_left = 99.0
			foe.global_position = Vector3(3.5, 0, 0)
			match key:
				"hold":
					c.cast("Q", foe.global_position)
					run(0.4)
				"ball":
					c.passive_cooldown_left = 0.0
					c.hp = 1.0
					c.take_damage(50.0, foe)
				_:
					c.cast(key, Vector3(0, 0, 4) if key != "Q" else foe.global_position)
					run(0.1)
			match end:
				"stun":
					c.apply_stun(0.5)
				"death":
					c.hp = 1.0
					c.take_damage(5000.0, foe)
				"stasis":
					c.enter_stasis(0.5)
			var hurt := foe.hp
			c.attack_target = null
			run(STEP * 2)
			c.attack_target = null
			var loose := kit.held == null and not kit.rolling and not kit.lunging and c.carry == null and not is_instance_valid(kit._landing) and not c.dashing
			if key == "ball" and end != "death":
				check(loose and kit.husk > 0.0, "%s doesn't open the ball" % end)
			else:
				check(loose and kit.husk == 0.0 and c.alive == (end != "death"), "%s during %s ends it" % [end, key])
			run(3.2)
			check(foe.hp >= hurt - 0.01 or key == "ball", "and nothing lands afterwards")
			check(not c.alive or not c.pad_locked(), "and he can act again")
	fresh()
	foe.global_position = Vector3(2.5, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.3)
	foe.hp = 1.0
	foe.take_damage(100.0, ally)
	run(STEP * 2)
	check(c.carry == null and kit.held == null and c.alive, "he drops off an enemy who dies")
	fresh()
	c.apply_grounded(1.0)
	check(not c.can_cast("Q") and not c.can_cast("E") and not c.can_cast("R") and c.can_cast("W"), "grounded, he can only drink")
	c.cleanse(0.0)


func test_text() -> void:
	for a in c.data.abilities:
		var text := AbilityText.effect(a, 1)
		check(not "{" in text and text.length() > 40, "%s: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(c.data.passive, c)
	check(not "{" in p and "30%" in p and "240 / 210 / 180" in p, "Dry Spell: " + p)
	fresh()
	check(kit.score_text() == "Dry Spell ready", "the scoreboard says it is ready")
	c.passive_cooldown_left = 153.4
	check(kit.score_text() == "Dry Spell 154 s", "and then how long it takes")


func test_bot() -> void:
	fresh(1)
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	var mate := BotAI.new()
	mate.champ = ally
	add_child(mate)
	mate.set_physics_process(false)
	foe.global_position = Vector3(3.6, 0, 0)
	foe2.global_position = Vector3(3.4, 0, 1)
	ally.global_position = Vector3(6, 0, 0)
	ai.enemy = foe2
	c.cooldowns["R"] = 50.0
	check(kit.bot(ai, 1.0) and kit.lunging, "a bot hangs on")
	check(kit._threat(6.0) == foe, "to the one nearest his team's damage dealer")
	fresh()
	foe.global_position = Vector3(4, 0, 0)
	foe2.global_position = Vector3(4, 0, 1)
	ai.enemy = foe
	c.hp = 1000.0
	check(kit.bot(ai, 0.5) and kit.soak <= 0.0 and c.dashing, "a hurt bot flops first")
	kit.bot(ai, 0.5)
	check(kit.soak <= 0.0, "waits until it is down")
	run(0.6)
	check(kit.bot(ai, 0.5) and kit.soak > 0.0 and kit.puddle() != null, "and drinks in its puddle")
	fresh()
	foe.global_position = Vector3(4, 0, 0)
	foe2.global_position = Vector3(4, 0, 1)
	c.cooldowns["E"] = 9.0
	check(kit.bot(ai, 0.5) and kit.soak > 0.0, "with no flop ready it just drinks")
	var z := TardigradeKit.Puddle.new()
	z.radius = 1.0
	z.place(c, Vector3(3, 0, 1), 5.0)
	check(near(kit._across(Vector3(8, 0, 1)).z, 8.06 * 0.316, 0.05) and kit._across(Vector3(0, 0, -8)) == Vector3(0, 0, -8), "it aims Cannonball over a puddle on the way")
	z.free()
	check(kit.bot(ai, 0.5) and kit.rolling, "a bot rolls at two enemies")
	run(0.2)
	var t := 0.0
	while kit.rolling and t < 3.0:
		kit.bot_urgent(ai)
		run(STEP)
		t += STEP
	run(0.1)
	check(t < 2.0 and foe.hp < foe.max_hp and foe2.hp < foe2.max_hp, "and opens up on both (%.1f s)" % t)
	fresh()
	ally.global_position = Vector3(-8, 0, 0)
	c.hp = 1.0
	c.take_damage(50.0, foe)
	check(kit.bot_urgent(ai) and not mate.ping_job.is_empty() and mate.ping_job.pos.is_equal_approx(c.global_position), "allied bots come to the ball")
	ai.free()
	mate.free()


func test_online() -> void:
	fresh()
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe, foe2]:
		u.set_meta("net_id", id)
		var copy := voyager(u.data.id(), u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	foe.global_position = Vector3(7, 0, 0)
	var everyone := Game.units.duplicate()
	var client := ClientWorld.new()
	add_child(client)
	# A client starts with an empty world; the server's half needs its own.
	for u in everyone:
		Game.register(u)
	client.set_process(false)
	client._units = units
	var send := func() -> void:
		client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(foe.team))))
	var there: TardigradeKit = units[1].kit
	send.call()
	check(there.husk == 0.0 and not there.is_rolling() and there.score_text() == "Dry Spell ready", "at rest a client sees nothing")
	c.hp = 1.0
	c.take_damage(50.0, foe)
	send.call()
	check(near(there.husk, 3.0) and there.move_locked() and there.score_text() == "Dry Spell 240 s", "enemies see the ball, its time and the cooldown")
	run(3.1)
	send.call()
	check(there.husk == 0.0 and not there.move_locked(), "and see him uncurl")
	c.cast("R", Vector3(9, 0, 0))
	send.call()
	check(there.is_rolling() and there.move_locked(), "the roll arrives")
	kit._stop_roll(false)
	c.cooldowns["W"] = 0.0
	c.cast("W", Vector3.ZERO)
	foe.global_position = c.global_position + Vector3(2.5, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.3)
	send.call()
	check(there.is_soaking() and there.is_clinging() and not there.is_rolling() and units[1].carry != null and units[1].carry.host == units[3], "drinking and hanging on arrive")
	client._apply_kits({})
	check(not there.is_soaking() and not there.is_clinging() and there.dry_left() > 200.0, "out of sight it all clears but the cooldown")
	for u in units.values():
		u.free()
	client.free()
	server.free()
