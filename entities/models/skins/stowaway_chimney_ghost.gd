extends "res://entities/models/stowaway.gd"
## Chimney Ghost, a skin for Stowaway: a sweep who never came down.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## Her stovepipe hat, turning where it sits on the glass.
var _tail_l: Node3D  ## The left tail of her coat, from the waist down. Both hang on _tarp.
var _tail_r: Node3D  ## The right tail.
var _scarf: Array[Node3D] = []  ## The loose end of her scarf, two joints.
var _brush: Node3D  ## The chimney brush slung across her back, its pole along +Y.
var _lantern: Node3D  ## The storm lamp on her left hip, hanging from its ring.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.135, 0.0), head)
	_hat.rotation_degrees = Vector3(-17, 0, -6)
	_tail_l = pivot(Vector3.ZERO, _tarp)
	_tail_r = pivot(Vector3.ZERO, _tarp)
	_scarf.append(pivot(Vector3(0.05, 0.6, -0.15), torso))
	_scarf.append(pivot(Vector3(0.05, -0.17, -0.185), _scarf[0]))
	_brush = pivot(Vector3(-0.07, 0.36, -0.235), torso)
	_brush.rotation_degrees = Vector3(-6, 0, 28)
	_lantern = pivot(Vector3(0.215, 0.15, 0.05), torso)
	acts_recall = true
	death_style = "power_down"
	foot_lift = 0.075
	motion_style({
		"breath_rate": 3.4, "breath": 0.9, "sway_rate": 1.9, "sway": 0.3,
		"fidget": "settle", "fidget_every": 6.3, "fidget_len": 2.8,
		"bounce": 0.08, "swagger": 0.35, "nod": 0.1, "crouch": 0.0, "tilt": 0.3,
		"atk_lean": 0.5, "atk_twist": -0.6, "atk_follow": 6.0,
		"cast_snap": 3.4, "cast_accent": "snap", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var soot: Node3D = props["soot"]
	soot.visible = false
	soot.transform = Transform3D.IDENTITY
	_hat.position = Vector3(0, 0.135, 0)
	_brush.position = Vector3(-0.07, 0.36, -0.235)
	var run := move_blend
	var calm := ease01(time / 0.24) * (1.0 - ease01(maxf(windup_blend, attack_kick) / 0.36)) * (1.0 - cast_env())
	var bob := sin(time * 3.6)
	var lag := sin(gait_phase - 0.86) * run
	var flick := 0.43 * attack_kick + 0.55 * cast_env()
	var t := flourish_t()
	var f := 0.0 if dying else flourish()
	# A hitch of breath, one violent sneeze, then look for someone to blame.
	var inhale := sin(PI * ease01((t - 0.07) / 0.27)) * f
	var achoo := sin(PI * ease01((t - 0.29) / 0.18)) * f
	var peek := sin(TAU * ease01((t - 0.49) / 0.48)) * f
	var tip := ease01((t - 0.3) / 0.11) * (1.0 - ease01((t - 0.54) / 0.11)) * f
	var push := ease01((t - 0.4) / 0.14) * (1.0 - ease01((t - 0.64) / 0.16)) * f
	hips.position.y += calm * (0.115 + 0.06 * bob + 0.14 * inhale - 0.105 * achoo)
	hips.position.x += calm * (0.055 * sin(time * 1.8) + 0.09 * peek)
	torso.rotation = torso.rotation.lerp(Vector3(0.07 + 0.16 * run - 0.31 * inhale + 0.65 * achoo, 0.36 * peek, 0.085 * bob), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.13 - 0.28 * inhale + 0.55 * achoo, 0.84 * peek, -0.16 + 0.11 * bob), calm)
	leg_l.rotation.x += calm * (1.0 - run) * (0.28 + 0.15 * bob)
	leg_r.rotation.x -= calm * (1.0 - run) * (0.21 + 0.12 * bob)
	_arm(arm_l, Vector3(-0.48 + 0.44 * lag - 2.31 * push, -0.21 * push, 0.63 + 0.42 * achoo - 0.6 * push), calm)
	_arm(arm_r, Vector3(-0.26 - 0.44 * lag + 0.5 * run, 0, -0.69 - 0.69 * achoo), calm)
	arm_l.scale.y = 1.0 - 0.48 * push * calm
	arm_r.scale.y = 1.0
	_hat.rotation = Vector3(-0.29 + 0.1 * bob + 0.72 * tip - 0.2 * push - 0.24 * flick, 0.12 * lag, -0.17 + 0.15 * peek)
	_hat.position.y += 0.065 * inhale + 0.05 * push
	_tail_l.rotation = Vector3(0.18 + 0.2 * bob + 0.24 * lag + flick, 0, 0.22 + 0.15 * run)
	_tail_r.rotation = Vector3(0.16 - 0.15 * bob - 0.24 * lag + flick, 0, -0.26 - 0.14 * run)
	_scarf[0].rotation = Vector3(0.63 * run + flick + 0.45 * achoo, 0, 0.28 * bob)
	_scarf[1].rotation = Vector3(0.22 * lag + 0.23 * sin(time * 3.6 - 1.1), 0, 0.24 * lag)
	_brush.rotation = Vector3(-0.15 - 0.18 * flick, 0, 0.59 + 0.11 * bob + 0.15 * lag)
	_lantern.rotation = Vector3(0.35 * lag + 0.23 * bob + flick, 0, 0.12)
	if t > 0.33 and t < 0.54 and f > 0.0 and not dying and not recalling:
		var puff := (t - 0.33) / 0.21
		soot.visible = true
		soot.position = Vector3(-0.31 * puff, 1.22 + 0.45 * puff, 0.38 + 0.59 * puff)
		soot.scale = Vector3(1, 2.1, 1) * (0.001 + 0.48 * sin(PI * puff) * f)


func _recall_pose(w: float) -> void:
	var stack: Node3D = props["chimney"]
	stack.visible = w > 0.0
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		stack.transform = Transform3D.IDENTITY
		return
	var rise := ease01(recall_t / 0.88)
	var look := sin(PI * ease01(recall_t / 1.87))
	var grip := ease01((recall_t - 0.67) / 0.54)
	var up := ease01((recall_t - 1.23) / 0.87)
	var over := ease01((recall_t - 1.7) / 0.86)
	var tuck := ease01((recall_t - 1.64) / 0.79)
	var down := ease01((recall_t - 2.48) / 1.05)
	var launch := ease01((1.2 - recall_left) / 0.97)
	var stretch := sin(PI * launch)
	var tremble := 0.033 * sin(6.2 * recall_t) * down * (1.0 - launch)
	# The stack grows behind her. Pull the feet clear of the rim before crossing it.
	stack.position.z = (-0.71 + 0.71 * over) * w
	stack.scale = Vector3(1.24, 1.0, 1.24) * maxf(0.001, rise * w)
	var y := 0.88 + 1.13 * up - 1.43 * down + tremble + 1.44 * launch
	hips.position = hips.position.lerp(Vector3(0.29 * look, y, 0.26 * (1.0 - over)), w)
	hips.scale = Vector3.ONE.lerp(Vector3(1.0 - 0.48 * tuck - 0.29 * launch, 1.0 - 0.14 * tuck + 0.32 * stretch, 1.0 - 0.52 * tuck - 0.27 * launch), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, -1.58 * look, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.24 * look, 0, 0.12 * look), w)
	head.rotation = head.rotation.lerp(Vector3(-0.38 * look, -0.72 * look, 3.0 * tremble), w)
	_arm(arm_l, Vector3(-0.58 - 2.24 * grip, 0, 0.44 - 0.47 * grip), w)
	_arm(arm_r, Vector3(-0.55 - 2.21 * grip, 0, -0.52 + 0.55 * grip), w)
	arm_l.scale.y = lerpf(arm_l.scale.y, 1.0 - 0.5 * grip, w)
	arm_r.scale.y = lerpf(arm_r.scale.y, 1.0 - 0.5 * grip, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.84 * (up - over), 0, 0), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.66 * (up - over), 0, 0), w)
	_hat.rotation = _hat.rotation.lerp(Vector3(-0.21 + 0.12 * down, tremble * 5.0, -0.17 + 0.3 * stretch), w)
	_hat.position.y += 0.34 * stretch * w
	_brush.rotation = _brush.rotation.lerp(Vector3(0, 0, 0.55 * (1.0 - tuck)), w)
	_brush.position.y -= (0.42 * tuck + 0.6 * stretch + 0.6 * launch) * w
	_tarp.rotation = _tarp.rotation.lerp(Vector3.ZERO, w)
	_scarf[0].rotation = _scarf[0].rotation.lerp(Vector3(-0.43 * tuck, 0, 0), w)
	if fx != null:
		fx.visible = down * w < 0.72


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var inspect := ease01(d / 0.17)
	var shrug := ease01((d - 0.18) / 0.13)
	var drop := ease01((d - 0.34) / 0.26)
	var land := ease01((d - 0.53) / 0.2)
	var blink := sin(PI * ease01((d - 0.73) / 0.13))
	var out := ease01((d - 0.88) / 0.1)
	var heap: Node3D = props["soot"]
	heap.visible = drop > 0.0
	heap.scale = Vector3.ONE * (0.001 + drop + 0.18 * sin(PI * drop))
	# The face stops at the soot line for one blink. The hat stays there.
	hips.position = Vector3(0, 0.88 + 0.12 * shrug - 1.26 * drop - 0.43 * out, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.18 * inspect * (1.0 - shrug), 0, 0)
	head.rotation = Vector3(0.53 * inspect - 0.74 * shrug, 0, -0.19 * (shrug - drop))
	_arm(arm_l, Vector3(-0.46 - 1.1 * inspect + 1.58 * drop, 0, 0.5 - 0.66 * inspect + 1.63 * shrug - 1.28 * drop), 1.0)
	_arm(arm_r, Vector3(arm_l.rotation.x, 0, -arm_l.rotation.z), 1.0)
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3.ZERO
	_hat.position.y = 0.135 + 0.83 * (drop - land) + 0.27 * out - 0.082 * blink
	_hat.rotation = Vector3(-0.24 + 0.18 * land + 0.59 * blink, 0.36 * land, -0.17 + 0.51 * land)
	_brush.position.y -= 0.75 * drop
	_brush.rotation = Vector3(-0.16, 0, 0.6 + 0.38 * drop)
	_tail_l.rotation = Vector3.ZERO
	_tail_r.rotation = Vector3.ZERO
	_hood_tip.rotation = Vector3.ZERO
	_tag.rotation = Vector3.ZERO
	_tarp.rotation = Vector3.ZERO
	_scarf[0].rotation = Vector3.ZERO
	_scarf[1].rotation = Vector3.ZERO
	_lantern.rotation = Vector3.ZERO
	_death_glow.erase(_eye_mat)
	_eye_mat.emission_energy_multiplier = 3.4 * (1.0 - blink) * (1.0 - out)
	if fx != null:
		fx.visible = d < 0.49


func on_revive() -> void:
	super()
	props["soot"].visible = false
	props["soot"].transform = Transform3D.IDENTITY
	_recall_pose(0.0)
