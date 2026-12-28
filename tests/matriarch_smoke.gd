extends Node3D
## Matriarch: every ability and talent, what stops them half way, how a bot
## uses them, and what online clients are sent.

const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var ally: Champion
var ally2: Champion
var foe: Champion
var foe2: Champion
var all: Array = []


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, slack := 0.06) -> bool:
	return absf(a - b) <= slack


func voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 45 if team == Game.TEAM_BLUE else -45)
	u.set_physics_process(false)
	return u


func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in all:
			u._simulate(STEP)
		for z in KitZone.active.duplicate():
			if not z.is_queued_for_deletion():
				z._process(STEP)
		t += STEP


## Everyone healthy, unhurried and far apart, with no resists.
func clear(level := 1) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for i in all.size():
		var u: Champion = all[i]
		if u.carry != null:
			u.carry.finish()
		if not u.alive:
			u._respawn()
		u.cancel_dash()
		u.knocked = false
		u.cleanse(0.0)
		u.cc_immune_time = 0.0
		u._hastes.clear()
		u._refresh_haste()
		u.stop()
		u.level = level
		u.talent_picks = {}
		u.recalculate_stats()
		u.max_hp = 2000.0
		u.hp = u.max_hp
		u.armor = 0.0
		u.energy_resist = 0.0
		u.targetable = true
		u.shield = 0.0
		u.global_position = Vector3(-20 + 10 * i, 0, 25)
		u._last_pos = u.global_position
		u.velocity = Vector3.ZERO
		for k in u.ability_order:
			u.ranks[k] = 1
			u._refresh_ability(k)
			u.cooldowns[k] = 0.0
		u.mana = u.max_mana
	c.kit = VoyagerKit.make(c)


func put(u: Champion, x: float, z: float) -> void:
	u.global_position = Vector3(x, 0, z)
	u._last_pos = u.global_position


func pick(level: int, option: int) -> void:
	c.talent_picks[level] = option
	for k in c.ability_order:
		c._refresh_ability(k)


func rank(key: String, r: int) -> void:
	c.ranks[key] = r
	c._refresh_ability(key)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("matriarch", Game.TEAM_BLUE)
	ally = voyager("glass", Game.TEAM_BLUE)
	ally2 = voyager("glass", Game.TEAM_BLUE)
	foe = voyager("rivet", Game.TEAM_RED)
	foe2 = voyager("rivet", Game.TEAM_RED)
	all = [c, ally, ally2, foe, foe2]
	check(c.kit is MatriarchKit, "she has her kit")
	test_numbers()
	test_passive()
	test_kick()
	test_trumpet()
	test_ride()
	test_ride_cut_short()
	test_stampede()
	test_talents()
	test_bot()
	test_online()
	print("Matriarch smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_numbers() -> void:
	var want := {"Q": [75, 115, 155, 195], "W": [55, 85, 115, 145], "E": [50, 80, 110, 140], "R": [150, 250, 350]}
	var share := {"Q": 0.03, "W": 0.03, "E": 0.02, "R": 0.05}
	var wait := {"Q": [10, 9.5, 9, 8.5], "W": [16, 15, 14, 13], "E": [14, 13, 12, 11], "R": [115, 100, 85]}
	var cost := {"Q": 45, "W": 55, "E": 50, "R": 100}
	for a in c.data.abilities:
		var ok := near(a.max_hp_ratio, share[a.key], 0.0001) and near(a.mana_cost, cost[a.key])
		for i in want[a.key].size():
			var at: AbilityData = a.at_rank(i + 1)
			ok = ok and near(at.damage, want[a.key][i]) and near(at.cooldown, wait[a.key][i])
		check(ok, "%s has the design's numbers" % a.display_name)
		var text := AbilityText.effect(a, 1)
		check(not "{" in text and not "  " in text, "its tooltip is filled in: " + text)
	check(AbilityText.passive_text(c.data.passive) == "Chasing an enemy Voyager who is moving away from you within 10 m gives you +12% move speed. Your attacks on them deal 15 (+4 per level) (+1.5% max health) bonus energy damage.", "the passive's text: " + AbilityText.passive_text(c.data.passive))


func test_passive() -> void:
	clear(6)
	put(c, 0, 0)
	put(foe, 6, 0)
	var plain := c.current_move_speed()
	run(0.2)
	check(not c.kit.chasing, "nobody runs: no chase")
	foe.order_move(Vector3(20, 0, 0))
	run(0.1)
	check(not c.kit.chasing, "she stands still: no chase")
	c.order_move(Vector3(20, 0, 0))
	run(0.2)
	check(c.kit.chasing and near(c.current_move_speed(), plain * 1.12, 0.02), "chasing gives +12%% move speed (%.2f, was %.2f)" % [c.current_move_speed(), plain])
	c.order_move(Vector3(-20, 0, 0))
	run(0.3)
	check(not c.kit.chasing, "running the other way isn't a chase")
	put(c, 0, 0)
	put(foe, 13, 0)
	foe.order_move(Vector3(30, 0, 0))
	c.order_move(Vector3(20, 0, 0))
	run(0.3)
	check(not c.kit.chasing, "too far away: no chase")
	# Attacks: 15 + 4 per level after 1 + 1.5% of her max health.
	clear(6)
	put(c, 0, 0)
	put(foe, 1.5, 0)
	run(0.1)
	var before := foe.hp
	c._on_attack_landed(foe, 10.0)
	check(is_equal_approx(foe.hp, before), "an attack on someone standing still has no bonus")
	foe.order_move(Vector3(20, 0, 0))
	run(0.1)
	before = foe.hp
	c._on_attack_landed(foe, 10.0)
	check(near(before - foe.hp, 15 + 20 + 0.015 * c.max_hp, 0.5), "an attack on a runner deals %.1f more" % (before - foe.hp))
	before = foe.hp
	c._on_attack_landed(foe, 0.0)
	check(is_equal_approx(foe.hp, before), "a parried attack has no bonus")


func test_kick() -> void:
	clear()
	put(c, 0, 0)
	put(foe, 2, 0)
	put(foe2, -2, 0)
	var before := foe2.hp
	check(c.cast("Q", Vector3(5, 0, 0)), "Hind Kick goes off")
	check(is_equal_approx(foe.hp, foe.max_hp), "whoever is in front is safe")
	check(near(before - foe2.hp, 75 + 0.03 * c.max_hp, 0.5), "whoever is behind takes %.1f" % (before - foe2.hp))
	run(0.5)
	check(near(foe2.global_position.x, -5.0, 0.15), "and flies back 3 m (%.2f)" % foe2.global_position.x)
	clear()
	put(c, 0, 0)
	put(foe, 0, 2)
	c.cast("Q", Vector3(5, 0, 0))
	check(is_equal_approx(foe.hp, foe.max_hp), "whoever is beside her is safe")


func test_trumpet() -> void:
	clear()
	put(c, 0, 0)
	put(foe, 2.5, 0)
	put(foe2, 6, 0)
	check(c.cast("W", Vector3(5, 0, 0)), "Trumpet goes off")
	c.order_move(Vector3(-20, 0, 0))
	run(0.3)
	check(near(c.global_position.length(), 0.0) and not c.can_cast("Q") and is_equal_approx(foe.hp, foe.max_hp), "she is held in place while she rears up")
	var before := foe.hp
	run(0.22)
	check(near(before - foe.hp, 55 + 0.03 * c.max_hp, 0.5) and foe.is_frightened(), "the stamp deals %.1f and frightens" % (before - foe.hp))
	check(is_equal_approx(foe2.hp, foe2.max_hp) and not foe2.is_frightened(), "but not from 6 m away")
	foe.take_damage(50.0, c)
	check(foe.is_frightened(), "damage doesn't end the fright")
	run(0.45)
	check(foe.global_position.x > 3.5 and not foe.can_cast("Q"), "they run away from her (%.1f)" % foe.global_position.x)
	run(0.2)
	check(not foe.is_frightened() and not foe.is_slowed(), "for 0.6 s")
	rank("W", 4)
	check(near(c.kit.num("W", "fright"), 0.9), "0.9 s at rank 4")
	for what in ["stun", "knock", "death"]:
		clear()
		put(c, 0, 0)
		put(foe, 2.5, 0)
		c.cast("W", Vector3(5, 0, 0))
		run(0.2)
		match what:
			"stun": c.apply_stun(0.3)
			"knock": c.knock_to(Vector3(-1, 0, 0), 12.0)
			"death": c.die(foe)
		run(0.5)
		check(is_equal_approx(foe.hp, foe.max_hp) and not c.kit.move_locked(), "a %s stops the call" % what)


func test_ride() -> void:
	clear()
	put(c, 0, 0)
	put(ally, 2.5, 0.3)
	put(ally2, 4, 0)
	put(foe, 5, 0.6)
	put(foe2, 5, 4)
	var before := foe.hp
	check(c.cast("E", Vector3(3, 0, 0)), "Ride Along goes off")
	run(0.32)
	check(ally.carry != null and ally.carry.host == c and ally.carry.mode == Carry.RIDE, "the first ally on the way is lifted")
	check(ally2.carry == null, "the second is not")
	check(ally.can_cast("Q"), "the rider can cast")
	run(0.4)
	check(near(c.global_position.x, 7.0, 0.1), "she runs 7 m, wherever the cursor is (%.2f)" % c.global_position.x)
	check(near(before - foe.hp, 50 + 0.02 * c.max_hp, 1.5) and is_equal_approx(foe2.hp, foe2.max_hp), "whoever she passes takes %.1f, once" % (before - foe.hp))
	check(ally.carry == null and Game.flat_dist(ally.global_position, c.global_position) < 2.0 and Game.flat_dist(ally.global_position, c.global_position) > 0.8, "the rider steps off beside her")
	check(near(ally.current_move_speed(), ally.move_speed * 1.2, 0.05), "20% faster")
	run(2.1)
	check(near(ally.current_move_speed(), ally.move_speed, 0.05), "for 2 s")
	clear()
	put(c, 0, 0)
	c.apply_root(1.0)
	check(not c.can_cast("E") and c.can_cast("Q"), "a root stops the run, not the kick")


func test_ride_cut_short() -> void:
	clear()
	put(c, 0, 0)
	put(ally, 1.5, 0)
	c.cast("E", Vector3(5, 0, 0))
	run(0.12)
	ally.order_move(Vector3(0, 0, 10))
	check(ally.carry != null, "no stepping off right away")
	run(0.2)
	ally.order_move(Vector3(ally.global_position.x, 0, 10))
	check(ally.carry == null and c.dashing, "then walking steps off early")
	run(0.6)
	check(ally.global_position.z > 1.0 and ally.carry == null, "and she runs on without them")
	for what in ["knock", "death", "rider"]:
		clear()
		put(c, 0, 0)
		put(ally, 1.5, 0)
		c.cast("E", Vector3(5, 0, 0))
		run(0.2)
		var on := ally.carry != null
		match what:
			"knock": c.knock_to(Vector3(0, 0, 3), 12.0)
			"death": c.die(foe)
			"rider": ally.die(foe)
		run(0.2)
		check(on and ally.carry == null and (c.kit._run == null or what == "rider"), "a %s in the middle lets the rider go" % what)
	run(0.6)
	check(c.kit._run == null and c.kit._riders.is_empty(), "and nothing is left over")


func test_stampede() -> void:
	clear()
	put(c, 0, 0)
	put(foe, 5, 1)
	put(foe2, 5, 5)
	check(c.cast("R", Vector3(3, 0, 0)), "Stampede goes off")
	run(0.55)
	check(is_equal_approx(foe.hp, foe.max_hp), "the herd takes 0.6 s to come")
	var herd: KitZone = KitZone.active[0]
	run(0.75)
	# Rivet heals a little by himself in that time.
	check(near(foe.max_hp - foe.hp, 150 + 0.05 * c.max_hp, 2.5), "it deals %.1f, once" % (foe.max_hp - foe.hp))
	check(is_equal_approx(foe2.hp, foe2.max_hp), "someone beside the lane is safe")
	check(foe.is_frightened(), "and frightens")
	run(0.6)
	check(foe.global_position.x > 7.0 and near(foe.global_position.z, 1.0, 0.3), "they run the way the herd runs (%s)" % foe.global_position)
	run(1.0)
	check(not foe.is_frightened() and herd.is_queued_for_deletion(), "for 1.25 s, and the herd is gone")
	clear()
	put(c, 0, 0)
	put(foe, 12.5, 0)
	put(foe2, 14.5, 0)
	c.cast("R", Vector3(3, 0, 0))
	run(0.3)
	c.die(foe2)
	run(1.6)
	check(foe.hp < foe.max_hp and is_equal_approx(foe2.hp, foe2.max_hp), "13 m long, and it runs on without her")


func test_talents() -> void:
	clear(25)
	put(c, 0, 0)
	put(foe2, -2, 0)
	pick(10, 0)
	c.cast("Q", Vector3(5, 0, 0))
	run(0.6)
	check(near(foe2.global_position.x, -6.0, 0.15), "Long Kick: 4 m")
	clear(25)
	pick(10, 1)
	check(near(c.kit.pnum("speed"), 0.18, 0.001), "Long Road: 18%")
	clear(25)
	put(c, 0, 0)
	put(foe, 4.0, 0)
	pick(15, 0)
	c.cast("W", Vector3(5, 0, 0))
	run(0.55)
	check(near(c.abilities["W"].radius, 3.75) and foe.is_frightened(), "Long Call: 3.75 m")
	clear(25)
	put(c, 0, 0)
	put(ally, 1.5, 0)
	put(ally2, 2.5, 0)
	pick(15, 1)
	c.cast("E", Vector3(5, 0, 0))
	run(0.35)
	check(Carry.riders_of(c).size() == 2 and Game.flat_dist(ally.global_position, ally2.global_position) > 0.4, "Second Rider: two allies, each on a seat")
	run(0.5)
	check(ally.carry == null and ally2.carry == null and Game.flat_dist(ally.global_position, ally2.global_position) > 1.0, "and both step off")
	clear(25)
	put(c, 0, 0)
	put(foe, 2, 0)
	pick(20, 0)
	c.cast("W", Vector3(5, 0, 0))
	run(0.55)
	check(foe.is_frightened() and not foe.is_slowed(), "Ringing Ears waits for the fright to end")
	run(0.7)
	check(not foe.is_frightened() and near(foe.slow_pct, 0.3, 0.001), "then slows by 30%")
	run(1.6)
	check(not foe.is_slowed(), "for 1.5 s")
	clear(25)
	put(c, 0, 0)
	pick(20, 1)
	c.cast("E", Vector3(5, 0, 0))
	run(1.0)
	check(near(c.global_position.x, 9.5, 0.1), "Open Range: 9.5 m")
	clear(25)
	put(c, 0, 0)
	put(foe, 6, 3.4)
	c.cast("R", Vector3(3, 0, 0))
	run(1.6)
	check(is_equal_approx(foe.hp, foe.max_hp), "3.4 m to the side is safe")
	clear(25)
	put(c, 0, 0)
	put(foe, 6, 3.4)
	pick(25, 0)
	c.cast("R", Vector3(3, 0, 0))
	run(1.6)
	check(foe.hp < foe.max_hp, "Whole Herd reaches it")
	clear(25)
	put(c, 0, 0)
	put(foe, 3, 0)
	pick(25, 1)
	c.cast("R", Vector3(3, 0, 0))
	run(1.1)
	var before := foe.hp
	foe.take_damage(100.0, c)
	check(foe.is_frightened() and near(before - foe.hp, 110.0, 0.5), "Blind Panic: 10%% more (%.1f)" % (before - foe.hp))
	before = foe.hp
	foe.take_damage(100.0, ally)
	check(near(before - foe.hp, 110.0, 0.5), "from her friends too (%.1f)" % (before - foe.hp))
	run(1.4)
	before = foe.hp
	foe.take_damage(100.0, c)
	check(near(before - foe.hp, 100.0, 0.5), "until it ends")


func test_bot() -> void:
	var ai := BotAI.new()
	ai.champ = c
	c.add_child(ai)
	ai.set_physics_process(false)
	clear(8)
	put(c, 0, 0)
	put(foe, 2.0, 0)
	put(ally, 3.5, 0)
	ally.data = load("res://data/vesper.tres")
	ai.enemy = foe
	c.cooldowns["R"] = 99.0
	check(c.kit.bot(ai, 1.0) and c.cooldowns["W"] > 1.0, "a bot calls when an enemy is on its Marksman")
	ally.data = load("res://data/glass.tres")
	clear(8)
	put(c, 0, 0)
	put(foe, 6, 0)
	put(foe2, 9, 1)
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and c.cooldowns["R"] > 1.0, "a bot sends the herd through two enemies")
	clear(8)
	put(c, 0, 0)
	put(ally, 3, 0)
	put(foe, 8, 0)
	c.cooldowns["R"] = 99.0
	c.cooldowns["W"] = 99.0
	check(c.kit.bot(ai, 1.0) and c.dashing, "a bot carries a melee friend into the fight")
	clear(8)
	put(c, 0, 0)
	put(foe, 2, 0)
	c.cooldowns["R"] = 99.0
	c.cooldowns["W"] = 99.0
	var before := foe.hp
	check(c.kit.bot(ai, 0.2) and foe.hp < before, "a hurt bot turns its back and kicks")
	clear(8)
	put(c, 0, 0)
	put(foe, 4, 0)
	for k in ["Q", "W", "R"]:
		c.cooldowns[k] = 99.0
	c.cast("E", c.global_position)
	clear(8)
	put(c, 0, 0)
	put(foe, 4, 0)
	for k in ["Q", "W", "R"]:
		c.cooldowns[k] = 99.0
	check(c.kit.bot(ai, 0.2) and c._dash_target.z > 3.0, "a losing bot runs home")
	ai.free()


func test_online() -> void:
	clear()
	put(c, 0, 0)
	put(ally, 1.5, 0)
	put(foe, 6, 0)
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe]:
		u.set_meta("net_id", id)
		var copy := voyager(u.data.id(), u.team)
		copy.global_position = Vector3(30, 0, 30)
		copy.puppet = true
		units[id] = copy
		id += 1
	c.cast("R", Vector3(5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.25)
	c.kit.chasing = true
	foe.apply_fright(c, 1.0)
	var sent: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	client._apply_kits(sent)
	check(units[1].kit.chasing, "the chase arrives")
	check(units[2].carry != null and units[2].carry.host == units[1], "the rider arrives")
	check(units[3].is_frightened(), "fright arrives")
	var seen := KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())
	check(seen.size() == 1 and seen[0] is MatriarchKit.Herd and near(seen[0].front(), KitZone.active[0].front(), 0.3), "the herd arrives, running")
	seen[0]._process(1.0)
	check(units[3].hp == units[3].max_hp, "a client's herd hits nobody")
	client._apply_kits({})
	check(units[2].carry == null and not units[1].kit.chasing and not units[3].is_frightened(), "everything clears when it is over")
	client.free()
	server.free()
