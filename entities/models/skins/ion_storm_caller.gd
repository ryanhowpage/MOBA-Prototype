extends "res://entities/models/ion.gd"
## Ion in Storm Caller: a kite flyer, then a coat full of weather, then a cloud
## giant behind them. New joints for the animation (all of them are there in
## every form; "empty" means nothing hangs on it):
##   _coat_l, _coat_r          the coat's skirt, their left and right half, from the
##                             waist; _coat_l_low and _coat_r_low from the knee.
##   _kite                     the kite on their back; _tail[0..2] its tail, three
##                             joints from the root to the tip.
##   _key                      the key on its cord at the chest (it swings).
##   _reel                     the string reel at the right hip.
##   _rods                     the lightning rods round the hood (form 3; empty before).
##   _storm[0..5]              the storm clouds in the coat's hem, three on each
##                             lower half, front to back (form 2; hidden in 1 and 3).
##   _storm[6..7]              one more over each shoulder (forms 2 and 3).
##   _giant                    the giant's face behind them (form 3).
##   _giant_l, _giant_r        his two open hands (form 3): move them freely, the
##                             lightning between them follows.
## Clouds, face and hands are cards drawn by a shader; they turn to the camera by
## themselves, so only their place and scale matter.

const CLOUD := preload("res://visuals/skins/cloud.gdshader")
const SMALL := preload("res://visuals/skins/clouds/small.png")
const FACE := preload("res://visuals/skins/clouds/giant_face.png")
const HAND := preload("res://visuals/skins/clouds/giant_hand.png")

var _coat_l: Node3D
var _coat_r: Node3D
var _coat_l_low: Node3D
var _coat_r_low: Node3D
var _kite: Node3D
var _tail: Array[Node3D] = []
var _key: Node3D
var _reel: Node3D
var _rods: Node3D
var _storm: Array[Node3D] = []
var _giant: Node3D
var _giant_l: Node3D
var _giant_r: Node3D
var _storm_mats: Array[ShaderMaterial] = []
var _face_mat: ShaderMaterial


func _build() -> void:
	super()
	_coat_l = pivot(Vector3(0.06, 0.12, 0), hips)
	_coat_r = pivot(Vector3(-0.06, 0.12, 0), hips)
	_coat_l_low = pivot(Vector3(0.10, -0.40, -0.02), _coat_l)
	_coat_r_low = pivot(Vector3(-0.10, -0.40, -0.02), _coat_r)
	_kite = pivot(Vector3(0, 0.50, -0.24), torso)
	_tail.append(pivot(Vector3(0, -0.36, -0.03), _kite))
	_tail.append(pivot(Vector3(0.03, -0.20, -0.04), _tail[0]))
	_tail.append(pivot(Vector3(-0.03, -0.20, -0.02), _tail[1]))
	_key = pivot(Vector3(0, 0.50, 0.20), torso)
	_reel = pivot(Vector3(-0.23, 0.08, 0.04), hips)
	_rods = pivot(Vector3(0, 0.14, -0.05), head)
	for i in 8:
		var c: Node3D
		if i < 6:
			var s := 1.0 if i < 3 else -1.0
			var a: float = [0.6, 1.5, 2.5][i % 3]
			c = pivot(Vector3((0.36 * sin(a) - 0.16) * s, -0.19, 0.34 * cos(a) + 0.02), _coat_l_low if i < 3 else _coat_r_low)
		else:
			c = pivot(Vector3(0.27 if i == 6 else -0.27, 0.72, -0.10), torso)
		var mat := _cloud(SMALL, 0.48 if i < 6 else 0.36, c)
		mat.set_shader_parameter("tile", Vector4((i * 3 % 4) * 0.25, 0, 0.25, 1))
		mat.set_shader_parameter("seed", i * 2.11)
		mat.set_shader_parameter("flip", 1.0 if i % 2 else -1.0)
		_storm_mats.append(mat)
		_storm.append(c)
	_giant = pivot(Vector3(0, 1.24, 0.0), torso)
	_face_mat = _cloud(FACE, 1.5, _giant)
	_face_mat.set_shader_parameter("back", 0.42)
	_face_mat.set_shader_parameter("eyes", 1.0)
	_face_mat.set_shader_parameter("solid", 0.86)
	_giant_l = pivot(Vector3(0.72, 0.50, -0.05), torso)
	_giant_r = pivot(Vector3(-0.72, 0.50, -0.05), torso)
	for h in [_giant_l, _giant_r]:
		var mat := _cloud(HAND, 0.62, h)
		mat.set_shader_parameter("flip", -1.0 if h == _giant_l else 1.0)
		mat.set_shader_parameter("solid", 0.9)
		mat.set_shader_parameter("seed", 5.0 if h == _giant_l else 9.0)
	for n in [_giant, _giant_l, _giant_r]:
		var mat: ShaderMaterial = (n.get_child(0) as MeshInstance3D).material_override
		mat.set_shader_parameter("lit", Color("DCD4FA"))
		mat.set_shader_parameter("shade", Color("3B3180"))
		mat.set_shader_parameter("inner", Color("D9C8FF"))
		mat.set_shader_parameter("storm", 0.6)
		mat.set_shader_parameter("relief", 1.7)
	_on_form()
	acts_recall = true
	stride = 0.57
	foot_lift = 0.14


## A cloud card of `size` meters on `at`.
func _cloud(shape: Texture2D, size: float, at: Node3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CLOUD
	mat.set_shader_parameter("shape", shape)
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mi := part(quad, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat


func _on_form() -> void:
	for i in 8:
		_storm[i].visible = form == 2 or (form == 3 and i >= 6)
		_storm_mats[i].set_shader_parameter("lit", Color("8F96B4" if form == 2 else "DDD6F6"))
		_storm_mats[i].set_shader_parameter("shade", Color("2A2D48" if form == 2 else "554C8C"))
		_storm_mats[i].set_shader_parameter("inner", Color("D2BEFF"))
		_storm_mats[i].set_shader_parameter("storm", 0.8)
	for n in [_giant, _giant_l, _giant_r]:
		n.visible = form == 3


func _clear_storm() -> void:
	hips.scale = Vector3.ONE
	_kite.scale = Vector3.ONE
	_key.scale = Vector3.ONE
	_key.position = Vector3(0, 0.50, 0.20)
	_rods.scale = Vector3.ONE
	for node in [_giant, _giant_l, _giant_r]:
		node.scale = Vector3.ONE
	for cloud in _storm:
		cloud.scale = Vector3.ONE
	for name_ in ["kite", "key"]:
		var item: Node3D = props[name_]
		item.visible = false
		item.transform = Transform3D.IDENTITY
	var charm: Node3D = props["kite/key"]
	charm.position = Vector3(0, 1.546, 0.011)
	charm.scale = Vector3.ONE
	charm.rotation = Vector3.ZERO
	props["kite/sail"].scale = Vector3.ONE
	props["kite/sail"].rotation = Vector3(deg_to_rad(38.0), 0, 0)
	_arc.visible = true
	if fx != null:
		fx.visible = true


func _echo() -> void:
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var palm := _giant_l if i == 0 else _giant_r
		var hand: Vector3 = arm_l.transform * hand_l.position if i == 0 else arm_r.transform * hand_r.position
		palm.position = Vector3(0.54 * side + 0.61 * hand.x, 0.34 + 0.84 * hand.y, -0.19 + 0.28 * hand.z)


func _pose(delta: float) -> void:
	if time > 0.0:
		_clear_storm()
	super(delta)
	var run := move_blend
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var top: Node3D = [_coat_l, _coat_r][i]
		var low: Node3D = [_coat_l_low, _coat_r_low][i]
		var beat := 0.05 * sin(gait_phase - 0.5 + i * PI) * run
		top.rotation = Vector3(0.10 * run + beat, 0, 0.03 * run * s + 0.012 * sin(time * 1.5 + i))
		low.rotation = Vector3(0.20 * run + 1.4 * beat, 0, 0.015 * sin(time * 1.5 - 0.9 + i))
	for i in 3:
		_tail[i].rotation = Vector3(0.25 * run, 0, (0.10 + 0.10 * run) * sin(time * (2.0 + 2.5 * run) - 0.9 * i))
	_key.rotation = Vector3(-torso.rotation.x, 0, 0.10 * sin(time * 1.9))
	_giant.position.x = 0.0
	_giant.position.y = 1.24 + 0.03 * sin(time * 0.9)
	_giant_l.position.y = 0.50 + 0.04 * sin(time * 1.1 + 0.6)
	_giant_r.position.y = 0.50 + 0.04 * sin(time * 1.1 + 2.4)
	if time <= 0.0:
		return
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(cast, maxf(windup_blend, attack_kick)))
	var ft := motion.fidget_t(time)
	var dare := minf(1.0, 3.1 * flourish()) * free
	var touch := (1.0 - smoothstep(0.27, 0.35, ft) + smoothstep(0.67, 0.89, ft)) * dare
	var zap := sin(PI * smoothstep(0.27, 0.43, ft)) * dare
	var shake := sin(PI * smoothstep(0.37, 0.76, ft)) * dare
	var gust := pow(maxf(0.0, gait_wave(-0.48)), 3.0)
	var side := gait_wave(-0.35)
	var wind := sin(time * 2.1)
	var swell := 0.21 + 0.14 * wind if form == 2 else 0.06
	var lean_in := lerpf(-0.31 if form == 1 else -0.09, 0.23, run) + 0.22 * gust + 0.19 * touch - 0.32 * zap
	torso.rotation = torso.rotation.lerp(Vector3(lean_in, -0.17 + 0.16 * side, -0.12 + 0.12 * wind), free)
	head.rotation = head.rotation.lerp(Vector3(-0.21 + 0.69 * dare - 0.73 * zap, 0.21 - 0.43 * shake, 0.19 * shake), free)
	hips.position.y += 0.092 * zap - 0.043 * gust * free
	_arm(arm_l, Vector3(-1.42 - 0.13 * wind - 0.45 * gust, 0, 0.42 + 0.61 * zap), free)
	_arm(arm_r, Vector3(-0.65 + 0.23 * side - 1.24 * zap - 0.32 * shake, 0, -0.19 - 0.78 * zap - 0.65 * shake + 0.41 * shake * sin(78.0 * ft)), free)
	var grip := Vector3(-0.05, 0.38, 0.45)
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion(Vector3.DOWN, (grip - arm_r.position).normalized()), free * (1.0 - zap) * (1.0 - shake)).normalized()
	arm_l.quaternion = arm_l.quaternion.slerp(Quaternion(Vector3.DOWN, (grip - arm_l.position).normalized()), touch).normalized()
	_key.position = _key.position.lerp(arm_r.transform * hand_r.position + Vector3.UP * 0.041, free * (1.0 - zap) * (1.0 - shake))
	_key.rotation.z += 0.62 * zap
	_kite.rotation = Vector3(0.24 * run + 0.13 * wind, -0.17 * side, 0.23 * gait_wave(-1.17) + 0.19 * wind)
	_reel.rotation.x = 0.43 * wind + 0.29 * side
	_rods.scale = Vector3.ONE * (1.0 + 0.32 * zap)
	for i in 2:
		var top := _coat_l if i == 0 else _coat_r
		var low := _coat_l_low if i == 0 else _coat_r_low
		var q := 1.0 if i == 0 else -1.0
		top.rotation += Vector3(0.21 * run + 0.14 * gust, 0, q * (swell + 0.21 * zap))
		low.rotation += Vector3(0.31 * run + 0.16 * gait_wave(-1.33), 0, 0.15 * q * wind)
	_echo()


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var release := smoothstep(0.0, 1.43, t)
	var tug := sin(PI * smoothstep(0.45, 1.12, t))
	var turn := smoothstep(1.09, 3.09, t)
	var hang := smoothstep(2.66, 3.48, t)
	var peek := smoothstep(3.46, 4.24, t)
	var tight := smoothstep(1.95, 1.52, left)
	var pull := smoothstep(1.5, 1.13, left)
	var air := smoothstep(1.29, 0.0, left)
	var away := smoothstep(0.57, 0.02, left)
	var size := 1.0 - 0.999 * away
	var run := sin(15.5 * (1.5 - left)) * pull
	var height := 2.32 * air * air
	hips.position = hips.position.lerp(Vector3(0.12 * pull, height + hip_height * size + 0.081 * tug, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.19 - 0.18 * tug + 0.21 * pull, 0.12 * sin(turn * TAU), 0.19 * pull), w)
	head.rotation = head.rotation.lerp(Vector3(-0.31 - 0.21 * peek, 0.36 * sin(turn * TAU), -0.16 * peek), w)
	_arm(arm_l, Vector3(-0.95 - 0.57 * release - 0.28 * tug - 1.24 * pull, 0, 0.31 - 0.26 * hang), w)
	_arm(arm_r, Vector3(-0.63 - 1.06 * hang - 0.58 * peek + 1.51 * pull, 0, 0.53 * hang - 0.91 * pull), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.26 * tug + 0.83 * run, 0, 0.13), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.28 * tug - 0.83 * run, 0, -0.14), w)
	_kite.scale = Vector3.ONE * (1.0 - 0.999 * release * w)
	_key.scale = Vector3.ONE * (1.0 - 0.999 * hang * w)
	_key.position = _key.position.lerp(arm_r.transform * hand_r.position, w)
	_echo()
	hips.scale = Vector3.ONE.lerp(Vector3.ONE * size, w)
	var kite: Node3D = props["kite"]
	var sail: Node3D = props["kite/sail"]
	var charm: Node3D = props["kite/key"]
	var low := Vector3(0, 1.0, 0.2)
	var line := Vector3(0, 1.3, -0.45)
	var hand := hips.transform * torso.transform * arm_l.transform * hand_l.position
	var swirl := 1.0 - tight
	var angle := TAU * turn + 0.19 * sin(t * 2.73)
	var path := Vector3(0.68 * cos(angle) * swirl, 0.8 + 0.41 * release, 0.61 * sin(angle) * swirl)
	var length := maxf(0.001, release * w * size * (0.81 + 0.09 * tug + 0.16 * tight))
	kite.visible = length > 0.002
	kite.basis = Basis(Quaternion(line.normalized(), path.normalized())).scaled(Vector3.ONE * length)
	kite.position = hand - kite.basis * low
	# Bank the sail independently of the string so the diamond stays legible.
	var bank := Vector3(-0.47 + 0.19 * sin(t * 3.7) * swirl, 0.24 * sin(angle), 0.37 * cos(angle) * swirl)
	sail.basis = kite.basis.orthonormalized().inverse() * Basis.from_euler(bank).scaled(Vector3.ONE * 1.23)
	_giant.position.x = -0.49 * release * w * cos(angle) * swirl
	charm.position = low + line * (0.065 + 0.32 * peek + 0.13 * tight)
	charm.scale = Vector3.ONE * maxf(0.001, 1.44 * hang)
	charm.rotation.z = 0.63 * sin(t * 5.3) * swirl
	_arc.visible = w < 0.5
	if fx != null:
		fx.visible = size > 0.25


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	var stiff := smoothstep(0.0, 0.087, d) * (1.0 - smoothstep(0.25, 0.39, d))
	var fall := smoothstep(0.27, 0.66, d)
	var bump := sin(PI * smoothstep(0.62, 0.76, d))
	var fade := smoothstep(0.23, 0.54, d)
	hips.position = Vector3(0, hip_height * (1.0 - fall) + 0.18 * fall + 0.095 * stiff + 0.053 * bump, 0.025 * fall)
	hips.rotation = Vector3(-1.53 * fall + 0.11 * bump, 0, 0)
	torso.rotation = Vector3(-0.15 * stiff, 0, 0)
	head.rotation = Vector3(-0.26 * stiff + 0.16 * fall, 0.23 * fall, 0)
	arm_l.rotation = Vector3(-0.42 * fall, 0, 0.28 + 1.19 * stiff + 0.62 * fall)
	arm_r.rotation = Vector3(-0.25 * fall, 0, -0.26 - 1.21 * stiff - 0.21 * fall)
	leg_l.rotation = Vector3(0.08 * bump, 0, 0.19)
	leg_r.rotation = Vector3(-0.11 * bump, 0, -0.12)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	_kite.rotation = Vector3(-0.34 * stiff, 0, 0.13 * fall)
	_kite.scale = Vector3.ONE * (1.0 - 0.97 * fall)
	_key.position = Vector3(-0.13, 0.43, 0.4)
	_key.rotation = Vector3.ZERO
	_key.scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.11, 0.23, d))
	_rods.scale = Vector3.ONE * (1.0 + 0.43 * stiff)
	_reel.rotation.x = 0.49 * fall
	for i in 3:
		_tail[i].rotation = Vector3(0.48 * stiff, 0, 0.18 * stiff)
	for i in 2:
		var q := 1.0 if i == 0 else -1.0
		var top := _coat_l if i == 0 else _coat_r
		var low := _coat_l_low if i == 0 else _coat_r_low
		top.rotation = Vector3(0, 0, q * (0.47 * stiff + 0.16 * fall))
		low.rotation = Vector3(0, 0, q * 0.42 * stiff)
	_echo()
	for node in [_giant, _giant_l, _giant_r]:
		node.scale = Vector3.ONE * (1.0 + 0.19 * stiff - 0.999 * fade)
	for cloud in _storm:
		cloud.scale = Vector3.ONE * (1.0 + 0.32 * stiff - 0.999 * fade)
	if fx != null:
		fx.visible = fade < 0.96
	var key: Node3D = props["key"]
	var toss := clampf((d - 0.15) / 0.63, 0.0, 1.0)
	var bounce := sin(PI * smoothstep(0.78, 0.94, d))
	key.visible = d > 0.12
	key.scale = Vector3.ONE * maxf(0.001, 1.93 * smoothstep(0.12, 0.23, d))
	key.position = Vector3(-0.13 + 1.09 * toss + 0.13 * bounce, 0.038 + 1.31 * (1.0 - toss) + 3.94 * toss * (1.0 - toss) + 0.21 * bounce, 0.4 + 0.09 * toss)
	key.rotation = Vector3(PI * 0.5 * toss, 0.46 * toss, TAU * 1.5 * toss + 0.67 * bounce)


func on_revive() -> void:
	super()
	_clear_storm()
