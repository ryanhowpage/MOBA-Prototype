extends "res://entities/models/geyser.gd"
## Old Faithful, a skin for Geyser: a fountain that walks. A carved river face
## is his head, and three more look out from the bowl. The pivots hold parts of
## the skin's mesh (tools/voyager_meshes/skins). Form 1 has the stand and bowl,
## form 2 adds the faces' water, form 3 the river god on `_god`.

var _pool: Node3D  ## Every form: the water in the big bowl. Drops on Y when the fountain stops.
var _stand: Node3D  ## The pillar and upper bowl standing in it (forms 1 and 2, empty in form 3).
var _top: Node3D  ## What crowns the stand: a stone bud (form 1), a jet of water (form 2).
var _faces: Array[Node3D] = []  ## Every form: the carved faces: left, right, back. Scale z a little to breathe.
var _eyes: Array[Node3D] = []  ## Forms 2 and 3: the open eyes of each face, last his own. Scale y to 0 to shut them.
var _spouts: Array[Node3D] = []  ## Forms 2 and 3: the water out of each mouth, same order. Scale y to 0 to stop it.
var _god: Node3D  ## Form 3: the river god from the waist up. Rises and sinks on Y.
var _god_head: Node3D  ## Form 3: the head, on the neck.
var _crown: Node3D  ## Form 3: the crown of spray, on the head. Turns about Y.
var _hair: Node3D  ## Form 3: long falling water down the back, from the head.
var _god_arm_l: Node3D  ## Form 3: arms from the shoulder. The left one holds the jar.
var _god_arm_r: Node3D
var _jar: Node3D  ## Form 3: the jar on the left arm, and what it pours.


func _build() -> void:
	super()
	_pool = pivot(Vector3(0, 0.36, 0), _body)
	_stand = pivot(Vector3(0, 0.34, 0), _body)
	_top = pivot(Vector3(0, 0.27, 0), _stand)
	for i in 3:
		var a := deg_to_rad([90.0, -90.0, 180.0][i])
		_faces.append(pivot(Vector3(sin(a) * 0.6, 0.2, cos(a) * 0.68), _body))
		_faces[i].rotation.y = a
		_eyes.append(pivot(Vector3(0, 0.05, 0.08), _faces[i]))
		_spouts.append(pivot(Vector3(0, -0.06, 0.09), _faces[i]))
	_eyes.append(pivot(Vector3(0, 0.06, 0.12), head))
	_spouts.append(pivot(Vector3(0, -0.07, 0.15), head))
	_god = pivot(Vector3(0, 0.36, -0.06), _body)
	_god_head = pivot(Vector3(0, 0.43, 0.01), _god)
	_crown = pivot(Vector3(0, 0.15, 0), _god_head)
	_hair = pivot(Vector3(0, 0.05, -0.07), _god_head)
	_god_arm_l = pivot(Vector3(0.135, 0.31, 0), _god)
	_god_arm_r = pivot(Vector3(-0.135, 0.31, 0), _god)
	_jar = pivot(Vector3(0.12, -0.12, 0.16), _god_arm_l)
	acts_recall = true
	stride = 0.46
	motion_style({
		"breath_rate": 1.1, "breath": 0.15, "sway_rate": 0.5, "sway": 0.1,
		"fidget": "dip", "fidget_every": 7.3, "fidget_len": 2.27,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 1.0, "nod": 0.0,
		"atk_lean": 0.9, "atk_follow": 3.2,
		"cast_snap": 2.3, "cast_accent": "brace", "cast_amp": 0.7,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var free := 1.0 - ease01(maxf(maxf(attack_kick, windup_blend), cast_env()) * 3.0)
	var wet := form > 1
	var flow := cast_env() + 0.44 * attack_kick
	var lag := gait_wave(-1.26)
	var look := sin(time * 1.24) if wet else 0.0
	var u := flourish_t()
	var pressure := ease01(u / 0.74) * (1.0 - ease01((u - 0.74) / 0.09)) * idle_weight() * free
	var tremor := sin(time * 38.0) * pressure
	var bow := ease01(flourish() * 1.93)
	# Keep the bowl level over the planted tripod. Only the free feet rise higher.
	_body.position = _body.position.lerp(Vector3(0.015 * tremor, HIP + 0.021 * pressure, 0), free)
	_body.rotation = _body.rotation.lerp(Vector3(0, 0, 0.018 * tremor), free)
	for i in _legs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var airborne := leg_pose(0.0 if _tripod[i] == 0 else PI).y
		_legs[i].rotation.z += side * free * (0.13 * airborne + 0.045 * tremor)
		_shins[i].rotation.z -= side * free * 0.13 * airborne
	head.rotation = head.rotation.lerp(Vector3(0.53 * bow, 0.33 * look, 0), free)
	_pool.position.y = 0.36 + 0.011 * look + 0.021 * flow + 0.017 * tremor
	_pool.rotation = Vector3(0.068 * lag + 0.035 * flow, 0, 0.042 * gait_wave(-1.8))
	_stand.rotation = Vector3.ZERO
	_stand.position.y = 0.34
	_god.scale = Vector3.ONE
	_top.scale = Vector3.ONE
	if form == 2:
		_top.scale.y = 1.0 + 0.13 * sin(time * 5.2) + 0.49 * flow + 0.32 * pressure
	for i in 3:
		var a := PI if i == 2 else (PI * 0.5 if i == 0 else -PI * 0.5)
		var turn := 0.32 * sin(time * 1.5 + 2.1 * i) if wet else 0.0
		_faces[i].rotation = Vector3(0.24 * bow, a + turn, 0)
	for i in 4:
		_spouts[i].scale = Vector3(1, 1.0 + 0.09 * sin(time * 8.0 + i) + 0.24 * flow, 1)
		_spouts[i].rotation.z = 0.16 * lag
		_eyes[i].scale.y = 1.0 - 0.91 * pow(maxf(0.0, sin(time * 1.5 - i * 0.48)), 60.0)
	_god.position.y = 0.36 + 0.04 * sin(time * 1.68) + 0.08 * flow
	_god.rotation = Vector3(-0.09 * flow, 0.21 * look, -0.06 * lag)
	_god_head.rotation = Vector3(0.59 * bow + 0.08 * look, -0.18 * look, 0)
	_crown.scale = Vector3.ONE * (1.0 + 0.09 * sin(time * 3.2) + 0.19 * flow)
	_crown.rotation.y = time * 0.74
	_hair.rotation = Vector3(0.14 * look + 0.29 * move_blend, 0, 0.21 * lag)
	_god_arm_l.rotation = Vector3(-0.2 * flow, 0, 0.14 * look)
	_god_arm_r.rotation = Vector3(-0.92 * flow, 0, -0.13 * look)
	_jar.rotation = Vector3(0.19 * look + 0.14 * lag, 0, 0)


# A short, narrow version of the jet makes a single bead below the front lip.
func _drip(t: float) -> void:
	var jet: Node3D = props["jet"]
	jet.visible = t > 0.0 and t < 1.0
	if not jet.visible:
		return
	var start := _body.transform * head.transform * Vector3(0, -0.055, 0.22)
	if dying:
		start.y = 0.34
		start.z += 0.075
	var fall := ease01((t - 0.24) / 0.69)
	jet.position = start.lerp(Vector3(start.x, 0.013, start.z + 0.054), fall * fall)
	jet.rotation = Vector3.ZERO
	var bead := maxf(0.002, ease01(t / 0.2) * (1.0 - ease01((t - 0.89) / 0.11)))
	jet.scale = Vector3(0.31, 0.078, 0.31) * bead
	props["jet/top"].scale = Vector3.ONE * 0.45


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		if fx != null:
			fx.visible = not dying or death_t < 0.44
		_drip(fmod(time + 0.65, 4.7) / 0.77 if form == 1 and not dying else 0.0)
		return
	var jet: Node3D = props["jet"]
	var check := ease01(recall_t / 0.38) * (1.0 - ease01((recall_t - 0.86) / 0.49))
	var build := ease01((recall_t - 1.03) / maxf(1.0, recall_t + recall_left - 2.53))
	var t := maxf(0.0, 1.5 - recall_left)
	var launch := ease01(t / 0.49)
	var hold := (0.52 * ease01((recall_t - 0.83) / 0.81) + 0.48 * build) * (1.0 - launch)
	var shake := sin(recall_t * (19.0 + 4.0 * build)) * hold
	var height := 1.13 * launch + 0.18 * sin(PI * ease01(t / 0.83)) + 0.41 * ease01(t / 1.5)
	# He inspects one foreleg like a watch. The river god checks the same side.
	head.rotation = head.rotation.lerp(Vector3(0.39 * check - 0.17 * launch, -0.87 * check, 0.15 * check), w)
	_god_head.rotation = _god_head.rotation.lerp(Vector3(0.52 * check - 0.19 * launch, -0.67 * check, 0), w)
	_god_arm_r.rotation = _god_arm_r.rotation.lerp(Vector3(0.62 * check, -0.32 * check, -0.64 * check), w)
	_god.position.y = lerpf(_god.position.y, 0.36 - 0.14 * hold + 0.056 * launch, w)
	_body.position = _body.position.lerp(Vector3(0.024 * shake, HIP - 0.23 * hold + 0.015 * shake + height, 0), w)
	_body.rotation = _body.rotation.lerp(Vector3(0.07 * check, 0.039 * shake, 0), w)
	for i in _legs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var watch := check if i == 0 else 0.0
		var swing := 0.19 * sin(7.4 * t + i) * launch
		var angle := 0.94 * watch + 0.48 * hold - 0.77 * launch + swing
		_legs[i].rotation.z = lerpf(_legs[i].rotation.z, side * angle, w)
		_shins[i].rotation.z = lerpf(_shins[i].rotation.z, side * (0.39 * watch - 1.08 * hold + 0.22 * launch), w)
	_pool.rotation.x += 0.058 * shake * w
	jet.visible = t > 0.0
	jet.position = Vector3.ZERO
	jet.rotation.y = t * 4.1
	jet.scale = Vector3(1, maxf(0.002, (height + 0.24 * launch) / 1.6), 1) * maxf(0.002, w)
	props["jet/top"].scale = Vector3.ONE * (1.0 + 0.14 * sin(t * 21.0))


func _death_extra(d: float) -> void:
	super(d)
	var spill := sin(PI * ease01(d / 0.37))
	var tilt := ease01((d - 0.18) / 0.45)
	var sink := ease01(d / 0.65)
	var stop := ease01((d - 0.3) / 0.41)
	transform = Transform3D.IDENTITY
	_frost.visible = false
	_body.position = Vector3(0, HIP - 0.23 * sink, 0)
	_body.rotation = Vector3(0.105 * tilt, 0, -0.19 * tilt)
	head.rotation = Vector3(0.22 * tilt, 0, 0)
	for i in _legs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var fold := ease01((d - 0.066 * i) / 0.27)
		_legs[i].rotation.z = side * 0.46 * fold
		_shins[i].rotation.z = -side * 1.13 * fold
	_pool.position.y = 0.36 + 0.06 * spill - 0.17 * sink
	_pool.rotation = Vector3(0.115 * spill, 0, -0.13 * spill + 0.1 * tilt)
	_top.scale.y = maxf(0.002, 1.0 - sink) if form == 2 else 1.0
	for i in 4:
		var shut := ease01((d - 0.33 - 0.123 * i) / 0.13)
		_eyes[i].scale.y = 1.0 - 0.98 * shut
		_spouts[i].scale = Vector3.ONE * maxf(0.002, 1.0 + 0.33 * spill - ease01((d - i * 0.063) / 0.31))
		if i < 3:
			_faces[i].rotation = Vector3(0.22 * shut, PI if i == 2 else (PI * 0.5 if i == 0 else -PI * 0.5), 0)
	_god.position.y = 0.36 - 0.29 * stop
	_god.scale = Vector3.ONE * (1.0 - 0.99 * stop)
	_stand.position.y = 0.34 - 0.21 * stop if form == 2 else 0.34
	_god.rotation = Vector3(0.26 * stop, 0, 0)
	_god_head.rotation = Vector3(0.64 * stop, 0, 0)
	_god_arm_l.rotation = Vector3(0.61 * sink, 0, 0)
	_god_arm_r.rotation = Vector3(-0.7 * sink, 0, -0.5 * sink)
	_jar.rotation = Vector3(0.41 * spill, 0, 0)
	_crown.rotation.y = 2.6 * sink
	_crown.scale = Vector3.ONE * maxf(0.002, 1.0 - stop)
	_hair.rotation = Vector3(0.44 * spill, 0, 0)
	_drip((d - 0.77) / 0.204)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
