extends Node3D

var c: Champion
var target: Champion
var other: Champion
var failures := 0

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func spawn(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	return u

func ranks(rank: int) -> void:
	for key in c.ability_order:
		c.ranks[key] = mini(rank, 3) if key == "R" else rank
		c._refresh_ability(key)
		c.cooldowns[key] = 0.0

func ready_foes() -> void:
	for foe in [target, other]:
		foe.hp = 10000
		foe.max_hp = 10000
		foe.armor = 0
		foe.targetable = true
	target.position = Vector3.RIGHT
	other.position = Vector3.RIGHT * 2

func swap() -> bool:
	c.cooldowns.E = 0.0
	return c.cast("E", c.position + Vector3.RIGHT)

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = spawn("gemini", Game.TEAM_BLUE)
	target = spawn("glass", Game.TEAM_RED)
	other = spawn("glass", Game.TEAM_RED)
	ready_foes()
	check(c.attack_range == 1.5 and c.armor == 37 and c.energy_resist == 40, "starts Near with both resist bonuses")
	for rank in range(1, 5):
		ranks(rank)
		var mana := c.mana
		check(swap() and c.mana == mana and c.cooldowns.E == 4.5 - rank * 0.5 and c._attack_cooldown > 0, "free swap resets the attack timer at rank %d" % rank)
		check(c.attack_range == 4.5 and c.projectile_speed > 0 and c.armor == 27 and c.energy_resist == 30, "Far uses ranged attacks and base resists")
		check(is_equal_approx(c.abilities.E.gemini_attack_bonus, 0.2 + rank * 0.1), "Handoff scales by rank")
		check(c.abilities.Q.damage == 60 + 30 * (rank - 1), "Far Splitter scales by rank")
		swap()
		check(c.abilities.Q.damage == 70 + 35 * (rank - 1), "Near Splitter scales by rank")
	ranks(1)
	c.talent_picks[15] = 1
	c._refresh_ability("E")
	swap()
	check(c.gemini.handoff_left == 2, "Full Handoff arms two attacks")
	c.instant_attack = true
	c._release_attack(target)
	check(target.slow_time > 0 and c.gemini.handoff_left == 1, "Far Handoff slows on impact")
	swap()
	c.hp = 200
	c.gemini.attacks = 3
	var hp := target.hp
	var splash_hp := other.hp
	c._release_attack(target)
	var main := c.attack_damage * 1.3
	check(is_equal_approx(hp - target.hp, main + 30.0), "fourth attack stacks Co-Pilot with Handoff")
	check(is_equal_approx(splash_hp - other.hp, main), "Near Handoff cleaves a second enemy")
	check(is_equal_approx(c.hp, 200.0 + (c.max_hp - 200.0) * 0.06), "Near Handoff restores missing health")
	Game.match_time += 3.01
	hp = target.hp
	c._release_attack(target)
	check(is_equal_approx(hp - target.hp, c.attack_damage), "Handoff expires after three seconds")
	c.talent_picks[10] = 1
	c.hp = 200
	c._release_attack(target)
	check(is_equal_approx(c.hp, 200.0 + (c.max_hp - 200.0) * 0.015), "Close Quarters heals on ordinary Near attacks")
	c.talent_picks[10] = 0
	c.talent_picks[15] = 0
	c.talent_picks[20] = 1
	ranks(1)
	check(c.abilities.E.cooldown == 3.0, "Snap Swap cuts cooldown")
	check(c.cast("W", c.position) and c.shield == 130 and c.abilities.W.duration == 2.5, "Heavy Shield adds sixty for 2.5 seconds")
	hp = target.hp
	splash_hp = other.hp
	check(c.cast("Q", Vector3.RIGHT * 8), "Near Q starts")
	c._tick_dash(1.0)
	check(is_equal_approx(c.position.x, 3) and target.hp < hp and other.hp < splash_hp, "Near Q lunges and strikes both enemies in line")
	swap()
	c.cooldowns.W = 0
	c.cast("W", c.position + Vector3.RIGHT)
	c._tick_dash(1.0)
	check(is_equal_approx(c.position.x, 0.0), "ordinary Far Rendezvous hops three metres")
	Game.match_time += 3.01
	check(c.gemini.prepare(c, 100).damage == 100, "the hop attack bonus expires after three seconds")
	c.gemini.attacks = 0
	c.position = Vector3.RIGHT * 3
	c.talent_picks[20] = 0
	c._refresh_ability("W")
	check(c.attack_range == 5.0 and c.cooldowns.Q > 0 and c.cooldowns.W > 0, "Long Barrel extends range and forms share cooldowns")
	c.cooldowns.W = 0
	c.cast("W", c.position + Vector3.RIGHT)
	c._tick_dash(1.0)
	check(is_equal_approx(c.position.x, -1.5), "Long Hop goes 4.5 m backward")
	c.gemini.handoff_left = 0
	hp = target.hp
	c.instant_attack = true
	c._release_attack(target)
	check(is_equal_approx(hp - target.hp, c.attack_damage * 1.4), "Far Rendezvous empowers one attack")
	c.position = Vector3.ZERO
	ready_foes()
	c.cooldowns.Q = 0
	c.cast("Q", Vector3.RIGHT * 8)
	for node in get_children():
		if node is Skillshot:
			node._process(0.3)
	check(target.slow_time > 0 and target.hp < 10000 and other.hp == 10000, "Far Splitter hits only the first enemy")
	c.talent_picks[25] = 1
	ranks(1)
	c.mana = c.max_mana
	check(c.cast("R", c.position), "Undock casts from Far")
	var twin := c.gemini.half
	check(is_instance_valid(twin) and not c.gemini.far and not c.can_cast("E") and c.cooldowns.R == 100, "Undock forces Near and starts its cooldown immediately")
	check(twin.life == 6.0 and is_equal_approx(twin.hp, c.max_hp * 0.3) and twin.armor == c.armor and twin.energy_resist == c.energy_resist and twin.sight_radius == 6, "half inherits health, resists and sight")
	var before := get_child_count()
	twin._simulate(0.9)
	check(get_child_count() == before, "twin waits for first firing interval")
	twin._simulate(0.11)
	var victims := []
	for node in get_children():
		if node is Projectile and node.follow_up:
			victims.append(node.target)
			check(is_equal_approx(node.damage, 30 + 0.45 * c.attack_damage), "twin bolt scales with total KIN")
	check(get_child_count() == before + 2 and victims.has(target) and victims.has(other), "Twin Fire shoots two distinct enemies after one second")
	var server := DedicatedServer.new()
	var client := ClientWorld.new()
	c.set_meta("net_id", 4)
	twin.set_meta("net_id", 5)
	var description := server._describe(twin)
	check(description.kind == "twin" and description.owner == 4, "twin has a distinct online unit kind and owner")
	check(server._gemini_state(-1)[4] == [false, 5, c._recast_until.R], "spectator sees occupied Near form and half")
	var replica := spawn("gemini", c.team)
	replica.puppet = true
	client._units = {4: replica, 5: twin}
	client._apply_gemini({4: [false, 5, c._recast_until.R]})
	check(replica.gemini.half == twin, "client restores the visible half")
	client._apply_gemini({4: [true, -1, 0.0]})
	check(replica.gemini.far and replica.attack_range == 4.5 and replica.gemini.half == null, "client restores Far and clears the half")
	replica.free()
	server.free()
	client.free()
	c.position = Vector3.RIGHT * 30
	var tower := Tower.new()
	tower.configure(target.team)
	add_child(tower)
	tower.global_position = twin.global_position + Vector3.BACK * 3
	tower._think(0.0)
	check(tower.attack_target == twin, "enemy towers can target the half")
	tower.free()
	c.position = Vector3.RIGHT * 9
	check(c.cast("R", c.position) and c.position == twin.position and c.gemini.half == null and c.cooldowns.R == 100, "recast rejoins without restarting cooldown")
	c.talent_picks[25] = 0
	ranks(1)
	c.mana = c.max_mana
	c.cast("R", c.position)
	twin = c.gemini.half
	check(twin.life == 8.0, "Long Undock lasts eight seconds")
	ready_foes()
	c.position = Vector3.ZERO
	twin.position = c.position
	var child_count := get_child_count()
	twin._simulate(1.0)
	check(get_child_count() == child_count + 1 and get_child(-1) is Projectile and get_child(-1).target == target, "without Twin Fire the half shoots only the nearest Voyager")
	target.position = Vector3.RIGHT * 5.1
	other.position = Vector3.RIGHT * 7
	child_count = get_child_count()
	twin._simulate(1.0)
	check(get_child_count() == child_count, "the half does not fire outside five metres")
	twin._simulate(6.01)
	check(c.alive and c.gemini.half == null and not c.can_cast("R"), "expiry closes the recast")
	ranks(1)
	c.mana = c.max_mana
	c.cast("R", c.position)
	twin = c.gemini.half
	var gold := target.gold
	twin.take_damage(100000.0, target, Unit.DMG_TRUE)
	check(c.alive and target.gold == gold and c.gemini.half == null, "killing the half gives no reward and leaves Gemini alive")
	swap()
	c.die(target)
	c._respawn()
	check(c.alive and not c.gemini.far and c.attack_range == 1.5 and c.gemini.attacks == 0, "respawn restores Near and clears the passive counter")
	# Review fixes (Neon, 12/15).
	check(c.abilities.Q.is_mobility() and c.abilities.R.recast_moves_caster(), "Near Q lunge and the rejoin recast count as movement")
	var base_w: AbilityData = c.data.abilities[1]
	var base_e: AbilityData = c.data.abilities[2]
	check(AbilityText.effect(base_w).contains("70 / 100 / 130 / 160"), "Rendezvous tooltip lists the shield at every rank")
	check(AbilityText.effect(base_e).contains("30 / 40 / 50 / 60"), "Crossover tooltip lists the Handoff bonus at every rank")
	check(AbilityText.describe(base_w, c, 0).replace("\n", " ").contains("70 / 100 / 130 / 160"), "in-match Rendezvous tooltip lists every shield rank")
	check(AbilityText.describe(base_e, c, 0).replace("\n", " ").contains("30 / 40 / 50 / 60"), "in-match Crossover tooltip lists every bonus rank")
	c.position = Vector3.ZERO
	c.cooldowns.Q = 0.0
	c.mana = c.max_mana
	ready_foes()
	target.position = Vector3.RIGHT * 2
	var ward := Ward.new()
	ward.configure(Game.TEAM_RED, target, Shop.get_item("scout_ward"))
	add_child(ward)
	ward.position = Vector3.RIGHT * 1.0
	var ward_hp := ward.hp
	hp = target.hp
	check(c.cast("Q", Vector3.RIGHT * 8), "Near Q starts beside a ward")
	c._tick_dash(1.0)
	check(target.hp < hp and ward.hp == ward_hp, "Near Q passes a ward without hitting it")
	swap()
	check(c.abilities.W.is_mobility() and not c.abilities.Q.is_mobility(), "Far W hop counts as movement; Far Q does not")
	print("%d Gemini failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
