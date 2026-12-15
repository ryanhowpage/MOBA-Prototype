extends Node3D

var failures := 0
var c: Champion
var t: Champion
var other: Champion
var friend: Champion

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func spawn(id: String, team: int, x: float) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.position.x = x
	u.process_mode = Node.PROCESS_MODE_DISABLED
	u.armor = 0
	u.energy_resist = 0
	return u

func fire(key: String, aim: Vector3) -> void:
	c.cooldowns[key] = 0
	c.mana = c.max_mana
	check(c.cast(key, aim), "%s casts" % key)

func reset() -> void:
	c.position = Vector3.ZERO
	t.position = Vector3(3, 0, 0)
	other.position = Vector3(10, 0, 0)
	friend.position = Vector3(-8, 0, 0)
	for u in [c, t, other, friend]:
		u.hp = u.max_hp
		u.alive = true
		u.targetable = true
		u.dashing = false
		u.knocked = false
		u.slow_time = 0
		u.belay_time = 0
		u.cc_immune_time = 0
		u.airlock_marks.clear()

func talent(level: int, option: int) -> void:
	c.level = 25
	c.skill_points = 8
	for tier in c.talent_tiers():
		if tier.level < level and not c.talent_picks.has(tier.level):
			c.order_pick_talent(0)
	c.talent_picks.erase(level)
	check(c.order_pick_talent(option), "learn level %d option %d" % [level, option])

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = spawn("airlock", 0, 0)
	t = spawn("glass", 1, 3)
	other = spawn("kite", 1, 10)
	friend = spawn("coil", 0, -8)
	for k in c.ability_order:
		c.ranks[k] = 1
	reset()
	var hp := t.hp
	t.take_damage(100, c, Unit.DMG_TRUE)
	check(is_equal_approx(hp - t.hp, 115), "isolated Voyager takes 15% more damage")
	other.position.x = 8
	hp = t.hp
	t.take_damage(100, c, Unit.DMG_TRUE)
	check(is_equal_approx(hp - t.hp, 100), "an ally exactly five metres away removes Cut Off")
	fire("Q", t.position)
	check(t.slow_time == 0 and t.hp < hp - 100, "line slash damages a grouped target without slowing")
	other.position.x = 15
	fire("Q", t.position)
	check(is_equal_approx(t.slow_time, 1.25) and is_equal_approx(t.slow_pct, 0.35), "Pressure Cut slows isolated targets")
	t.position.x = 4.5
	hp = t.hp
	fire("Q", t.position)
	check(t.hp == hp, "base Pressure Cut ends at four metres")
	talent(10, 0)
	fire("Q", t.position)
	check(t.hp < hp and c.abilities.Q.cast_range == 5, "Long Cut extends the slash")
	talent(10, 1)
	reset()
	other.position.x = 4
	fire("Q", t.position)
	check(other.slow_time > 0 and t.slow_time > 0, "Chill Cut slows all targets along the line")
	reset()
	other.position.x = 4
	hp = t.hp
	var other_hp := other.hp
	fire("W", t.position)
	var blast: AirlockKit = get_children().back()
	blast._process(0.24)
	check(other.hp == other_hp, "Overpressure waits for the blast")
	blast._process(0.02)
	check(t.hp == hp and other.hp < other_hp and is_equal_approx(other._knock_target.x, 7), "Overpressure pushes and damages only the other enemy")
	check(AirlockKit.cut_off(c, t) and is_equal_approx(t.airlock_marks[c.get_instance_id()], Game.match_time + 2), "mark isolates the primary target for two seconds")
	talent(15, 0)
	reset()
	other.position.x = 4
	fire("W", t.position)
	blast = get_children().back()
	t.position.x = 3.5
	blast._process(0.1)
	t.position.x = 14
	t.targetable = false
	blast._process(0.16)
	check(is_equal_approx(other._knock_target.x, 8) and t.airlock_marks.is_empty(), "Big Vent pushes four metres from the last valid location")
	talent(15, 1)
	reset()
	other.position.x = 4
	fire("W", t.position)
	blast = get_children().back()
	blast._process(0.26)
	check(is_equal_approx(t.airlock_marks[c.get_instance_id()], Game.match_time + 3), "Long Isolation extends the mark")
	reset()
	other.position.x = 4
	fire("W", t.position)
	blast = get_children().back()
	t.alive = false
	other_hp = other.hp
	blast._process(0.26)
	check(other.hp < other_hp and t.airlock_marks.is_empty(), "the blast still hits when the primary target dies")
	reset()
	fire("E", t.position)
	check(is_equal_approx(c._dash_target.x, 4.5) and is_equal_approx(t._knock_target.x, 5), "Vent Drag dashes through the target and drags it two metres")
	talent(20, 0)
	reset()
	fire("E", t.position)
	check(is_equal_approx(t._knock_target.x, 6), "Hard Vacuum drags three metres")
	talent(20, 1)
	reset()
	t.belay_time = 2
	hp = t.hp
	fire("E", t.position)
	check(not t.knocked and t.hp < hp and c.abilities.E.cooldown == 10, "Belay prevents displacement and Quick Cycle reduces cooldown")
	reset()
	t.cc_immune_time = 2
	fire("E", t.position)
	check(not t.knocked and t.hp < t.max_hp, "CC immunity stops the drag while damage lands")
	reset()
	talent(25, 0)
	for rank in [1, 2, 3]:
		c.ranks.R = rank
		c._refresh_ability("R")
		fire("R", t.position)
		var door: AirlockKit = AirlockKit.doors.back()
		check(door.position.x == 1.5 and door.ability.radius == 4 and door.left == 4 + (rank-1)*0.5, "Outer Door midpoint, radius and Vacuum Seal duration at rank %d" % rank)
		door.free()
	talent(25, 1)
	reset()
	t.apply_burn(40, 1, friend)
	t.apply_heal_over_time(80, 2, other)
	fire("R", t.position)
	var door: AirlockKit = AirlockKit.doors.back()
	hp = t.hp
	t.take_damage(100, c, Unit.DMG_TRUE)
	check(is_equal_approx(hp - t.hp, 126.5), "Pressure Drop multiplies Airlock's damage against its sealed target")
	hp = t.hp
	t.take_damage(100, friend)
	t.heal(50, other)
	t.grant_shield(50, 2, other)
	check(t.hp == hp and t.shield == 0, "outside attacks, allied heals and shields stay outside")

	t._tick_burn(0.5)
	check(t.hp < hp, "a burn already on the target keeps ticking")
	hp = t.hp
	t._simulate(0.25)
	check(t.hp >= hp + 9, "healing already on the target continues across the closed door")
	t.apply_stun(2)
	t.cleanse(0)
	check(not t.is_stunned(), "a trapped unit can cleanse existing control")
	var area := AreaEffect.new()
	var a: AbilityData = friend.abilities.Q.duplicate()
	a.radius = 20
	area.setup(friend, 50, 20, 0.1, a)
	add_child(area)
	area.position = friend.position
	hp = t.hp
	area._process(0.2)
	check(t.hp == hp, "an outside area cannot damage a target inside")
	t._move_toward(Vector3.RIGHT * 20, 3)
	check(t.position.x < 5.5, "walking stops at the edge")
	t.start_dash(Vector3.RIGHT * 10, 20)
	check(t._dash_target.x < 5.5, "a dash stops at the edge")
	t.knock_to(Vector3.RIGHT * 10, 20)
	check(t._knock_target.x < 5.5, "a knockback stops at the edge")
	t.teleport_to(Vector3.RIGHT * 10)
	check(door.inside(t.position), "a blink or Flash cannot escape")
	friend.teleport_to(Vector3.ZERO)
	check(not door.inside(friend.position), "an outside unit cannot blink in")
	check(AirlockKit.clip(Vector3.LEFT * 12, Vector3.RIGHT * 12).x < -2.49, "travel across both edges stops at the first")
	var shot := Projectile.new()
	shot.setup(friend, t, 80, 100, Color.WHITE)
	add_child(shot)
	shot.position = friend.position
	hp = t.hp
	shot._process(1)
	check(shot.is_queued_for_deletion() and t.hp == hp, "an incoming projectile cannot hit even in a single large step")
	var skill := Skillshot.new()
	skill.setup(friend, Vector3.RIGHT, 80, 60, 30, 1, a)
	add_child(skill)
	skill.position = Vector3.LEFT * 10
	skill._process(0.5)
	check(skill.is_queued_for_deletion() and t.hp == hp, "a skillshot stops at the first edge")
	var server := DedicatedServer.new()
	t.set_meta("net_id", 12)
	other.position = t.position + Vector3.RIGHT * 4
	check(12 not in server._airlock_marks(0), "a grouped target is absent from the isolation snapshot")
	other.position = t.position + Vector3.RIGHT * 6
	check(12 in server._airlock_marks(0) and server._airlock_marks(1).is_empty(), "only Airlock's team receives visible cut-off ids")
	server._new_effects.append(door)
	var rows := server._collect_effects()
	check(server._effects_for(11, 0, rows).any(func(fx): return fx.k == "airlock_door") and server._effects_for(22, 1, rows).any(func(fx): return fx.k == "airlock_door"), "both teams receive the door effect")
	var viewer := ClientWorld.new()
	viewer._sync_airlock_zones(server._airlock_doors())
	check(viewer._airlock_zones.size() == 1 and viewer._airlock_zones.values()[0].visual_only, "the online replica receives the visible door and countdown")
	c.alive = false
	door._process(0.01)
	viewer._sync_airlock_zones(server._airlock_doors())
	check(door.is_queued_for_deletion() and not AirlockKit.separated(t.position, friend.position) and viewer._airlock_zones.is_empty(), "Airlock's death opens the door on server and client")
	viewer.free()
	server.free()
	print("Airlock failures: ", failures)
	get_tree().quit(1 if failures else 0)
