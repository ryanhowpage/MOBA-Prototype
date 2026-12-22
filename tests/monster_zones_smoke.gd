extends Node3D

var failures := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)


func _hero(id: String, side := 0, pos := Vector3.ZERO) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), side)
	add_child(c)
	c.global_position = pos
	c.spawn_point = Vector3(-40, 0, 0)
	c.set_process(false)
	c.set_physics_process(false)
	for slot in c.ability_order:
		c.ranks[slot] = 1
		c._refresh_ability(slot)
	return c


func _step(c: Champion, ticks: int) -> void:
	for i in ticks:
		c._simulate(0.05)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	await get_tree().process_frame
	_case_43()
	get_tree().quit(1 if failures else 0)


func _case_43() -> void:
	var c := _hero("goobler")
	var a := c.abilities["R"].duplicate() as AbilityData
	var normal := AbilityText.effect(a)
	_check("first basic attack on each enemy Voyager" in normal and "takedown" not in normal, "C43 One stun per Voyager on basic attacks")
	a.refresh_on_takedown = 8.0
	_check("A Voyager takedown resets the time left to 8 s." in AbilityText.effect(a), "C43 Accretion refreshes instead of adding time")
