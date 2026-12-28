extends "res://entities/models/truss.gd"
## Master Builder, a Flagship skin for Truss: a surveyor with a paper plan, a
## scaffold tower, a castle of lines. The plan is on _claw and the pencil on
## _driver in every form. Pivots of its own, the same in all three forms:
##   _tubes           the quiver of rolled drawings at his right side
##   _scaffold        poles and rolls on his back / the scaffold's lower half /
##                    the brass dividers that carry the castle
##   _scaffold_top    the brass instrument / the scaffold's upper half / nothing.
##                    It rides on _scaffold: position.y -0.36 slides it down into it.
##   _bucket          the hoist's bucket on its rope (form 2), from the wheel
##   _castle          the whole castle (form 3), at the middle of its floor
##   _towers[0..3]    its corner towers: front left, front right, back left,
##                    back right, each at its own foot. scale.y 0 to 1 draws one.
##   _castle_top      the keep in the middle with the flag, at its foot

var _tubes: Node3D
var _scaffold: Node3D
var _scaffold_top: Node3D
var _bucket: Node3D
var _castle: Node3D
var _towers: Array[Node3D] = []
var _castle_top: Node3D


func _build() -> void:
	super()
	_tubes = pivot(Vector3(-0.3, 0.1, -0.33), _hull)
	_tubes.rotation = Vector3(-0.25, 0, 0.4)
	_scaffold = pivot(Vector3.ZERO, _frame)
	_scaffold_top = pivot(Vector3(0, 0.36, -0.035), _scaffold)
	_bucket = pivot(Vector3(0.425, 0.28, -0.015), _scaffold_top)
	_castle = pivot(Vector3(0, 0.2, -0.06), _frame)
	for z in [0.13, -0.13]:
		for x in [0.225, -0.225]:
			_towers.append(pivot(Vector3(x, 0, z), _castle))
	_castle_top = pivot(Vector3(0, 0, -0.01), _castle)
	acts_recall = true
	motion_style({
		"breath_rate": 1.8, "breath": 0.25, "sway": 0.09,
		"fidget": "wobble", "fidget_every": 7.0, "fidget_len": 1.8,
		"bounce": 0.1, "hip_roll": 0.12, "swagger": 0.24, "nod": 0.19, "crouch": 0.1, "tilt": 0.12,
		"atk_lean": 0.2, "atk_twist": 0.3, "atk_recoil": 0.6, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_body.scale = Vector3.ONE
	_driver.scale = Vector3.ONE
	_driver.position.z = 0.1
	_claw.position.z = 0.1
	_lens.rotation.z = 0.0
	if props.has("plan"):
		props["plan"].visible = false
		props["pencil"].visible = false
	if fx != null:
		fx.visible = true
	if dying:
		return
	var free := (1.0 - cast_env()) * (1.0 - windup_blend) * (1.0 - attack_kick)
	var idle := idle_weight() * free
	var walk := move_blend * free
	var scan := sin(time * 1.81)
	var count := gait_wave()
	var late := gait_wave(-0.85)
	var tap := pow(absf(sin(gait_phase - 0.43)), 6.0) * walk
	var t := flourish_t()
	var measure := smoothstep(0.02, 0.48, flourish())
	var write := smoothstep(0.48, 0.63, t) * measure
	var thumb := measure - write
	var plan := Vector3(-0.56, 0.47, 0.12)
	var pen := Vector3(-0.82, -0.26, 0.13)
	var eye := Vector3(0.21, -0.47 + 0.15 * scan, 0)
	if form == 2:
		pen = Vector3(-2.6 + 0.095 * scan, -0.11, 0.22)
		plan = Vector3(0.36, -0.27, -0.28)
		eye = Vector3(-0.28, 0.66, -0.14)
	elif form == 3:
		pen = Vector3(1.95, 0.29, 0.26)
		plan = Vector3(2.02, -0.34, -0.31)
		eye = Vector3(-0.49, -0.54 * scan, 0.07)
	_hull.rotation.y += 0.21 * scan * idle
	_claw.rotation = _claw.rotation.lerp(plan, idle)
	_driver.rotation = _driver.rotation.lerp(pen, idle)
	_lens.rotation = _lens.rotation.lerp(eye, idle)
	# A single lens sights down the carpenter's pencil, then checks the mark.
	_driver.rotation = _driver.rotation.lerp(Vector3(-1.36, -0.71, 0.48), thumb)
	_driver.rotation = _driver.rotation.lerp(Vector3(0.05 * sin(52.0 * t), -1.07 + 0.075 * sin(43.0 * t), 0), write)
	_claw.rotation = _claw.rotation.lerp(Vector3(0.16, 0.9, 0), write)
	_driver.position.z += 0.15 * write
	_claw.position.z += 0.15 * write
	_lens.rotation = _lens.rotation.lerp(Vector3(-0.12, 0.23, 0.17), thumb)
	_lens.rotation = _lens.rotation.lerp(Vector3(0.47, -0.14, 0), write)
	_shade.rotation.x = lerpf(_shade.rotation.x, 0.65, thumb)
	_body.position.y += 0.041 * tap
	_hull.rotation = _hull.rotation.lerp(Vector3(0.13, 0.16 * count, -0.048 * count), walk)
	_driver.rotation = _driver.rotation.lerp(Vector3(-0.29 + 0.48 * count, 0.17, 0), walk)
	_claw.rotation = _claw.rotation.lerp(Vector3(-0.32 - 0.37 * count, 0.13, 0), walk)
	_lens.rotation.x += 0.18 * tap
	_tubes.rotation = Vector3(-0.25 + 0.16 * late, 0, 0.4 + 0.14 * tap + 0.17 * attack_kick)
	_bucket.rotation = Vector3(0.11 * scan + 0.32 * late + 0.36 * cast_env(), 0, 0.14 * sin(time * 1.46))
	_scaffold.rotation = Vector3(0.07 * tap, 0, 0.092 * late)
	_scaffold.scale = Vector3.ONE
	_scaffold_top.position.y = 0.36 + 0.036 * tap
	_scaffold_top.rotation.y = 0.75 * sin(time * 0.54) if form == 1 else 0.0
	_castle.position.y = 0.2 + 0.022 * scan
	_castle.rotation.y = 0.22 * sin(time * 0.73)
	_castle.scale = Vector3.ONE
	var build := fposmod(time, 6.2)
	var lower := 1.0 - smoothstep(5.5, 6.2, build)
	for i in 4:
		_towers[i].scale.y = 0.08 + 0.92 * smoothstep(0.7 * i, 0.7 * i + 0.81, build) * lower
	_castle_top.scale.y = 0.09 + 0.91 * smoothstep(2.95, 4.12, build) * lower


func _pack_frame(fold: float) -> void:
	_scaffold_top.position.y = 0.36 * (1.0 - fold)
	_scaffold_top.rotation.y = 0.0
	_scaffold.rotation = Vector3(-0.69 * fold, 0, 0)
	_scaffold.scale = Vector3.ONE * (1.0 - 0.999 * fold)
	_castle.scale = Vector3.ONE * (1.0 - 0.999 * fold)
	_castle_top.scale.y *= maxf(0.001, 1.0 - 2.0 * fold)
	for i in 4:
		_towers[i].scale.y *= 1.0 - 0.999 * smoothstep(0.09 * i, 0.5 + 0.09 * i, fold)
	_bucket.rotation = Vector3.ZERO


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0 or not props.has("plan"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var cast_out := smoothstep(0.0, 0.13, p)
	var spread := smoothstep(0.09, 0.31, p)
	var board := smoothstep(0.29, 0.43, p)
	var nod := sin(PI * smoothstep(0.46, 0.57, p))
	var cross := smoothstep(0.53, 0.67, p)
	var wrap := smoothstep(0.65, 1.0, p)
	var press := smoothstep(0.04, 0.78, wrap)
	var seal := smoothstep(0.73, 1.0, wrap)
	var stand := 1.0 - smoothstep(0.83, 1.5, recall_left)
	var rise := 1.0 - smoothstep(0.0, 0.9, recall_left)
	var plan: Node3D = props["plan"]
	var sheet: Node3D = props["plan/sheet"]
	plan.visible = cast_out > 0.0
	plan.scale = Vector3.ONE * maxf(0.001, cast_out * w)
	plan.rotation = Vector3(-PI * 0.5 * stand, TAU * 0.5 * rise, 0)
	plan.position = Vector3(0, 0.68 * sin(PI * 0.5 * stand) + 0.95 * rise, 0.49 * (1.0 - board))
	var half := (0.06 + 0.84 * spread) * (1.0 - wrap)
	sheet.scale.x = maxf(0.001, half / 0.9)
	sheet.visible = seal < 1.0
	for i in 2:
		var roll: Node3D = props["plan/roll_l" if i == 0 else "plan/roll_r"]
		var side := 1.0 if i == 0 else -1.0
		roll.position = Vector3(side * half, 0.05 + 0.057 * wrap, 0)
		roll.rotation.z = -side * half * 17.0
		var width := 1.0 + 1.13 * wrap
		roll.scale = Vector3(width, width, 1.0)
		roll.visible = i == 0 or seal < 1.0
	var inspect := cast_out - cross
	var height := HOVER + 0.125 * sin(PI * board) - 0.14 * inspect - 0.085 * nod
	_body.position = _body.position.lerp(Vector3(0, lerpf(height, 0.042, press), -0.42 * (cast_out - board)), w)
	_hull.rotation = _hull.rotation.lerp(Vector3(0.32 * inspect + 0.22 * nod, 0.23 * sin(17.0 * p) * inspect, 0), w)
	_lens.rotation = _lens.rotation.lerp(Vector3(0.41 * inspect + 0.33 * nod, -0.46 * sin(17.0 * p) * inspect, 0), w)
	_driver.rotation = _driver.rotation.lerp(Vector3(-0.94 + 1.32 * inspect + 0.86 * cross, -1.13 * cross, -0.28 * cross), w)
	_claw.rotation = _claw.rotation.lerp(Vector3(-0.62 + 1.31 * inspect + 0.94 * cross, 1.08 * cross, 0.27 * cross), w)
	_driver.position.z += 0.18 * cross * w
	_claw.position.z += 0.18 * cross * w
	if wrap > 0.0:
		_pack_frame(press * w)
	var flat := Vector3(1.0 - wrap, 1.0 - 0.96 * press, 1.0 - 0.16 * press)
	_body.scale = Vector3.ONE.lerp((flat * (1.0 - seal)).max(Vector3.ONE * 0.001), w)
	if fx != null:
		fx.visible = press * w < 0.76


func _death_extra(d: float) -> void:
	super(d)
	var stow := smoothstep(0.0, 0.26, d)
	var drop := smoothstep(0.19, 0.41, d)
	var buckle := smoothstep(0.33, 0.53, d)
	var fall := smoothstep(0.49, 0.73, d)
	var flat := smoothstep(0.61, 0.78, d)
	var release := smoothstep(0.66, 0.76, d)
	_pack_frame(stow)
	if form <= 2:
		# The original hoist and scaffold share a parent.
		_hook.position = _scaffold.transform * Vector3(0, 0.665, -0.17)
		_hook.scale = _scaffold.scale
	_castle.rotation = Vector3.ZERO
	_castle.position.y = 0.2
	_tubes.rotation = Vector3(-0.25 - 0.43 * drop, 0, 0.4)
	_frame.rotation = Vector3.ZERO
	_body.position = Vector3(0, HOVER - 0.29 * buckle - 0.36 * flat, -0.19 * fall)
	_body.scale = Vector3(1, 1.0 - 0.85 * flat, 1)
	_hull.rotation = Vector3(0.17 * buckle - 1.74 * fall, 0, 0)
	_lens.rotation = Vector3(0.45 * drop, 0, 0)
	_driver.rotation = Vector3(1.03 * drop, 0.26 * fall, 0.2 * drop)
	_claw.rotation = Vector3(1.09 * drop, -0.37 * fall, -0.12 * drop)
	_driver.scale = Vector3.ONE * (1.0 - 0.999 * release)
	if fx != null:
		fx.visible = flat < 0.71
	if not props.has("pencil"):
		return
	var pencil: Node3D = props["pencil"]
	var roll := 1.0 - pow(1.0 - smoothstep(0.72, 0.995, d), 1.6)
	var grip := _body.transform * _hull.transform * _driver.position
	var angle := 15.0 * roll
	pencil.visible = release > 0.0
	pencil.scale = Vector3.ONE * maxf(0.001, release * 1.44)
	pencil.rotation = Vector3(angle, 0.19, 0)
	# Its pivot lies on the floor. Roll about the graphite axis instead.
	var point := Vector3(0.54 + 0.14 * roll, 0.033, 0.12 + 0.475 * roll)
	pencil.position = grip.lerp(point, release) - pencil.basis * Vector3(0, 0.022, 0)


func on_revive() -> void:
	_hook.position = Vector3(0, 0.665, -0.17)
	_hook.scale = Vector3.ONE
	super()
	_body.scale = Vector3.ONE
	_driver.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
