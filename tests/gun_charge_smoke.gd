extends Node3D
## Headless test for the light that runs through a gun (visuals/gun_charge.gd)
## and Beepis's laser. Run from the project folder:
##   godot --headless --path . res://tests/gun_charge_smoke.tscn
## 1. On the model alone: nothing is made before the first shot, the light runs
##    breech to muzzle, a canceled wind-up fizzles, W has no laser, and
##    Charged Slug makes only the next attack's laser bigger.
##    The barrel points down the firing line for as long as light is in it, and
##    the beam is never wider than the gap between the rails.
## 2. In play: a real attack, Q and R fire it, and the laser is nearly at the
##    muzzle when the shot is released.
## 3. Online: a puppet's wind-up, cast events and second round fire it too.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const DT := 1.0 / 60.0
var _failures := 0
var _shots := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ready() -> void:
	GunCharge.force = true
	Game.reset()
	Game.world = self
	_test_model()
	await _test_match()
	_test_online()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _step(m: ChampionModel, seconds: float, winding := false) -> void:
	for i in roundi(seconds / DT):
		m.update_state(DT, 0.0, 3.8, winding, false)


func _test_model() -> void:
	print("== The model alone")
	var m := ChampionModel.create(load("res://data/beepis.tres"), Color.BLUE)
	add_child(m)
	var laser: GunCharge = m._laser
	_step(m, 0.5)
	_check(m._gun.get_node_or_null("GunCharge") == null, "no laser nodes before the first shot")
	_step(m, 0.05, true)
	var early := laser.head
	_step(m, 0.1, true)
	_check(early > 0.05 and laser.head > early + 0.2, "the light runs up the gun during the wind-up (%.2f, then %.2f)" % [early, laser.head])
	_check(m._gun.get_node("GunCharge").visible, "and it shows")
	m.on_attack()
	_step(m, 0.05)
	_check(laser.phase == GunCharge.DRAINING, "it is out of the muzzle just after the release")
	_step(m, 0.6)
	_check(laser.phase == GunCharge.IDLE and not m._gun.get_node("GunCharge").visible, "and gone soon after")

	_step(m, 0.08, true)
	_step(m, 0.3)
	_check(laser.phase == GunCharge.IDLE and laser._flash == 0.0, "a canceled wind-up fizzles with no muzzle flash")

	for row in [["Q", "skillshot", true], ["W", "dash", false], ["E", "empower", false], ["R", "target_shot", true]]:
		m.cast_key = row[0]
		m.on_cast(row[1])
		_step(m, 0.02)
		_check((laser.phase != GunCharge.IDLE) == row[2], "%s %s the laser" % [row[0], "fires" if row[2] else "does not fire"])
		_step(m, 1.0)
	m.on_attack()
	_check(laser._power >= 2.0, "the attack after Charged Slug has the big laser")
	_step(m, 0.6)
	m.on_attack()
	_check(laser._power == 1.0, "the one after that is a normal one")
	_test_aim(m)
	m.on_death()
	_check(laser.phase == GunCharge.IDLE and not laser._root.visible, "death puts it out")
	m.queue_free()


## Degrees between the barrel and the way the shot flies (straight ahead).
func _off_line(m: ChampionModel) -> float:
	var z: Vector3 = (m.global_basis.inverse() * m._gun.global_basis).z
	return rad_to_deg(z.angle_to(Vector3.BACK))


func _test_aim(m: ChampionModel) -> void:
	var laser: GunCharge = m._laser
	for k in ["attack", "Q", "E", "R"]:
		_step(m, 1.2)
		if k in ["Q", "E", "R"]:
			m.cast_key = k
			m.on_cast("")
		if k in ["attack", "E"]:
			_step(m, 0.15, true)
			m.on_attack()
		var flash := -1.0
		var worst := 0.0
		var widest := 0.0
		for i in 40:
			_step(m, DT)
			if laser.phase == GunCharge.DRAINING:
				worst = maxf(worst, _off_line(m))
				if flash < 0.0:
					flash = _off_line(m)
				widest = maxf(widest, laser.fill() * laser.radius_at(1.0))
		_check(flash >= 0.0 and worst < 2.0, "%s: the laser leaves along the firing line (%.1f degrees off, %.1f at most)" % [k, flash, worst])
		_check(widest > 0.02 and widest <= 0.05, "%s: the beam fits the fork's gap (%.0f of 100 mm)" % [k, widest * 2000.0])


func _spawn(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	return c


func _test_match() -> void:
	print("\n== In play")
	var me := _spawn("beepis", Game.TEAM_BLUE, Vector3.ZERO)
	var foe := _spawn("keel", Game.TEAM_RED, Vector3(4, 0, 0))
	child_entered_tree.connect(func(n): if n is Projectile: _shots += 1)
	for i in 5:
		await get_tree().process_frame
	var laser: GunCharge = me.model._laser
	me.order_attack(foe)
	var at_release := -1.0
	for i in 400:
		await get_tree().process_frame
		if _shots > 0:
			at_release = laser.head
			break
	_check(at_release > 0.6, "at the release of a real attack the light is near the muzzle (%.2f of the way)" % at_release)
	me.attack_target = null
	foe.queue_free()
	me.queue_free()
	await get_tree().process_frame


func _test_online() -> void:
	print("\n== Online puppet")
	var them := _spawn("beepis", Game.TEAM_RED, Vector3(2, 0, 2))
	them.puppet = true
	var laser: GunCharge = them.model._laser
	them._windup_left = 0.1
	for i in 8:
		them._update_model(DT)
	_check(laser.phase == GunCharge.CHARGING, "a puppet's wind-up starts the light")
	them._windup_left = -1.0
	them._update_model(DT)
	_check(laser.phase not in [GunCharge.LEAVING, GunCharge.DRAINING], "the end of its wind-up alone doesn't fire it, it may be a cancel")
	# ClientWorld plays the swing on the server's attack event.
	them.model.on_attack()
	_check(laser.phase in [GunCharge.LEAVING, GunCharge.DRAINING], "the attack event fires it")
	for k in ["Q", "R"]:
		for i in 60:
			them._update_model(DT)
		var ev := FxDirector.describe("cast", them, Vector3.ZERO, {"ability": them.abilities[k], "key": k, "point": Vector3.RIGHT * 5})
		FxDirector.play(ev)
		_check(laser.phase == GunCharge.LEAVING, "its %s cast event fires it" % k)
	for i in 60:
		them._update_model(DT)
	FxDirector.play(FxDirector.describe("passive", them, Vector3.ZERO, {"effect": "double_shot_fire", "dur": 0.0}))
	_check(laser.phase == GunCharge.LEAVING, "Courier's Rhythm's second round fires it")
	them.queue_free()
