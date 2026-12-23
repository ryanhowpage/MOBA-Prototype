extends Node3D
## Compactor: Nothing Wasted, Scrap Cube and its cube, Climb In, Snap Shut,
## Full Load with its rescue rules, all eight talents, its bots, and what an
## online client is told.

const STEP := 1.0 / 60.0

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion
var foe2: Champion
var kit: CompactorKit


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
	u.spawn_point = Vector3(-30 if team == Game.TEAM_BLUE else 30, 0, 0)
	u.global_position = at
	u.set_process(false)
	u.set_physics_process(false)
	return u


func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in [c, ally, foe, foe2]:
			u._simulate(STEP)
		for n in get_children():
			if (n is Skillshot or n is ConeEffect or n is KitZone) and not n.is_queued_for_deletion():
				n._process(STEP)
		t += STEP


## Everyone healthy, unhurt and out of the way, with every ability ready.
func reset(talents := []) -> void:
	for n in get_children():
		if n is Skillshot or n is ConeEffect or n is KitZone:
			n.set_process(false)
			n.queue_free()
	for u in [c, ally, foe, foe2]:
		if u.carry != null:
			u.carry.finish("test")
		if not u.alive:
			u.revive_at(Vector3.ZERO, 1.0, 1.0, 0.0)
		u.cleanse(0.0)
		u.stun_time = 0.0
		u.slow_time = 0.0
		u.slow_pct = 0.0
		u.knocked = false
		u.dashing = false
		u.shield = 0.0
		u.shield_time = 0.0
		u.max_hp = 2000.0
		u.hp = 2000.0
		u.mana = u.max_mana
		u.armor = 0.0
		u.energy_resist = 0.0
		u.targetable = true
		u.stop()
		for k in u.cooldowns:
			u.cooldowns[k] = 0.0
		u._recast_until.clear()
	kit._drop_windup()
	kit._held_at.clear()
	c.global_position = Vector3.ZERO
	c.rotation.y = PI / 2.0
	ally.global_position = Vector3(-14, 0, 0)
	foe.global_position = Vector3(14, 0, 0)
	foe2.global_position = Vector3(16, 0, 8)
	pick(talents)
	# Round numbers to read the kit's shares against.
	c.permanent_max_hp = 0.0
	c.recalculate_stats()
	c.permanent_max_hp = 2000.0 - c.max_hp
	c.recalculate_stats()
	for u in [c, ally, foe, foe2]:
		u.hp = 2000.0


func pick(names: Array) -> void:
	c.talent_picks.clear()
	for tier in c.data.talents:
		for i in tier.options.size():
			if tier.options[i].display_name in names:
				c.talent_picks[tier.level] = i
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("compactor", Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("glass", Game.TEAM_BLUE, Vector3(-4, 0, 0))
	foe = voyager("glass", Game.TEAM_RED, Vector3(4, 0, 0))
	foe2 = voyager("photon", Game.TEAM_RED, Vector3(8, 0, 0))
	kit = c.kit
	check(kit is CompactorKit, "Compactor has its kit")
	test_data()
	test_passive()
	test_cube()
	test_climb_in()
	test_snap_shut()
	test_full_load()
	test_rescue()
	test_talents()
	test_deaths()
	test_bots()
	test_online()
	print("Compactor smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_data() -> void:
	reset()
	check(c.data.max_hp == 710.0 and c.data.armor == 37.0 and c.data.energy_resist == 31.0 and c.data.move_speed == 3.5, "its base stats")
	for k in ["Q", "W", "E", "R"]:
		for r in 4 if k != "R" else 3:
			c.ranks[k] = r + 1
			c._refresh_ability(k)
			var a: AbilityData = c.abilities[k]
			var want := {"Q": [9.0, 8.5, 8.0, 7.5], "W": [24.0, 22.0, 20.0, 18.0], "E": [11.0, 10.0, 9.0, 8.0], "R": [120.0, 105.0, 90.0]}
			check(near(a.cooldown, want[k][r], 0.01), "%s cooldown at rank %d" % [k, r + 1])
			if k == "W":
				check(near(a.num("shield"), [80.0, 120.0, 160.0, 200.0][r], 0.01), "Climb In shield at rank %d" % (r + 1))
			else:
				check(near(a.damage, {"Q": [65.0, 100.0, 135.0, 170.0], "E": [60.0, 95.0, 130.0, 165.0], "R": [150.0, 250.0, 350.0]}[k][r], 0.01), "%s damage at rank %d" % [k, r + 1])
			if k == "R":
				check(near(a.duration, [1.5, 1.75, 2.0][r], 0.01), "Full Load hold at rank %d" % (r + 1))
	for a in c.data.abilities:
		var text := VoyagerKit.text_of(a, 1)
		check(not "{" in text, "%s tooltip is filled in: %s" % [a.key, text])
	check(AbilityText.passive_text(c.data.passive).contains("1.5%") and AbilityText.passive_text(c.data.passive).contains("8%"), "passive tooltip: " + AbilityText.passive_text(c.data.passive))


func test_passive() -> void:
	reset()
	var scrap := []
	for i in 3:
		var m := Minion.new()
		m.team = Game.TEAM_RED
		add_child(m)
		m.set_process(false)
		m.global_position = Vector3(2 + i, 0, 0) if i < 2 else Vector3(9, 0, 0)
		scrap.append(m)
	c.hp = 1000.0
	kit._next_bite = 0.0
	kit.unit_died(scrap[0], null, false)
	check(near(c.hp, 1030.0), "a minion dying nearby heals 1.5%% (%.1f)" % c.hp)
	kit.unit_died(scrap[1], null, false)
	check(near(c.hp, 1030.0), "at most once every 0.5 s")
	Game.match_time += 0.51
	kit.unit_died(scrap[2], null, false)
	check(near(c.hp, 1030.0), "9 m away is too far")
	kit.unit_died(scrap[1], null, false)
	check(near(c.hp, 1060.0), "then it feeds again")
	foe.global_position = Vector3(3, 0, 0)
	kit.unit_died(foe, null, false)
	check(near(c.hp, 1220.0), "a Voyager heals 8%")
	kit.unit_died(ally, null, false)
	check(near(c.hp, 1220.0), "its own team doesn't feed it")
	c.hp = 1000.0
	Game.match_time += 0.51
	foe.global_position = Vector3(3, 0, 0)
	foe.die(ally)
	check(near(c.hp, 1160.0), "a real death nearby feeds it (%.1f)" % c.hp)
	for m in scrap:
		m.free()


func test_cube() -> void:
	reset()
	foe.global_position = Vector3(5, 0, 0)
	check(c.cast("Q", foe.global_position), "Scrap Cube casts")
	run(0.6)
	check(near(foe.hp, 2000.0 - 65.0 - 60.0, 2.0), "it deals 65 + 3%% max health (%.1f)" % foe.hp)
	check(foe.current_move_speed() < foe.move_speed * 0.75, "and slows")
	check(kit.cubes().size() == 1, "the cube stays on the ground")
	var cube: Node3D = kit.cubes()[0]
	check(Game.flat_dist(cube.global_position, foe.global_position) < 1.5, "where it hit")
	var cd: float = c.cooldowns["Q"]
	c.global_position = cube.global_position
	foe.global_position = Vector3(14, 0, 0)
	run(0.7)
	check(kit.cubes().is_empty() and near(c.shield, 100.0), "eating it shields 5%% max health (%.1f)" % c.shield)
	check(near(cd - c.cooldowns["Q"], 9.0 * 0.4 + 0.7, 0.1), "and returns 40%% of the cooldown (%.2f)" % (cd - c.cooldowns["Q"]))
	reset()
	c.cast("Q", Vector3(0, 0, 8))
	run(0.8)
	check(kit.cubes().size() == 1 and near(kit.cubes()[0].global_position.z, 8.3, 1.0), "a miss leaves the cube at full range")
	ally.global_position = kit.cubes()[0].global_position
	run(0.3)
	check(kit.cubes().size() == 1, "nobody else can eat it")
	run(8.0)
	check(kit.cubes().is_empty(), "it is gone after 8 s")


func test_climb_in() -> void:
	reset()
	check(not c.cast("W", ally.global_position), "no ally in range, no cast")
	ally.global_position = Vector3(-2, 0, 0)
	check(c.cast("W", ally.global_position), "Climb In casts")
	check(kit.holding == CompactorKit.ALLY and kit.held() == ally and not ally.targetable, "the ally is inside")
	ally.take_damage(300.0, foe)
	check(is_equal_approx(ally.hp, 2000.0), "nobody can hit them")
	check(not ally.can_cast("Q"), "they can't act")
	foe.global_position = Vector3(2, 0, 0)
	check(not c.can_cast("R"), "no Full Load while holding someone")
	foe.global_position = Vector3(14, 0, 0)
	c.global_position = Vector3(4, 0, 0)
	run(0.2)
	check(Game.flat_dist(ally.global_position, c.global_position) < 0.3, "they move with it")
	check(c.can_cast("W") and c.cast("W", Vector3(4, 0, 9)), "pressing again spits them out")
	check(kit.holding == CompactorKit.NOBODY and ally.targetable and near(ally.shield, 180.0), "with a shield of 80 + 5%% max health (%.1f)" % ally.shield)
	run(0.5)
	check(near(ally.global_position.z, 5.0, 0.3) and near(ally.global_position.x, 4.0, 0.3), "5 m toward the cursor (%s)" % ally.global_position)
	check(not c.can_cast("W"), "and the cooldown runs")
	reset()
	ally.global_position = Vector3(-2, 0, 0)
	c.cast("W", ally.global_position)
	run(0.3)
	check(not ally.cast("Q", foe.global_position) and kit.holding == CompactorKit.ALLY, "too early to climb out")
	run(0.3)
	ally.cast("E", foe.global_position)
	check(ally.carry == null and kit.holding == CompactorKit.NOBODY and ally.shield > 0.0, "any ability climbs out after 0.5 s, with the shield")
	reset()
	ally.global_position = Vector3(-2, 0, 0)
	c.cast("W", ally.global_position)
	run(0.2)
	c.apply_stun(0.5)
	check(kit.holding == CompactorKit.ALLY, "a stun doesn't drop an ally")
	run(2.4)
	check(kit.holding == CompactorKit.NOBODY and ally.targetable and Game.flat_dist(ally.global_position, c.global_position) < 1.8, "after 2.5 s they step out in front")


func test_snap_shut() -> void:
	reset()
	foe.global_position = Vector3(3, 0, 0)
	foe2.global_position = Vector3(-2, 0, 0)
	check(c.cast("E", foe.global_position), "Snap Shut casts")
	run(0.4)
	check(near(foe.hp, 2000.0 - 60.0 - 60.0, 2.0), "it deals 60 + 3%% max health (%.1f)" % foe.hp)
	check(near(foe.global_position.x, 1.5, 0.25), "and drags 1.5 m closer (%.2f)" % foe.global_position.x)
	check(is_equal_approx(foe2.hp, 2000.0), "behind it is safe")


func load_up(on: Champion, at := Vector3(2, 0, 0)) -> void:
	on.global_position = at
	check(c.cast("R", at), "Full Load casts")
	run(0.52)


func test_full_load() -> void:
	reset()
	load_up(foe)
	foe.hp = 30.0
	run(1.0)
	check(not foe.alive, "a press can kill")
	foe.revive_now()
	check(foe.targetable and foe.carry == null, "and they come back as a normal target")
	reset()
	load_up(foe)
	c.apply_fright(foe2, 0.1)
	check(kit.holding == CompactorKit.NOBODY and foe.targetable, "fright frees them")
	c.cleanse(0.0)
	reset()
	check(not c.cast("R", foe.global_position), "nobody in range, no cast")
	foe.global_position = Vector3(2, 0, 0)
	check(c.cast("R", foe.global_position) and foe.targetable, "Full Load winds up first")
	check(not c.can_cast("W"), "no Climb In during the wind-up")
	run(0.52)
	check(kit.holding == CompactorKit.ENEMY and kit.held() == foe and not foe.targetable and not foe.can_cast("Q"), "after 0.5 s they are inside")
	check(near(c.current_move_speed(), 3.5 * 0.8, 0.05), "it walks 20%% slower (%.2f)" % c.current_move_speed())
	foe.take_damage(400.0, ally)
	check(is_equal_approx(foe.hp, 2000.0), "its team can't hit them")
	foe.take_damage(400.0, c)
	check(is_equal_approx(foe.hp, 2000.0), "and nothing of its own but the press does")
	c.global_position = Vector3(0, 0, 3)
	run(0.2)
	check(Game.flat_dist(foe.global_position, c.global_position) < 0.3, "they move with it")
	check(not c.cast("W", ally.global_position), "one Voyager at a time")
	check(c.cast("R", Vector3(-9, 0, 3)) and kit.holding == CompactorKit.ENEMY, "pressing again aims the throw and lets nobody out")
	run(0.7)
	check(near(foe.hp, 2000.0 - 135.0, 2.0), "the first press (%.1f)" % foe.hp)
	run(0.7)
	check(kit.holding == CompactorKit.NOBODY and near(foe.hp, 2000.0 - 150.0 - 120.0, 3.0), "both presses deal 150 + 6%% max health (%.1f)" % foe.hp)
	run(0.3)
	check(near(foe.global_position.x, -4.0, 0.4), "thrown 4 m where it aimed (%s)" % foe.global_position)
	check(foe.current_move_speed() < foe.move_speed * 0.65, "and slowed by 40%")
	reset()
	foe.global_position = Vector3(2, 0, 0)
	c.cast("R", foe.global_position)
	run(0.2)
	c.apply_stun(0.3)
	run(0.6)
	check(kit.holding == CompactorKit.NOBODY and foe.targetable and c.cooldowns["R"] > 100.0, "a stun in the wind-up stops it")
	reset()
	foe.global_position = Vector3(2, 0, 0)
	c.cast("R", foe.global_position)
	run(0.2)
	foe.global_position = Vector3(9, 0, 0)
	run(0.5)
	check(kit.holding == CompactorKit.NOBODY, "someone who dashed away is not taken")
	reset()
	foe.global_position = Vector3(2, 0, 0)
	foe.targetable = false
	check(not c.cast("R", foe.global_position), "an untargetable enemy can't be taken")
	reset()
	foe.global_position = Vector3(2, 0, 0)
	c.cast("R", foe.global_position)
	run(0.2)
	foe.die(ally)
	run(0.4)
	check(c.cooldowns["R"] == 0.0 and is_equal_approx(c.mana, c.max_mana), "if they die first, it gets the cooldown and mana back")


func test_rescue() -> void:
	reset()
	load_up(foe)
	foe2.global_position = Vector3(3, 0, 3)
	c.take_damage(150.0, foe2, Unit.DMG_TRUE)
	check(kit.holding == CompactorKit.ENEMY and near(kit.strain, 0.75, 0.02), "7.5%% of its health is not enough (%.2f)" % kit.strain)
	c.take_damage(60.0, foe2, Unit.DMG_TRUE)
	check(kit.holding == CompactorKit.NOBODY and foe.targetable and foe.carry == null, "10% frees them at once")
	check(foe.current_move_speed() > foe.move_speed * 0.95, "without the slow")
	for what in ["stun", "knock", "sleep", "fright"]:
		reset()
		load_up(foe)
		match what:
			"stun":
				c.apply_stun(0.5)
			"knock":
				c.apply_knockup(0.5)
			"sleep":
				c.sleep_immune_until = 0.0
				c.apply_sleep(foe2, 0.5)
			"fright":
				c.apply_fright(foe2, 0.5)
		check(kit.holding == CompactorKit.NOBODY and foe.targetable, "a %s frees them" % what)
	reset()
	load_up(foe)
	c.apply_root(0.5)
	check(kit.holding == CompactorKit.ENEMY, "a root doesn't")


func test_talents() -> void:
	reset(["Second Helping", "Wide Doors", "Padded Bin", "Locked Doors"])
	check(near(c.abilities["Q"].num("eat_refund"), 0.6, 0.001), "Second Helping returns 60%")
	check(near(c.abilities["E"].cone_angle, 100.0, 0.01), "Wide Doors opens to 100 degrees")
	foe.global_position = Vector3(cos(deg_to_rad(45)), 0, sin(deg_to_rad(45))) * 3.0
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	check(foe.hp < 2000.0, "and hits at 45 degrees")
	ally.global_position = Vector3(-2, 0, 0)
	ally.hp = 1000.0
	c.cast("W", ally.global_position)
	check(near(ally.hp, 1200.0), "Padded Bin heals 10%% (%.1f)" % ally.hp)
	reset(["Locked Doors"])
	load_up(foe)
	c.take_damage(300.0, foe2, Unit.DMG_TRUE)
	check(kit.holding == CompactorKit.ENEMY, "Locked Doors holds past 10%")
	c.take_damage(30.0, foe2, Unit.DMG_TRUE)
	check(kit.holding == CompactorKit.NOBODY, "and gives at 16%")
	reset(["Hard Pack", "Heavy Hinge", "Long Toss", "Empty Bin"])
	check(near(c.abilities["Q"].slow_pct, 0.45, 0.001), "Hard Pack slows by 45%")
	foe.global_position = Vector3(3, 0, 0)
	c.cast("E", foe.global_position)
	run(0.05)
	check(foe.is_stunned(), "Heavy Hinge stuns")
	run(0.6)
	check(not foe.is_stunned(), "for 0.5 s")
	ally.global_position = Vector3(-2, 0, 0)
	c.cast("W", ally.global_position)
	run(0.1)
	c.cast("W", Vector3(0, 0, 20))
	run(0.7)
	check(near(ally.global_position.z, 8.0, 0.4), "Long Toss throws 8 m (%s)" % ally.global_position)
	reset(["Empty Bin"])
	load_up(foe)
	run(1.6)
	var cd: float = c.cooldowns["R"]
	foe.die(c)
	check(near(cd - c.cooldowns["R"], 60.0, 0.5), "Empty Bin returns half of the cooldown (%.1f)" % (cd - c.cooldowns["R"]))
	reset(["Empty Bin"])
	load_up(foe)
	run(1.6)
	run(5.2)
	cd = c.cooldowns["R"]
	foe.die(c)
	check(near(cd, c.cooldowns["R"], 0.01), "but not after 5 s")


func test_deaths() -> void:
	reset()
	load_up(foe)
	c.die(foe2)
	check(foe.carry == null and foe.targetable and kit.holding == CompactorKit.NOBODY, "its death lets an enemy out")
	reset()
	ally.global_position = Vector3(-2, 0, 0)
	c.cast("W", ally.global_position)
	c.die(foe2)
	check(ally.carry == null and ally.targetable and ally.shield > 0.0, "and an ally, with the shield")
	reset()
	foe.hp = 100.0
	c.hp = 1000.0
	load_up(foe)
	run(1.0)
	check(not foe.alive and kit.holding == CompactorKit.NOBODY, "the press can kill")
	check(c.hp > 1150.0, "and that feeds it (%.1f)" % c.hp)
	reset()
	foe.global_position = Vector3(2, 0, 0)
	c.cast("R", foe.global_position)
	c.die(foe2)
	run(0.7)
	check(foe.carry == null and foe.targetable, "dying in the wind-up stops Full Load")
	reset()
	c.cast("Q", Vector3(8, 0, 0))
	c.die(foe2)
	run(0.8)
	check(kit.cubes().size() == 1, "a cube in the air still lands")


func test_bots() -> void:
	reset()
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_process(false)
	ally.global_position = Vector3(-2, 0, 0)
	ally.hp = 400.0
	foe.global_position = Vector3(1, 0, 0)
	ai.enemy = foe
	check(kit.bot(ai, 1.0) and kit.holding == CompactorKit.ALLY, "a bot swallows a hurt ally with an enemy close")
	run(2.2)
	check(kit.bot_urgent(ai) and kit.holding == CompactorKit.NOBODY, "and spits them out before time is up")
	run(0.6)
	check(ally.global_position.x < c.global_position.x - 3.0, "toward home (%.1f)" % ally.global_position.x)
	reset()
	foe.global_position = Vector3(2, 0, 0)
	ai.enemy = foe
	check(kit.bot(ai, 1.0) and c.cooldowns["E"] > 0.0 and c.cooldowns["R"] == 0.0, "alone it uses Snap Shut, not Full Load")
	reset()
	foe.global_position = Vector3(2, 0, 0)
	foe2.global_position = Vector3(2, 0, 1)
	foe2.stats.damage_to_champions[0] = 900.0
	ally.global_position = Vector3(-4, 0, 0)
	var third := voyager("rime", Game.TEAM_BLUE, Vector3(-3, 0, 2))
	check(kit.bot(ai, 1.0) and kit.prey == foe2, "with two allies near it loads the enemy who dealt the most")
	third.queue_free()
	Game.units.erase(third)
	reset()
	ai.enemy = null
	kit.drop_cube(Vector3(4, 0, 0), c.abilities["Q"])
	check(kit.bot(ai, 1.0) and c.move_target != null, "it walks to a cube nearby")
	ai.free()


func test_online() -> void:
	reset()
	load_up(foe)
	c.take_damage(100.0, foe2, Unit.DMG_TRUE)
	kit.drop_cube(Vector3(5, 0, 5), c.abilities["Q"])
	var server := DedicatedServer.new()
	var units := {}
	var id := 1
	for u in [c, ally, foe]:
		u.set_meta("net_id", id)
		var copy := voyager(u.data.id(), u.team, u.global_position)
		copy.puppet = true
		units[id] = copy
		id += 1
	var everyone := Game.units.duplicate()
	var sent: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	run(1.6)
	kit.cubes()[0].finish()
	var later: Dictionary = bytes_to_var(var_to_bytes(server._kits_state(c.team)))
	var client := ClientWorld.new()
	add_child(client)
	# A client clears the list of units when it starts.
	Game.units.assign(everyone)
	client.set_process(false)
	client._units = units
	client._apply_kits(sent)
	var twin: CompactorKit = units[1].kit
	check(twin.holding == CompactorKit.ENEMY and near(twin.strain, 0.5, 0.02), "a client knows it holds an enemy and how close the rescue is")
	check(twin.held() == units[3] and units[3].pad_locked(), "and who is inside")
	check(near(units[1].current_move_speed(), 2.8, 0.05), "and walks it slower")
	var seen := KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())
	check(seen.size() == 1 and seen[0] is CompactorKit.ScrapCube, "the cube arrives")
	client._apply_kits(later)
	check(twin.holding == CompactorKit.NOBODY and units[3].carry == null, "and everything clears afterwards")
	client.free()
	server.free()
