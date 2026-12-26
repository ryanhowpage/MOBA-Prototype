extends "res://entities/models/roche.gd"
## Tides Of Time, a skin for Roche: a moon on a string, water that lifts and
## circles them, then a gown made of ocean under a broken moon ring. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _moon: Node3D  ## Form 1 and 2: the string and the stone moon that floats on it. Stands upright on the left wrist; rotate to sway it.
var _tide_a: Node3D  ## Form 2 and 3: a long curl of water that circles the waist. Turns about Y.
var _tide_b: Node3D  ## Form 2 and 3: another, chest high, the other way round.
var _gown: Node3D  ## Every form: the skirt, belt to floor. Swings about X and Z.
var _train: Node3D  ## Form 3: the back of it, hanging from the shoulders. Swings about X and Z.
var _train_end: Node3D  ## Its lower half, a child of _train.
var _halo: Node3D  ## Form 3: the broken moon ring behind the head. Turns about Z.
var _halo_bits: Array[Node3D] = []  ## Form 3: five loose stones in the gap of that ring.
var _crest_l: Node3D  ## Form 3: the wave that breaks over each shoulder.
var _crest_r: Node3D


func _build() -> void:
	super()
	_moon = pivot(Vector3(0, 0.05, 0), hand_l)
	_tide_a = pivot(Vector3(0, 1.0, 0))
	_tide_b = pivot(Vector3(0, 1.3, 0))
	_gown = pivot(Vector3(0, 0.14, 0), hips)
	_train = pivot(Vector3(0, 0.6, -0.15), torso)
	_train_end = pivot(Vector3(0, -0.56, -0.1), _train)
	_halo = pivot(Vector3(0, 0.08, -0.2), head)
	for i in 5:
		var a := deg_to_rad(28.0 + 15.0 * i)
		_halo_bits.append(pivot(Vector3(sin(a) * 0.37, cos(a) * 0.37, 0), _halo))
	_crest_l = pivot(Vector3(0.17, 0.62, -0.03), torso)
	_crest_r = pivot(Vector3(-0.17, 0.62, -0.03), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.6) if dying else 1.0
	var spell := cast_env() * live if cast_pulse > 0.0 else 0.0
	var turn := TAU * ease01(cast_t()) * float(cast_pulse > 0.0)
	var lag := sin(gait_phase - 0.7) * move_blend
	# The string always pulls straight up, whatever the arm does.
	var up := Basis.IDENTITY
	var n: Node3D = hand_l
	while n != self and n != null:
		up = n.basis.orthonormalized() * up
		n = n.get_parent_node_3d()
	_moon.basis = up.inverse() * Basis.from_euler(Vector3(-0.2 * move_blend + 0.06 * sin(time * 0.9) - 0.15 * spell, 0, 0.05 * sin(time * 0.7) + 0.08 * lag) * live + Vector3(1.5, 0, 0) * (1.0 - live))
	_tide_a.rotation = Vector3(0.10 * sin(time * 0.8), time * 0.9 + turn, 0.12)
	_tide_b.rotation = Vector3(0.10, -time * 0.7 - turn, 0.1 * sin(time * 0.6) - 0.12)
	_tide_a.position.y = 1.0 + 0.05 * sin(time * 1.4) + 0.12 * spell - 0.8 * (1.0 - live)
	_tide_b.position.y = 1.3 + 0.05 * sin(time * 1.4 + 2.0) + 0.12 * spell - 1.1 * (1.0 - live)
	_gown.rotation = Vector3(0.05 * move_blend, 0, 0.04 * lag + 0.02 * sin(time * 0.9))
	_train.rotation = Vector3(0.06 + 0.35 * move_blend + 0.05 * sin(time * 1.1) + 0.15 * spell, 0, 0.05 * lag)
	_train_end.rotation = Vector3(0.10 * sin(time * 1.1 - 0.9) + 0.22 * move_blend, 0, 0.05 * sin(time * 0.8))
	_halo.rotation.z = 0.10 * sin(time * 0.5) + turn
	for i in 5:
		_halo_bits[i].rotation = Vector3(time * (0.5 + 0.1 * i), time * 0.4 + i, 0)
	_crest_l.rotation = Vector3(0, 0, 0.05 * sin(time * 1.3) + 0.2 * spell)
	_crest_r.rotation = Vector3(0, 0, -0.05 * sin(time * 1.3 + 0.8) - 0.2 * spell)
