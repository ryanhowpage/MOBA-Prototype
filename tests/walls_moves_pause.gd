extends Node3D

var failed := 0
var world := Node3D.new()


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	add_child(world)
	Game.world = world
	await get_tree().process_frame
	await _walls()
	_corridor()
	print("Walls, moves and pauses: %d failures" % failed)
	get_tree().quit(int(failed > 0))


func _check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)


func _spawn(id: String, team: int, x: float) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	world.add_child(c)
	c.position.x = x
	c.spawn_point = Vector3(0, 0, 400)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = c.max_mana
	return c


func _clear() -> void:
	for child in world.get_children():
		child.free()


func _walls() -> void:
	for row in [["corvid", "R"], ["corvid", "E"], ["hush", "E"], ["solstice", "E"],
			["redshift", "R"], ["lagrange", "E"], ["umbra", "E"], ["stowaway", "E"], ["ferrite", "E"]]:
		for blocked in [false, true]:
			if blocked:
				var wall := Construct.new()
				wall.kind = "blast"
				wall.team = 1
				wall.ability = load("res://data/truss.tres").abilities[1]
				wall.a = Vector3(2, 0, -4)
				wall.b = Vector3(2, 0, 4)
				world.add_child(wall)
			var c := _spawn(row[0], 0, 0.6)
			var t := _spawn("glass", 1, 3.2)
			t.set_process(false)
			if row[0] == "ferrite":
				Magnetize.apply(c, t, 9.0)
			if row[0] == "corvid" and row[1] == "E":
				AbilityRunner.hit(c, t, 5.0, c.abilities.Q)
			var hp := t.hp
			var label := "%s %s blocked=%s" % [row[0], row[1], blocked]
			_check(c.cast(row[1], t.position), "cast " + label)
			await get_tree().create_timer(2.3 if row[0] == "redshift" else 0.9).timeout
			_check((t.hp < hp) != blocked, "arrival " + label)
			_clear()


func _corridor() -> void:
	var st := _spawn("stowaway", 0, 0)
	var corridor := CorridorEffect.new()
	for side in [0, 1]:
		corridor.team = side
		st.stow_left = 1.0
		_check(not corridor.can_ride(st), "Stowed rider")
		st.stow_left = 0.0
		_check(corridor.can_ride(st), "Released rider")
	corridor.free()
	_clear()
