extends "res://entities/models/cordon.gd"
## Unbroken Line (Flagship), a skin for Cordon: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## ghosts are see-through and grow out of nothing, so scaling a pivot down to
## 0.001 puts them away.

var _wall_l: Node3D  ## Form 2 on: the ghost shields at the left, standing in line with the real one. Slide on x to open or lock the wall.
var _wall_r: Node3D  ## The same at the right.
var _wall_l2: Node3D  ## Form 3: the outer ghost shield of each side (a child of _wall_l, _wall_r).
var _wall_r2: Node3D
var _giant: Node3D  ## Form 3: the giant knight's bust of light behind them, at its breastbone.
var _giant_head: Node3D  ## Form 3: its helmet. Turn y to look, x to nod.
var _tabard: Node3D  ## All forms: the cloth that hangs in front of the hips.
var _cloak: Node3D  ## Form 2 on: the cloak. Turn x to blow it back (positive swings it out).
var _plume: Node3D  ## Form 3: the plume on the helmet.
var _sword: Node3D  ## All forms: the sheathed sword on the left hip, at the mouth of the sheath.

var _spirit_mat: ShaderMaterial  ## What the ghosts are made of: `power` for how bright, `solid` for how much there is of them.


func _build() -> void:
	super()
	_spirit_mat = ShaderMaterial.new()
	_spirit_mat.shader = preload("res://visuals/skins/spirit_light.gdshader")
	_spirit_mat.set_shader_parameter("body", Color("A3AEC2"))
	_spirit_mat.set_shader_parameter("edge", Color("FFFFFF"))
	_wall_l = pivot(Vector3(0.5, 1.0, 0.24))
	_wall_r = pivot(Vector3(-0.42, 1.0, 0.24))
	_wall_l2 = pivot(Vector3(0.2, 0, -0.18), _wall_l)
	_wall_r2 = pivot(Vector3(-0.24, 0, -0.18), _wall_r)
	_giant = pivot(Vector3(0, 0.70, -0.44), torso)
	_giant_head = pivot(Vector3(0, 0.46, 0.0), _giant)
	_tabard = pivot(Vector3(0, 0.1, 0.17), hips)
	_cloak = pivot(Vector3(0, 0.62, -0.2), torso)
	_plume = pivot(Vector3(0, 0.2, -0.02), head)
	_sword = pivot(Vector3(0.2, 0.06, 0.04), hips)
	acts_recall = true
	motion_style({
		"breath_rate": 1.62, "breath": 0.75, "sway_rate": 0.61, "sway": 0.23,
		"fidget": "settle", "fidget_every": 6.1, "fidget_len": 1.83,
		"bounce": 0.31, "swagger": 0.24, "nod": -0.66, "crouch": 0.08,
		"atk_lean": 0.6, "atk_twist": -0.2, "atk_follow": 3.0,
		"cast_snap": 2.85, "cast_accent": "brace", "cast_amp": 0.45,
	})


func _knocks(u: float) -> float:
	return sin(PI * ease01((u - 0.07) / 0.24)) + sin(PI * ease01((u - 0.35) / 0.24))


func _spirits(size: float, power: float) -> void:
	_wall_l.scale = Vector3.ONE * maxf(0.001, size)
	_wall_r.scale = _wall_l.scale
	_giant.scale = _wall_l.scale
	_spirit_mat.set_shader_parameter("solid", size)
	_spirit_mat.set_shader_parameter("power", power)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var free := 1.0 - maxf(cast_env(), ease01(2.6 * maxf(attack_kick, windup_blend)))
	var still := idle_weight() * free * (1.0 - recall_w)
	var breath := sin(time * 1.62)
	var u := flourish_t()
	var knock := _knocks(u) * still
	var answer := _knocks(u - 0.27) * still
	var load := sin(PI * ease01(u / 0.67)) * still
	var march := gait_wave(0.0)
	var lag := gait_wave(-1.39)
	var stamp := pow(maxf(0, sin(gait_phase - 0.8)), 4.0) * move_blend
	var strike := cast_env() + sin(PI * attack_kick)
	torso.rotation = torso.rotation.lerp(Vector3(0.14 + 0.12 * stamp, 0.29 - 0.18 * march + 0.35 * knock, 0.08 * march), free)
	head.rotation = head.rotation.lerp(Vector3(0.06 - 0.21 * answer, -0.31 + 0.36 * breath * still, -0.08 * march), free)
	_arm(arm_r, Vector3(-0.45 + 0.42 * march - 0.54 * load - 0.33 * knock, 0.1, -0.19 - 0.58 * load + 0.92 * knock), free)
	arm_r.scale = Vector3(1, 1.0 - 0.38 * knock, 1)
	_shield.position = _shield.position.lerp(Vector3(0.058 + 0.034 * march, 1.04 + 0.032 * breath - 0.10 * stamp,
			0.47 + 0.096 * knock), free)
	_shield.rotation = _shield.rotation.lerp(Vector3(0.054 * march - 0.11 * knock, -0.05, 0.06 * stamp), free)
	var open := ease01(1.8 * sin(2.36 * time) - 0.36) * still if form == 2 else 0.0
	for side: float in [1.0, -1.0]:
		var wall := _wall_l if side > 0 else _wall_r
		var outer := _wall_l2 if side > 0 else _wall_r2
		wall.position = Vector3(0.056 + side * (0.55 + 0.19 * open + 0.07 * strike),
				1.0 + 0.09 * side * lag + 0.13 * answer, 0.33 - 0.17 * open + 0.1 * answer + 0.064 * lag)
		wall.rotation = Vector3(-0.19 * answer, side * (0.23 + 0.34 * open), 0.082 * lag)
		outer.position = Vector3(0.39 * side, 0.05 * march, -0.15 - 0.13 * strike)
	_giant.position = Vector3(0.043 * lag, 0.74 + 0.082 * breath + 0.087 * answer, -0.46)
	_giant.rotation = Vector3(-0.16 - 0.08 * breath, -0.27 + 0.16 * lag, -0.061 * march)
	_giant_head.rotation = Vector3(0.22 * answer + 0.08 * breath, 0.42 * head.rotation.y, 0)
	_spirits(1.0, 1.0 + 1.24 * answer + 0.18 * breath + strike)
	_tabard.rotation = Vector3(-0.12 - 0.31 * absf(march), 0, 0.12 * lag)
	_cloak.rotation = Vector3(0.1 + 0.25 * move_blend + 0.31 * strike, 0.24 * knock, 0.12 * lag)
	_plume.rotation = Vector3(0.18 * lag + 0.31 * strike, 0, 0.17 * answer)
	_sword.rotation = Vector3(0.28 * lag + 0.11 * strike, 0, 0.13 + 0.04 * march)


# Each bearer is one rigid mesh. Raise the shield and its markings
# together for the salute, and leave only the shield for the roof.
func _rank(side: float, roof: bool, salute: float) -> Node3D:
	var soldier: Node3D = props["line/l" if side > 0 else "line/r"]
	soldier.get_child(0).visible = not roof
	for i in range(1, soldier.get_child_count()):
		var part_node: Node3D = soldier.get_child(i)
		var y := 0.66 if i == 1 else (0.75 if i < 4 else 1.0)
		part_node.position.y = y + 0.33 * salute
	return soldier


func _recall_pose(w: float) -> void:
	var line: Node3D = props.get("line")
	if line == null:
		return
	line.visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var hear := ease01(t / 0.38) - ease01((t - 0.7) / 0.66)
	var tall := ease01((t - 0.36) / 0.77)
	var ground := ease01((t - 0.89) / 0.47)
	var join := ease01((t - 1.19) / 0.94)
	var turn := ease01((1.5 - recall_left) / 0.57)
	var salute := ease01((t - 1.8) / 1.83) * (1.0 - turn)
	var lift := ease01((1.23 - recall_left) / 1.19)
	var pace := sin(12.0 * (1.5 - recall_left)) * turn
	var rise := 0.78 * lift + 0.068 * absf(pace)
	var face := 1.53 * turn
	var yaw := Basis(Vector3.UP, face)
	hips.position = hips.position.lerp(Vector3(0, hip_height + rise, 0), w)
	hips.rotation.y = lerpf(hips.rotation.y, face, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.15 - 0.21 * tall + 0.09 * turn, 0.46 * hear, 0.039 * pace), w)
	head.rotation = head.rotation.lerp(Vector3(-0.23 * hear - 0.12 * salute, 0.92 * hear, 0.17 * hear), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.52 * pace, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.52 * pace, w)
	_arm(arm_r, Vector3(-0.21 - 2.02 * salute + 0.49 * pace, 0.13 * salute, -0.16 + 0.76 * salute), w)
	arm_r.scale.y = lerpf(arm_r.scale.y, 1.0 - 0.41 * salute, w)
	_shield.position = _shield.position.lerp(yaw * Vector3(0.09 + 0.29 * tall,
			1.04 - 0.24 * ground + 0.22 * turn + rise, 0.39), w)
	_shield.rotation = _shield.rotation.lerp(Vector3(0, face, 0), w)
	_spirits(1.0 - w * join, 1.0)
	line.visible = join * w > 0.003
	for side: float in [1.0, -1.0]:
		var soldier := _rank(side, false, salute)
		soldier.position = Vector3(side * (0.91 + 0.18 * (1.0 - join)), rise + 0.049 * side * pace, -0.17 - 0.19 * turn)
		soldier.rotation = Vector3(-0.08 * salute + 0.084 * side * pace, face, 0)
		soldier.scale = Vector3.ONE * maxf(0.003, w * join)


func _death_extra(d: float) -> void:
	# Keep the shield in model space throughout. The base fall releases
	# the grip, so solve the left arm again after both knees settle.
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	var one := ease01(d / 0.24)
	var both := ease01((d - 0.24) / 0.24)
	var lean_in := ease01((d - 0.44) / 0.24)
	var guard := ease01((d - 0.49) / 0.23)
	var roof := ease01((d - 0.66) / 0.32)
	hips.position = Vector3(-0.12 * (one - both), hip_height - 0.29 * one - 0.35 * both, -0.26 * both)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.14 + 0.26 * lean_in, 0.27 - 0.56 * lean_in, -0.19 * (one - both))
	head.rotation = Vector3(0.44 * both, -0.61 * lean_in, 0.24 * lean_in)
	arm_r.scale = Vector3.ONE
	arm_r.rotation = Vector3(-0.38 - 0.58 * both, 0.24, -0.21 + 0.53 * lean_in)
	leg_l.rotation = Vector3(1.26 * one, 0, 0.18 * one)
	leg_r.rotation = Vector3(-0.84 * (one - both) + 1.24 * both, 0, -0.18 * both)
	_shield.position = Vector3(0.058, 1.04 - 0.24 * one, 0.47 - 0.02 * both)
	_shield.rotation = Vector3.ZERO
	_hold()
	_spirits(1.0 - both, 1.0)
	_cloak.rotation = Vector3(-0.31 * lean_in, 0, 0)
	_tabard.rotation = Vector3(-0.94 * both, 0, 0)
	_sword.rotation = Vector3(1.17 * both, 0, 0.2)
	_plume.rotation = Vector3(0.35 * both, 0, 0)
	var line: Node3D = props.get("line")
	if line == null:
		return
	line.visible = guard > 0.002
	for side: float in [1.0, -1.0]:
		var soldier := _rank(side, true, 0.0)
		soldier.basis = Basis(Vector3.BACK, -side * 0.31 * roof) * Basis(Vector3.RIGHT, -1.57 * roof).scaled(Vector3.ONE * maxf(0.002, guard))
		soldier.position = Vector3(side * (0.85 - 0.59 * roof), 0.99 + 0.52 * roof, -0.048) - soldier.basis * Vector3(0, 0.66, 0.26)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
	_spirits(1.0, 1.0)
	arm_r.scale = Vector3.ONE
	if props.has("line"):
		for side: float in [1.0, -1.0]:
			_rank(side, false, 0.0)
