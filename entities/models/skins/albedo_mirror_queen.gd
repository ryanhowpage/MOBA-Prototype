extends "res://entities/models/albedo.gd"
## Mirror Queen, a skin for Albedo: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## four hanging mirrors are Albedo's own _panel_nodes, the big one is his
## _shield and the train swings on his _sail.

var _gown_l: Node3D  ## Left half of the skirt below the waist, all forms. Hangs on the thigh, so it walks by itself.
var _gown_r: Node3D  ## The right half.
var _thorns: Node3D  ## Forms 2 and 3: the briars on the big mirror, from its foot. Turns about Z.
var _veil: Node3D  ## Form 1: the linen veil at the back of the helm. Swings about X.
var _collar: Node3D  ## Form 3: the fan of mirror shards standing behind the head.
var _court_l: Node3D  ## Form 3: the two small mirrors that float beside the left hip. They may circle him.
var _court_r: Node3D  ## Form 3: the two beside the right hip.
var _hand_mirror: Node3D  ## The small silver hand mirror hanging from the belt, on the right (forms 1 and 2).


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_thorns = pivot(Vector3(0, -0.5, 0.03), _shield)
	_veil = pivot(Vector3(0, 0.2, -0.1), head)
	_collar = pivot(Vector3(0, 0.7, -0.2), torso)
	_court_l = pivot(Vector3(0.62, 0.12, -0.2), torso)
	_court_r = pivot(Vector3(-0.62, 0.12, -0.2), torso)
	_hand_mirror = pivot(Vector3(-0.3, 0.02, 0.12), hips)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# Everything that hangs lags a little; the small court bobs in turn.
	var walk := minf(stride_scale, 1.0)
	_veil.rotation = Vector3(0.12 * walk + 0.03 * sin(time * 1.3), 0, 0.03 * sin(time * 0.9))
	_hand_mirror.rotation = Vector3(0.10 * gait_wave(-0.6), 0, 0.05 * sin(time * 1.1))
	_court_l.position = Vector3(0.62, 0.12 + 0.03 * sin(time * 1.2), -0.2)
	_court_r.position = Vector3(-0.62, 0.12 + 0.03 * sin(time * 1.2 + 2.0), -0.2)
	_court_l.rotation.y = 0.25 * sin(time * 0.7)
	_court_r.rotation.y = 0.25 * sin(time * 0.7 + 1.5)
