extends "res://entities/models/salvor.gd"
## Davy's Locker, a skin for Salvor: a salvage diver, the chest on his back and
## the ship it came from. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins).

var _chest: Node3D  ## The whole sea chest on his back (every form; its lid is _lid).
var _lid: Node3D  ## The lid, hinged at the top against his back. - on X opens it further. Shut in form 1.
var _lights: Array[Node3D] = []  ## Three ghost lights over the open chest (forms 2 and 3).
var _coins: Node3D  ## Form 2 and 3: coins on a string that spill over the chest's edge.
var _bow: Node3D  ## Form 3: the ship's bow that rides over him. Nods on X.
var _lantern: Node3D  ## Form 3: the ship's lantern, hung from the bowsprit. Swings on X and Z.
var _sail: Node3D  ## Form 3: what is left of the sail, behind him.
var _hose: Node3D  ## Forms 1 and 2: the loose air hose at his side, on three joints that follow each other (empty in form 3).
var _hose_b: Node3D
var _hose_c: Node3D


func _build() -> void:
	super()
	_chest = pivot(Vector3(0, 0.46, -0.2), torso)
	_lid = pivot(Vector3(0, 0.17, -0.02), _chest)
	for at: Vector3 in [Vector3(-0.2, 0.34, -0.2), Vector3(0.06, 0.46, -0.26), Vector3(0.24, 0.3, -0.16)]:
		_lights.append(pivot(at, _chest))
	_coins = pivot(Vector3(0.16, 0.1, -0.36), _chest)
	_bow = pivot(Vector3(0, 0.6, -0.16), torso)
	_lantern = pivot(Vector3(0, 0.44, 0.62), _bow)
	_sail = pivot(Vector3(0, 0.3, -0.2), _bow)
	_hose = pivot(Vector3(0.24, 0.5, 0.1), torso)
	_hose_b = pivot(Vector3(0.12, -0.2, 0.06), _hose)
	_hose_c = pivot(Vector3(0.02, -0.22, 0.0), _hose_b)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.5) if dying else 1.0
	var spell := cast_env() * live if cast_pulse > 0.0 else 0.0
	_lid.rotation.x = (0.05 * sin(time * 1.4) - 0.25 * spell - 0.12 * move_blend * absf(sin(gait_phase))) if form > 1 else 0.0
	for i in 3:
		var at: Vector3 = [Vector3(-0.2, 0.34, -0.2), Vector3(0.06, 0.46, -0.26), Vector3(0.24, 0.3, -0.16)][i]
		var w := time * 1.1 + i * 2.1
		_lights[i].position = at + Vector3(0.05 * sin(w), 0.05 * sin(w * 1.3) + 0.12 * spell, 0.04 * cos(w))
		_lights[i].scale = Vector3.ONE * maxf(live, 0.02)
	var swing := sin(gait_phase - 0.8) * move_blend
	_coins.rotation = Vector3(0.12 * sin(time * 1.5), 0, 0.10 * sin(time * 1.1) + 0.2 * swing)
	_bow.rotation = Vector3(0.025 * sin(time * 0.9), 0, 0.025 * sin(time * 0.7))
	_lantern.rotation = Vector3(0.14 * sin(time * 1.6) - 0.3 * attack_kick, 0, 0.12 * sin(time * 1.2) + 0.2 * swing)
	_sail.rotation = Vector3(0.06 * sin(time * 1.3) + 0.2 * move_blend, 0.05 * sin(time * 0.8), 0)
	_hose.rotation = Vector3(0.08 * sin(time * 1.2), 0, 0.06 * sin(time * 1.7))
	_hose_b.rotation = Vector3(0.10 * sin(time * 1.2 - 0.8) + 0.15 * move_blend, 0, 0.08 * sin(time * 1.7 - 0.8))
	_hose_c.rotation = Vector3(0.14 * sin(time * 1.2 - 1.6) + 0.2 * move_blend, 0, 0.10 * sin(time * 1.7 - 1.6))
