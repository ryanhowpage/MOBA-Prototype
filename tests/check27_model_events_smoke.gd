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
