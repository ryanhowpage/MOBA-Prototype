extends Node3D

var failures := 0

func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	add_child(c)
	var t := Champion.new()
	t.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(t)
	t.position = Vector3.RIGHT * 2
	t.energy_resist = 0
	check(c.ranks.R == 1 and c.skill_points == 1 and c.max_rank("R") == 4 and not c.can_level_ability("R"), "free R rank, unspent point and four rank pips")
	for k in ["Q","W","E"]:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = 900
	check(c.cast("Q", t.position), "place Dust Bank")
	Game.match_time += 0.5
	c.zerus.tick(c, 0)
	check(c.zerus.fields.size() == 1 and t.hp < t.max_hp, "delayed bank lands")
	Game.match_time += 1.0
	c.zerus.tick(c, 1.0)
	check(c.zerus.stacks(t) == 1, "one second of residence adds a stack")
	c.cast("W", Vector3.ZERO)
	t.position = Vector3.RIGHT * 4
	c.zerus.tick(c, 0.01)
	check(c.zerus.stacks(t) == 3, "ring crossing adds two stacks")
	t.position = Vector3.RIGHT * 2
	c.zerus.tick(c, 0.01)
	check(c.zerus.stacks(t) == 3, "recross does not reapply")
	check(c.cast("E", Vector3.ZERO) and c.zerus.fields.is_empty() and t.is_rooted() and t.knocked, "inversion pulls and roots once then clears fields")
	c.zerus.make_field(c, c.abilities.Q, Vector3.ZERO)
	c.zerus.make_field(c, c.abilities.W, Vector3.RIGHT * 11)
	check(c.cast("R", Vector3.ZERO), "phase change accepted")
	Game.match_time += 0.26
	c.zerus.tick(c, 0)
	check(c.zerus_form == "condensed" and c.abilities.Q.kind == "wick" and c.cooldowns.Q == 0 and c.inactive_cooldowns.Q > 0, "swap shares rank and preserves independent cooldowns")
	check(is_equal_approx(c.attack_range, 1.6) and c.projectile_speed == 0, "melee attack profile")
	check(c.cast("W", Vector3.RIGHT * 11), "seep into distant owned field")
	c._tick_dash(0.36)
	check(c.position.distance_to(Vector3.RIGHT * 11) < 0.1 and c.targetable and c.zerus.empowered != null, "field travel restores targeting and empowers attack")
	c.zerus.fields.clear()
	c.zerus.add_mark(c, t, 30)
	check(c.zerus.stacks(t) == 6, "residue cap")
	Game.match_time += 4.1
	c.zerus.tick(c, 0)
	check(c.zerus.stacks(t) == 5, "four seconds without refresh loses one stack")
	Game.match_time += 1.0
	c.zerus.tick(c, 0)
	check(c.zerus.stacks(t) == 4, "one stack fades per additional second")
	t.position = c.position + Vector3.RIGHT
	t.hp = t.max_hp * 0.1
	var crystal: AbilityData = c.abilities.E
	var raw: float = AbilityRunner.scaled_damage(c, crystal) + 6 * (crystal.per_stack_damage + c.ability_power * crystal.per_stack_ap_ratio)
	check(is_equal_approx(c.zerus.crystal_damage(c, t, crystal, 6), raw * 1.6), "missing health multiplier capped at 1.6")
	t.max_hp = 10000
	t.hp = 1100
	c.zerus.add_mark(c, t, 2)
	c.cooldowns.R = 4.0
	check(c.cast("E", t.position), "crystallize cast")
	Game.match_time += 0.26
	c.zerus.tick(c, 0)
	check(c.zerus.shells.has(t), "eligible enemy is shelled")
	Game.match_time += 0.51
	c.zerus.tick(c, 0)
	check(not t.alive and c.cooldowns.R == 0.0 and c.cooldowns.E < 7.0, "threshold execution and cooldown refunds")
	check(is_equal_approx(c.base_abilities.R.at_rank(4).execute_threshold, 0.16), "R rank four raises threshold")
	var snap := c.zerus.snapshot(c, -1, c, func(u): return u.get_instance_id(), func(_team, _p): return true)
	check(snap.form == "condensed" and snap.has("fields") and snap.has("wick") and snap.has("shells"), "replay snapshot carries form and active effects")
	print("Zerus failures: ", failures)
	get_tree().quit(1 if failures else 0)
