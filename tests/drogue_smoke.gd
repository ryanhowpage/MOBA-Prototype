extends Node3D
## Drogue's kit (abilities/drogue_kit.gd): High Orbit, Pod Spike's back hit,
## Radar Blackout, Ripcord and Drop.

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


func face(u: Unit, dir: Vector3) -> void:
	u.face_point(u.global_position + dir)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("drogue", Game.TEAM_BLUE)
	var t := voyager("glass", Game.TEAM_RED)
	t.max_hp = 100000.0
	t.hp = 100000.0
	t.armor = 0.0
	# The target stands still and never regenerates while hits are counted.
	t.set_process(false)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	check(c.data.faction == "Drifter" and c.abilities.W.display_name == "Radar Blackout" and c.abilities.E.display_name == "Ripcord", "Drogue is Drifter with Radar Blackout and Ripcord")

	# High Orbit: combat with minions doesn't count; Voyagers and towers do.
	c.drogue_combat_at = -100.0
	check(DrogueKit.orbit_ready(c), "High Orbit is ready after 6 s out of combat")
	var preview := AbilityRangePreview.new()
	preview.setup(c, c.abilities.Q)
	add_child(preview)
	check(is_equal_approx(preview._reach, c.abilities.Q.cast_range * c.data.passive.range_mult) and DrogueKit.orbit_ready(c), "hover shows High Orbit reach without spending it")
	var m := Minion.new()
	m.team = Game.TEAM_RED
	DrogueKit.note_combat(c, m)
	check(DrogueKit.orbit_ready(c), "minion combat doesn't reset High Orbit")
	m.free()
	DrogueKit.note_combat(c, t)
	check(not DrogueKit.orbit_ready(c), "Voyager combat resets High Orbit")
	preview._process(0.0)
	check(is_equal_approx(preview._reach, c.abilities.Q.cast_range), "an open preview shrinks when High Orbit ends")
	preview.free()
	Game.match_time += 6.1
	check(DrogueKit.orbit_ready(c), "High Orbit comes back after 6 s")
	check(DrogueKit.boosted(c, "R", c.abilities.R) == c.abilities.R and DrogueKit.orbit_ready(c), "Drop is never boosted and doesn't spend it")

	# Pod Spike with High Orbit reaches 6 m (twice 3 m), and spends the buff.
	c.position = Vector3.ZERO
	t.position = Vector3.RIGHT * 5.0
	face(t, Vector3.LEFT)  # facing Drogue: not from behind
	var hp0 := t.hp
	check(c.cast("Q", t.position), "Pod Spike casts")
	var first := hp0 - t.hp
	check(first > 0.0 and not DrogueKit.orbit_ready(c), "High Orbit doubles Pod Spike's reach once")
	await get_tree().create_timer(0.3).timeout
	check(absf((hp0 - t.hp) - first) < 3.0, "no second hit from the front (%.1f vs %.1f)" % [hp0 - t.hp, first])

	# From behind: a second hit for 50%.
	c.cooldowns.Q = 0.0
	c.mana = c.max_mana
	t.position = Vector3.RIGHT * 2.0
	face(t, Vector3.RIGHT)  # facing away from Drogue
	hp0 = t.hp
	c.cast("Q", t.position)
	var hit1 := hp0 - t.hp
	await get_tree().create_timer(0.3).timeout
	check(absf((hp0 - t.hp) - hit1 * 1.5) < 3.0, "from behind, Pod Spike hits again for 50%% (%.1f vs %.1f)" % [hp0 - t.hp, hit1 * 1.5])
	var blocker := voyager("glass", Game.TEAM_RED)
	blocker.position = t.position
	blocker.set_process(false)
	face(blocker, Vector3.RIGHT)
	blocker.parry_time = 1.0
	var blocked_hp := blocker.hp
	hp0 = t.hp
	DrogueKit.pod_spike(c, c.abilities.Q, Vector3.RIGHT)
	hit1 = hp0 - t.hp
	await get_tree().create_timer(0.3).timeout
	check(blocker.parry_time == 0 and blocker.hp == blocked_hp, "Parry cancels both Pod Spike hits")
	check(hit1 > 0 and absf(hp0 - t.hp - hit1 * 1.5) < 3.0, "another target still takes both hits")
	blocker.free()
	t.position = Vector3.RIGHT * 4.5
	c.cooldowns.Q = 0.0
	hp0 = t.hp
	c.cast("Q", t.position)
	check(is_equal_approx(hp0, t.hp), "without High Orbit Pod Spike reaches only 3 m")

	# Radar Blackout: unseen, the attack breaks it and slows 40%.
	t.position = Vector3.RIGHT * 1.2
	check(c.cast("W", c.position), "Radar Blackout casts")
	check(c.stealthed and c.drogue_blackout, "Radar Blackout hides Drogue and readies the slow")
	var shot := Projectile.new()
	shot.setup(c, t, 10.0, 20.0, Color.WHITE)
	add_child(shot)
	t.enter_stasis(0.1)
	shot._process(1.0)
	check(c.drogue_blackout, "a projectile blocked by stasis keeps the next-hit slow ready")
	t._tick_status(0.1)
	c._release_attack(t)
	check(not c.stealthed, "attacking ends the stealth")
	c._on_attack_landed(t, 10.0)
	check(is_equal_approx(t.slow_pct, 0.4) and not c.drogue_blackout, "the empowered attack slows by 40%% once")

	# Ripcord: drops slows, keeps stuns.
	c.apply_slow(0.5, 3.0)
	check(c.cast("E", c.position + Vector3.LEFT * 4.0), "Ripcord casts")
	check(c.slow_time == 0.0 and c.dashing, "Ripcord removes slows and dashes")
	c._tick_dash(2.0)
	c.apply_slow(0.5, 3.0)
	c.apply_stun(1.0)
	DrogueKit.clear_slows(c, c.abilities.E)
	check(c.slow_time == 0.0 and c.stun_time > 0.0, "Ripcord's cleanse leaves stuns")
	c.stun_time = 0.0

	# Drop: lands on the target where it moved to.
	c.position = Vector3.ZERO
	t.position = Vector3.RIGHT * 10.0
	t.slow_time = 0.0
	hp0 = t.hp
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	check(c.cast("R", t.position), "Drop casts on an enemy Voyager in range")
	check(c.jump_time > 0.0 and c.in_stasis() and t.drop_marked_until > Game.match_time, "Drogue leaves the map and the target is marked")
	c.order_attack(t)
	var previous_move = c.move_target
	c.order_move(Vector3.LEFT * 5.0)
	c.order_attack_move(Vector3.RIGHT * 5.0)
	check(c.attack_target == t and c.move_target == previous_move and c.attack_move_dest == null, "airborne move orders preserve the Drop target")
	t.position = Vector3(10.0, 0.0, 2.0)
	DrogueKit.track_drop(c)
	c._tick_long_jump(2.0)
	check(c.global_position.distance_to(t.global_position) < 1.0 and hp0 - t.hp > 150.0 and t.drop_marked_until == 0.0, "Drop follows the target and lands on it")
	# Fallback: the target goes untargetable mid-flight; land on its last seen spot.
	c.position = Vector3.ZERO
	t.position = Vector3.RIGHT * 8.0
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	c.cast("R", t.position)
	DrogueKit.track_drop(c)
	t.targetable = false
	t.position = Vector3(8.0, 0.0, 6.0)
	DrogueKit.track_drop(c)
	check(t.drop_marked_until == 0.0, "the warning goes away while the target can't be tracked")
	# Seen again mid-flight: tracking resumes with the warning back on.
	t.targetable = true
	DrogueKit.track_drop(c)
	check(t.drop_marked_until > Game.match_time and t.drop_marked_until <= Game.match_time + c.jump_time + 0.01, "the warning comes back when tracking resumes")
	t.targetable = false
	t.position = Vector3(8.0, 0.0, 9.0)
	DrogueKit.track_drop(c)
	c._tick_long_jump(2.0)
	check(c.global_position.distance_to(Vector3(8.0, 0.0, 6.0)) < 1.0, "Drop lands on the last seen spot when the target vanishes")
	t.targetable = true
	check(not c.cast("R", Vector3.RIGHT * 30.0), "Drop needs an enemy Voyager within 18 m")
	# Drop comes down from the air: an enemy Blast Wall in between doesn't stop it.
	var wall := Construct.new()
	wall.kind = "blast"
	wall.caster = t
	wall.team = t.team
	wall.ability = c.abilities.R
	wall.delay = 0.0
	wall.duration = 4.0
	wall.a = Vector3(5, 0, -3)
	wall.b = Vector3(5, 0, 3)
	Game.world.add_child(wall)
	await get_tree().create_timer(0.1).timeout
	c.position = Vector3.ZERO
	t.position = Vector3.RIGHT * 10.0
	c.cooldowns.R = 0.0
	c.mana = c.max_mana
	c.cast("R", t.position)
	DrogueKit.track_drop(c)
	c._tick_long_jump(2.0)
	check(c.global_position.distance_to(t.global_position) < 1.0, "Drop lands past a Blast Wall within 12 m (%.1f m off)" % c.global_position.distance_to(t.global_position))
	wall.queue_free()

	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
