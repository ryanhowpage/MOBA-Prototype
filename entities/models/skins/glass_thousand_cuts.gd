extends "res://entities/models/glass.gd"
## Thousand Cuts, a skin for Glass: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## two hovering knives are the hands of a clock, on Glass's own _hover.

var _gown_l: Node3D  ## Left half of the skirt, forms 1 and 3 (the ball gown, then hanging shards). Hangs on the thigh.
var _gown_r: Node3D  ## The right half.
var _petals_in: Node3D  ## Form 2: the short petals round the waist. Turns about Y, may spread and close.
var _petals_out: Node3D  ## Form 2: the wide ring of petals below them. Turns the other way.
var _petals_up: Node3D  ## Form 2: the few that drift round the shoulders.
var _wing_l: Node3D  ## Form 3: the left wing's root, at the shoulder blade. Folds about Y, lifts about Z.
var _wing_r: Node3D  ## Form 3: the right one.
var _wing_tip_l: Node3D  ## Form 3: the left wing's upper half, a child of the root.
var _wing_tip_r: Node3D  ## Form 3: the right one.
var _crown: Node3D  ## All forms: the tiara, later the crown of shards.
var _bow: Node3D  ## Form 1: the sash bow at the back with its two ends.


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_petals_in = pivot(Vector3(0, 0.02, 0), hips)
	_petals_out = pivot(Vector3(0, -0.12, 0), hips)
	_petals_up = pivot(Vector3(0, 0.56, 0), torso)
	_wing_l = pivot(Vector3(0.07, 0.5, -0.15), torso)
	_wing_r = pivot(Vector3(-0.07, 0.5, -0.15), torso)
	_wing_tip_l = pivot(Vector3(0.24, 0.12, -0.03), _wing_l)
	_wing_tip_r = pivot(Vector3(-0.24, 0.12, -0.03), _wing_r)
	_crown = pivot(Vector3(0, 0.16, 0), head)
	_bow = pivot(Vector3(0, 0.14, -0.13), torso)
	acts_recall = true
	stride = 0.48
	motion_style({
		"breath_rate": 1.8, "breath": 0.76, "sway_rate": 1.14, "sway": 0.78,
		"fidget": "chest", "fidget_every": 6.7, "fidget_len": 1.7,
		"bounce": 0.12, "hip_roll": 0.42, "swagger": 1.37, "nod": -0.46,
		"crouch": 0.01, "tilt": 0.13, "atk_lean": 0.2, "atk_twist": -0.6,
		"atk_follow": 6.5, "cast_snap": 3.8, "cast_accent": "snap", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	_gown_l.scale = Vector3.ONE
	_gown_r.scale = Vector3.ONE
	arm_l.position = Vector3(0.225, 0.64, 0)
	arm_r.position = Vector3(-0.225, 0.64, 0)
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	_gown_l.position = Vector3.ZERO
	_gown_r.position = Vector3.ZERO
	_wing_l.position = Vector3(0.07, 0.5, -0.15)
	_wing_r.position = Vector3(-0.07, 0.5, -0.15)
	_wing_l.scale = Vector3.ONE
	_wing_r.scale = Vector3.ONE
	_petals_in.position = Vector3(0, 0.02, 0)
	var free := 1.0 - maxf(cast_env(), ease01(2.5 * maxf(windup_blend, attack_kick)))
	var still := idle_weight() * free
	var rose := 1.0 if form == 2 else 0.0
	var queen := 1.0 if form == 3 else 0.0
	var lag := gait_wave(-0.88)
	var swell := sin(time * 1.81)
	var u := flourish_t()
	var rise := (ease01(u / 0.33) - ease01((u - 0.65) / 0.35)) * still
	var look := (ease01((u - 0.23) / 0.21) - ease01((u - 0.66) / 0.26)) * still
	var sweep := sin(PI * ease01(u)) * still
	var accent := sin(PI * attack_kick) + sin(PI * cast_t()) * cast_env()
	# Turn out the trailing toe and balance on the other side. The
	# lifted leg unfolds in front of the gown for the glance down.
	hips.position.x += 0.076 * still + 0.041 * rise
	hips.position.y += 0.054 * rise + 0.027 * rose * still + 0.019 * move_blend
	leg_r.rotation += Vector3(-0.27 * still - 0.51 * rise, -0.49 * still, -0.22 * still - 0.18 * rise)
	leg_l.rotation.y += 0.24 * still
	leg_l.rotation.x += 0.11 * rise
	leg_r.position.y += 0.035 * rise
	torso.rotation.y += (-0.33 * still + 0.19 * lag) * free
	torso.rotation.z += 0.09 * still + 0.13 * look
	head.rotation = head.rotation.lerp(Vector3(-0.09 - 0.13 * queen + 0.85 * look, 0.43 - 0.88 * look + 0.17 * lag, -0.09 * swell), free)
	_arm(arm_l, Vector3(-0.66 - 0.22 * lag, 0.06, 0.68 + 0.37 * queen + 0.82 * sweep + 0.16 * swell), free)
	_arm(arm_r, Vector3(-0.84 + 0.29 * lag - 0.51 * rose, 0.24, -0.6 - 0.52 * rose - 0.89 * rise + 0.12 * swell), free)
	_gown_l.rotation = Vector3(0.19 * lag, 0.14 * lag, 0.08 * sweep)
	_gown_r.rotation = Vector3(-0.19 * lag + 0.36 * rise, 0.14 * lag, -0.12 * sweep)
	_petals_in.rotation = Vector3(0.07 * lag, 1.05 * time + 0.36 * lag, 0)
	_petals_out.rotation = Vector3(-0.14 * lag, -0.79 * time + 0.29 * gait_wave(-1.32), 0.08 * swell)
	_petals_up.rotation = Vector3(0, 0.84 * time + 0.47 * accent, 0.16 * lag)
	_petals_out.position.y = -0.12 + 0.051 * swell + 0.12 * sweep
	_petals_up.position = Vector3(0, 0.56 + 0.064 * sin(time * 1.81 - 0.69), 0)
	_petals_in.scale = Vector3.ONE * (1.0 + 0.11 * swell + 0.26 * rise)
	_petals_out.scale = Vector3.ONE * (1.0 + 0.18 * sweep + 0.11 * accent)
	_petals_up.scale = Vector3.ONE
	var fold := 0.47 + 0.22 * swell + 0.28 * move_blend - 0.38 * sweep - 0.36 * accent
	_wing_l.rotation = Vector3(0, fold + 0.21 * lag, 0.19 * sweep + 0.12 * lag)
	_wing_r.rotation = Vector3(0, -fold + 0.21 * lag, -0.19 * sweep + 0.12 * lag)
	var tip := 0.23 * sin(time * 1.81 - 0.93) + 0.27 * gait_wave(-1.57)
	_wing_tip_l.rotation = Vector3(0, tip, 0.14 * tip)
	_wing_tip_r.rotation = Vector3(0, -tip, -0.14 * tip)
	_bow.rotation = Vector3(0.28 * move_blend + 0.09 * swell, 0.18 * lag, 0)
	_crown.rotation = Vector3(-0.09 * look, 0, 0.072 * lag)


# The mesh stands off-centre inside the prop. Rotate it about the heel.
func _shoe(at: Vector3, pitch: float, yaw: float, roll: float, size: float) -> void:
	var shoe: Node3D = props["slipper"]
	shoe.visible = size > 0.005
	shoe.basis = Basis.from_euler(Vector3(pitch, yaw, roll)).scaled(Vector3.ONE * maxf(size, 0.002))
	shoe.position = at - shoe.basis * Vector3(-0.2, 0, -0.03)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var shoe: Node3D = props["slipper"]
	shoe.visible = false
	shoe.transform = Transform3D.IDENTITY
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var u := clampf(t / maxf(0.1, t + recall_left - 1.5), 0.0, 1.0)
	var start := sin(PI * ease01(t / 0.54))
	var listen := ease01((u - 0.04) / 0.14) - ease01((u - 0.45) / 0.15)
	var gather := ease01((u - 0.33) / 0.21)
	var turn := ease01((u - 0.46) / 0.22)
	var run := clampf((u - 0.64) / 0.33, 0.0, 1.0)
	var stride_phase := 3.0 * PI * run
	var dash := sin(stride_phase)
	var kick := absf(dash)
	var loose := ease01((u - 0.88) / 0.065)
	var lift := ease01((1.5 - recall_left) / 1.14)
	var vanish := ease01((0.82 - recall_left) / 0.43)
	var follow := ease01((0.39 - recall_left) / 0.36)
	var back := ease01((u - 0.88) / 0.12)
	hips.position = hips.position.lerp(Vector3(0.11 * turn + 0.23 * lift, 0.98 + 0.11 * start + 0.096 * kick + 0.82 * lift, -0.1 * turn), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, -0.59 * listen + 2.42 * turn, 0), w)
	hips.scale = Vector3.ONE * (1.0 - 0.998 * vanish * w)
	hips.visible = vanish * w < 0.99
	if fx != null:
		fx.visible = vanish * w < 0.73
	torso.rotation = torso.rotation.lerp(Vector3(-0.18 * start + 0.27 * turn, -0.59 * listen - 0.71 * back, 0.14 * gather), w)
	head.rotation = head.rotation.lerp(Vector3(-0.32 * listen + 0.21 * back, -0.93 * listen - 1.12 * back, 0.13 * start), w)
	_arm(arm_l, Vector3(-0.62 + 0.56 * dash, 0, 1.04 + 0.66 * start - 0.78 * gather), w)
	_arm(arm_r, Vector3(-0.51 - 0.55 * dash + 1.71 * back, 0.1, -1.07 + 0.86 * gather - 0.47 * back), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.72 * dash + 0.54 * lift, 0, 0.08), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.72 * dash - 0.39 * lift, 0, -0.12), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.14 * maxf(0, -dash), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.14 * maxf(0, dash), w)
	_gown_l.rotation.z += 0.33 * gather * w
	_gown_r.rotation.z -= 0.33 * gather * w
	_wing_l.rotation.y += 0.52 * turn * w
	_wing_r.rotation.y -= 0.52 * turn * w
	_petals_out.position.y += 0.18 * gather * w
	# Tick twelve times, then let the two clock hands follow the turn.
	var ticks := 12.0 * clampf((u - 0.035) / 0.51, 0.0, 1.0)
	var tick := floorf(ticks) + ease01(fposmod(ticks, 1.0) * 2.9)
	for i in 2:
		var blade := _hover[i]
		var angle := PI * 0.5 - tick * TAU / (12.0 if i == 0 else 144.0)
		var clock := Transform3D(Basis(Vector3.RIGHT, -0.65) * Basis(Vector3.BACK, angle),
				Vector3(-0.37, 1.56 + 0.08 * start, -0.34))
		blade.transform = blade.transform.interpolate_with(clock, w)
		blade.scale *= (1.0 + 0.38 * w) * (1.0 - 0.998 * turn * w)
	var heel := Vector3(-0.43 + 0.47 * follow, 0.19 * (1.0 - loose) + 0.99 * follow, 0.38 - 0.27 * follow)
	_shoe(heel, -0.68 * (1.0 - loose) - 0.51 * follow, -0.68 + 1.78 * follow, 0, 1.51 * loose * (1.0 - 0.997 * follow) * w)


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	var crack := sin(PI * ease01((d - 0.16) / 0.095))
	var arms := ease01((d - 0.28) / 0.21)
	var gown := ease01((d - 0.33) / 0.22)
	var wings := ease01((d - 0.39) / 0.22)
	var sink := ease01((d - 0.49) / 0.29)
	var settle := ease01((d - 0.68) / 0.17)
	var land := clampf((d - 0.39) / 0.29, 0.0, 1.0)
	var rock := clampf((d - 0.68) / 0.3, 0.0, 1.0)
	var wobble := sin(TAU * 2.1 * rock) * (1.0 - rock)
	hips.position = Vector3(0, 0.98 - 0.84 * sink, 0)
	hips.rotation = Vector3(0, -0.24 * crack, 0)
	torso.rotation = Vector3(0.16 * crack + 0.46 * sink, 0, -0.23 * crack)
	torso.scale = Vector3.ONE * (1.0 - 0.67 * sink)
	head.rotation = Vector3(0.26 * crack + 0.73 * sink, -0.37, 0.22 * settle)
	_crown.rotation = Vector3(0.47 * settle, 0, -0.39 * settle)
	leg_l.rotation = Vector3(0, 0, 0.14 * crack)
	leg_r.rotation = Vector3(-0.18 * (1.0 - sink), 0, -0.18 * crack)
	leg_l.scale = Vector3.ONE * (1.0 - 0.87 * sink)
	leg_r.scale = leg_l.scale
	# The sleeves and wings fall before the body. Place them relative
	# to the floor so the torso cannot carry them through it.
	var frame := hips.transform * torso.transform
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var wing := _wing_l if i == 0 else _wing_r
		var tip := _wing_tip_l if i == 0 else _wing_tip_r
		var half := _gown_l if i == 0 else _gown_r
		var leg := leg_l if i == 0 else leg_r
		arm.rotation = Vector3(-0.47, 0, side * (0.92 + 0.51 * crack))
		var dropped := Transform3D(Basis.from_euler(Vector3(-1.4, 0.29 * side, side * 0.73)), Vector3(0.26 * side, 0.15, -0.04))
		arm.transform = arm.transform.interpolate_with(frame.affine_inverse() * dropped, arms)
		wing.rotation = Vector3(0, 0.46 * side, 0.37 * side * crack)
		tip.rotation = Vector3(0, 0.05 * side, 0.18 * side * wings)
		var shard := Transform3D(Basis.from_euler(Vector3(-1.45, 0.31 * side, 0)), Vector3(0.1 * side, 0.16, -0.12))
		wing.transform = wing.transform.interpolate_with(frame.affine_inverse() * shard, wings)
		var hem := Transform3D(Basis.from_scale(Vector3(1.14, 0.32, 1.14)), Vector3(0.21 * side, 0.25, 0))
		half.transform = Transform3D.IDENTITY.interpolate_with((hips.transform * leg.transform).affine_inverse() * hem, gown)
	_petals_in.position.y = 0.02 - 0.73 * gown + 0.84 * sink
	_petals_out.position.y = -0.12 - 0.67 * gown + 0.84 * sink
	_petals_up.position = frame.affine_inverse() * Vector3(0, 1.54 - 1.37 * wings, 0)
	_petals_in.rotation = Vector3(0, 0.71 * gown, 0)
	_petals_out.rotation = Vector3(0, -0.57 * gown, 0)
	_petals_up.rotation = Vector3(0, 0.32 * wings, 0)
	_petals_in.scale = Vector3(1, 1.0 - 0.61 * gown, 1)
	_petals_out.scale = Vector3(1, 1.0 - 0.61 * gown, 1)
	_bow.rotation = Vector3(0.67 * sink, 0, -0.21 * crack)
	_shoe(Vector3(-0.13 - 0.18 * land, 0.62 * (1.0 - land * land), 0.28 + 0.57 * land),
			-0.87 * (1.0 - ease01(rock * 2.7)), -0.91 + 0.44 * land, 0.49 * wobble, 1.72 * ease01(land * 3.5))


func on_revive() -> void:
	super()
	_recall_pose(0.0)
