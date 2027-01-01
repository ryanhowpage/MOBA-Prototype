extends "res://entities/models/shear.gd"
## Severed Thread (Flagship), a skin for Shear: pivots of its own. The mesh
## hangs on them (tools/voyager_meshes/skins/shear_severed_thread.py).

## The great scissors that take the saw's place, in the right fist (every
## form). `_shears` is the fist: its +Y runs out along the blades. `_blade_a`
## and `_blade_b` are the two halves, both on the screw, blade and finger ring
## in one piece. Opening: _blade_a.rotation.x positive, _blade_b.rotation.x
## negative, up to 0.45 each; at 0 they are shut.
var _shears: Node3D
var _blade_a: Node3D
var _blade_b: Node3D
## The ends of the measuring tape round the neck, down the chest (form 3: the
## ends of a gold stole). rotation.x lifts one forward.
var _tape_l: Node3D
var _tape_r: Node3D
## Loose threads at the hips, two joints each, the second a child of the first,
## hanging down -Y. Form 1: plain ones. Form 2 and 3: lit.
var _thread_l: Node3D
var _thread_l2: Node3D
var _thread_r: Node3D
var _thread_r2: Node3D
## The loom behind the shoulders: turns on rotation.z. Form 1 and 2: the three
## spools of thread on the back (they do not turn as one: leave it still).
## Form 3: the ring strung with stars, which turns slowly.
var _loom: Node3D
## The shuttle, form 3 only: slides across the loom on position.x (-0.3 to 0.3).
var _shuttle: Node3D


func _build() -> void:
	super()
	_shears = pivot(Vector3(-0.010, -0.60, -0.010), arm_r)
	_shears.basis = Basis(Vector3.UP, PI / 4) * Basis(Vector3.BACK, PI)
	_blade_a = pivot(Vector3(0, 0.22, 0), _shears)
	_blade_b = pivot(Vector3(0, 0.22, 0), _shears)
	_tape_l = pivot(Vector3(0.105, 0.52, 0.17), torso)
	_tape_r = pivot(Vector3(-0.105, 0.56, 0.165), torso)
	_thread_l = pivot(Vector3(0.20, 0.12, -0.06), hips)
	_thread_l2 = pivot(Vector3(0.02, -0.26, 0), _thread_l)
	_thread_r = pivot(Vector3(-0.20, 0.12, -0.06), hips)
	_thread_r2 = pivot(Vector3(-0.02, -0.26, 0), _thread_r)
	_loom = pivot(Vector3(0, 0.50, -0.30), torso)
	_shuttle = pivot(Vector3(0, 0.50, -0.33), torso)
	acts_recall = true
	death_style = "power_down"
	stride = 0.39
	foot_lift = 0.067
	arm_swing = 0.16
	motion_style({
		"breath_rate": 1.83, "breath": 0.61, "sway_rate": 1.12, "sway": 0.43,
		"fidget": "tilt", "fidget_every": 5.7, "fidget_len": 2.33, "bounce": 0.0,
		"hip_roll": 0.11, "swagger": 0.67, "nod": 0.0, "atk_follow": 6.3,
		"cast_snap": 3.7, "cast_accent": "snap",
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	_shears.scale = Vector3.ONE
	_loom.rotation.z = time * 0.29 if form == 3 else 0.0
	_shuttle.position.x = 0.29 * sin(time * 2.47) if form == 3 else 0.0
	var free := 1.0 - ease01(4.0 * maxf(maxf(windup_blend, attack_kick), maxf(cast_env(), maxf(_rev, _ram))))
	var still := idle_weight() * free
	var phase := flourish_t()
	var inspect := ease01(flourish() * 1.85) * still
	var snip := smoothstep(0.57, 0.63, phase)
	var nod := sin(PI * ease01((phase - 0.58) / 0.26)) * inspect
	var breath := sin(time * 1.83)
	var open := (0.075 + 0.27 * maxf(windup_blend, sin(PI * cast_env()))) * (1.0 - attack_kick)
	open = lerpf(open, 0.43 * (1.0 - snip), inspect)
	_blade_a.rotation.x = open
	_blade_b.rotation.x = -open
	torso.rotation = torso.rotation.lerp(Vector3(0.038 + 0.026 * breath, -0.22 * still - 0.08 * step, 0), free)
	head.rotation = head.rotation.lerp(Vector3(-0.31 * still + 0.39 * nod, 0.54 * still - 0.78 * inspect, 0.13 * still), free)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.31 - 1.93 * still + 0.27 * step + 0.057 * breath, 0.32, 0.16 + 0.47 * still), free)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.92 - 0.29 * step - 0.47 * inspect, -0.52 + 0.35 * inspect, -0.18), free)
	_tape_l.rotation = Vector3(-0.18 - 0.16 * step, 0, 0.09 * breath)
	_tape_r.rotation = Vector3(-0.16 + 0.14 * step, 0, -0.07 * breath)
	var draw := 0.83 + 0.17 * sin(time * 2.8)
	_strand(_thread_l, _thread_l2, arm_l, 1.0, still * (draw if form == 2 else 1.0))
	_strand(_thread_r, _thread_r2, arm_r, -1.0, still * draw if form == 2 else 0.0)


func _strand(root: Node3D, end: Node3D, arm: Node3D, side: float, pull: float) -> void:
	var at := torso.transform * arm.transform * Vector3(0, -0.61, 0)
	root.position = Vector3(0.20 * side, 0.12, -0.06).lerp(at, pull)
	root.rotation = Vector3(0.13 + 1.09 * move_blend - 0.13 * pull, 0, side * 0.11 + 0.11 * gait_wave(-0.47))
	end.rotation = Vector3(0.18 * move_blend + 0.14 * sin(time * 2.4 + side), 0, 0.19 * gait_wave(-1.05))


func _recall_pose(w: float) -> void:
	var thread: Node3D = props["thread"]
	var knot: Node3D = props["thread/knot"]
	var line := thread.get_child(0) as Node3D
	thread.visible = w > 0.0
	props["curl"].visible = false
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var pull := ease01((t - 0.16) / 0.75)
	var wrap := ease01((t - 0.97) / 1.62)
	var wind := TAU * 2.0 * wrap
	var waist := ease01((t - 0.91) / 0.62)
	var take := ease01((t - 2.52) / 0.83)
	var tug := pow(sin(TAU * take), 2.0)
	var bite := sin(PI * ease01((t - 3.32) / 1.02))
	var cut := ease01((t - 3.87) / 0.16)
	var tense := ease01((1.5 - recall_left) / 0.39)
	var lift := ease01((1.28 - recall_left) / 1.28)
	var fold := ease01((1.35 - recall_left) / 0.77)
	var rock := sin(3.44 * t)
	var turn := 0.39 * sin(wind) * waist
	hips.position.y = lerpf(hips.position.y, hip_height - 0.047 * tug + 1.02 * lift, w)
	hips.rotation.z = lerpf(hips.rotation.z, -0.17 * fold, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.13 * waist + 0.36 * bite + 1.16 * fold, turn - 0.33 * pull + 0.31 * waist, 0.07 * rock), w)
	head.rotation = head.rotation.lerp(Vector3(-0.44 * (1.0 - waist) + 0.51 * waist - 0.52 * bite - 0.28 * fold, 0.41 * pull - 0.32 * waist, 0.12 * tug), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.65 + 1.02 * pull + 1.03 * waist - 0.57 * tug - 1.54 * bite - 0.57 * fold, 0.39 * pull - 0.82 * waist, 0.24 + 0.43 * pull - 0.99 * waist + 0.31 * tug), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.13 + 0.26 * waist - 0.36 * tug - 0.61 * fold, -0.56 + 0.87 * waist - 0.28 * tug, -0.17 - 0.19 * fold), w)
	var mouth := head.position + head.basis * Vector3(0.05, -0.06, 0.21)
	reach_for(arm_l, mouth, bite * w)
	arm_l.scale.y = lerpf(1.0, arm_l.position.distance_to(mouth) / 0.60, bite * w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.71 * fold, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.46 * fold, w)
	_shears.scale = Vector3.ONE * (1.0 - 0.997 * waist * w)
	_thread_l.position = _thread_l.position.lerp(Vector3(0.20, 0.12, -0.06), w)
	_thread_r.position = _thread_r.position.lerp(Vector3(-0.20, 0.12, -0.06), w)
	var belt := hips.transform * Vector3(0, 0.10, 0)
	knot.position = belt
	knot.rotation = Vector3(0.31 * sin(wind), wind, 0.12 * sin(wind) - 0.17 * fold)
	knot.scale = Vector3.ONE * maxf(0.002, w * waist * (1.18 - 0.18 * wrap - 0.11 * tug))
	var finger := hips.transform * torso.transform * arm_l.transform * Vector3(0, -0.60, 0)
	var anchor := belt + Vector3(0.34 * tug, 0, 0.20 - 0.39 * tense)
	var tip := finger.lerp(anchor, waist)
	var visor := hips.transform * torso.transform * mouth
	tip = tip.lerp(visor, bite * (1.0 - cut))
	var top := Vector3(0.26 * (1.0 - waist) + 0.08 * rock * (1.0 - tense), 2.75 + 0.41 * lift, 0.2 - 0.39 * tense)
	var span := top - tip
	line.position = (top + tip) * 0.5
	line.basis = Basis(Quaternion(Vector3.UP, span.normalized()))
	line.scale = Vector3(1.23, span.length() / 1.55, 1.23) * maxf(0.002, w)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var curl: Node3D = props["curl"]
	var snip := ease01(d / 0.08)
	var look := ease01((d - 0.06) / 0.21)
	var drop := ease01((d - 0.28) / 0.22)
	var slack := ease01((d - 0.38) / 0.24)
	var knees := ease01((d - 0.48) / 0.31)
	var fold := ease01((d - 0.66) / 0.28)
	hips.position = Vector3(0, hip_height - 0.59 * knees - 0.13 * fold, -0.18 * fold)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE
	# The saw sparks live on the model root, outside the falling rig.
	for spark in _sparks:
		spark.scale *= 1.0 - slack
	torso.rotation = Vector3(0.17 * look + 0.89 * knees + 0.59 * fold, -0.21 * fold, 0.14 * drop)
	head.rotation = Vector3(-0.29 + 0.56 * look + 0.62 * drop - 0.58 * fold, 0.44 * look + 0.63 * fold, 0.14 * drop)
	arm_l.rotation = Vector3(-2.24 + 0.87 * look + 1.34 * slack - 1.24 * knees - 0.98 * fold, -0.21 * look, 0.18 + 0.56 * fold)
	arm_r.rotation = Vector3(-0.94 + 0.89 * slack - 0.87 * knees - 0.58 * fold, -0.52, -0.21 - 0.46 * fold)
	leg_l.rotation = Vector3(1.19 * knees + 0.24 * fold, 0, 0.24 * knees)
	leg_r.rotation = Vector3(1.19 * knees + 0.24 * fold, 0, -0.24 * knees)
	_blade_a.rotation.x = 0.11 * (1.0 - snip)
	_blade_b.rotation.x = -_blade_a.rotation.x
	_shears.scale = Vector3.ONE * (1.0 - 0.999 * slack)
	_loom.rotation.z = 0.52 * drop if form == 3 else 0.0
	_shuttle.position.x = 0.2 * (1.0 - drop)
	_thread_l.position = torso.transform * arm_l.transform * Vector3(0, -0.60, 0)
	# The loose ends trail sideways once the hand and knees land.
	_thread_l.rotation = Vector3(0, 0, 1.53 * knees)
	_thread_r.position = Vector3(-0.20, 0.12, -0.06)
	_thread_r.rotation = Vector3(0, 0, -1.53 * knees)
	_thread_l2.rotation = Vector3.ZERO
	_thread_r2.rotation = Vector3.ZERO
	_tape_l.rotation = Vector3(-0.16 - 0.59 * knees, 0, 0)
	_tape_r.rotation = _tape_l.rotation
	_mask.rotation = Vector3.ZERO
	_tags.rotation = Vector3.ZERO
	_apron_l.rotation = Vector3.ZERO
	_apron_r.rotation = Vector3.ZERO
	_tail_l.rotation = Vector3.ZERO
	_tail_r.rotation = Vector3.ZERO
	var fall := ease01((d - 0.29) / 0.42)
	curl.visible = true
	curl.position = (hips.transform * _thread_l.position).lerp(Vector3(0.54, -_floor_lift(d), 0.66), fall)
	curl.rotation = Vector3(1.37 * (1.0 - fall), TAU * fall, 0)
	curl.scale = Vector3.ONE * (0.002 + 1.34 * fall)
	if fx != null:
		fx.visible = d < 0.48


func on_revive() -> void:
	super()
	_recall_pose(0.0)
