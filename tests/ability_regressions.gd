extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func spawn(id: String, x := 0.0, team := Game.TEAM_BLUE) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.position.x = x
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
	c.mana = c.max_mana
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	for test in [lens]:
		await test.call()
		for child in get_children():
			child.queue_free()
		await get_tree().process_frame
	print("Ability regressions failed: ", failures)
	get_tree().quit(int(failures > 0))


func lens() -> void:
	var c := spawn("zerus")
	var e := spawn("glass", 2.0, Game.TEAM_RED)
	c.relic = load("res://data/relics/singularity_lens.tres")
	c.relic_tier = 3
	for kind in ["dust_bank", "veil_ring", "inversion", "crystallize", "blast_wall", "tripwire", "keystone", "cone", "wave", "storm", "full_eclipse", "cryovolcano", "area", "field", "wick", "seep", "eclipse_step", "target_shot", "kessler_syndrome"]:
		var a := AbilityData.new()
		a.kind = kind
		e.slow_time = 0.0
		Relics.on_ability_hit(c, e, a)
		var single: bool = kind in ["wick", "seep", "eclipse_step", "target_shot", "kessler_syndrome"]
		check((e.slow_time > 0.0) != single, "D10 Lens " + kind)
