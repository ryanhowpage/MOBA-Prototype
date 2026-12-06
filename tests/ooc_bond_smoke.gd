extends Node3D
## Headless check of out-of-combat passive bonds (SynergyData.out_of_combat):
## Wind Catchers gives Vela and Drogue +15% move speed each, only after 5 s
## out of combat, and each loses it on entering combat.
##   godot --headless --path . res://tests/ooc_bond_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func voyager(id: String, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE)
	add_child(c)
	c.global_position = at
	return c


func _ready() -> void:
	Game.world = self
	var v := voyager("vela", Vector3.ZERO)
	var d := voyager("drogue", Vector3(30, 0, 0))
	await get_tree().process_frame
	var base_v := v.move_speed
	var base_d := d.move_speed
	var syn := Synergies.new()
	add_child(syn)
	var bond: Dictionary = {}
	for b in syn.bonds:
		if b.data.display_name == "Wind Catchers":
			bond = b
	check(not bond.is_empty(), "Vela and Drogue form Wind Catchers")
	check(is_equal_approx(v.move_speed, base_v), "no bonus before 5 s out of combat (%.2f)" % v.move_speed)
	v.inventory._out_of_combat = 6.0
	d.inventory._out_of_combat = 1.0
	syn._process(0.0)
	check(is_equal_approx(v.move_speed, base_v * 1.15), "Vela out of combat moves 15%% faster (%.2f -> %.2f)" % [base_v, v.move_speed])
	check(is_equal_approx(d.move_speed, base_d), "Drogue, still in combat, gets nothing yet")
	var rows: Array = syn.hud_rows(v)
	check(rows.size() == 1 and rows[0][2] == true and syn.hud_rows(d)[0][2] == false, "the bond bar shows it on for Vela, off for Drogue")
	v.inventory._enter_combat()
	syn._process(0.0)
	check(is_equal_approx(v.move_speed, base_v), "entering combat removes it (%.2f)" % v.move_speed)
	check(BondBar.tooltip_for(syn.hud_rows(v)[0]).ends_with("Off: in combat"), "the tooltip says it is off in combat")
	print("FAILED: %d failure(s)" % failures if failures > 0 else "ALL PASSED")
	get_tree().quit(1 if failures > 0 else 0)
