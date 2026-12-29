extends Node3D

const Held := preload("res://tests/held.gd")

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
	await _slip()
	_channels()
	await _pause()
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
		if Held.out(row[0]):
			continue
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
	if Held.out("stowaway"):
		return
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


func _slip() -> void:
	var losses := []
	for lead in [0.3, 0.05]:
		var c := _spawn("redshift", 0, -1.5)
		var t := _spawn("glass", 1, 0)
		t.set_process(false)
		var hp := t.hp
		_check(c.cast("R", t.position), "Light Delay")
		await get_tree().create_timer(c.abilities.R.delay - lead).timeout
		_check(c.cast("Q", t.position), "Slip")
		await get_tree().create_timer(lead + 0.4).timeout
		losses.append(hp - t.hp)
		_clear()
	_check(losses[0] > 0 and is_equal_approx(losses[0], losses[1]), "Slip and bonus %s" % [losses])


func _channels() -> void:
	var c := _spawn("ansible", 0, -4)
	var ally := _spawn("glass", 0, 0)
	_check(ally.start_channel(2.0, "Planting", func(): pass), "Started planting")
	AbilityRunner.swap_places(c, ally, c.abilities.E)
	_check(not ally.is_channeling(), "Swap interrupts planting")
	_clear()
	c = _spawn("redshift", 0, -4)
	var t := _spawn("glass", 1, 0)
	c.start_recall()
	_check(c.is_recalling(), "Started recall")
	AbilityRunner.light_delay_land(c, t, c.abilities.R, 20.0, 0)
	_check(not c.is_recalling(), "Light Delay interrupts recall")
	_clear()


func _pause() -> void:
	var c := _spawn("truss", 0, -3)
	var t := _spawn("glass", 1, 0)
	_check(c.cast("R", t.position), "Keystone")
	Game.paused = true
	world.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(c.abilities.R.delay + 0.2).timeout
	_check(TrussBuild.of(c, "pylon").is_empty(), "Keystone frozen")
	Game.paused = false
	world.process_mode = Node.PROCESS_MODE_INHERIT
	await get_tree().create_timer(c.abilities.R.delay + 0.2).timeout
	_check(TrussBuild.of(c, "pylon").size() == 1, "Keystone resumed")
	_clear()
