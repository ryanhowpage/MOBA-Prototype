extends Node3D
## Headless smoke test: every shield and healing path respects shield cuts,
## the shield lock and the "only what would have landed" rule (Dec 7 sweep).
##   godot --headless --path . res://tests/shield_cut_paths_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = c.max_mana
	return c


func reset(u) -> void:
	u.hp = u.max_hp
	u.shield = 0.0
	u.shield_time = 0.0
	u.heal_cuts.clear()
	u.heal_block_time = 0.0
	u.shield_lock_time = 0.0
	u.wounded_time = 0.0
	u.wound_strength = 0.0
	u.passive_stacks = 0
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	u.mana = u.max_mana


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var umbra := voyager("umbra", Game.TEAM_RED, Vector3(0, 0, 8))
	var glass := voyager("glass", Game.TEAM_BLUE, Vector3(0, 0, 0))

	# A small shield on a bigger one stops nothing, so the cutter gets nothing.
	reset(glass); reset(umbra)
	glass.shield = 500.0
	glass.add_heal_cut("penumbra", 0.5, 5.0, umbra)
	glass.grant_shield(100.0, 2.0)
	check(is_zero_approx(umbra.shield), "a cut on a shield that adds nothing pays Umbra nothing (%.1f)" % umbra.shield)

	# Regen on full health stops nothing.
	reset(glass); reset(umbra)
	glass.add_heal_cut("penumbra", 0.5, 5.0, umbra)
	glass.heal(100.0)
	check(is_zero_approx(umbra.shield), "healing a full-health Voyager pays Umbra nothing (%.1f)" % umbra.shield)
	glass.hp = glass.max_hp - 20.0
	glass.heal(100.0)
	check(is_equal_approx(glass.hp, glass.max_hp), "a cut heal still fills the 20 missing")
	check(umbra.shield < 0.01, "and nothing would have been lost, so Umbra gets nothing (%.1f)" % umbra.shield)

	# Direct shield paths under a 100% shield lock and a 50% cut.
	var ballast := voyager("ballast", Game.TEAM_BLUE, Vector3(4, 0, 0))
	var null_v := voyager("null", Game.TEAM_BLUE, Vector3(-4, 0, 0))
	for pct in [1.0, 0.5]:
		var tag := "lock" if pct >= 1.0 else "50% cut"
		for u in [ballast, null_v, glass]:
			reset(u)
			u.add_heal_cut("test_cut", pct, 5.0, null, true, true)
		AbilityRunner.execute(ballast, ballast.abilities.W, ballast.global_position)
		var full: float = AbilityRunner.scaled_damage(ballast, ballast.abilities.W)
		check(is_equal_approx(ballast.shield, full * (1.0 - pct)), "Ballast Plating under a %s gives %.0f (%.1f)" % [tag, full * (1.0 - pct), ballast.shield])
		AbilityRunner.execute(null_v, null_v.abilities.Q, null_v.global_position + Vector3(-3, 0, 0))
		var blink: float = null_v.max_hp * null_v.abilities.Q.self_shield_hp_ratio
		check(is_equal_approx(null_v.shield, blink * (1.0 - pct)), "Blink's shell under a %s gives %.1f (%.1f)" % [tag, blink * (1.0 - pct), null_v.shield])
		glass.relic = load("res://data/relics/hull_plating.tres")
		glass.relic_tier = 1
		Relics.on_damaged(glass, 200.0)
		var r: RelicData = glass.relic
		var hull := minf(200.0 * r.at(r.amount, 1) / 100.0, glass.max_hp * r.at(r.amount_b, 1) / 100.0)
		check(is_equal_approx(glass.shield, hull * (1.0 - pct)), "Hull Plating under a %s gives %.1f (%.1f)" % [tag, hull * (1.0 - pct), glass.shield])
		glass.relic = null
		glass.relic_tier = 0

	# Ballast Plating doesn't shrink a bigger shield.
	reset(ballast)
	ballast.shield = 1000.0
	AbilityRunner.execute(ballast, ballast.abilities.W, ballast.global_position)
	check(ballast.shield >= 1000.0, "Ballast Plating keeps a bigger shield (%.0f)" % ballast.shield)

	# Accretor debris under a lock adds nothing.
	var acc := voyager("accretor", Game.TEAM_BLUE, Vector3(8, 0, 0))
	reset(acc)
	acc.add_heal_cut("test_cut", 1.0, 5.0, null, true, true)
	acc.collect_debris()
	check(is_zero_approx(acc.shield), "Accretor debris under a lock adds nothing (%.1f)" % acc.shield)

	# Umbra's Eclipse under a lock: no gain and no timer refresh.
	reset(umbra)
	umbra.add_heal_cut("test_cut", 1.0, 5.0, null, true, true)
	EclipseKits.add_eclipse(umbra, 100.0)
	check(is_zero_approx(umbra.shield) and is_zero_approx(umbra.shield_time), "Eclipse under a lock adds nothing and doesn't refresh (%.1f, %.1f s)" % [umbra.shield, umbra.shield_time])

	# At the cap under a lock, a stacking shield doesn't last longer.
	reset(glass)
	glass.shield = 50.0
	glass.shield_time = 1.0
	glass.add_heal_cut("test_cut", 1.0, 5.0, null, true, true)
	glass.add_shield(20.0, 4.0, glass, 50.0)
	check(is_equal_approx(glass.shield_time, 1.0), "a locked stacking shield at its cap isn't refreshed (%.1f s)" % glass.shield_time)

	print("FAILED: %d failure(s)" % failures if failures > 0 else "ALL PASSED")
	get_tree().quit(1 if failures > 0 else 0)
