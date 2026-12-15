extends Node3D

var c: Champion
var foes: Array[Champion] = []
var gate: LaneGate
var failures := 0

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.max_hp = 10000
	u.hp = u.max_hp
	u.armor = 0
	return u

func reset() -> void:
	c.cancel_dash()
	c.sapper = SapperKit.new()
	c.position = Vector3.ZERO
	c.rotation.y = 0
	c.talent_picks.clear()
	c._recast_until.clear()
	c.max_hp = c.data.max_hp + 100
	c.hp = c.max_hp - 100
	c.shield = 0
	c.mana = 1000
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
		c.cooldowns[key] = 0
	for i in foes.size():
		var u := foes[i]
		u.position = Vector3.BACK * (2 + i)
		u.hp = u.max_hp
		u.targetable = true
		u.knocked = false
		u.slow_time = 0
	gate.position = Vector3.RIGHT * 20
	gate.hp = gate.max_hp

func pick(level: int, option: int) -> void:
	c.talent_picks[level] = option - 1
	for key in c.ability_order:
		c._refresh_ability(key)

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("sapper", Game.TEAM_BLUE)
	for i in 2:
		foes.append(voyager("glass", Game.TEAM_RED))
	gate = LaneGate.new()
	gate.configure(Game.TEAM_RED, 1000, 0)
	add_child(gate)
	test_hammer()
	test_sticky()
	test_cones()
	test_jump()
	test_target_rules()
	test_recast_state()
	test_talent_text()
	test_demo()
	test_construct()
	test_snapshot()
	test_charge_effects()
	print("Sapper smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))

func test_hammer() -> void:
	reset()
	var hp := c.hp
	var damage := 20 + 4 * (c.level - 1) + 0.3 * c.bonus_attack_damage()
	c.cast("E", foes[0].position)
	check(c.sapper.hammer_left == 4, "casting arms the hammer")
	c.sapper.arm(c)
	c.sapper.attack(c, foes[0])
	check(is_equal_approx(foes[0].max_hp - foes[0].hp, damage), "refresh grants one hammer blow")
	check(is_equal_approx(c.hp - hp, damage * 0.4), "Voyager blow heals for 40%")
	c.sapper.arm(c)
	hp = c.hp
	c.sapper.attack(c, gate)
	check(is_equal_approx(gate.max_hp-gate.hp, damage*1.5) and c.hp == hp, "structure blow deals 150% without healing")
	c.sapper.arm(c)
	c.sapper.tick(c, 4)
	check(c.sapper.hammer_left == 0, "hammer expires after four seconds")

func test_sticky() -> void:
	reset()
	c.ranks.Q = 0
	for i in 3:
		c.sapper.attack(c, gate)
	check(c.sapper.sticky.is_empty(), "unlearned Q cannot plant sticky charges")
	c.ranks.Q = 1
	for i in 6:
		c.sapper.attack(c, gate)
	check(c.sapper.sticky.size() == 1 and c.sapper.attack_count == 3, "one sticky per target, with the next attack banked")
	c.sapper.tick(c, 1.99)
	check(gate.hp == gate.max_hp, "sticky waits two seconds")
	c.sapper.tick(c, 0.02)
	check(is_equal_approx(gate.max_hp - gate.hp, 45), "sticky deals 150% to structures")
	c.sapper.attack(c, gate)
	check(c.sapper.sticky.size() == 1, "banked sticky lands on next hit")
	reset()
	pick(10, 2)
	for i in 2:
		c.sapper.attack(c, gate)
	check(c.sapper.sticky.size() == 1, "Hot Wire plants every second structure hit")

func test_cones() -> void:
	reset()
	foes[0].position.z = 5.9
	foes[1].position.z = 1
	c.cast("Q", Vector3.BACK)
	c.sapper.tick(c, 1.49)
	check(foes[0].hp == foes[0].max_hp, "plant waits for its fuse")
	c.sapper.tick(c, 0.02)
	check(foes[0].hp == foes[0].max_hp-70 and foes[1].hp == foes[1].max_hp and foes[0].slow_time > 0, "cone starts at the plant and slows forward enemies")
	reset()
	pick(10, 1)
	foes[0].position.z = 6.9
	c.cast("Q", Vector3.BACK)
	var mana := c.mana
	var cd: float = c.cooldowns.Q
	check(c.cast("Q", Vector3.LEFT) and c.mana == mana and c.cooldowns.Q == cd and foes[0].hp == foes[0].max_hp-70, "free recast uses planted facing and Bigger Charges range")
	for option in [0, 1, 2]:
		reset()
		if option > 0:
			pick(20, option)
		c.cast("E", Vector3.BACK)
		check(is_equal_approx(c.sapper.incoming(c, foes[0], 100), 40 if option == 1 else 60), "mat frontal reduction")
		foes[1].position = Vector3.FORWARD
		check(c.sapper.incoming(c, foes[1], 100) == 100, "mat leaves rear unguarded")
		if option == 1:
			c.sapper.tick(c, 1.5)
		else:
			c.cast("E", Vector3.BACK)
		check(foes[0].hp == foes[0].max_hp-60 and foes[0].knocked and is_equal_approx(Game.flat_dist(foes[0]._knock_target, foes[0].position), 2.5 if option == 2 else 1.5), "mat cone hits and displaces on recast or timeout")

func test_jump() -> void:
	for option in [0, 1, 2]:
		reset()
		if option > 0:
			pick(15, option)
		c.cast("W", Vector3.BACK * 12)
		var dest := c._dash_target
		check(is_equal_approx(dest.z, 6.5 if option == 1 else 5.0), "jump range respects High Jump")
		foes[0].position = dest
		c._tick_dash(c.abilities.W.leap_seconds + 0.01)
		check(foes[0].hp == foes[0].max_hp-50 and foes[0].slow_time > 0, "jump hits and slows on landing")
		check(is_equal_approx(c.shield, 60 + 0.06 * c.bonus_health() if option == 2 else 0.0), "Soft Landing shield")

func test_target_rules() -> void:
	reset()
	var core := CoreStructure.new()
	core.configure(Game.TEAM_RED)
	add_child(core)
	core.position = Vector3.LEFT * (core.radius + c.radius + 0.1)
	check(SapperKit.pick(c, core.position) == core, "R can select an enemy core from outside its collision radius")
	core.free()
	var ward := Ward.new()
	ward.team = Game.TEAM_RED
	ward.is_ward = true
	add_child(ward)
	ward.position = Vector3.BACK
	var hp := ward.hp
	c.sapper.arm(c)
	c.sapper.attack(c, ward)
	check(ward.hp == hp and c.sapper.hammer_left > 0 and c.sapper.attack_count == 0, "ward receives no hammer or sticky proc")
	c.sapper.land(c, c.abilities.W)
	check(ward.hp == hp, "landing does not damage wards")
	ward.free()
	gate.position = Vector3.BACK * 3
	c.cast("E",gate.position)
	c.cast("E",gate.position)
	check(gate.hp == gate.max_hp, "mat cannot hit an enemy gate")
	c.cast("Q",gate.position)
	c.cast("Q",gate.position)
	check(gate.hp == gate.max_hp, "active Q cone ignores structures")
	c.cast("R", foes[0].position)
	c.sapper.tick(c, 3)
	check(gate.hp == gate.max_hp and foes[0].hp < foes[0].max_hp, "demolition splash ignores structures beside its victim")
	gate.position = Vector3.RIGHT * 20
	var wall := Construct.new()
	wall.kind = "blast"
	wall.a = Vector3(2,0,-3)
	wall.b = Vector3(2,0,3)
	wall._up = true
	Construct.barriers.append(wall)
	c.cast("W",Vector3.RIGHT*5)
	c._tick_dash(c.abilities.W.leap_seconds + 0.01)
	check(c.position.x > 0 and c.position.x < 2, "Blast Jump lands before a Blast Wall")
	Construct.barriers.erase(wall)
	wall.free()
	reset()
	var tower := Tower.new()
	tower.configure(Game.TEAM_RED)
	tower.position = Vector3.RIGHT * 4
	add_child(tower)
	Game.invalidate_walk_obstacles()
	c.cast("W", tower.position)
	c._tick_dash(c.abilities.W.leap_seconds + 0.01)
	check(c.position.x > 0 and Game.flat_dist(c.position, tower.position) >= tower.radius + c.radius - 0.001, "Blast Jump lands outside a tower footprint")
	tower.free()

func test_recast_state() -> void:
	reset()
	c.cast("Q",Vector3.RIGHT)
	c.recall_left = 3
	check(c.cast("Q",Vector3.RIGHT) and not c.is_recalling(), "recast cancels recall")
	var local := NetChampion.new()
	local._recast_until.Q = Game.match_time + 1
	local._sapper_recast_guard.Q = Time.get_ticks_usec()+1000000
	local.sync_sapper_recast("Q", 0)
	check(local._recast_until.has("Q"), "stale closed snapshot preserves predicted first tap")
	local._recast_until.erase("Q")
	local.sync_sapper_recast("Q", Game.match_time+1)
	check(not local._recast_until.has("Q"), "stale open snapshot cannot rearm a spent recast")
	local._sapper_recast_guard.erase("Q")
	local.sync_sapper_recast("Q", Game.match_time+1)
	check(local._recast_until.Q > Game.match_time, "authoritative window reconciles after prediction")
	local.free()

func test_talent_text() -> void:
	reset()
	pick(10,2)
	pick(15,2)
	pick(20,2)
	pick(25,2)
	check(AbilityText.effect(c.base_abilities.Q,1,false,c.abilities.Q).contains("every 2 attacks"), "Hot Wire tooltip uses structure attack count")
	check(AbilityText.effect(c.base_abilities.W,1,false,c.abilities.W).contains("shield for 60"), "Soft Landing tooltip shows shield")
	check(AbilityText.effect(c.base_abilities.E,1,false,c.abilities.E).contains("back 2.5 m"), "Shrapnel Mat tooltip shows learned knockback")
	check(AbilityText.effect(c.base_abilities.R,1,false,c.abilities.R).contains("75%"), "Daisy Chain tooltip shows learned splash")

func test_demo() -> void:
	for option in [0, 1, 2]:
		reset()
		if option > 0:
			pick(25, option)
		var target := foes[0]
		foes[1].position.z = 4.5 if option == 2 else 3.5
		c.cast("R", target.position)
		var fuse := c.sapper.demo_left
		check(fuse == (2 if option == 1 else 3), "initial demolition fuse")
		c.sapper.hammer_left = 0
		c.sapper.attack(c, target)
		AbilityRunner.hit(c, target, 1, c.abilities.Q)
		check(c.sapper.demo_left == fuse-1, "attack and ability hit each shorten the fuse")
		var hp := target.hp
		c.sapper.tick(c, fuse)
		check(is_equal_approx(hp-target.hp, 150+0.1*target.max_hp), "primary Voyager takes max-health damage")
		check(is_equal_approx(foes[1].max_hp-foes[1].hp, 150*(0.75 if option == 2 else 0.5)), "splash excludes max health and respects Daisy Chain")
	reset()
	c.cast("R", foes[0].position)
	foes[0].targetable = false
	c.sapper.tick(c, 0.1)
	foes[0].position.z = 50
	c.sapper.tick(c, 3)
	check(foes[0].hp == foes[0].max_hp and foes[1].hp == foes[1].max_hp-75, "dropped charge splashes from its last position")
	for rank in [1,2,3]:
		reset()
		gate.position = Vector3.RIGHT
		c.ranks.R = rank
		c._refresh_ability("R")
		c.cast("R", gate.position)
		c.sapper.tick(c, 3)
		check(is_equal_approx(gate.max_hp-gate.hp, 300+150*(rank-1)), "flat structure damage by rank")
	reset()
	gate.position = Vector3.RIGHT
	gate.hp = 10
	c.cast("R", gate.position)
	c.sapper.tick(c, 3)
	check(gate.hp == 1 and gate.alive, "structure survives without allied minion")
	var m := Minion.new()
	m.configure("melee", c.team)
	add_child(m)
	m.position = gate.position + Vector3.RIGHT * 8
	c.cooldowns.R = 0
	c.cast("R", gate.position)
	c.sapper.tick(c, 3)
	check(not gate.alive, "allied minion at eight meters allows finish")

func test_construct() -> void:
	var turret := TrussBuild.new()
	turret.configure(Game.TEAM_RED, "turret", 250)
	add_child(turret)
	turret.position = c.position + Vector3.LEFT
	c.cooldowns.R = 0
	c.cast("R", turret.position)
	check(c.sapper.demo_target == turret, "enemy Truss turret is a valid primary target")
	c.sapper.attack_count = 0
	var hp := turret.hp
	var fuse := c.sapper.demo_left
	c._on_attack_landed(turret, 50.0)
	check(turret.hp < hp and c.sapper.hammer_left == 0, "landed basic consumes a hammer blow on a Truss build")
	check(c.sapper.attack_count == 1 and c.sapper.demo_left < fuse, "Truss basic stacks sticky charges and shortens demolition")
	pick(10, 2)
	c._on_attack_landed(turret, 50.0)
	check(not c.sapper.sticky.is_empty() and c.sapper.sticky.back().target == turret, "Hot Wire sticks on the second Truss hit")
	c.sapper.tick(c, 3)
	check(not turret.alive, "Truss turret takes structure damage without minion protection")

func test_snapshot() -> void:
	var net := DedicatedServer.new()
	var client := ClientWorld.new()
	c.set_meta("net_id", 45)
	c.sapper.mat_left = 1.25
	c.rotation.y = 0.75
	var replica := voyager("sapper", c.team)
	replica.puppet = true
	client._units = {45:replica}
	client._apply_sapper(net._sapper_state(-1))
	check(replica.sapper.mat_left == 1.25 and replica.rotation.y == 0.75, "snapshot restores mat timer and facing")
	client._apply_sapper([])
	check(replica.sapper.mat_left == 0, "missing mat clears replica")
	net.free()
	client.free()

func test_charge_effects() -> void:
	reset()
	var u := foes[0]
	var server := DedicatedServer.new()
	var collect := func(kind: String, unit, pos: Vector3, info: Dictionary):
		if kind == "passive":
			server._new_fx_events.append(FxDirector.describe(kind, unit, pos, info))
	Game.fx.connect(collect)
	c.cast("R", u.position)
	c.sapper.shorten(c, u)
	c.sapper.detonate(c)
	var count := 0
	for e in server._collect_effects():
		if e.fx.get("pe") in ["demo_plant", "demo_tick", "demo_blow"]:
			count += 1
			check(e.get("visible_target") == u and not server._effects_for(2, u.team, [e]).is_empty(), "charge event follows victim visibility")
			check(is_equal_approx(e.fx.get("pz", -100), u.position.z) and is_equal_approx(e.z, u.position.z), "charge event uses victim coordinates")
	check(count == 3, "all planted demolition effects reached the server")
	reset()
	c.cast("R", u.position)
	u.targetable = false
	c.sapper.tick(c, 0.05)
	c.sapper.tick(c, 0.05)
	var dropped := 0
	for e in server._collect_effects():
		if e.fx.get("pe") == "demo_drop":
			dropped += 1
			check(e.get("visible_target") == u and is_equal_approx(e.fx.pz, u.position.z), "drop identifies the old target and last position")
	check(dropped == 1, "loss of target emits one charge drop")
	reset()
	pick(10, 1)
	c.cast("Q", Vector3.BACK)
	c.cast("Q", Vector3.BACK)
	var cone_radius := 0.0
	for e in server._collect_effects():
		if e.fx.get("pe") == "cone_blow":
			cone_radius = e.fx.get("r", 0.0)
	check(is_equal_approx(cone_radius, 5.0), "Bigger Charges sends the actual cone radius")
	Game.fx.disconnect(collect)
	server.free()
	c.sapper.arm(c)
	u.alive = false
	c.sapper.attack(c, u)
	check(c.sapper.hammer_left > 0 and c.sapper.attack_count == 0, "a killing basic attack preserves Breaching Hammer")
	u.alive = true
	# Renderer: target and ground events draw with Sapper unknown on this client.
	var blind := {"e": "passive", "st": "passive:sapper", "pe": "mat_blow", "unit": null, "px": 1.0, "pz": 2.0, "sx": 1.0, "sz": 1.0, "x": 1.0, "z": 2.0}
	check(SapperFx.is_world_passive(blind) and SapperFx.viewer_sees(blind), "ground blasts are world events shown with Sapper unseen")
	AbilityFx.passive(blind)
	blind.pe = "demo_drop"
	blind.tgt = u
	blind.dur = 1.0
	AbilityFx.passive(blind)
	check(not SapperFx.is_world_passive({"st": "passive:sapper", "pe": "hammer_ready"}), "Breaching Hammer's glow stays on Sapper")
