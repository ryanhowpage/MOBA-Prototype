extends "res://entities/models/goobler.gd"
## Goobler in Pickle King: a cart seller in a paper crown, a king on a brined
## throne and a kingdom in a jar. New joints for the animation ("empty" means
## nothing hangs on it in that form):
##   _crown                 paper (form 1), gold (form 2), a gold wall with
##                          the lit towers of the town (form 3); it sits loose, so it may slip.
##   _stand                 what he carries on his back: the pickle cart (1), the
##                          throne (2), the jar with the kingdom in it (3).
##   _awning                on _stand: the cart's striped awning (1), the top of the
##                          throne (2), the jar's gold lid (3; the guard stands on it).
##   _wheel_l, _wheel_r     the cart's wheels, turn them round X (1; empty in 2 and 3).
##   _pickles[0..2]         pickles afloat in the cart's jars (1), the throne's
##                          glass (2) and the big jar (3). They bob by themselves.
##   _robe_top, _robe_low   the royal robe from the shoulders, two joints (1: the
##                          tails of his apron strings; 2 and 3: the robe).
##   _apron                 the cloth in front from the belt: apron (1), royal sash
##                          (2), tabard (3).
##   _guard                 the Pickler as a giant royal guard (3; empty in 1 and 2);
##                          _guard_head its head with the tall hat, _guard_arm the
##                          halberd it holds.
## The scepter is the launcher on his right arm (_launcher, its head _hook).

const BRINE := Color(0.72, 0.95, 0.30)

var _crown: Node3D
var _stand: Node3D
var _awning: Node3D
var _wheel_l: Node3D
var _wheel_r: Node3D
var _pickles: Array[Node3D] = []
var _robe_top: Node3D
var _robe_low: Node3D
var _apron: Node3D
var _guard: Node3D
var _guard_head: Node3D
var _guard_arm: Node3D


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.185, 0.0), head)
	_stand = pivot(Vector3(0, 0.42, -0.22), torso)
	_awning = pivot(Vector3(0, 0.40, -0.20), _stand)
	_wheel_l = pivot(Vector3(0.31, -0.20, -0.20), _stand)
	_wheel_r = pivot(Vector3(-0.31, -0.20, -0.20), _stand)
	for x in [-0.12, 0.0, 0.12]:
		_pickles.append(pivot(Vector3(x, 0.12, -0.20), _stand))
	_robe_top = pivot(Vector3(0, 0.66, -0.16), torso)
	_robe_low = pivot(Vector3(0, -0.62, -0.16), _robe_top)
	_apron = pivot(Vector3(0, 0.14, 0.21), hips)
	_guard = pivot(Vector3(0, 0.075, 0.0), _awning)
	_guard_head = pivot(Vector3(0, 0.21, 0.04), _guard)
	_guard_arm = pivot(Vector3(-0.10, 0.13, 0.04), _guard)
	acts_recall = true
	stride = 0.44
	foot_lift = 0.115
	motion_style({
		"breath_rate": 2.3, "breath": 1.3, "sway_rate": 1.2, "sway": 0.6,
		"fidget": "shift", "fidget_every": 6.7, "fidget_len": 2.0,
		"bounce": 0.44, "hip_roll": 0.8, "swagger": 1.3, "nod": 0.24, "tilt": 0.7,
		"atk_lean": 0.4, "atk_twist": 0.2, "atk_recoil": 0.5, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.24,
	})


func _pose(delta: float) -> void:
	super(delta)
	# His jets run on brine.
	_jet_mat.emission = BRINE
	_jet_mat.albedo_color = BRINE
	_crack_mat.emission = BRINE
	_crack_mat.albedo_color = BRINE
	var run := move_blend
	for i in 3:
		_pickles[i].position.y = 0.12 + 0.018 * sin(time * 1.3 + i * 2.0)
		_pickles[i].rotation = Vector3(0.10 * sin(time * 0.9 + i), 0.3 * sin(time * 0.5 + i * 1.7), 0.14 * sin(time * 1.1 + i * 1.1))
	_wheel_l.rotation.x = gait_phase
	_wheel_r.rotation.x = gait_phase
	_robe_top.rotation = Vector3(0.16 * run + 0.04 * sin(gait_phase - 0.6) * run, 0, 0.02 * sin(time * 1.2))
	_robe_low.rotation = Vector3(0.22 * run + 0.10 * sin(gait_phase - 1.4) * run, 0, 0.03 * sin(time * 1.2 - 0.8))
	_apron.rotation.x = -0.10 * run + 0.10 * sin(gait_phase * 2.0) * run
	_crown.rotation = Vector3(0.03 * sin(gait_phase * 2.0 - 0.5) * run, 0, 0.05 * sin(gait_phase - 0.4) * run)
	_guard_head.rotation.y = 0.45 * sin(time * 0.6)
	if time <= 0.0:
		return
	_crown.position = Vector3(0, 0.185, 0)
	_crown.visible = true
	_guard_arm.rotation = Vector3.ZERO
	_stand.rotation = Vector3.ZERO
	if dying:
		return
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(attack_kick, windup_blend)) * 4.0)
	var calm := idle_weight() * free
	var parade := run * free
	var roll := cos(gait_phase) * parade
	var late := cos(gait_phase - 0.95) * parade
	var f := flourish_t()
	var knight := flourish() * free
	var dub := sin(PI * ease01((f - 0.16) / 0.27)) + sin(PI * ease01((f - 0.52) / 0.27))
	var cry := 0.5 + 0.5 * sin(time * 3.6)
	if form == 1:
		var slip := ease01((sin(time * 1.9) + 0.42) / 1.3) * calm
		_crown.position += Vector3(0.075, -0.055, 0.045) * slip
		_crown.rotation.z -= 0.32 * slip
		head.rotation.x -= 0.27 * cry * calm
		head.rotation.y += 0.46 * sin(time * 1.8) * calm
		_arm(arm_l, Vector3(-1.12 - 0.87 * cry, 0, 0.93 - 1.32 * cry), calm)
	elif form == 2:
		torso.rotation.x -= 0.12 * calm
		head.rotation.x -= 0.24 * calm
		_arm(arm_r, Vector3(-0.1, 0, 0.09), calm)
		_arm(arm_l, Vector3(-0.08, 0, 0.46), calm)
	else:
		head.rotation.y += 0.36 * sin(time * 1.3) * calm
		_arm(arm_l, Vector3(-0.37, 0, 2.42 + 0.24 * sin(time * 5.2)), calm)
		_guard_arm.rotation.z = -0.27 * sin(time * 5.2 - 0.94) * calm
	hips.position.x += 0.052 * roll
	torso.rotation.z += 0.21 * roll
	head.rotation.z -= 0.13 * roll
	head.rotation.x -= 0.21 * parade
	_robe_top.rotation.z -= 0.23 * late
	_robe_low.rotation.z -= 0.24 * cos(gait_phase - 1.44) * parade
	_stand.rotation.z = -0.11 * late
	_crown.rotation.z += 0.18 * late
	_arm(arm_r, Vector3(-0.57 + 0.14 * step, 0, -0.31), parade)
	_arm(arm_r, Vector3(-2.34 + 0.99 * dub, 0.15, -0.45 + 0.33 * sin(TAU * f)), knight)
	_arm(arm_l, Vector3(-0.14, 0, 0.56), knight)
	head.rotation.x += 0.38 * dub * knight
	torso.rotation.x += 0.16 * dub * knight
	_guard_head.rotation.x = 0.24 * dub * knight


func _recall_pose(w: float) -> void:
	var jar: Node3D = props["jar"]
	var lid: Node3D = props["jar/lid"]
	var crown: Node3D = props["crown"]
	crown.visible = false
	crown.scale = Vector3.ONE
	jar.visible = w > 0.0
	jar.scale = Vector3.ONE
	hips.scale = Vector3.ONE
	if w <= 0.0:
		return
	var t := recall_t / maxf(0.1, recall_t + recall_left - 1.5)
	var settle := ease01((t - 0.09) / 0.18)
	var sigh := sin(PI * ease01((t - 0.21) / 0.19))
	var wave := ease01((t - 0.36) / 0.09) * (1.0 - ease01((t - 0.56) / 0.1))
	var close := ease01((t - 0.55) / 0.15)
	var again := ease01((t - 0.72) / 0.07) * (1.0 - ease01((t - 0.88) / 0.11))
	var twist := ease01((1.5 - recall_left) / 0.78)
	var lift := ease01((0.95 - recall_left) / 0.95)
	var bob := 0.042 * sin(5.2 * recall_t) * settle
	jar.scale = Vector3.ONE * maxf(0.01, 1.34 * w * ease01(recall_t / 0.56))
	jar.position.y = lift * 0.89
	lid.visible = t > 0.48
	lid.scale = Vector3.ONE * maxf(0.01, ease01((t - 0.48) / 0.09))
	lid.position.y = 1.5 + 0.65 * (1.0 - close) + 0.24 * again
	lid.rotation = Vector3(0.12 * (1.0 - close), -TAU * twist, -0.105 * again)
	var size := 0.91 - 0.14 * settle - 0.055 * close
	hips.scale = Vector3.ONE * lerpf(1.0, size, w)
	var y := 1.12 - 0.18 * settle - 0.085 * close + bob + 0.41 * again + jar.position.y
	hips.position = hips.position.lerp(Vector3(0, y, 0.065), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.44, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.41, w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.21 * sigh + 0.12 * again, 0, 0.052 * sin(recall_t * 3.0)), w)
	head.rotation = head.rotation.lerp(Vector3(-0.49 * sigh - 0.34 * again, 0.39 * wave - 0.28 * again, 0.19 * sigh), w)
	_arm(arm_l, Vector3(-0.37, 0, 0.21 + (2.26 + 0.25 * sin(9.0 * recall_t)) * wave + 2.73 * again), w)
	_arm(arm_r, Vector3(-0.31 - 0.33 * again, 0, -0.19), w)
	_guard_arm.rotation.z -= (0.58 * wave + 0.71 * again) * w
	_crown.rotation.z += (0.15 * sigh + 0.09 * sin(4.7 * recall_t)) * w


func _death_extra(d: float) -> void:
	super(d)
	rotation = Vector3.ZERO
	position.y = 0.0
	var slip := ease01(d / 0.17)
	var snatch := sin(PI * ease01((d - 0.11) / 0.33))
	var drop := ease01((d - 0.18) / 0.28)
	var flat := ease01((d - 0.32) / 0.23)
	var jiggle := sin(33.0 * (d - 0.55)) * (1.0 - ease01((d - 0.55) / 0.36)) * flat
	hips.rotation = Vector3.ZERO
	hips.position = Vector3(0, hip_height, 0)
	scale = Vector3(1.0 + 0.39 * flat - 0.13 * jiggle, 1.0 - 0.89 * flat + 0.043 * jiggle, 1.0 + 0.27 * flat)
	torso.rotation = Vector3(0.18 * flat, 0, -0.26 * snatch)
	head.rotation = Vector3(-0.32 * snatch, 0.57 * snatch, -0.18 * slip)
	arm_l.rotation = Vector3(-0.16 - 0.57 * snatch, 0, 0.24 + 2.38 * snatch + 1.18 * flat)
	arm_r.rotation = Vector3(-0.3, 0, -0.18 - 1.22 * flat)
	_guard_head.rotation.x = 0.6 * flat
	_crown.position = Vector3(0.28 * slip, 0.185 - 0.07 * slip, 0.12 * slip)
	_crown.rotation.z = -0.69 * slip
	_crown.visible = d < 0.17
	var crown: Node3D = props["crown"]
	var roll: Node3D = props["crown/roll"]
	crown.visible = not _crown.visible
	var travel := ease01((d - 0.46) / 0.47)
	var rock := sin(44.0 * d) * (1.0 - ease01((d - 0.64) / 0.35)) * travel
	var rest := ease01((d - 0.79) / 0.21)
	var arc := sin(PI * travel)
	crown.position = Vector3(0.31 + 0.53 * drop - 1.24 * travel, 0, 0.17 + 0.22 * drop + 0.49 * arc + 0.5 * travel)
	crown.position /= scale
	crown.scale = Vector3.ONE / scale
	roll.position.y = 1.9 - 1.71 * drop + 0.06 * absf(rock) - 0.08 * rest
	roll.rotation = Vector3(1.57 * drop * (1.0 - rest) + 0.51 * rock, 0.65 * arc, -0.69 - 1.82 * drop + 8.79 * travel)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
