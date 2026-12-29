extends "res://entities/models/vigil.gd"
## Oathkeeper (Flagship), a skin for Vigil: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _sword: Node3D  ## All forms: the sword, in the right fist. It leans 35 degrees forward of the arm; its point is 1.2 m down -Y before that.
var _cape: Node3D  ## All forms: the squire's short cape, the knight's long one. Turn x to blow it back (positive swings it out).
var _wing_l: Node3D  ## Form 3: the wings, at the shoulder blades. rotation.y opens the left one with a positive turn, the right one with a negative.
var _wing_r: Node3D
var _wing_tip_l: Node3D  ## Form 3: the outer half of each wing, at its wrist. rotation.z spreads the long feathers.
var _wing_tip_r: Node3D
var _halo: Node3D  ## Form 3: the ring of writing behind her helmet. Turns on rotation.z.
var _tabard: Node3D  ## All forms: the cloth in front of the hips.

var _lines_a: Node3D  ## Form 2 on: loose lines of the oath round her waist. They turn on rotation.y.
var _lines_b: Node3D  ## Form 2 on: a second pair round her hips, turning the other way.
var _spirit_mat: ShaderMaterial  ## The light in the feathers and the blade: `power` for how bright, `solid` for how much there is.


func _build() -> void:
	super()
	_spirit_mat = ShaderMaterial.new()
	_spirit_mat.shader = preload("res://visuals/skins/spirit_light.gdshader")
	_spirit_mat.set_shader_parameter("body", Color("FFC24A"))
	_spirit_mat.set_shader_parameter("edge", Color("FFF4CC"))
	_spirit_mat.set_shader_parameter("inside", 0.45)
	_lines_a = pivot(Vector3(0, 0.30, 0), torso)
	_lines_b = pivot(Vector3(0, 0.02, 0), torso)
	_sword = pivot(Vector3(0, -0.02, 0), hand_r)
	_cape = pivot(Vector3(0, 0.66, -0.2), torso)
	_wing_l = pivot(Vector3(0.12, 0.56, -0.2), torso)
	_wing_r = pivot(Vector3(-0.12, 0.56, -0.2), torso)
	_wing_tip_l = pivot(Vector3(0.3, 0.36, -0.1), _wing_l)
	_wing_tip_r = pivot(Vector3(-0.3, 0.36, -0.1), _wing_r)
	_halo = pivot(Vector3(0, 0.06, -0.24), head)
	_tabard = pivot(Vector3(0, 0.08, 0.2), hips)
	acts_recall = true
	death_style = "kneel"
	foot_lift = 0.1
	stride = 0.47
	lean = 0.06


func _length_of_blade() -> float:
	return 1.04 if form == 1 else (1.14 if form == 2 else 1.2)


# The blade is built pointing 35 degrees forward of the hand.
func _blade(angle: float, roll: float, w: float) -> void:
	var fist := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var aim := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, angle + deg_to_rad(35.0))
	var local := fist.orthonormalized().transposed() * aim
	_sword.quaternion = _sword.quaternion.slerp(local.get_rotation_quaternion(), w)


var _carry_weight := 0.0


func _pose(delta: float) -> void:
	_shield.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(maxf(cast, maxf(attack_kick, windup_blend)) * 3.0)
	var still := idle_weight() * free
	_carry_weight = move_toward(_carry_weight, move_blend, delta * 7.0)
	var march := _carry_weight * free
	var read := flourish() * still
	var page := smoothstep(0.18, 0.84, flourish_t())
	var adjust := pow(maxf(0.0, sin(time * 3.25)), 6.0) if form == 1 else 0.0
	var guard := 1.0 if form == 2 else 0.0
	var high := 1.0 if form == 3 else 0.0
	_sword.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0))
	hand_r.rotation *= 1.0 - free
	torso.rotation = torso.rotation.lerp(Vector3(-0.04, -0.17 * read, 0), still)
	head.rotation = head.rotation.lerp(Vector3(0.23 * adjust + 0.47 * read - 0.08 * high, -0.32 * read, 0), still)
	_arm(arm_r, Vector3(-0.76 - 0.21 * adjust, 0, -0.23), still)
	_arm(arm_l, Vector3(-0.11 - 0.33 * high, 0, 0.21 + 0.24 * high), still)
	reach_for(arm_r, Vector3(-0.04, 0.19, 0.39), guard * still)
	reach_for(arm_l, Vector3(0.04, 0.26, 0.4), guard * still)
	reach_for(arm_r, Vector3(-0.14, 0.58, 0.53), read)
	reach_for(arm_l, Vector3(0.01, 0.43 - 0.44 * page, 0.52), read)
	_arm(arm_r, Vector3(-1.24 + 0.09 * step, 0, -0.38), march)
	_arm(arm_l, Vector3(-0.19 + 0.55 * step, 0, 0.32), march)
	var ready := (-0.34 - 0.16 * adjust - 0.24 * high) * (1.0 - guard)
	_blade(lerpf(ready, -3.89 + 0.06 * step, _carry_weight), -0.21 * (1.0 - guard) + 0.51 * read + 0.24 * _carry_weight, free)
	_shield.scale = Vector3.ONE * (1.0 - 0.85 * maxf(guard * still, read))
	var drift := sin(1.83 * time)
	var swing := gait_wave(-0.93)
	_cape.rotation = Vector3(0.15 + 0.52 * move_blend + 0.09 * drift + 0.23 * cast, 0.22 * swing, -0.1 * swing)
	_tabard.rotation = Vector3(-0.13 - 0.51 * absf(gait_wave(-0.5)), 0, 0.21 * swing)
	_wing_l.scale = Vector3.ONE
	_wing_r.scale = Vector3.ONE
	_feathers(0.44 + 0.15 * drift - 0.43 * move_blend + 0.36 * cast, 0.29 + 0.18 * swing + 0.18 * read)
	_halo.rotation.z = 0.24 * time
	_lines_a.rotation.y = 0.58 * time
	_lines_b.rotation.y = -0.39 * time
	_spirit_mat.set_shader_parameter("power", 1.0 + 0.6 * cast + 0.8 * read)
	_spirit_mat.set_shader_parameter("solid", 1.0)


func _feathers(open: float, tip: float) -> void:
	_wing_l.rotation.y = open
	_wing_r.rotation.y = -open
	_wing_tip_l.rotation.z = tip
	_wing_tip_r.rotation.z = -tip


# Both the vigil and the failed rise pivot about the same planted sword.
func _vow(knee: float, bow: float, nod: float, lift: float, w: float) -> void:
	var h := _length_of_blade()
	hips.position = hips.position.lerp(Vector3(0, 0.98 - (1.63 - h) * knee + lift, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.13 + 0.41 * bow + 0.08 * nod, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.09 + 0.57 * bow + 0.28 * nod, 0, 0), w)
	_arm(leg_l, Vector3(-0.99 * knee, 0, 0.21 * knee), w)
	_arm(leg_r, Vector3(1.21 * knee, 0, -0.17 * knee), w)
	var chest := hips.transform * torso.transform
	var grip := Vector3(0, h + 0.012 + lift, 0.68)
	var local := chest.affine_inverse() * grip
	reach_for(arm_r, local + Vector3(-0.04, 0, 0), w)
	reach_for(arm_l, local + Vector3(0.04, 0.09, 0), w)
	_blade(0, 0, w)
	var palm := chest * arm_r.transform * hand_r.transform
	_sword.position = _sword.position.lerp(palm.affine_inverse() * grip, w)
	_shield.scale = _shield.scale.lerp(Vector3.ONE * 0.001, w)
	# Keep the cloth hanging behind the legs as the shoulders pitch forward.
	var drape := 0.41 if form == 3 else 0.36
	_cape.rotation.x = lerpf(_cape.rotation.x, drape + 0.10 * sin(PI * knee) - torso.rotation.x, w)
	# The shorter knight's train unfolds as the knee touches down.
	if form == 2:
		_cape.scale.y = 1.0 + 0.135 * knee * w
	_tabard.rotation.x = lerpf(_tabard.rotation.x, -1.18 * knee, w)


func _recall_pose(w: float) -> void:
	_cape.scale.y = 1.0
	if not props.has("wings"):
		return
	var wings: Node3D = props["wings"]
	var left: Node3D = props["wings/l"]
	var right: Node3D = props["wings/r"]
	var t := recall_t
	wings.visible = w > 0.0 and t > 2.58
	if w <= 0.0:
		return
	var knee := smoothstep(0.6, 1.65, t)
	var bow := smoothstep(1.32, 2.22, t)
	var nod := sin(PI * smoothstep(2.25, 2.9, t))
	var bloom := smoothstep(2.58, 3.31, t)
	var close := smoothstep(3.32, 4.47, t) * smoothstep(0.89, 1.5, recall_left)
	var beat := 1.0 - smoothstep(0.06, 1.46, recall_left)
	var lift := 0.9 * (1.0 - smoothstep(0.0, 1.04, recall_left))
	_vow(knee, bow, nod, lift, w * smoothstep(0.0, 0.57, t))
	_wing_l.scale = Vector3.ONE * (1.0 - 0.999 * w * bloom)
	_wing_r.scale = _wing_l.scale
	wings.position = Vector3(0, -0.29 + lift, 0)
	wings.scale = Vector3.ONE * maxf(0.001, 0.93 * bloom * w)
	var angle := 0.24 + 0.55 * sin(PI * bloom) - 1.52 * close
	var sweep := 0.25 + 0.13 * sin(time * 2.1) + 0.68 * sin(TAU * beat) - 0.81 * close
	left.rotation = Vector3(0, angle, sweep)
	right.rotation = Vector3(0, -angle, -sweep)
	_spirit_mat.set_shader_parameter("power", 1.0 + w * (nod + 0.85 * sin(PI * beat)))


func _death_extra(d: float) -> void:
	var sink := smoothstep(0.05, 0.33, d)
	var effort := sin(PI * smoothstep(0.32, 0.76, d))
	var fold := smoothstep(0.61, 0.94, d)
	rotation.x = 0.0
	rotation.z = 0.0
	position.y = 0.0
	hips.position.y = 0.98
	_vow(sink - 0.46 * effort, 0.41 * sink - 0.35 * effort + 0.59 * fold, 0, 0, 1.0)
	_feathers(0.41 - 0.96 * sink + 0.48 * effort, 0.23 - 0.68 * sink + 0.35 * effort)
	_halo.rotation.z = 0.74 * sink
	_lines_a.rotation.y = 1.5 * sink + fold
	_lines_b.rotation.y = -1.25 * sink - fold
	_spirit_mat.set_shader_parameter("power", 1.0 - 0.92 * fold)
	_spirit_mat.set_shader_parameter("solid", 1.0 - 0.77 * fold)


func on_revive() -> void:
	super()
	_shield.scale = Vector3.ONE
	_spirit_mat.set_shader_parameter("solid", 1.0)
	_spirit_mat.set_shader_parameter("power", 1.0)
	if props.has("wings"):
		props["wings"].visible = false
