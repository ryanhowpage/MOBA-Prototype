extends "res://entities/models/parsec.gd"
## One Giant Leap, a skin for Parsec in three forms (Track Athlete, Folded
## Boots, Star Leaper). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/parsec_one_giant_leap.py) and rest at zero turn;
## they carry something in every form unless the line says otherwise.
## Parsec's own pivots carry on: _pack the small pack, _shield the lane board
## (later a folded shield), _flap_l and _flap_r the pack's short fins, _ribbon
## the baton's cloth under the pack.

var _number: Node3D  ## The number bib on his chest, from its top edge: turn x to lift it (negative swings it out).
var _band_l: Node3D  ## The left tail of his headband, from the knot behind the head: turn x and y.
var _band_r: Node3D  ## The right one.
var _fold_l: Node3D  ## The plates of the left boot, round the ankle: turn y, or scale to open them. Form 1: the wings of a running shoe; form 2: folded space; form 3: a small spiral galaxy.
var _fold_r: Node3D  ## The right one.
var _wing_l: Node3D  ## Forms 2 and 3: the left folded wing on the pack, from its root: turn z and y. Empty in form 1.
var _wing_r: Node3D  ## The right one.
var _trail: Node3D  ## The star trail from the small of his back: turn x and z. Form 1: his jacket, tied round the waist.
var _trail_tip: Node3D  ## Its lower half, on _trail.


func _build() -> void:
	super()
	_number = pivot(Vector3(0, 0.585, 0.198), torso)
	_band_l = pivot(Vector3(0.025, 0.055, -0.185), head)
	_band_r = pivot(Vector3(-0.025, 0.055, -0.185), head)
	_fold_l = pivot(Vector3(0, -0.80, 0.0), leg_l)
	_fold_r = pivot(Vector3(0, -0.80, 0.0), leg_r)
	_wing_l = pivot(Vector3(0.13, 0.10, -0.06), _pack)
	_wing_r = pivot(Vector3(-0.13, 0.10, -0.06), _pack)
	_trail = pivot(Vector3(0, 0.03, -0.17), hips)
	_trail_tip = pivot(Vector3(0, -0.32, -0.04), _trail)
	acts_recall = true
	death_style = "power_down"
	stride = 0.72
	lean = 0.18
	foot_lift = 0.19
	arm_swing = 0.76
	motion_style({
		"breath_rate": 2.3, "breath": 0.75, "sway_rate": 1.4, "sway": 0.7,
		"fidget": "nod", "fidget_every": 6.3, "fidget_len": 2.28,
		"bounce": 0.0, "hip_roll": 0.2, "swagger": 1.1, "nod": 0.4, "crouch": 0.3, "tilt": 0.1,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_recoil": 0.0, "atk_follow": 4.5,
		"cast_snap": 2.8, "cast_accent": "hop", "cast_amp": 0.3,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := move_blend
	var free := 1.0 - ease01(4.0 * maxf(maxf(attack_kick, windup_blend), cast_env()))
	var still := idle_weight() * free
	var star := form == 3
	var spring := 0.5 + 0.5 * sin(time * 4.25)
	var bounce := spring * still if star else 0.0
	var hang := pow(absf(cos(gait_phase)), 0.74) * run
	var lag := gait_wave(-0.91)
	var rock := sin(time * 3.1) * still
	var shake := pow(maxf(0.0, rock), 3.0)
	var u := flourish_t()
	var show := ease01(flourish() * 2.1)
	var mime := smoothstep(0.13, 0.75, u)
	var arc := 4.0 * mime * (1.0 - mime)
	_stream(run + 0.42 * bounce + 0.32 * cast_env(), lag, gait_wave(-1.72))
	_number.rotation.x = -0.15 * hang - 0.16 * bounce
	var spin := time * 3.8 if star else 0.24 * lag
	_fold_l.rotation = Vector3(0, spin, 0)
	_fold_r.rotation = Vector3(0, -spin, 0)
	_fold_l.scale = Vector3.ONE * (1.0 + 0.33 * bounce + 0.15 * hang)
	_fold_r.scale = _fold_l.scale
	_wing_l.rotation = Vector3(0, 0.48 * run, 0.36 * bounce + 0.24 * lag)
	_wing_r.rotation = Vector3(0, -0.48 * run, -0.36 * bounce + 0.24 * lag)
	if dying or free <= 0.0:
		return
	hips.position.y += (0.12 + 0.077 * form) * hang * free + 0.29 * bounce
	hips.position.z += 0.09 * rock
	leg_l.rotation.x += 0.09 * rock + 0.34 * shake
	leg_l.rotation.z += 0.21 * shake * sin(time * 19.0)
	leg_l.position.y += 0.085 * shake
	leg_r.rotation.x += 0.09 * rock - 0.17 * bounce
	torso.rotation.x += 0.11 * rock - 0.09 * bounce
	head.rotation.x += -0.34 * still - 0.11 * hang * free + 0.42 * sin(PI * smoothstep(0.7, 0.94, u)) * show
	head.rotation.y += (-0.45 + 0.79 * mime) * show
	arm_l.rotation.x += 0.42 * still - 0.29 * bounce
	arm_r.rotation.x -= 0.26 * rock
	# Trace the run-up and the whole parabola with the bare hand.
	reach_for(arm_r, Vector3(-0.68 + 0.87 * mime, 0.28 + 0.95 * arc, 0.38), show)


func _stream(pull: float, lag: float, late: float) -> void:
	_band_l.rotation = Vector3(0.76 * pull + 0.21 * lag, 0.26 * late, 0)
	_band_r.rotation = Vector3(0.71 * pull - 0.17 * late, 0.27 * lag, 0)
	_trail.rotation = Vector3(0.74 * pull + 0.13 * lag, 0, -0.26 * lag)
	_trail_tip.rotation = Vector3(0.25 * pull + 0.22 * late, 0, -0.34 * late)


func _recall_pose(w: float) -> void:
	var bar: Node3D = props["bar"]
	var prints: Node3D = props["prints"]
	bar.visible = w > 0.0
	prints.visible = false
	if w <= 0.0:
		if form == 3 and not dying and idle_weight() > 0.0 and cast_pulse <= 0.0:
			prints.visible = true
			prints.position = Vector3.ZERO
			var glow := (0.67 - 0.32 * sin(time * 4.25)) * idle_weight()
			_print(props["prints/a"], Vector3(0.14, 0.017, 0.04), glow)
			_print(props["prints/b"], Vector3(-0.14, 0.017, 0.04), glow)
			props["prints/c"].visible = false
		return
	var grow := ease01(recall_t / 0.65)
	var leave := maxf(0.001, ease01(recall_left / 0.35))
	bar.scale = Vector3(leave, maxf(0.001, grow * w * leave), leave)
	bar.position.z = -1.32
	var check := ease01(recall_t / 0.71) * ease01((recall_left - 3.42) / 0.63)
	var rock := sin(PI * ease01((3.99 - recall_left) / 0.84))
	var beats := clampf((3.22 - recall_left) / 1.72, 0.0, 1.0) * 3.0
	var stride_now := 0.29 + 0.18 * floorf(beats)
	var step := sin(PI * beats) * stride_now
	var load_up := ease01((1.77 - recall_left) / 0.27) * ease01((recall_left - 1.28) / 0.22)
	var flight := clampf((1.5 - recall_left) / 1.5, 0.0, 1.0)
	var launch := 1.0 - pow(1.0 - minf(1.0, flight * 1.85), 2.0)
	var arch := smoothstep(0.2, 0.68, flight)
	var kick := smoothstep(0.58, 0.99, flight)
	var lift := 1.33 * launch + 0.49 * kick
	var push := smoothstep(0.29, 0.98, flight)
	hips.position = hips.position.lerp(Vector3(0, hip_height + lift - 0.22 * load_up + 0.18 * absf(step), -0.16 * rock - 1.13 * push), w)
	hips.rotation = hips.rotation.lerp(Vector3(-1.54 * arch, 0, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(step - 0.64 * launch - 0.57 * kick, 0, 0.69 * load_up + 0.12 * arch), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-step - 0.22 * launch - 1.06 * kick, 0, -0.69 * load_up - 0.12 * arch), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.21 * maxf(step, 0.0), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.21 * maxf(-step, 0.0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.58 * load_up - 0.37 * launch + 0.67 * kick, 0.67 * check, 0.09 * step), w)
	head.rotation = head.rotation.lerp(Vector3(-0.29 * check - 0.53 * launch + 0.86 * kick, 1.01 * check, 0), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.36 + 1.5 * step + 0.79 * load_up - 1.13 * launch, 0, 0.22 + 1.12 * arch), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.23 - 1.5 * step + 0.92 * load_up - 1.78 * launch, 0, -0.27 - 1.08 * arch), w)
	reach_for(arm_r, Vector3(-0.48, 0.36 + 0.23 * sin(recall_t * 4.0), 0.51), check * w)
	_trail.rotation.x = lerpf(_trail.rotation.x, 0.42 * absf(step) - 0.63 * arch, w)
	_trail_tip.rotation.x -= 0.39 * arch * w
	_wing_l.rotation.z += 0.53 * launch * w
	_wing_r.rotation.z -= 0.53 * launch * w


func _print(mark: Node3D, at: Vector3, size: float) -> void:
	mark.visible = size > 0.01
	mark.position = at
	mark.scale = Vector3.ONE * maxf(0.002, size)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var steps := minf(d / 0.26, 1.0) * 3.0
	var stride_now := 0.64 * sin(PI * steps)
	var catch := sin(PI * ease01((d - 0.18) / 0.18))
	var trip := ease01((d - 0.21) / 0.24)
	var fall := ease01((d - 0.33) / 0.19)
	var slide := 1.0 - pow(1.0 - ease01((d - 0.48) / 0.28), 2.0)
	var sink := ease01((d - 0.82) / 0.16)
	var bump := sin(PI * ease01((d - 0.52) / 0.13))
	# Carry the idle rock and the star's spring into the three backward steps.
	var start := time - d * DEATH_TIME
	var back := lerpf(0.09 * sin(start * 3.1), -0.55, ease01(steps / 3.0))
	var spring := 0.145 * (1.0 + sin(start * 4.25)) if form == 3 else 0.0
	hips.position = Vector3(0, hip_height + 0.17 * catch - 0.74 * fall + 0.062 * bump, back + 0.12 * trip + 0.29 * slide)
	hips.position.y += spring * (1.0 - ease01(d * DEATH_TIME / 0.15))
	hips.rotation = Vector3(1.53 * trip, 0, 0)
	leg_l.rotation = Vector3(stride_now + 0.52 * catch + 0.11 * fall, 0, 0.12 * trip)
	leg_r.rotation = Vector3(-stride_now - 0.46 * catch + 0.11 * fall, 0, -0.14 * trip)
	torso.rotation = Vector3(0.36 * catch + 0.04 * fall, 0, 0)
	head.rotation = Vector3(-0.58 * trip + 0.53 * sink, 0.38 * fall, -0.18 * sink)
	arm_l.rotation = Vector3(-0.46 - stride_now - 0.43 * trip, 0, 0.25 + 0.92 * trip)
	arm_r.rotation = Vector3(-0.38 + stride_now - 1.13 * trip, 0, -0.21 - 0.89 * trip)
	_stream(0.45 * trip - 0.32 * fall, 0.34 * catch, 0.27 * bump)
	_number.rotation = Vector3.ZERO
	_fold_l.rotation = Vector3(0, 3.1 * trip, 0)
	_fold_r.rotation = Vector3(0, -3.1 * trip, 0)
	_fold_l.scale = Vector3.ONE
	_fold_r.scale = Vector3.ONE
	_wing_l.rotation = Vector3(0, 0.26 * trip, -0.52 * trip)
	_wing_r.rotation = Vector3(0, -0.26 * trip, 0.52 * trip)
	_ribbon.rotation = Vector3.ZERO
	_strap_l.rotation = Vector3.ZERO
	_strap_r.rotation = Vector3.ZERO
	_flap_l.rotation = Vector3.ZERO
	_flap_r.rotation = Vector3.ZERO
	var prints: Node3D = props["prints"]
	prints.visible = d > 0.56
	prints.position = Vector3.ZERO
	_print(props["prints/a"], Vector3(-0.68, 0.025, 0.71), 1.18 * ease01((d - 0.56) / 0.085))
	_print(props["prints/b"], Vector3(-0.41, 0.025, 0.94), 1.51 * ease01((d - 0.68) / 0.085))
	_print(props["prints/c"], Vector3(-0.04, 0.025, 1.11), 2.07 * ease01((d - 0.8) / 0.105))


func on_revive() -> void:
	super()
	_recall_pose(0.0)
