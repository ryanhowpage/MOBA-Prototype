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
	_case_1()
	get_tree().quit(1 if failures else 0)


func _case_1() -> void:
	var c := _hero("astronaut")
	c.enter_stasis(1.0)
	c.start_recall()
	_check(not c.is_recalling(), "C1 Stasis blocks Recall")
	_step(c, 25)
	c.apply_stun(1.0)
	c.start_recall()
	_check(not c.in_stasis() and not c.is_recalling(), "C1 Stun blocks Recall")
	_step(c, 25)
	c.start_recall()
	_check(c.is_recalling(), "C1 Recall works after recovery")
