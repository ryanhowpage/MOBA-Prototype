extends "res://entities/models/corona.gd"
## Desert Queen, a skin for Corona: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _crown: Node3D  ## The tall headdress with its cobra, at the back of the brow band. In her death it falls off.
var _ribbon_l: Node3D  ## The two ribbons hanging from the headdress, behind the neck.
var _ribbon_r: Node3D
var _collar: Node3D  ## The broad beaded collar, at the neck.
var _cape_l: Node3D  ## The pleated linen cape, one piece of cloth: its left half, from the shoulder.
var _cape_r: Node3D  ## Its right half.
var _cape_l_low: Node3D  ## The lower part of each half, at the thighs.
var _cape_r_low: Node3D
var _apron: Node3D  ## The lapis panel down the front of the skirt.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.07, -0.02), head)
	_ribbon_l = pivot(Vector3(0.035, 0.05, -0.17), _crown)
	_ribbon_r = pivot(Vector3(-0.035, 0.05, -0.17), _crown)
	_collar = pivot(Vector3(0, 0.78, 0), torso)
	_cape_l = pivot(Vector3(0.14, 0.72, -0.14), torso)
	_cape_r = pivot(Vector3(-0.14, 0.72, -0.14), torso)
	_cape_l_low = pivot(Vector3(0.06, -0.6, -0.14), _cape_l)
	_cape_r_low = pivot(Vector3(-0.06, -0.6, -0.14), _cape_r)
	_apron = pivot(Vector3(0, 0.08, 0.16), hips)
	acts_recall = true
	death_style = "power_down"
	foot_lift = 0.032
	lean = 0.01
	motion_style({
		"breath_rate": 1.55, "breath": 0.65, "sway_rate": 0.72, "sway": 0.3,
		"fidget": "scan", "fidget_every": 7.4, "fidget_len": 3.1,
		"bounce": 0.0, "hip_roll": 0.08, "swagger": 0.16, "nod": 0.0, "tilt": 0.01,
		"atk_twist": 0.3, "atk_recoil": 0.5, "atk_follow": 4.5, "cast_snap": 2.8,
		"cast_accent": "rise", "cast_amp": 1.1,
	})


func _linen(upper: float, lower: float, sway: float) -> void:
	_cape_l.rotation = Vector3(upper, 0, sway)
	_cape_r.rotation = _cape_l.rotation
	_cape_l_low.rotation = Vector3(lower, 0, sway * 0.5)
	_cape_r_low.rotation = _cape_l_low.rotation


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_crown.position = Vector3(0, 0.07, -0.02)
	_crown.rotation = Vector3.ZERO
	torso.position = Vector3.ZERO
	var live := ease01(time / 0.38)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := live * (1.0 - spell) * (1.0 - ease01(maxf(windup_blend, attack_kick) / 0.42))
	var walk := move_blend
	var rest := 1.0 - walk
	var air := sin(time * 1.55)
	var salute := ease01(flourish() * 1.18)
	var trail := sin(gait_phase - 0.85) * walk
	# A profile stance, the light on one side and the upturned palm on the other.
	hips.position.x += 0.045 * rest * calm
	leg_l.rotation.x -= 0.19 * rest * calm
	leg_r.rotation.x += 0.16 * rest * calm
	torso.rotation = torso.rotation.lerp(Vector3(-0.036 + 0.016 * air, 0.34 * rest - 0.19 * salute, -0.025 * rest), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.095 - 0.14 * salute, -0.42 * rest + 0.25 * salute, 0.025 * rest), calm)
	# Let the legs take the change in height under a steady crown.
	torso.position.y = (hip_height - hips.position.y) * walk * calm
	_arm(arm_l, Vector3(-0.25 - 1.65 * salute - 0.18 * trail, 0.62 * salute, 0.39 + 0.12 * walk + 0.43 * salute), calm)
	_arm(arm_r, Vector3(-1.32 + 0.04 * air - 0.15 * walk, -0.91 + 0.34 * walk, 0), calm)
	_lantern.rotation = _lantern.rotation.lerp(Vector3(-arm_r.rotation.x - torso.rotation.x, 0, 0), calm)
	var gust := 0.31 * spell + 0.18 * attack_kick
	_linen(0.025 + 0.42 * walk + gust, 0.21 * walk + 0.085 * trail + 0.16 * gust, 0.055 * trail)
	_ribbon_l.rotation = Vector3(0.41 * walk + gust + 0.09 * air, 0, 0.11 * trail + 0.13 * salute)
	_ribbon_r.rotation = _ribbon_l.rotation + Vector3(0.07 * trail, 0, -0.08 * walk)
	_apron.rotation.x = -0.11 * rest - 0.36 * absf(step) - 0.08 * walk
	_collar.rotation.x = 0.045 * air + 0.12 * salute


func _recall_pose(w: float) -> void:
	var shrine: Node3D = props["shrine"]
	var left: Node3D = props["shrine/door_l"]
	var right: Node3D = props["shrine/door_r"]
	shrine.visible = w > 0.0 and recall_left < 4.38
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		shrine.transform = Transform3D.IDENTITY
		left.rotation.y = 0.0
		right.rotation.y = 0.0
		return
	var sit := ease01((recall_t - 0.14) / 1.12)
	var reach := sin(PI * ease01(recall_t / 1.31))
	var breath := sin(recall_t * 2.3)
	var build := ease01((4.38 - recall_left) / 1.69) * w
	var rise := ease01(build / 0.61)
	var surround := ease01((build - 0.59) / 0.41)
	var close := ease01((2.64 - recall_left) / 1.04)
	var lift := ease01((1.46 - recall_left) / 1.46)
	# She takes her seat before the temple grows around it.
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.4 * sit + 0.16 * surround, -0.16 * sit), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	hips.scale = Vector3.ONE * (1.0 - 0.12 * build)
	torso.rotation = torso.rotation.lerp(Vector3(0.17 * reach - 0.09 * sit + 0.025 * breath, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.27 * reach - 0.13 * sit, 0.19 * breath * sit, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.93 * sit, 0, 0.07 * sit), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.93 * sit, 0, -0.07 * sit), w)
	_apron.rotation.x = lerpf(_apron.rotation.x, -0.91 * sit, w)
	_arm(arm_l, Vector3(-0.84 - 0.57 * reach, -0.19, 0.96 * reach), w)
	_arm(arm_r, Vector3(-0.99 - 0.68 * reach, -0.59 + 1.11 * sit, 0), w)
	_lantern.rotation = _lantern.rotation.lerp(Vector3(-arm_r.rotation.x - torso.rotation.x, 0, 0), w)
	_linen(lerpf(_cape_l.rotation.x, 0.24 * reach, w), lerpf(_cape_l_low.rotation.x, 0.58 * sit, w), 0)
	# Raise the back wall first so the roof clears her crown before it extends.
	shrine.scale.z = 0.18 + 0.82 * surround
	shrine.position = Vector3(0, -2.7 * (1.0 - rise) + 0.86 * lift * w, -0.94 + 0.915 * surround)
	left.rotation.y = 1.43 * (1.0 - close) * w
	right.rotation.y = -left.rotation.y
	hips.visible = close * w < 0.98
	if fx != null:
		fx.visible = close * w < 0.94


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var sink := ease01(d / 0.74)
	var bow := ease01(d / 0.45)
	var fall := clampf((d - 0.28) / 0.34, 0.0, 1.0)
	var roll := ease01((d - 0.57) / 0.28)
	var bury := ease01((d - 0.73) / 0.26)
	hips.position = Vector3(0, hip_height - 2.05 * sink, 0)
	hips.rotation = Vector3.ZERO
	torso.position = Vector3.ZERO
	torso.rotation = Vector3(0.29 * bow, 0, -0.14 * bow)
	head.rotation = Vector3(0.47 * bow, 0, 0)
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3.ZERO
	_arm(arm_l, Vector3(-0.25, 0, 0.39 + 0.42 * bow), 1.0)
	_arm(arm_r, Vector3(-1.32 + 1.1 * bow, -0.91, -0.28 * bow), 1.0)
	_lantern.rotation = Vector3(1.32 - bow, 0, 0.29 * bow)
	_sun.scale = Vector3.ONE * (1.0 - 0.94 * bow)
	_linen(0.18 * bow, 0.42 * sink, 0)
	_collar.rotation = Vector3.ZERO
	_apron.rotation = Vector3.ZERO
	_ribbon_l.rotation = Vector3(0.35 * bow - 0.68 * fall, 0, 0)
	_ribbon_r.rotation = _ribbon_l.rotation
	# Release in model space so the descending head cannot pull the crown under.
	var neck := hips.transform * torso.transform * head.transform
	var start := neck * Vector3(0, 0.07, -0.02)
	var hop := 0.095 * sin(PI * ease01((d - 0.62) / 0.13))
	var land := Vector3(0.34 + 0.31 * roll, 0.17 + hop - 0.38 * bury, 0.54 - 0.28 * roll)
	var point := start.lerp(land, fall)
	point.y = lerpf(start.y, lerpf(1.16, land.y, fall * fall), ease01(fall / 0.22))
	_crown.position = neck.affine_inverse() * point
	_crown.basis = neck.basis.inverse() * neck.basis.orthonormalized().slerp(Basis(Vector3.RIGHT, 1.55), fall) * Basis(Vector3.UP, PI * roll)
	var sand: Node3D = props["sand"]
	sand.visible = bury > 0.0
	sand.position = Vector3(0.64, 0, 0.44)
	sand.scale = Vector3.ONE * (0.001 + 1.28 * bury)
	if fx != null:
		fx.visible = d < 0.4


func on_revive() -> void:
	super()
	props["sand"].visible = false
	props["sand"].transform = Transform3D.IDENTITY
	_recall_pose(0.0)
