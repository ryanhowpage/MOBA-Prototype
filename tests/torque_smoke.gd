extends Node3D
## Deterministic combat checks for Torque.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("torque", Game.TEAM_BLUE)
	var enemy := voyager("glass", Game.TEAM_RED)
	var rear := voyager("glass", Game.TEAM_RED)
	c.position = Vector3.ZERO
	enemy.position = Vector3.RIGHT
	rear.position = Vector3.LEFT
	c.armor = 0.0
	enemy.armor = 0.0
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
	var minion := Minion.new()
	minion.team = enemy.team
	c.take_damage(20.0, minion, Unit.DMG_TRUE)
	check(c.spin == 0.0, "Minions cannot charge Flywheel")
	var turret_hit := AbilityData.new()
	turret_hit.kind = "arc_turret"
	AbilityRunner.hit(enemy, c, 20.0, turret_hit)
	check(c.spin == 0.0, "A construct hit credited to its maker cannot charge Flywheel")
	c.shield = 20.0
	c.take_damage(50.0, enemy, Unit.DMG_TRUE)
	check(is_equal_approx(c.spin, 6.0), "Only damage past shields stores spin")
	var tower := Tower.new()
	tower.team = enemy.team
	TorqueKit.damaged(c, 1000.0, tower)
	check(is_equal_approx(c.spin, c.max_hp * 0.08), "Tower damage charges up to normal cap")
	Game.match_time += 5.0
	var before := c.spin
	TorqueKit.tick(c, 1.0)
	check(is_equal_approx(c.spin, before * 0.95), "Spin drains after four seconds without combat")
	before = enemy.hp
	var behind := rear.hp
	AbilityRunner.execute(c, c.abilities.Q, enemy.position)
	check(c.spin == 0.0 and enemy.hp < before and rear.hp == behind and enemy.is_slowed(), "Swing releases spin in its forward arc and slows")
	enemy.position = Vector3.RIGHT * 8.0
	c.spin = 10.0
	AbilityRunner.execute(c, c.abilities.Q, enemy.position)
	check(c.spin == 10.0, "Missing preserves spin")
	c.apply_slow(0.4, 1.0)
	AbilityRunner.execute(c, c.abilities.W, c.position)
	check(c.is_slowed(), "Clutch preserves an existing slow")
	c.apply_stun(2.0)
	c.apply_slow(0.8, 2.0)
	check(c.stun_time == 0.0 and is_equal_approx(c.slow_pct, 0.4), "Clutch blocks new crowd control")
	var hp0 := c.hp
	c.take_damage(50.0, enemy, Unit.DMG_TRUE)
	check(is_equal_approx(hp0 - c.hp, 40.0), "Clutch reduces incoming damage by 20 percent")
	rear.position = Vector3.LEFT * 15
	check(TorqueKit.toward_enemy(c, Vector3.RIGHT) and not TorqueKit.toward_enemy(c, Vector3.LEFT), "Clutch checks movement against the nearest visible Voyager")
	enemy.position = Vector3.RIGHT
	AbilityRunner.execute(c, c.abilities.E, enemy.position)
	check(enemy.knocked and enemy.stun_time == 0.0, "Wrench begins displacement before the stun")
	enemy._tick_knock(0.51)
	check(enemy.position.distance_to(Vector3.LEFT * 2.5) < 0.05 and enemy.stun_time > 0.0, "Wrench lands behind Torque and stuns on arrival")
	c.cc_immune_time = 0.0
	c.slow_time = 0.0
	c._slow_durations.clear()
	c.apply_root(1.0)
	c.apply_slow(0.8, 1.0)
	AbilityRunner.execute(c, c.abilities.R, c.position)
	TorqueKit.damaged(c, 5000.0, enemy)
	check(is_equal_approx(c.spin, c.max_hp * 0.16), "Redline doubles the cap")
	c.apply_root(1.0)
	c.apply_slow(0.8, 1.0)
	c.apply_stun(1.0)
	check(not c.is_rooted() and not c.is_slowed() and c.stun_time > 0.0, "Redline blocks slows and roots but permits stun")
	before = c.spin
	var far_spot := Node3D.new()
	add_child(far_spot)
	far_spot.global_position = Vector3(40, 0, 40)
	far_spot.set("team", 1)
	TorqueKit.attack_landed(c, far_spot)
	check(is_equal_approx(c.spin, before), "Redline keeps its spin when no one is in the shockwave")
	far_spot.queue_free()
	hp0 = enemy.hp
	TorqueKit.attack_landed(c, enemy)
	check(is_equal_approx(c.spin, before * 0.75) and enemy.hp < hp0, "Each landed attack releases one quarter in a shockwave")
	# Drop a live Blast Wall across the path, between the victim and Torque.
	var wall := Construct.new()
	wall.kind = "blast"
	wall.caster = enemy
	wall.team = enemy.team
	wall.ability = c.abilities.E
	wall.duration = 4.0
	wall.a = Vector3(0.5, 0, -3)
	wall.b = Vector3(0.5, 0, 3)
	Game.world.add_child(wall)
	wall._up = true
	if not Construct.barriers.has(wall):
		Construct.barriers.append(wall)
	enemy.position = Vector3.RIGHT * 1.5
	c.position = Vector3.ZERO
	AbilityRunner.execute(c, c.abilities.E, enemy.position)
	enemy._tick_knock(0.51)
	check(enemy.position.x >= 0.5, "Wrench stops on the near side of a Blast Wall")
	wall.queue_free()
	c.redline_time = 0.0
	c.talent_picks[10] = 1
	check(is_equal_approx(TorqueKit.cap(c), c.max_hp * 0.10), "Overspin raises the cap")
	c.redline_time = 0.1
	check(is_equal_approx(TorqueKit.cap(c), c.max_hp * 0.20), "Redline doubles Overspin's cap")
	var rig = ChampionModel.create(c.data, Color.WHITE)
	c.add_child(rig)
	c.spin = c.max_hp * 0.08
	check(is_equal_approx(rig._spin_share(), 0.4), "The flywheel shows 40 percent charge at 8 percent health with Overspin and Redline")
	c.set_meta("net_id", 73)
	var watch: Array = DedicatedServer._torque_spins()[73]
	check(is_equal_approx(watch[1], TorqueKit.cap(c)), "Spectators receive the talented spin cap")
	c.talent_picks[25] = 0
	c._refresh_ability("R")
	AbilityRunner.execute(c, c.abilities.R, c.position)
	TorqueKit.tick(c, 7.5)
	rig._pose(7.5)
	check(c.redline_time > 0.0 and rig._rim_mat.albedo_color.is_equal_approx(rig.REDLINE), "Red Zone keeps the wheel red beyond seven seconds")
	TorqueKit.tick(c, 1.5)
	rig._pose(1.5)
	check(rig._rim_mat.albedo_color.is_equal_approx(rig.AMBER), "The wheel returns to amber when Red Zone expires")
	c.redline_time = 0.1
	c.talent_picks[25] = 1
	c._refresh_ability("R")
	c.spin = 32.0
	hp0 = enemy.hp
	TorqueKit.tick(c, 0.11)
	check(is_zero_approx(c.spin) and enemy.hp < hp0, "Blowout releases remaining spin when Redline ends")
	enemy.position = Vector3.RIGHT
	enemy.parry_time = 1.0
	enemy.parry_stun = 0.5
	c.stun_time = 0.0
	c.cc_immune_time = 0.0
	hp0 = enemy.hp
	AbilityRunner.execute(c, c.abilities.E, enemy.position)
	check(c.is_stunned() and enemy.hp == hp0 and not enemy.knocked and enemy.wrench_stun == 0.0, "Parry blocks Lug Wrench displacement and landing stun")
	minion.free()
	tower.free()
	print("Torque: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
