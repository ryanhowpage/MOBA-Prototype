extends "res://entities/models/flyby.gd"
## Ugly Duckling (Flagship): Flyby. The same pivots in all three forms, for the
## animators: small and fluffy in form 1, long and white in form 2, a swan's in
## form 3. Her wings start at the base model's `_wings` (0 right, 1 left;
## rotation.y sweeps them back, rotation.z lifts them), and the rings of reeds
## or water are its `_rings`.

## The second joint of wing i (elbow) and the third (wrist). rotation.z bends
## them up (left: positive), rotation.y folds them back (left: positive).
var _mids: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _neck: Node3D  ## The feathers round her neck. A little scale makes them bristle.
var _train: Node3D  ## Tail feathers, at the small of her back. rotation.x lifts them (positive).
var _train_end: Node3D  ## The lower half of the train.
var _crown: Node3D  ## On her brow: a tuft of down, then a white crest, then the crown.


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		var mid := pivot(Vector3(0.12 * s, 0.07, -0.035), _wings[_mids.size()])
		_mids.append(mid)
		_tips.append(pivot(Vector3(0.12 * s, 0.09, -0.035), mid))
	_neck = pivot(Vector3(0, 0.66, 0), torso)
	_train = pivot(Vector3(0, 0.1, -0.1), torso)
	_train_end = pivot(Vector3(0, -0.3, -0.13), _train)
	_crown = pivot(Vector3(0, 0.17, 0), head)
	acts_recall = true
	death_style = "kneel"
	stride = 0.46
	foot_lift = 0.065
	motion.fidget = "nod"
	motion.fidget_every = 7.2
	motion.fidget_len = 2.8


# Root, elbow, wrist. Let the primary feathers finish each stroke last.
func _fan(i: int, sweep: float, lift: float, curl: float, weight: float) -> void:
	var side := -1.0 if i == 0 else 1.0
	_wings[i].rotation = _wings[i].rotation.lerp(Vector3(0, side * sweep, side * lift), weight)
	_mids[i].rotation = _mids[i].rotation.lerp(Vector3(0, side * curl * 0.52, -side * curl * 0.21), weight)
	_tips[i].rotation = _tips[i].rotation.lerp(Vector3(0, side * curl * 0.43, -side * curl * 0.56), weight)


var _rest_head := Vector3.ZERO
var _rest_chest := Vector3.ZERO
var _rest_wings: Array[Vector3] = []
var _rest_orbit := 0.0
var _busy := 0.0  ## How much an ability holds her body, 0 to 1.


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_rest_head = head.rotation
		_rest_chest = torso.rotation
		_rest_orbit = _orbit
		_rest_wings.clear()
		for i in 2:
			_rest_wings.append(Vector3(_wings[i].rotation.y, _wings[i].rotation.z, _tips[i].rotation.z))
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var calm := idle_weight()
	# Follows the ability instead of jumping to it, and stays for the whole
	# swing: the cast's pulse is over long before she lets go.
	_busy = move_toward(_busy, maxf(cast_env() if cast_pulse > 0.0 else 0.0, hold_w if hold == "swing" else 0.0), delta * 12.0)
	var cast := ease01(_busy)
	var loose := 1.0 - ease01(maxf(cast, maxf(attack_kick, windup_blend)) * 1.65)
	var ft := flourish_t()
	var look := ease01(flourish() * 2.0) * loose
	var down := look * ease01(ft / 0.31)
	var tide := sin(time * 1.68)
	var beat := sin(gait_phase - 0.32)
	var shy := form == 1
	var grown := form == 3
	var turn := ease01((ft - 0.52) / 0.16) * look if shy else 0.0
	var dip := down - 0.82 * turn
	var hop := sin(PI * ease01((fposmod(time, 1.57) - 0.91) / 0.36)) * run
	var soar := ease01((sin(time * 3.5 - 1.7) - 0.15) / 0.78) * run
	var air := run if grown else (hop if shy else soar)
	var test := (0.5 - 0.5 * cos(time * 2.85)) * calm * (1.0 - look)
	var startle := pow(maxf(0.0, sin(time * 3.9)), 6.0)
	# Restore the attachment points every frame, including the first frame
	# of a form change, a canceled recall, or a respawn.
	head.position = Vector3(0, 0.8, 0)
	arm_l.position.y = 0.59
	arm_r.position.y = 0.59
	_neck.scale = Vector3.ONE
	_neck.rotation = Vector3.ZERO
	_crown.rotation = Vector3(0.12 * tide + 0.21 * cast, 0, -0.11 * beat * run)
	for i in 2:
		_mids[i].rotation = Vector3.ZERO
		_tips[i].rotation = Vector3.ZERO
	if loose > 0.0:
		# The hatchling checks both shoulders and breaks eye contact. By
		# the last molt the same bow holds steadily over the reflection.
		var glance := 0.68 * tanh(3.2 * sin(time * 2.4)) if shy else 0.24 * tide
		if form == 2:
			glance = -0.88 * test + 0.16 * tide
		var pitch := 0.19 if shy else -0.08
		var roll := 0.14 * tide if shy else 0.055 * tide
		if shy:
			roll += 0.25 * beat * run
			arm_l.position.y += 0.052 * loose
			arm_r.position.y += 0.052 * loose
			leg_l.rotation.y -= 0.31 * calm * loose
			leg_r.rotation.y += 0.31 * calm * loose
		elif grown:
			pitch = -0.13 + 0.22 * run
			roll = 0.105 * sin(time * 1.95)
		var angle := Vector3(pitch + 0.27 * dip + 0.17 * run, -0.19 * turn, roll - 0.13 * turn)
		torso.rotation = torso.rotation.lerp(angle, loose)
		head.rotation = head.rotation.lerp(Vector3(0.12 * calm + 0.67 * dip - 0.28 * turn - 0.23 * air,
				glance * (1.0 - down) + 1.03 * turn, -0.6 * roll + 0.22 * turn), loose)
		head.position.y += ((-0.065 if shy else 0.025) - 0.038 * dip) * loose
		_neck.scale.y = 1.0 + (0.17 if grown else -0.09) * loose
		_neck.rotation.x = 0.29 * dip
		var bob := -0.033 if shy else 0.0
		var rise := 0.16 * hop if shy else 0.23 * soar
		hips.position.y = lerpf(hips.position.y, gait_hip() + bob * calm + rise - 0.037 * dip, loose)
		if grown:
			hips.position.y = lerpf(hips.position.y, hip_height + 0.18 + 0.044 * tide + 0.045 * calm - 0.09 * dip, loose)
		var float_w := loose * air
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.49 if grown else 0.28, float_w)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.68 if grown else -0.16, float_w)
		leg_l.position.y *= 1.0 - float_w
		leg_r.position.y *= 1.0 - float_w
		var spread := 0.37 + 0.29 * run + 0.24 * air
		var reach := -0.52 * calm if shy else 0.29 * air - 0.16 * dip
		_arm(arm_l, Vector3(reach - 0.37 * step * (1.0 - air), 0, spread), loose)
		_arm(arm_r, Vector3(reach + 0.37 * step * (1.0 - air), 0, -spread), loose)
		for i in 2:
			var lag := 0.38 * i
			if shy:
				var twitch := sin(time * 24.0 + lag) * startle
				_fan(i, 0.48 - 0.29 * hop, -0.57 + 0.29 * twitch + 0.64 * hop, 0.38, loose)
			elif grown:
				var fold := 0.5 + 0.5 * sin(time * 1.35 - lag)
				_fan(i, 0.47 + 0.44 * fold - 0.48 * run, -0.15 + 0.45 * run + 0.12 * tide,
						0.72 + 0.55 * fold - 0.82 * run, loose)
			else:
				var trial := test * (1.0 if i == 0 else 0.56)
				_fan(i, 0.74 - 0.67 * trial - 0.58 * air, -0.48 + 0.93 * trial + 0.79 * air + 0.16 * run * beat,
						0.86 - 0.68 * trial - 0.57 * air, loose)
			_tips[i].rotation.z += (1.0 if i == 0 else -1.0) * 0.14 * sin(time * 2.3 - lag) * loose
	_train.rotation = Vector3(0.29 + 0.52 * air - torso.rotation.x * 0.74, 0.16 * sin(time * 1.9), -0.14 * run * beat)
	_train_end.rotation = Vector3(0.16 * sin(time * 2.4 - 0.78) - 0.18 * air, 0.23 * sin(time * 1.9 - 0.77), 0)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("pond"):
		return
	var pond: Node3D = props["pond"]
	var ripple: Node3D = props["pond/ripple"]
	var picture: Node3D = props["pond/picture"]
	pond.visible = w > 0.0
	picture.visible = false
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		pond.scale = Vector3.ONE
		ripple.scale = Vector3.ONE
		ripple.visible = true
		picture.transform = Transform3D(Basis.IDENTITY, Vector3.UP * 0.034)
		return

	# A toe touches the surface. She leans past the first circle of ripples,
	# studies her reflection and opens each joint of the wing in turn.
	var t := recall_t
	var toe := sin(PI * ease01(t / 0.94))
	var peer := ease01((t - 0.31) / 0.82) * (1.0 - ease01((t - 2.08) / 0.92))
	var open := ease01((t - 2.38) / 1.39)
	var breathe := sin(t * 2.45)
	var crouch := sin(PI * ease01((1.97 - recall_left) / 0.65))
	var launch := ease01((1.5 - recall_left) / 0.81)
	var vanish := ease01((1.14 - recall_left) / 0.61)
	var flight := ease01((0.89 - recall_left) / 0.89)
	pond.scale = Vector3.ONE * maxf(0.001, w * (0.28 + 0.72 * ease01(t / 0.65)))
	var circle := fposmod(t, 1.86) / 1.86
	ripple.scale = Vector3.ONE * (0.03 + 0.97 * ease01(circle))
	ripple.visible = circle < 0.94
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.058 * peer - 0.07 * crouch + 0.73 * launch,
			-0.11 * peer + 0.11 * launch), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.55 * peer - 0.11 * open + 0.24 * crouch, 0.12 * peer, 0.12 * toe), w)
	head.rotation = head.rotation.lerp(Vector3(0.65 * peer - 0.23 * open + 0.07 * breathe, -0.18 * peer, 0.18 * peer), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.39 * toe + 0.34 * launch, 0, 0), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.58 * launch, 0, 0), w)
	var reach := 0.45 + 0.64 * open - 0.47 * launch
	_arm(arm_l, Vector3(-0.49 * peer, 0, reach), w)
	_arm(arm_r, Vector3(-0.49 * peer, 0, -reach), w)
	_train.rotation = _train.rotation.lerp(Vector3(0.54 - 0.44 * peer + 0.34 * launch, 0.11 * breathe, 0), w)
	for i in 2:
		var fan := ease01((t - 2.56 - 0.13 * i) / 1.31)
		_fan(i, 0.91 - 0.96 * open, -0.48 + 0.86 * open + 0.09 * breathe + 0.24 * crouch - 0.99 * launch,
				0.92 - 1.11 * fan + 0.51 * launch, w)

	# The living figure dissolves on the upstroke. The swan left in the
	# water skims across the pond before peeling away into the beam.
	picture.visible = recall_left < 1.5
	picture.position = Vector3(-0.37 * flight, 0.034 + 1.09 * flight * flight, 0.27 * launch + 0.31 * flight)
	picture.rotation = Vector3(0.39 * flight, -0.54 * flight, 0.22 * sin(PI * flight))
	picture.scale = Vector3.ONE * maxf(0.001, 1.23 * ease01((1.5 - recall_left) / 0.39) * (1.0 - 0.18 * flight))
	hips.scale = Vector3.ONE * (1.0 - 0.999 * vanish * w)
	hips.visible = vanish * w < 0.98
	if fx != null:
		fx.visible = vanish * w < 0.4


func _death_extra(d: float) -> void:
	# Flyby records the actual hip offset before resetting her gait. Settle
	# from there, knees folding underneath, then turn into the nearer wing.
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var land := ease01(d / 0.63)
	var bow := ease01((d - 0.23) / 0.56)
	var close := ease01((d - 0.48) / 0.46)
	var catch := sin(PI * ease01(d / 0.59))
	var side := death_side
	var take := ease01(d / 0.24)
	hips.position = (Vector3.UP * hip_height + _fall_start).lerp(Vector3(0, 0.24, -0.08), land)
	hips.rotation = Vector3(0, 0.32 * side * bow, 0)
	leg_l.rotation = Vector3(1.41 * ease01(d / 0.54), 0, 0.09 * land)
	leg_r.rotation = Vector3(1.41 * ease01(d / 0.54), 0, -0.09 * land)
	torso.rotation = _rest_chest.lerp(Vector3(1.03 * bow, 0.12 * side * close, -0.16 * side * bow), take)
	head.position = Vector3(0.078 * side * bow, 0.8 - 0.11 * close, 0.07 * bow)
	head.rotation = _rest_head.lerp(Vector3(0.64 * bow, 1.89 * side * bow, -0.3 * side * close), take)
	_neck.rotation = Vector3(0.45 * bow, 0, -0.29 * side * bow)
	_neck.scale = Vector3.ONE * (1.0 + 0.06 * bow)
	_crown.rotation = Vector3(0.28 * close, 0, 0.19 * side * catch)
	arm_l.position.y = 0.59
	arm_r.position.y = 0.59
	arm_l.rotation = Vector3(-1.11 * bow, 0, 0.47 + 0.72 * catch - 0.71 * close)
	arm_r.rotation = Vector3(-1.11 * bow, 0, -0.47 - 0.72 * catch + 0.71 * close)
	_train.rotation = Vector3(0.24 + 0.55 * land - 0.66 * bow, -0.22 * side * land, 0)
	_train_end.rotation = Vector3(0.27 * land, 0, 0)
	for i in 2:
		var sign_x := -1.0 if i == 0 else 1.0
		var cover := close if sign_x == side else 0.0
		_mids[i].rotation = Vector3.ZERO
		_tips[i].rotation = Vector3.ZERO
		_fan(i, 0.35 + 0.15 * close - 1.56 * cover, 0.38 * catch - 0.79 * land + 0.94 * cover,
				0.86 * close - 1.88 * cover, 1.0)
		_wings[i].rotation.x = -0.92 * bow * (1.0 - cover)
		var prior := _rest_wings[i]
		_wings[i].rotation = Vector3(0, prior.x, prior.y).lerp(_wings[i].rotation, take)
		_tips[i].rotation.z = lerpf(prior.z, _tips[i].rotation.z, take)
		_rings[i].rotation.y = (_rest_orbit + 0.62 * (1.0 - pow(1.0 - land, 2))) * (1.0 if i == 0 else -1.3)
	_ring_mat.emission_energy_multiplier = 1.8 * (1.0 - bow)
	_visor_mat.emission_energy_multiplier = VISOR_GLOW * (1.0 - close)
	if props.has("pond"):
		var pond: Node3D = props["pond"]
		var ripple: Node3D = props["pond/ripple"]
		pond.visible = true
		pond.scale = Vector3.ONE * maxf(0.001, 0.91 * ease01(d / 0.46))
		ripple.scale = Vector3.ONE * maxf(0.001, ease01((d - 0.26) / 0.63))
		ripple.visible = d < 0.91


func on_revive() -> void:
	_orbit = 0.0
	super()
	_recall_pose(0.0)
