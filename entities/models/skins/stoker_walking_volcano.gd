extends "res://entities/models/stoker.gd"
## Walking Volcano, a skin for Stoker (Flagship): pivots of its own. They hold
## parts of the skin's meshes (tools/voyager_meshes/skins/stoker_walking_volcano.py).
## Every form has the same pivots; the palms come with form 2, crown and village
## with form 3.

var _rock_l: Node3D  ## The rocks on the shoulders.
var _rock_r: Node3D
var _lid: Node3D  ## The stone lid on the cone he carries (gone to the side from form 2 on).
var _crown: Node3D  ## The crater rim round the helm (form 3).
var _village: Node3D  ## The tiny village on the left shoulder (form 3).
var _palms: Node3D  ## The palms on the right shoulder (form 2 and 3).
## The molten rock in his cracks: legs, trunk and arms, helm and cone. On death
## they go dark in that order. Form 1 has none of it showing.
var _lava: Array[StandardMaterial3D] = []
var _crater: Node3D  ## The mouth of the cone: what it gives off starts here.


func _build() -> void:
	super()
	for i in 3:
		_lava.append(DarkRelay.glow_mat(Color("FF9A22"), 0.9))
	_rock_l = pivot(Vector3(0.03, 0.06, 0), arm_l)
	_rock_r = pivot(Vector3(-0.03, 0.06, 0), arm_r)
	_village = pivot(Vector3(0.02, 0.11, 0), _rock_l)
	_palms = pivot(Vector3(-0.02, 0.11, 0), _rock_r)
	_crown = pivot(Vector3(0, 0.1, -0.01), head)
	_crater = pivot(Vector3(0, 0.52, 0.0), _pack)
	_lid = pivot(Vector3(0, 0, -0.1), _crater)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	for m in _lava:
		m.emission_energy_multiplier = 0.9 + 0.12 * sin(time * 2.3)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	_palms.rotation.z = 0.03 * sin(time * 1.4) + 0.05 * sin(gait_phase) * run
	_lid.rotation.x = 0.0 if form == 1 else -0.03 * absf(sin(time * 5.0))
	# The village stays level, whatever the arm does.
	var up := (arm_l.basis * _rock_l.basis).inverse() * Vector3.UP
	_village.basis = Basis(Quaternion(Vector3.UP, up.normalized()))
