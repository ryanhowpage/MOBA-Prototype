extends "res://entities/models/epoch.gd"
## Sand King, a skin for Epoch: pivots of its own. She has no dial ring: the
## two hourglasses keep her time.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _mask: Node3D  ## The gold mask with its striped headcloth. In her death it lands on the pile.
var _beard: Node3D  ## The braided beard under the mask's chin.
var _glass_l: Node3D  ## The hourglass over the left shoulder, at its waist: turn it over on z.
var _glass_r: Node3D  ## The one over the right shoulder.
var _apron: Node3D  ## The lapis panel down the front of the robe.
var _robe_l: Node3D  ## The robe of sand, at the hips: its left side, right side and back. The hem swings and spreads with them; scale them down to empty the robe.
var _robe_r: Node3D
var _robe_back: Node3D


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0, 0), head)
	_beard = pivot(Vector3(0, -0.15, 0.13), _mask)
	_glass_l = pivot(Vector3(0.44, 1.0, -0.04), torso)
	_glass_r = pivot(Vector3(-0.44, 1.0, -0.04), torso)
	_apron = pivot(Vector3(0, 0.14, 0.18), hips)
	_robe_l = pivot(Vector3(0.12, 0.02, 0), hips)
	_robe_r = pivot(Vector3(-0.12, 0.02, 0), hips)
	_robe_back = pivot(Vector3(0, 0.02, -0.12), hips)
	acts_recall = true
	death_style = "power_down"
	motion_style({
		"breath": 0.0, "sway": 0.0, "bounce": 0.0, "nod": 0.0, "swagger": 0.0,
		"fidget": "tilt", "fidget_every": 10.0, "fidget_len": 2.0,
		"atk_lean": 0.12, "atk_twist": 0.18, "atk_follow": 3.0,
		"cast_snap": 3.5, "cast_accent": "twist", "cast_amp": 0.8,
	})


func _reset_sand() -> void:
	hips.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	_mask.transform = Transform3D.IDENTITY
	if props.has("sand"):
		props["sand"].visible = false
		props["sand"].scale = Vector3.ONE
	if fx != null:
		fx.visible = true


func _pose(delta: float) -> void:
	if time > 0.0:
		_reset_sand()
	super(delta)
	if time <= 0.0:
		return
	var action := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(action * 4.0)
	var glide := move_blend
	var beat := 0.0 if dying else fposmod(time, 1.0)
	var tick := ease01(beat / 0.055) * (1.0 - ease01((beat - 0.055) / 0.19))
	var wave := sin(3.2 * time)
	var reach := ease01(flourish() * 1.45)
	var u := flourish_t()
	# A rigid vertical axis. Only the hand and chin mark each second.
	hips.position = Vector3(0, hip_height, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3.ZERO
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	torso.rotation = torso.rotation.lerp(Vector3(0, 0.11 + 0.17 * reach, 0), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.09 + 0.055 * tick, -0.11 + 0.59 * reach, 0), calm)
	_arm(arm_r, Vector3(-1.07 + 1.32 * glide - 0.12 * tick, 0.38, -0.46 - 0.32 * glide), calm)
	_arm(arm_l, Vector3(-0.23 + 0.55 * glide, 0, 0.46 + 0.35 * glide), calm)
	# Sweep the fingertip past the outer rim, then pause to watch it settle.
	var flick := ease01((u - 0.29) / 0.14)
	var release := ease01((u - 0.45) / 0.24)
	var point := Vector3(0.5 - 0.27 * flick, 0.29 + 0.25 * flick, 0.24)
	var lift := Basis(Quaternion(Vector3.DOWN, point.normalized()))
	var wait := Basis.from_euler(Vector3(-1.45, 0.34, 0.44))
	arm_l.basis = arm_l.basis.slerp(lift.slerp(wait, release), reach * calm)
	var flip := ease01((u - 0.35) / 0.22)
	var turn := PI * flip + 0.13 * sin(PI * ease01((u - 0.56) / 0.13))
	# Alternate directions so the glass stays inverted between flourishes.
	var cycle := (time - motion._first()) / motion.fidget_every
	var odd := int(floorf(cycle)) % 2 != 0
	_glass_l.rotation.z = (PI - turn if odd else turn) + 0.035 * tick
	_glass_r.rotation.z = -0.035 * tick
	var pull := glide * (0.32 + 0.045 * wave) + 0.09 * action
	_robe_l.rotation = Vector3(pull, 0, glide * (0.105 + 0.045 * wave))
	_robe_r.rotation = Vector3(pull, 0, -glide * (0.105 - 0.045 * wave))
	_robe_back.rotation.x = 1.28 * pull
	_apron.rotation.x = -0.055 * glide - 0.09 * action
	_beard.rotation.x = -0.14 * action - 0.06 * glide - 0.055 * tick


# Collapse the shoulders first. Keep the team band around the foot of the heap.
# The mask has its own trajectory in model space, independent of the shrinking neck.
func _empty(chest: float, skirt: float, spread: float, rise: float, face: Transform3D, free: float) -> void:
	var neck := hips.transform * torso.transform * head.transform
	var target := neck.interpolate_with(face, free)
	target.origin.y += rise
	hips.scale = Vector3(spread, 1.0 - 0.94 * skirt, spread)
	hips.position.y = hip_height * hips.scale.y + rise
	torso.scale = Vector3.ONE * (1.0 - 0.96 * chest)
	_mask.transform = (hips.transform * torso.transform * head.transform).affine_inverse() * target
	if fx != null:
		fx.visible = chest < 0.8


func _heap(amount: float, width: float, height: float) -> void:
	var sand: Node3D = props.get("sand")
	if sand != null:
		sand.visible = amount > 0.001
		sand.scale = Vector3(width, height, width) * maxf(amount, 0.001)


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var flip := ease01((recall_t - 0.09) / 0.56)
	var look := ease01((recall_t - 0.35) / 0.68)
	var rewind := ease01((1.28 - recall_left) / 0.93)
	var rise := ease01((0.86 - recall_left) / 0.86) * w
	var elapsed := maxf(0.0, recall_t - 0.98)
	var steps := 9.0 * clampf(elapsed / maxf(elapsed + recall_left - 1.42, 0.01), 0.0, 1.0)
	var grains := (floorf(steps) + ease01(fposmod(steps, 1.0) / 0.48)) / 9.0
	var drain := (0.22 * steps / 9.0 + 0.78 * grains) * (1.0 - rewind)
	var chest := ease01(drain / 0.91) * w
	var skirt := ease01((drain - 0.18) / 0.82) * w
	var open := 1.0 - look + rewind
	_glass_l.rotation.z = lerpf(_glass_l.rotation.z, PI * flip, w)
	_glass_r.rotation.z = lerpf(_glass_r.rotation.z, -PI * flip, w)
	_arm(arm_l, Vector3(-1.49 - 0.52 * open, 0.09, 0.19 + 0.96 * open), w)
	_arm(arm_r, Vector3(-0.29 - 1.75 * open, 0, -0.59 - 0.59 * open), w)
	torso.rotation = torso.rotation.lerp(Vector3(0, 0.16 * look, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.34 * look - 0.66 * rewind, 0.44 * look, 0), w)
	var face := Transform3D(Basis(Vector3.RIGHT, -0.48), Vector3(0, 0.61, 0.06))
	_empty(chest, skirt, 1.0, 0.84 * rise, face, ease01(drain) * w)
	_heap(sqrt(drain) * w, 1.2 + 0.64 * sin(PI * drain), 1.08)


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var chest := ease01((d - 0.07) / 0.46)
	var skirt := ease01((d - 0.19) / 0.47)
	var fall := clampf((d - 0.33) / 0.39, 0.0, 1.0)
	var bounce := sin(PI * ease01((d - 0.72) / 0.16))
	var scatter := ease01((d - 0.69) / 0.23)
	_glass_l.rotation.z = 0.0
	_glass_r.rotation.z = 0.0
	_beard.rotation.x = 0.29 * bounce
	torso.rotation = Vector3(0.12 * chest, 0.11, 0)
	head.rotation = Vector3(-0.09, -0.11, 0)
	arm_l.rotation = Vector3(-0.23, 0, 0.46 + 0.88 * chest)
	arm_r.rotation = Vector3(-1.07 + chest, 0.38, -0.46 - 0.88 * chest)
	var pitch := -0.09 - 1.36 * ease01(fall) + 0.19 * bounce
	var height := hip_height + head.position.y
	var pos := Vector3(0.07 * fall, lerpf(height, 0.335, fall * fall) + 0.095 * bounce, 0.08 * fall)
	_empty(chest, skirt, 1.0 + 0.39 * skirt, 0.0, Transform3D(Basis(Vector3.RIGHT, pitch), pos), ease01(d / 0.16))
	_heap(sqrt(skirt), 1.23 + 0.25 * scatter, 1.01 - 0.22 * scatter)


func on_revive() -> void:
	super()
	_reset_sand()
