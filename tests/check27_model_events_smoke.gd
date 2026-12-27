extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	VoyagerSkins.show_unfinished()
	attacks()
	plate()
	tether()
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


class Client extends ClientWorld:
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)


func spawn(id: String) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE)
	add_child(c)
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
	c.model = ChampionModel.create(c.data, Game.team_color(c.team))
	c.add_child(c.model)
	return c


func attacks() -> void:
	var world := Client.new()
	add_child(world)
	for id in ["cinder", "strafe"]:
		var c := spawn(id)
		c.puppet = true
		world._units[1] = c
		c._windup_left = 0.1
		c._update_model(0.04)
		c._windup_left = -1.0
		c._update_model(0.04)
		check(c.model.attack_kick == 0.0, "D131 %s cancels without a swing" % id)
		c.model.attack_kick = 0.0
		var msg := {"k":"ev", "e":"attack", "u":1, "x":0.0, "z":0.0, "team":c.team}
		if id == "strafe":
			msg["gun"] = "L"
		world._on_effects([msg])
		check(c.model.attack_kick == 1.0, "D131 %s swings on the event frame" % id)
		c.free()
	world.free()


func plate() -> void:
	var c := spawn("albedo")
	for seconds in [2.0, 3.0]:
		c.abilities.W.duration = seconds
		c.model.cast_key = "W"
		c.model.on_cast("mirror_plate")
		c.model.update_state(seconds - 0.1, 0, 0, false, false)
		check(is_equal_approx(c.model.get("_plate_glow"), 0.1), "D133 Mirror Plate lasts %.1f s" % seconds)
		c.model.update_state(0.2, 0, 0, false, false)
		check(c.model.get("_plate_glow") == 0.0, "D133 glow ends with plate")
	c.free()


func tether() -> void:
	var world := Client.new()
	add_child(world)
	var c := spawn("perihelion")
	var target := spawn("cinder")
	c.puppet = true
	world._units = {1:c, 2:target}
	world._on_effects([{"k":"cons", "kind":"lock", "team":c.team, "src":1, "dst":2,
		"x1":0, "z1":0, "x2":3, "z2":0, "x":0, "z":0, "r":3, "delay":0, "dur":3}])
	var halo: Node3D = c.model.get("_halo")
	c._update_model(0.02)
	check(is_equal_approx(halo.scale.x, 1.25), "D134 client tether lights Orbit Lock")
	world.get_child(0).free()
	c._update_model(0.02)
	check(is_equal_approx(halo.scale.x, 1.0), "D134 tether end clears halo")
	world.free()
	c.free()
	target.free()
