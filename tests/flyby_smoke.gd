extends Node3D

const STEP := 1.0 / 60.0

var c: Champion
var foes: Array[Champion] = []
var ally: Champion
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
	c.flyby = FlybyKit.new()
	c.kit._stop()
	c.cancel_dash()
	c.rotation.y = 0
	c.position = Vector3.ZERO
	c.talent_picks.clear()
	c._recast_until.clear()
	c.max_hp = c.data.max_hp + 100
	c.hp = c.max_hp
	c.shield = 0
	c.mana = 1000
	c.stasis_time = 0
	c.targetable = true
	c.damage_cut_time = 0
	c._hastes.clear()
	c._refresh_haste()
	ally.position = Vector3.BACK * 40
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
		c.cooldowns[k] = 0
	for i in foes.size():
		var u := foes[i]
		u.position = Vector3.RIGHT * (3 + i * 2)
		u.hp = u.max_hp
		u.knocked = false
		u.stun_time = 0
		u.slow_time = 0
		u.tenacity = 0
		u.belay_time = 0
		u.cc_immune_time = 0
		u.targetable = true
	Game.match_time += 10

func pick(level: int, index: int) -> void:
	c.talent_picks[level] = index
	for k in c.ability_order:
		c._refresh_ability(k)

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager("flyby", Game.TEAM_BLUE)
	for i in 2:
		foes.append(voyager("glass", Game.TEAM_RED))
	ally = voyager("rivet", Game.TEAM_BLUE)
	ally.position = Vector3.BACK * 40
	test_pass()
	test_swing()
	test_swing_bot()
	test_burns()
	test_kick()
	test_second()
	test_early_recast()
	test_protected()
	test_wall()
	test_snapshot()
	test_invalid_targets()
	test_interruption()
	test_kick_packet()
	test_orbit_tick_rates()
	test_talent_tooltips()
	print("Flyby smoke: %d failures" % failures)
	get_tree().quit(int(failures > 0))

func test_pass() -> void:
	reset()
	var target := foes[0]
	target.position.x = 5.5
	check(not c.cast("Q", target.position) or c.flyby.pass_target != target, "base Q cannot select target beyond five meters")
	reset()
	pick(10, 0)
	target.position.x = 5.8
	check(c.cast("Q", target.position), "Close Shave reaches six meters")
	c._tick_dash(1.0)
	check(is_equal_approx(c.position.x,7.3) and target.hp == target.max_hp-60, "Q hits and stops 1.5 meters past")
	check(is_equal_approx(target.slow_pct,0.3) and target.slow_time == 1, "Q applies its slow")
	check(c.flyby.assist_left == 4 and is_equal_approx(c.current_haste_move_pct(),0.25), "dash through enemy arms Gravity Assist")
	c._tick_hastes(1.0)
	check(is_equal_approx(c.current_haste_move_pct(),0.125), "move speed fades linearly")
	var hp := target.hp
	c.flyby.attack(c,target)
	check(is_equal_approx(hp-target.hp,30+3*(c.level-1)+0.3*c.bonus_attack_damage()) and c.flyby.assist_left == 0, "one empowered attack")
	c.flyby.sweep(c,target.position)
	check(c.flyby.assist_left == 0, "same dash cannot rearm")
	reset()
	pick(10,1)
	c.cast("Q",target.position)
	c._tick_dash(1)
	check(is_equal_approx(c.current_haste_move_pct(),0.35), "Updraft raises speed to 35 percent")
	c.flyby.tick(c,4)
	check(c.flyby.assist_left == 0, "empowered attack expires")

## Runs her kit alone for `seconds`.
func swing(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		c.kit.tick(STEP)
		t += STEP

func start_swing(point: Vector3) -> bool:
	c.kit._stop()
	return c.cast("W", point)

func test_swing() -> void:
	var foe := foes[0]
	for rank in [1,2,3,4]:
		reset()
		c.ranks.W = rank
		c._refresh_ability("W")
		check(start_swing(foe.position) and c.kit.around == foe and c.kit.is_swinging(), "Delta-V takes hold of an enemy")
		check(c.haste_time == 0 and c.pad_locked() and not c.can_cast("Q"), "no speed yet, and nothing else can be cast")
		swing(0.7)
		check(not c.kit.is_swinging() and c.dashing, "after 0.6 s she lets go by herself")
		check(is_equal_approx(c.current_haste_move_pct(),0.25) and is_equal_approx(c.haste_attack_pct,0.3+0.1*(rank-1)), "speed of rank %d (%.2f move, %.2f attack)" % [rank, c.current_haste_move_pct(), c.haste_attack_pct])
	reset()
	start_swing(foe.position)
	swing(0.1)
	check(c.flyby.assist_left == 0, "no near pass before she is close")
	swing(0.1)
	check(c.flyby.assist_left == 4, "swinging around an enemy arms Gravity Assist")
	var gap := Game.flat_dist(c.position, foe.position)
	check(is_equal_approx(gap, c.radius + foe.radius + 0.3), "she circles close by them (%.2f m)" % gap)
	check(c.can_cast("W"), "the second press is open")
	var from := c.position
	var way: Vector3 = c.kit.heading()
	var mana := c.mana
	check(absf(way.dot((from - foe.position).normalized())) < 0.05, "she faces along the circle")
	check(c.cast("W", Vector3(0,0,-9)) and not c.kit.is_swinging() and c.mana == mana, "pressing again lets go, for free")
	c._tick_dash(1)
	check(c.position.distance_to(from + way * 4) < 0.05, "and she flies 4 m the way she faced, not toward the cursor")
	check(not c.can_cast("W"), "once")
	# A friend, and who is picked.
	reset()
	ally.position = Vector3.BACK * 4
	check(start_swing(ally.position) and c.kit.around == ally, "the cursor on a friend picks the friend")
	swing(0.7)
	check(c.flyby.assist_left == 0 and c.haste_time > 0, "a friend gives speed and no near pass")
	reset()
	foe.position.x = 5.3
	foes[1].position.x = 9
	ally.position = Vector3.BACK * 40
	c.mana = 100
	check(not start_swing(foe.position) and c.mana == 100 and c.cooldowns.W == 0, "nobody within 5 m: nothing is spent")
	reset()
	foe.targetable = false
	foes[1].position.x = 9
	check(not start_swing(foe.position), "not around someone untargetable")
	# What ends it.
	for what in ["stun", "root", "ground", "death"]:
		reset()
		start_swing(foe.position)
		swing(0.2)
		match what:
			"stun": c.apply_stun(1)
			"root": c.apply_root(1)
			"ground": c.apply_grounded(1)
			"death": c.die(foe)
		swing(STEP)
		check(not c.kit.is_swinging() and not c.dashing and is_zero_approx(c.haste_attack_pct), what + " stops the swing without the flight or the speed")
		if what == "death":
			c.revive_now()
		c.cleanse(0)
		c.grounded_time = 0
	reset()
	start_swing(foe.position)
	swing(0.2)
	foe.position.x += 20
	swing(STEP)
	check(not c.kit.is_swinging() and c.dashing and c.position.x < 8, "someone who blinks away doesn't take her along")
	reset()
	start_swing(foe.position)
	swing(0.2)
	foe.alive = false
	swing(STEP)
	foe.alive = true
	check(not c.kit.is_swinging() and c.dashing, "she flies off when they die")
	# Talents.
	reset()
	pick(15,0)
	start_swing(foe.position)
	swing(0.7)
	check(is_equal_approx(c.haste_time, 4.5), "Extended Burn: the speed lasts 1.5 s longer")
	reset()
	pick(15,1)
	start_swing(foe.position)
	check(is_equal_approx(c.damage_cut,0.1) and is_equal_approx(c.damage_cut_time,0.6), "Burn Shield covers the swing")
	swing(0.7)
	check(is_equal_approx(c.damage_cut,0.1) and is_equal_approx(c.damage_cut_time,3), "and the speed after it")
	# A wall in the way.
	reset()
	var wall := Construct.new()
	wall.kind = "blast"
	wall.team = foe.team
	wall.a = Vector3(3,0,-0.6)
	wall.b = Vector3(3,0,-9)
	wall._up = true
	Construct.barriers.append(wall)
	start_swing(foe.position)
	var crossed := false
	for k in 40:
		var was := c.position
		swing(STEP)
		crossed = crossed or c.position.x > 3.01 or was.distance_to(c.position) > 1.0
	check(not crossed, "she doesn't swing through a wall")
	Construct.barriers.erase(wall)
	wall.free()
	# What a client is told.
	reset()
	start_swing(foe.position)
	var id_of := func(u): return u.get_instance_id() if u != null else 0
	var unit_of := func(id): return instance_from_id(id)
	var client := FlybySwingKit.new()
	client.c = c
	client.apply_public(c.kit.public_state(-1, id_of), unit_of)
	check(client.move_locked() and client.around == foe, "a client knows she is swinging, and around whom")
	client.apply_public({}, unit_of)
	check(not client.is_swinging(), "and when she lets go")

func test_swing_bot() -> void:
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	reset()
	foes[0].hp = 100
	foes[1].position = Vector3.RIGHT * 7
	ai.enemy = foes[0]
	check(c.kit.bot_swing(ai) and c.kit.around == foes[0], "the bot swings around an enemy to reach the one behind")
	for k in 40:
		c.kit.bot_urgent(ai)
		if not c.kit.is_swinging():
			break
		swing(STEP)
	c._tick_dash(1)
	check(Game.flat_dist(c.position, foes[1].position) < 3.0, "and lands by them (%.1f m)" % Game.flat_dist(c.position, foes[1].position))
	reset()
	c.hp = c.max_hp * 0.3
	c.spawn_point = Vector3.LEFT * 30
	ally.position = Vector3.LEFT * 3
	check(c.kit.bot_urgent(ai) and c.kit.around == ally, "hurt, it swings around a friend")
	for k in 40:
		c.kit.bot_urgent(ai)
		if not c.kit.is_swinging():
			break
		swing(STEP)
	c._tick_dash(1)
	check(c.position.x < -4, "and leaves toward home (%.1f)" % c.position.x)
	reset()
	c.kit._stop()
	ai.queue_free()

func test_burns() -> void:
	for option in [0,1]:
		reset()
		pick(20,option)
		foes[0].position = Vector3.LEFT * 2
		c.cast("E",Vector3.RIGHT)
		c._tick_dash(1)
		check(is_equal_approx(c.position.x,-4) and c.flyby.assist_left == 0, "Retroburn crosses an enemy without triggering Gravity Assist")
		check(is_equal_approx(c.shield,(140 if option == 1 else 60)+0.06*c.bonus_health()) and c.shield_time == 2, "Retroburn shield includes bonus health and Thick Shield")
		if option == 0:
			check(c.cast("E", Vector3.RIGHT) and c.charges.E == 0, "Double Burn grants two usable charges")

func orbit(target) -> void:
	c.cast("R", target.position)
	c._tick_dash(1)
	check(not c.targetable and is_equal_approx(c.flyby.loop_left,0.4), "loop makes Flyby untargetable for 0.4 s")
	c.flyby.tick(c,0.2)
	c._tick_status(0.2)
	c.flyby.tick(c,0.2)
	c._tick_status(0.2)

func test_kick() -> void:
	for option in [-1,0]:
		reset()
		if option == 0:
			pick(25,0)
		var target := foes[0]
		var other := foes[1]
		orbit(target)
		check(c.targetable and c.position.x > target.position.x and c.flyby.assist_left > 0, "orbit ends behind the target and can renew assist")
		check(target.hp == target.max_hp-150 and target.knocked, "kick damages and starts flight")
		target._tick_knock(0.2)
		target._tick_knock(1)
		check(is_equal_approx(target.position.x,3+(8 if option == 0 else 6)) and target.stun_time == 0.5, "kick follows start-to-target line and stuns on landing")
		check(other.hp == other.max_hp-75 and other.stun_time == 0.75, "crossed opponent takes splash and stun exactly once")
	reset()
	c.rotation.y = 0
	foes[0].position = Vector3.RIGHT*0.2
	orbit(foes[0])
	foes[0]._tick_knock(1)
	check(is_equal_approx(foes[0].position.z,6), "near-start target uses pre-cast facing")

func test_second() -> void:
	reset()
	pick(25,1)
	var u := foes[0]
	orbit(u)
	u._tick_knock(1)
	var before := u.position
	var hp := u.hp
	var mana := c.mana
	var cd: float = c.cooldowns.R
	check(is_equal_approx(c.flyby.second_until-Game.match_time,3) and c.cast("R",Vector3.LEFT), "Second Orbit can be recast for three seconds")
	u._tick_knock(1)
	check(u.position.is_equal_approx(before+Vector3.RIGHT*3) and u.hp == hp and u.stun_time == 0.5, "second kick preserves target and direction and deals no damage")
	check(c.mana == mana and c.cooldowns.R == cd and not c.can_cast("R"), "second kick costs no mana or additional cooldown")

func test_early_recast() -> void:
	reset()
	pick(25,1)
	var u := foes[0]
	orbit(u)
	var start := u.position
	check(c.cast("R",Vector3.FORWARD), "early second kick is accepted")
	u._tick_knock(1)
	check(u.knocked and is_equal_approx(u.position.x,start.x+6), "first kick completes before second begins")
	u._tick_knock(1)
	check(is_equal_approx(u.position.x,start.x+9), "queued second kick adds its full distance")

func test_protected() -> void:
	for belay in [true,false]:
		reset()
		var u := foes[0]
		if belay:
			u.belay_time = 2
		else:
			u.cc_immune_time = 2
		var damage := u.preview_damage(150, c, Unit.DMG_KINETIC)
		orbit(u)
		check(is_equal_approx(u.hp,u.max_hp-damage) and not u.knocked and u.stun_time == 0, "Belay and immunity allow damage and prevent kick and stun")

func test_wall() -> void:
	reset()
	var wall := Construct.new()
	wall.kind = "blast"
	wall.team = c.team
	wall.a = Vector3(6,0,-4)
	wall.b = Vector3(6,0,4)
	wall._up = true
	Construct.barriers.append(wall)
	orbit(foes[0])
	foes[0]._tick_knock(1)
	check(foes[0].position.x < 6 and foes[0].stun_time == 1, "Blast Wall clips flight and extends stun")
	Construct.barriers.erase(wall)
	wall.free()

func test_snapshot() -> void:
	reset()
	c.set_meta("net_id",41)
	foes[0].set_meta("net_id",42)
	c.cast("R",foes[0].position)
	c._tick_dash(1)
	var server := DedicatedServer.new()
	var client := ClientWorld.new()
	var replica := voyager("flyby",c.team)
	replica.puppet = true
	client._units = {41:replica,42:foes[0]}
	client._apply_flyby(server._flyby_state(-1))
	check(replica.flyby.orbit_target == foes[0] and replica.flyby.kick_dir.is_equal_approx(Vector3.RIGHT) and is_equal_approx(replica.flyby.loop_left,0.4), "replica receives orbit timer and target")
	client._apply_flyby([])
	check(replica.flyby.orbit_target == null and replica.flyby.loop_left == 0, "absent orbit clears visual state")
	server.free()
	client.free()

func test_invalid_targets() -> void:
	reset()
	var victim := foes[0]
	var crossed := foes[1]
	for flag in ["is_structure", "is_ward"]:
		crossed.set(flag, true)
		c.flyby.assist_left = 4
		c.flyby.attack(c, crossed)
		check(c.flyby.assist_left == 4 and crossed.hp == crossed.max_hp, "Gravity Assist ignores " + flag)
		orbit(victim)
		victim._tick_knock(1)
		check(crossed.hp == crossed.max_hp and crossed.stun_time == 0, "kick ignores " + flag)
		crossed.set(flag, false)
		reset()
	c.flyby.assist_left = 4
	c.flyby.attack(c, c)
	crossed.alive = false
	c.flyby.attack(c, crossed)
	crossed.alive = true
	check(c.flyby.assist_left == 4, "ally and dead targets preserve the empowered hit")

func test_interruption() -> void:
	reset()
	var u := foes[0]
	c.cast("R", u.position)
	c.cancel_dash()
	c.flyby.tick(c, 0.01)
	check(c.flyby.orbit_target == null and c.flyby.approach == null, "interrupted approach clears the replicated target")
	reset()
	c.cast("R", u.position)
	c._tick_dash(1)
	u.targetable = false
	c.flyby.tick(c, 0.01)
	check(c.targetable and c.stasis_time == 0 and c.flyby.loop_left == 0 and c.flyby.orbit_target == null, "invalid orbit target immediately releases Flyby")
	check(not u.knocked and u.hp == u.max_hp, "interruption cancels kick")

func test_kick_packet() -> void:
	reset()
	var server := DedicatedServer.new()
	server.is_server = true
	server.world = self
	var collect := func(kind: String, unit, pos: Vector3, info: Dictionary):
		if kind == "passive":
			server._on_game_fx(kind, unit, pos, info)
	Game.fx.connect(collect)
	var u := foes[0]
	orbit(u)
	var dest := u._knock_target
	u._tick_knock(1)
	var count := 0
	for e in server._collect_effects():
		var pe: String = e.fx.get("pe", "")
		if pe in ["kick", "kick_hit", "kick_land"]:
			count += 1
			check(e.has("visible_target") and e.get("target_team") == u.team, pe + " follows victim visibility")
			check(not server._effects_for(7, u.team, [e]).is_empty(), pe + " reaches victim team")
			if pe == "kick":
				check(is_equal_approx(e.fx.get("px", -100), dest.x) and is_equal_approx(e.fx.get("pz", -100), dest.z), "kick packet includes landing coordinates")
				check(is_equal_approx(e.x, 3.0), "kick packet originates at victim")
	check(count == 3, "all three kick effects reached the server")
	Game.fx.disconnect(collect)
	server.free()

func test_orbit_tick_rates() -> void:
	for hz in [20, 60]:
		reset()
		foes[1].position = Vector3.LEFT * 20
		var assists: Array = []
		var on_fx := func(kind: String, unit, _pos: Vector3, info: Dictionary):
			if unit == c and kind == "passive" and info.get("effect") == "assist":
				assists.append(info.target)
		Game.fx.connect(on_fx)
		c.cast("R", foes[0].position)
		for frame in hz:
			c._simulate(1.0 / hz)
		Game.fx.disconnect(on_fx)
		check(assists == [foes[0], foes[0]] and c.flyby.assist_left > 0, "approach and orbit each arm Gravity Assist once at %d Hz" % hz)

func tooltip(key: String) -> String:
	return AbilityText.describe(c.base_abilities[key], c, c.ranks[key]).replace("\n", " ")

func test_talent_tooltips() -> void:
	reset()
	pick(10, 0)
	pick(15, 0)
	pick(20, 0)
	pick(25, 0)
	check(tooltip("Q").contains("within 6 m"), "Close Shave range in Q tooltip")
	check(tooltip("W").contains("4.5 s") and tooltip("W").contains("0.6 s") and not tooltip("W").contains("{"), "Extended Burn duration in W tooltip: " + tooltip("W"))
	check(tooltip("E").contains("2 charges"), "Double Burn charges in E tooltip")
	check(tooltip("R").contains("kick them 8 m"), "Hyperbolic distance in R tooltip")
	pick(10, 1)
	pick(15, 1)
	pick(20, 1)
	pick(25, 1)
	c.ranks.E = 3
	c._refresh_ability("E")
	check(AbilityText.passive_text(c.data.passive, c).contains("35%"), "Updraft speed in passive tooltip")
	check(tooltip("E").contains("140 / 170 / [200] / 230"), "Thick Shield applies once to each rank")
	check(tooltip("R").contains("recast within 3 s"), "Second Orbit window in R tooltip")
