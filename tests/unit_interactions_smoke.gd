extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func reset() -> void:
	for child in get_children():
		child.free()
	Game.reset()
	Game.world = self
	Game.presentation = false
	Game.match_time = 100.0


func voyager(id: String, team := 0, x := 0.0) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	c.position.x = x
	add_child(c)
	c.set_process(false)
	c.level = 6
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = c.max_mana
	return c


func parry() -> Champion:
	var eq := voyager("equinox")
	eq.parry_time = 1.5
	eq.parry_stun = 0.5
	return eq


func _ready() -> void:
	test_feedback()
	print("Unit interactions: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_feedback() -> void:
	reset()
	var maker := voyager("mirage", 1, 30)
	var decoy := Decoy.spawn(voyager("glass", 1, 2), 1, 5)
	decoy.arm(maker, maker.abilities.W)
	var eq := parry()
	eq._release_attack(decoy)
	check(eq.hp < eq.max_hp and eq.parry_time > 0 and not maker.is_stunned(), "E24 Feedback bypasses Parry")
