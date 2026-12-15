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

func check_rim_interactions(door: AirlockKit) -> void:
	var inside := door.global_position + Vector3.RIGHT * 3.5
	var outside := door.global_position + Vector3.RIGHT * 4.5
	c.position = inside
	t.position = inside
	other.position = outside
	friend.position = outside
	var cursor := outside + Vector3.RIGHT * 10
	var shield: ChampionData = load("res://data/ballast.tres")
	var beam: ChampionData = load("res://data/albedo.tres")
	check(AbilityRunner.why_no_target(c, shield.abilities[1], cursor) == "", "self buffs ignore cursor side")
	check(AbilityRunner.why_no_target(c, beam.abilities[0], cursor) == "", "directional casts may aim across the rim")
	check(AbilityRunner.why_no_target(c, c.abilities.W, cursor) == "", "Overpressure can select an inside enemy with the cursor outside")
	var ground: AbilityData = c.abilities.Q.duplicate()
	ground.kind = "area"
	check(AbilityRunner.why_no_target(c, ground, cursor) != "", "a ground cast cannot place its center across the rim")
	check(t not in SpellRunner.allies_near(other, 7) and c not in SpellRunner.allies_near(friend, 7), "utility heals and shields select only same-side allies")
	var chosen = SpellRunner.enemy_champion_near(other, c.position, 8)
	check(chosen != c, "Jammer skips enemies across the rim even under the cursor")
	var dome := VisionDome.new()
	dome.caster = friend
	dome.team = friend.team
	dome.radius = 3
	dome.ability = ground
	dome.amount = 10
	dome.blind = true
	dome.position = outside
	add_child(dome)
	t.hp = t.max_hp
	t.sight_cap_time = 0
	dome._burst()
	dome._tick()
	check(t.sight_cap_time == 0 and t.hp == t.max_hp, "an outside dome cannot blind or damage an inside target")
	dome.position = inside
	dome._burst()
	dome._tick()
	check(t.sight_cap_time > 0 and t.hp < t.max_hp, "an inside dome resolves from its center even with its owner outside")
	dome.free()
	var storm := AllyStorm.new()
	storm.caster = friend
	storm.target = friend
	storm.team = friend.team
	storm.radius = 3
	add_child(storm)
	t.knocked = false
	storm._tick()
	check(not t.knocked, "a storm outside the rim cannot shove a target inside")
	storm.free()
	var owner := spawn("geyser", 0, outside.x)
	t.stun_time = 0
	owner.geyser.resolve(owner, {"kind": "crust", "pos": outside})
	check(t.stun_time == 0, "outside Crust cannot knock up inside targets")
	var hp_before := t.hp
	owner.geyser.resolve(owner, {"kind": "crust", "pos": inside})
	check(t.hp < hp_before, "an inside eruption damages even when Geyser is outside")
	owner.geyser.pending.clear()
	owner.geyser.cast(owner, owner.abilities.Q, inside, Vector3.LEFT)
	for event in owner.geyser.pending:
		check(not door.inside(event.pos), "Crackline and Thin Crust stop on the casting side")
	var painter := spawn("payload", 0, outside.x)
	painter.payload_paint_left = 1
	check(AbilityRunner.why_no_target(painter, painter.abilities.Q, inside) != "", "Paint cannot start across the rim")
	check(not AbilityRunner.recast(painter, painter.abilities.Q, inside) and painter.payload_paint_left == 1, "a blocked Paint recast keeps its spot")
	var truss := spawn("truss", 0, outside.x)
	var turret := TrussBuild.new()
	turret.configure(truss.team, "turret", 200)
	turret.maker = truss
	turret.ability = truss.abilities.Q
	turret.position = inside
	add_child(turret)
	t.hp = t.max_hp
	TrussKit.fire_bolt(turret, t)
	check(t.hp < t.max_hp, "an inside turret hits inside even with its maker outside")
	truss.position = inside
	turret.position = outside
	hp_before = t.hp
	TrussKit.turret_pulse(turret)
	TrussKit.fire_bolt(turret, t)
	check(t.hp == hp_before, "outside turret pulses and bolts stop at the rim")
	turret.ability = truss.abilities.R
	t.slow_time = 0
	TrussKit.tick_field(turret)
	check(t.slow_time == 0, "an outside Keystone field cannot slow across the rim")
	turret.free()
	var trail := TrailZone.lay(friend, outside - Vector3.FORWARD, outside + Vector3.FORWARD, 3, 4, 0.3, 20, "seam", "")
	t.slow_time = 0
	trail._tick()
	check(t.slow_time == 0 and not trail.enemies_on().has(t), "outside trails exclude enemies across the rim")
	trail.free()
	var armor_before := c.armor
	friend.inventory.add(load("res://data/items/lattice_bastion.tres"))
	friend.inventory._tick_auras()
	check(c.armor == armor_before, "the rim blocks allied item auras")
	armor_before = t.armor
	friend.inventory.add(load("res://data/items/rustbloom_plating.tres"))
	friend.inventory._tick_enemy_auras()
	check(t.armor == armor_before, "the rim blocks enemy item auras")
	t.slow_time = 0
	friend.inventory._reactive_pulse(load("res://data/items/reactive_ablative.tres"))
	check(t.slow_time == 0, "the rim blocks reactive item slows")
	var monolith := spawn("monolith", 0, inside.x)
	monolith._tick_slow_aura(0.1)
	check(t.proximity_slows.has(monolith), "same-side Event Horizon affects a nearby enemy")
	monolith.position = outside
	check(is_equal_approx(t.current_move_speed(), t.move_speed), "crossing the rim removes the proximity slow immediately")
	monolith._tick_slow_aura(0.1)
	check(not t.proximity_slows.has(monolith), "Event Horizon clears cross-rim exposure")
	var img := Afterimage.spawn(friend, 3)
	img.position = inside
	Afterimage.swap(friend)
	check(door.inside(img.position) and not door.inside(friend.position), "both halves of an afterimage swap stop at the rim")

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
		var tooltip := AbilityText.describe(c.base_abilities.R, c, rank).replace("\n", " ")
		var duration_text: String = ["[4] / 4.5 / 5", "4 / [4.5] / 5", "4 / 4.5 / [5]"][rank - 1]
		check(tooltip.contains(duration_text), "Vacuum Seal shows the correct duration at rank %d" % rank)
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
	check_rim_interactions(door)
	c.alive = false
	door._process(0.01)
	viewer._sync_airlock_zones(server._airlock_doors())
	check(door.is_queued_for_deletion() and not AirlockKit.separated(t.position, friend.position) and viewer._airlock_zones.is_empty(), "Airlock's death opens the door on server and client")
	viewer.free()
	server.free()
	print("Airlock failures: ", failures)
	get_tree().quit(1 if failures else 0)
