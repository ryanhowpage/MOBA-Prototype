extends Node3D
## Glass's Slipstream (W): the dash hits every enemy it passes through, once
## each, and hits on Voyagers feed Refraction.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func champion(path: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load(path), team)
	add_child(c)
	return c


func dash(c: Champion, a: AbilityData) -> void:
	c.position = Vector3.ZERO
	AbilityRunner.execute(c, a, Vector3.RIGHT * 5.0)
	for i in 8:
		if c.dashing:
			c._tick_dash(0.05)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var glass := champion("res://data/glass.tres", Game.TEAM_BLUE)
	var ally := champion("res://data/keel.tres", Game.TEAM_BLUE)
	var foe := champion("res://data/kite.tres", Game.TEAM_RED)
	var second := champion("res://data/vesper.tres", Game.TEAM_RED)
	var creep := Minion.new()
	creep.configure("melee", Game.TEAM_RED)
	add_child(creep)
	var w: AbilityData = glass.data.abilities[1].at_rank(4)
	check(is_equal_approx(w.damage, 85.0) and w.deals_damage() and w.is_area_hit(), "Slipstream deals area damage")
	var on_path := {foe: 1.5, second: 3.0, creep: 4.0, ally: 2.0}
	for u in on_path:
		u.position = Vector3.RIGHT * on_path[u]
	glass.cooldowns.Q = 5.0
	var before := {}
	for u in on_path:
		before[u] = u.hp
	dash(glass, w)
	check(glass.position.distance_to(Vector3.RIGHT * 5.0) < 0.1, "the dash still goes its full length")
	for u in [foe, second, creep]:
		var want: float = glass.damage_after_resist(85.0 + 0.3 * glass.attack_damage, u, Unit.DMG_KINETIC)
		check(absf(before[u] - u.hp - want) < 0.1, "one hit on %s (%.1f, want %.1f)" % [u.unit_name, before[u] - u.hp, want])
	check(ally.hp == before[ally], "allies are not hit")
	check(is_equal_approx(glass.cooldowns.Q, 3.0), "two Voyagers hit take 2 s off Phase Knife (%.1f left)" % glass.cooldowns.Q)
	check(glass._dash_hit == null and glass._dash_hit_units.is_empty(), "the hit list is cleared at the end")

	foe.hp = foe.max_hp
	foe.position = Vector3(2.5, 0.0, w.width * 0.5 + foe.radius + 0.1)
	second.position = Vector3(2.5, 0.0, 9.0)
	creep.position = Vector3(2.5, 0.0, 9.0)
	dash(glass, w)
	check(foe.hp == foe.max_hp, "an enemy beside the path is not hit")
	foe.position = Vector3.RIGHT * 2.5
	dash(glass, w)
	check(foe.hp < foe.max_hp, "a second dash hits again")

	# Shear's dash shares the code and still deals nothing.
	var shear := champion("res://data/shear.tres", Game.TEAM_BLUE)
	foe.hp = foe.max_hp
	dash(shear, shear.data.abilities[2].at_rank(4))
	check(foe.hp == foe.max_hp, "a dash without damage hits nobody")

	glass.position = Vector3.ZERO
	AbilityRunner.execute(glass, w, Vector3.RIGHT * 5.0)
	glass._on_stasis()
	check(not glass.dashing and glass._dash_hit == null, "stasis ends the hits with the dash")
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures else 0)
