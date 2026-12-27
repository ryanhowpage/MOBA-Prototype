extends Node3D
## One basic attack costs a ward one hit, including the projectile and any
## delayed echoes. Run with godot --headless --path . res://tests/ward_hits_smoke.tscn

const WARDS := {"scout_ward": 3, "scouts_lantern": 3, "null_buoy": 4}
var _failures := 0
var _hits := 0


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var enemy := _champion("glass", Game.TEAM_RED)
	enemy.position = Vector3.RIGHT
	Game.fx.connect(func(kind, unit, _pos, info):
		if kind == "hit" and unit == enemy and info.amount > 0.0:
			_hits += 1)
	for pair in [["astronaut", ""], ["vigil", "W"], ["tachyon", "Q"], ["tachyon", "R"], ["glass", ""]]:
		for item_id in WARDS:
			_case(pair[0], pair[1], item_id, enemy)
	print("Ward hits: %d failure(s)" % _failures)
	get_tree().quit(1 if _failures else 0)


func _champion(id: String, side: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), side)
	add_child(c)
	c.set_process(false)
	return c


func _case(id: String, key: String, item_id: String, enemy: Champion) -> void:
	var attacker := _champion(id, Game.TEAM_BLUE)
	var label := id if key == "" else id + " " + key
	if key != "":
		attacker.ranks[key] = 1
		attacker._refresh_ability(key)
	var item: ItemData = load("res://data/items/%s.tres" % item_id)
	var ward := NullBuoy.new() if item_id == "null_buoy" else Ward.new()
	ward.configure(enemy.team, enemy, item)
	add_child(ward)
	ward.position = Vector3.FORWARD
	if key != "":
		_cast(attacker, key)
	var attacks := 0
	var single := true
	while ward.alive and attacks < WARDS[item_id] + 1:
		var before := ward.hp
		_attack(attacker, ward)
		attacks += 1
		if attacks == 1 and key == "Q":
			_check(attacker.empower_ability == null, "Echo Round is spent on the first attack")
		single = single and before - ward.hp == 1.0
	_check(single and not ward.alive and attacks == WARDS[item_id],
			"%s breaks %s in %d attacks (got %d)" % [label, item.display_name, WARDS[item_id], attacks])
	if id == "astronaut":
		_check(attacker.passive_cooldown_left == 0.0, "Charged Glove stays ready")
	elif id == "vigil":
		_check(attacker.spellblade_time > 0.0, "Vigil keeps the spellblade charge")
	ward.free()
	# The retained charges and loop still work on a Voyager. Only Q needs rearming.
	if key == "Q":
		_cast(attacker, key)
	enemy.hp = enemy.max_hp
	_hits = 0
	_attack(attacker, enemy)
	var expected := 1 if id == "glass" else 2
	_check(_hits == expected, "%s vs Voyager: expected %d damage events, got %d" % [label, expected, _hits])
	attacker.free()


func _cast(c: Champion, key: String) -> void:
	c.mana = c.max_mana
	c.cooldowns[key] = 0.0
	_check(c.cast(key, c.global_position), "%s casts %s" % [c.unit_name, key])


func _attack(c: Champion, target: Unit) -> void:
	c._release_attack(target)
	# Finish the shot first: its landing can create a delayed strike.
	for n in get_children():
		if n is Projectile and n.target == target:
			n._process(1.0)
			n.free()
	for n in get_children():
		if n is DelayedStrike and n.target == target:
			n._process(n.delay + 0.1)
			n.free()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1
