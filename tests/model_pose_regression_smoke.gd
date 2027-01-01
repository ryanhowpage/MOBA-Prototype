extends Node
## Advance model poses on a fixed clock so interruptions land mid-animation.

const Held := preload("res://tests/held.gd")

class Rider extends Node3D:
	var shark_form := "jarvis"


func _advance(model: ChampionModel, frames: int) -> void:
	for frame in frames:
		model.update_state(1.0 / 60.0, 0.0, 5.0, false, false)


var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _cast(model: ChampionModel, key: String) -> void:
	for ability in load("res://data/%s.tres" % model.voyager_id).abilities:
		if ability.key == key:
			model.cast_key = key
			model.on_cast(ability.kind)
			return


func _run() -> void:
	var rider := Rider.new()
	add_child(rider)
	var shark = ChampionModel.create(load("res://data/sharkbite.tres"), Color.BLUE)
	rider.add_child(shark)
	_advance(shark, 180)
	rider.shark_form = "sharkbite"
	shark.on_death()
	_advance(shark, 60)
	_check(shark._shark.visible and shark._shark.position.y < 0.0, "Jarvis stays visible as he sinks")
	_check(not shark._javelin.visible, "the hand javelin stays hidden during the fall")

	_vigil()
	if not Held.out("torque"):
		_torque()
	if not Held.out("klaxon"):
		_klaxon()
	print("Model pose regressions: %d failures" % failures)
	get_tree().quit(1 if failures else 0)


func _vigil() -> void:
	var vigil = ChampionModel.create(load("res://data/vigil.tres"), Color.BLUE)
	add_child(vigil)
	_cast(vigil, "W")
	# Simulate the small scale drift left by repeated arm rotations.
	vigil.arm_l.scale.y = 1.00002
	vigil.cast_pulse = 0.8
	vigil._pose(0.0)
	var plate: Basis = vigil.arm_l.basis.orthonormalized() * vigil._shield.basis
	var face := Basis(Vector3.UP, -1.14 - deg_to_rad(68.0))
	_check(plate.x.distance_to(face.x) < 0.001, "Breakwater turns the shield toward the crystal fist after arm drift")


func _torque() -> void:
	var torque = ChampionModel.create(load("res://data/torque.tres"), Color.BLUE)
	add_child(torque)
	_cast(torque, "W")
	_advance(torque, 12)
	_check(torque._lever.rotation.x < -0.35, "Clutch pulls the lever down")
	_cast(torque, "Q")
	_advance(torque, 60)
	_check(is_zero_approx(torque._lever.rotation.x), "interrupting Clutch releases the lever")

	# Rotation updates during a long walk can leave a little scale on the
	# torso. Check the first partial blend, before full wind-up resets it.
	for frame in 2100:
		torque.update_state(1.0 / 30.0, 3.8, 5.0, false, false)
	torque.update_state(1.0 / 30.0, 0.0, 5.0, true, false)
	_check(torque.torso.basis.get_scale().is_equal_approx(Vector3.ONE), "Torque starts winding up with a unit basis after a long walk")
	for frame in 7:
		torque.update_state(1.0 / 30.0, 0.0, 5.0, true, false)
	torque.on_attack()
	torque.update_state(1.0 / 30.0, 0.0, 5.0, false, false)
	_check(torque.torso.basis.get_scale().is_equal_approx(Vector3.ONE), "Torque lands his spanner strike with a unit basis")


func _klaxon() -> void:
	var klaxon = ChampionModel.create(load("res://data/klaxon.tres"), Color.BLUE)
	add_child(klaxon)
	_cast(klaxon, "Q")
	_advance(klaxon, 6)
	var rock: float = klaxon.torso.rotation.x
	_check(rock < -0.1, "Siren Pulse rocks him back (%.2f)" % rock)
	_check(absf(klaxon._horns[0].rotation.x + rock) < 0.1, "the horns stay level as he rocks back (%.2f)" % klaxon._horns[0].rotation.x)
	_cast(klaxon, "W")
	_advance(klaxon, 60)
	# Only the slow idle sway is left.
	for horn in klaxon._horns:
		_check(horn.scale.is_equal_approx(Vector3.ONE) and absf(horn.rotation.x) < 0.1, "horns reset")

	klaxon.on_death()
	_advance(klaxon, 48)
	var energy: float = klaxon._beacon_mat.emission_energy_multiplier
	klaxon._death_extra(klaxon.death_t)
	_check(is_equal_approx(energy, klaxon._beacon_mat.emission_energy_multiplier), "beacon keeps its custom flicker")
