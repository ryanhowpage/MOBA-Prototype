extends "res://entities/models/sapper.gd"
## Siege Engineer, a skin for Sapper: pivots of its own. They hold parts of the
## skin's mesh (tools/voyager_meshes/skins/sapper_siege_engineer.py).

var _horn_l: Node3D  ## The curled horns of the helm, each on its root.
var _horn_r: Node3D
var _shield: Node3D  ## The siege shield strapped to the left forearm.
var _skirt_f: Node3D  ## Mail skirt, front and back, hung from the belt.
var _skirt_b: Node3D
var _kegs: Node3D  ## The stack of powder kegs on the back.
var _keg: Node3D  ## The loose keg on top: it rolls away on death.
var _fuse: Node3D  ## The loose end of the fuse, down his right side.


func _build() -> void:
	super()
	_horn_l = pivot(Vector3(0.13, 0.11, -0.02), head)
	_horn_r = pivot(Vector3(-0.13, 0.11, -0.02), head)
	_shield = pivot(Vector3(0.1, -0.46, 0.0), arm_l)
	_skirt_f = pivot(Vector3(0, 0.12, 0.13), hips)
	_skirt_b = pivot(Vector3(0, 0.12, -0.13), hips)
	_kegs = pivot(Vector3(0, 0.5, -0.16), torso)
	_keg = pivot(Vector3(0, 0.15, -0.13), _kegs)
	_fuse = pivot(Vector3(-0.17, -0.04, -0.12), _kegs)
	acts_recall = true
	stride = 0.54
	foot_lift = 0.135
	lean = 0.14
	motion.bounce = 0.88
	motion.hip_roll = 0.73
	motion.tilt = 0.28
	motion.nod = 0.42
	motion.fidget = "sound_shield"
	motion.fidget_every = 6.4
	motion.fidget_len = 1.85


var _last_hips := Vector3(0, 1.02, 0)
var _last_chest := Vector3.ZERO
var _last_helm := Vector3.ZERO
var _last_left := Vector3.ZERO
var _last_right := Vector3.ZERO
var _last_ram := Vector3.ZERO


## Short approach and a longer rebound, with no tail outside the beat.
func _rap(t: float, at: float, span: float) -> float:
	return ease01((t - at + span) / span) * (1.0 - ease01((t - at) / (span * 1.45)))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# The strapped shield gives way to the deployed Blast Mat.
	_shield.scale = Vector3.ONE * (0.05 if _mat.scale.y > 0.3 else 1.0)
	_toss.visible = false
	if dying:
		return
	var run := minf(stride_scale, 1.0)
	var beat := sin(gait_phase) * run
	var trail := sin(gait_phase - 1.12) * run
	var thud := sin(2.0 * gait_phase - 1.65) * run
	var breath := sin(time * 1.85)
	var effort := maxf(attack_kick, windup_blend)
	if cast_pulse > 0.0:
		effort = maxf(effort, cast_env())
	var free := 1.0 - ease01(effort * 4.0)
	if stunned or _w_t < 0.85 or _e_t < 1.75:
		free = 0.0
	# Push the shield ahead of the leading shoulder. The ram trails the
	# opposite hip. The shared gait remains in charge of both planted feet.
	var rest := free * (1.0 - run)
	leg_l.rotation.z += 0.135 * rest
	leg_r.rotation.z -= 0.15 * rest
	hips.position.y -= 0.018 * rest
	torso.rotation = torso.rotation.lerp(Vector3(0.18 + 0.025 * breath, -0.18 - 0.17 * beat, 0.075 + 0.115 * beat), free)
	head.rotation = head.rotation.lerp(Vector3(-0.1 + 0.04 * breath, 0.24 + 0.1 * beat, -0.21 * (1.0 - run) - 0.09 * trail), free)
	_arm(arm_l, Vector3(-0.53 - 0.57 * run - 0.24 * beat, -0.32, 0.19 + 0.08 * trail), free)
	_arm(arm_r, Vector3(-0.16 - 0.12 * run + 0.32 * beat, 0.12, -0.16 - 0.14 * run), free)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, -0.42 - 0.87 * run + 0.19 * trail, free)
	_shield.rotation = Vector3(0.32 + 0.65 * run, -0.52 - 0.29 * run, -0.1) * free
	# Bring the inside rim to his knuckles. Two dry taps, ear to the
	# sounding board, then a single nod before the ram comes down.
	var u := flourish_t()
	var lift := ease01(flourish() * 2.4) * free
	var taps := (_rap(u, 0.26, 0.055) + _rap(u, 0.405, 0.048)) * lift
	var listen := _rap(u, 0.61, 0.18) * lift
	var nod := _rap(u, 0.81, 0.07) * lift
	torso.rotation.z -= 0.29 * listen
	torso.rotation.y += 0.27 * lift
	head.rotation += Vector3(0.26 * lift + 0.37 * nod - 0.19 * listen, 0.36 * lift, -0.36 * listen)
	_arm(arm_l, Vector3(-1.32 - 0.23 * listen, -0.59, 0.07), lift)
	_arm(arm_r, Vector3(-1.05, 0.25, 0.07), lift)
	arm_r.rotation.z += 0.27 * taps
	_shield.rotation.y -= 0.54 * lift - 0.12 * taps
	_hammer.rotation.x -= 0.32 * lift
	_hammer.rotation.y -= 0.94 * lift
	_kegs.rotation = Vector3(0.085 * thud + 0.14 * effort, 0.0, -0.16 * trail + 0.065 * taps)
	_keg.position = Vector3(0, 0.15 + 0.026 * maxf(thud, 0.0), -0.13)
	_keg.rotation = Vector3(0.19 * trail, 0, 0.09 * thud)
	_fuse.rotation.x = 0.09 * breath + 0.43 * thud + 0.26 * effort
	_skirt_f.rotation.x = -0.1 - 0.43 * absf(trail) - 0.21 * effort
	_skirt_b.rotation.x = 0.06 + 0.36 * absf(beat) + 0.12 * effort
	_last_hips = hips.position
	_last_chest = torso.rotation
	_last_helm = head.rotation
	_last_left = arm_l.rotation
	_last_right = arm_r.rotation
	_last_ram = _hammer.rotation


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("wall"):
		return
	var wall: Node3D = props["wall"]
	var door: Node3D = props["wall/top"]
	wall.visible = w > 0.0
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		wall.transform = Transform3D.IDENTITY
		door.rotation.y = 0.0
		return
	# The wall faces back toward the engineer. Fit the inspection to the
	# available time but keep the last second and a half for the crossing.
	var t := recall_t
	var left := recall_left
	var u := clampf(t / maxf(0.1, t + left - 1.5), 0.0, 1.0)
	var shift := ease01((u - 0.32) / 0.18)
	var rap := _rap(t, 0.72, 0.19) + _rap(u, 0.56, 0.041)
	var ear := _rap(u, 0.255, 0.085) + _rap(u, 0.66, 0.072)
	var nod := _rap(u, 0.765, 0.043)
	var tap := _rap(u, 0.87, 0.05)
	var open := ease01((u - 0.875) / 0.125) * ease01((left - 0.26) / 0.38)
	var cross := ease01((1.5 - left) / 1.07)
	var fold := ease01(left / 0.32)
	var rise := ease01(t / 0.47)
	# Turn the doorway across the camera, keeping the hand and latch visible.
	var yaw := -1.02 * w
	var facing := Basis(Vector3.UP, yaw)
	wall.position = facing * Vector3(0.0, 0.0, 0.67 + 0.025 * (rap + tap))
	wall.rotation = Vector3(-0.045 * (rap + tap), PI + yaw, 0)
	wall.scale = Vector3(1.4, maxf(0.002, 1.58 * rise * fold * w), 1.0)
	door.rotation.y = -1.9 * open * w
	var step_out := sin(PI * shift)
	var march := sin(TAU * cross * 1.5) * sin(PI * cross)
	var reach := rap + tap
	var bend := 0.22 * ear + 0.24 * reach + 0.06 * nod
	var tuck := ease01((1.55 - left) / 0.83)
	var small := lerpf(1.0, 0.49, tuck) * ease01((left - 0.38) / 0.39)
	hips.scale = Vector3.ONE * lerpf(1.0, maxf(small, 0.002), w)
	var x := lerpf(-0.31, 0.16, shift) * (1.0 - cross)
	var y := hip_height - 0.05 * step_out - 0.065 * reach + 0.035 * absf(march)
	hips.position = hips.position.lerp(facing * Vector3(x, y * small, -0.27 + 1.34 * cross + 0.055 * ear), w)
	hips.rotation.y += yaw
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.51 * march, 0, 0.13 + 0.23 * step_out), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.51 * march, 0, -0.13 + 0.22 * step_out), w)
	leg_l.position.y += w * (0.1 * maxf(march, 0.0) + 0.09 * _rap(u, 0.375, 0.053))
	leg_r.position.y += w * (0.1 * maxf(-march, 0.0) + 0.09 * _rap(u, 0.46, 0.045))
	torso.rotation = torso.rotation.lerp(Vector3(0.16 + bend + 0.22 * tuck, -0.25 - 0.18 * reach + 0.53 * ear, -0.14 * step_out + 0.13 * ear), w)
	head.rotation = head.rotation.lerp(Vector3(0.12 + 0.48 * nod - 0.19 * ear + 0.035 * sin(t * 4.0), -0.65 * ear - 0.34 * shift, 0.42 * ear - 0.08 * march), w)
	_arm(arm_l, Vector3(-0.67 - 0.54 * rap - 0.29 * tap + 0.36 * ear + 0.46 * tuck, -0.1 - 0.38 * shift, 0.2 - 0.17 * reach), w)
	_shield.rotation = _shield.rotation.lerp(Vector3(0.36, 0.35, 0.0), w)
	_arm(arm_r, Vector3(-0.21 + 0.2 * march, -0.32, -0.28 + 0.22 * tuck), w)
	_hammer.rotation = _hammer.rotation.lerp(Vector3(-0.75 - 0.52 * tuck, -1.18, 0), w)
	_kegs.rotation.x += w * (0.12 * reach - 0.09 * march)
	_fuse.rotation.x += w * (0.16 * sin(4.0 * t) - 0.24 * march)
	if fx != null:
		fx.visible = w * tuck < 0.8


func _death_extra(d: float) -> void:
	# The fist is part of the ram. Let the weight pull the wrist out to
	# the side, brace on the oak, then go over backwards on the shield.
	super(d)
	var sag := ease01(d / 0.29)
	var slip := ease01(d / 0.18)
	var tip := ease01((d - 0.24) / 0.47)
	var bump := _rap(d, 0.76, 0.065)
	var prop := sag * (1.0 - tip)
	var back := -PI * 0.5 * tip + 0.055 * bump
	rotation = Vector3(back, 0.0, 0.0)
	position = Vector3(0.0, 0.335 * tip + 0.039 * bump, 0.74 * tip)
	hips.position = _last_hips.lerp(Vector3(0.14 * prop, hip_height - 0.28 * prop, 0.0), sag)
	hips.rotation = Vector3.ZERO
	torso.rotation = _last_chest.lerp(Vector3(0.27 * prop - 0.08 * tip, -0.2 * prop, -0.49 * prop), sag)
	head.rotation = _last_helm.lerp(Vector3(0.45 * prop + 0.21 * tip - 0.13 * bump, -0.71 * tip, 0.22 * prop), sag)
	leg_l.rotation = Vector3(-0.71 * prop + 0.21 * tip, 0, 0.14 + 0.17 * tip)
	leg_r.rotation = Vector3(0.54 * prop + 0.23 * tip, 0, -0.15 - 0.07 * tip)
	arm_l.rotation = _last_left.lerp(Vector3(0.06 + 0.22 * tip, 0.0, 0.43 - 0.21 * tip), sag)
	_shield.rotation = Vector3(0.32, -0.52, -0.1).lerp(Vector3(-0.21, 1.54, 0.08), sag)
	arm_r.rotation = _last_right.lerp(Vector3(-0.06 + 0.33 * tip, -0.77 * slip * (1.0 - tip), -0.34 - 0.34 * tip), slip)
	_hammer.rotation = _last_ram.lerp(Vector3(-0.47 - 0.37 * tip, -1.72 * tip, 0), slip)
	_kegs.rotation = Vector3(-0.18 * prop + 0.07 * bump, 0, 0.24 * prop)
	_skirt_f.rotation.x = -0.1 - 0.54 * prop
	_skirt_b.rotation.x = 0.08 + 0.49 * prop
	_fuse.rotation.x = -0.56 * tip + 0.29 * bump
	# Solve in model space so the keg stops on the paving even while
	# its parent is pitching over. It tumbles down, hops once and coasts.
	var rack := transform * hips.transform * torso.transform * _kegs.transform
	var loose := ease01((d - 0.27) / 0.23)
	var drop := clampf((d - 0.28) / 0.34, 0.0, 1.0)
	var roll := 1.0 - pow(1.0 - clampf((d - 0.62) / 0.36, 0.0, 1.0), 2.0)
	var start := rack * Vector3(0.0, 0.15, -0.13)
	var ground := Vector3(0.58 + 0.38 * roll, 0.084 + 0.083 * _rap(d, 0.68, 0.06), -0.45 + 0.13 * roll)
	var center := start.lerp(ground, drop * drop)
	center.x = lerpf(start.x, ground.x, loose)
	var axis := Basis(Vector3.UP, 1.24) * Basis(Vector3.RIGHT, drop * 3.1 + roll * 5.5)
	var spin := rack.basis.orthonormalized().slerp(axis, loose)
	_keg.transform = rack.affine_inverse() * Transform3D(spin, center)


func on_revive() -> void:
	super()
	_keg.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.15, -0.13))
	_shield.scale = Vector3.ONE
	_toss.visible = false
