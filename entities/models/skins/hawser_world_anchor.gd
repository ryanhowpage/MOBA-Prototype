extends "res://entities/models/hawser.gd"
## World Anchor, a Flagship skin for Hawser. First a dock hand with one iron
## hook, then chains that rise round her by themselves, then a giant with a
## beard of braided rope and an anchor made of blue stars. The hook and the
## anchor ride on _grapnel, at the end of her line.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

## Where the rising chains leave her back (torso space) and how each leans.
const CHAINS := [Vector3(0.17, 0.42, -0.20), Vector3(-0.17, 0.42, -0.20), Vector3(0.13, 0.12, -0.22), Vector3(-0.13, 0.12, -0.22)]
## Its second half starts this far up the first.
const LINK := Vector3(0, 0.26, 0)

## Forms 2 and 3: four chains that rise from her back, each in two halves.
## Straight up is rest; rotation.z leans one out (left ones: negative).
var _chains: Array[Node3D] = []
var _chain_tips: Array[Node3D] = []
var _beard: Node3D  ## Form 3: the braided beard, at the chin, and its lower half.
var _beard_tip: Node3D
var _mantle: Node3D  ## Form 3: the short mantle over her shoulders' back.
var _neckerchief: Node3D  ## Form 1: the knot's loose ends, at the throat.


func _build() -> void:
	super()
	for i in CHAINS.size():
		var c := pivot(CHAINS[i], torso)
		c.rotation = chain_lean(i)
		var tip := pivot(LINK, c)
		tip.rotation = tip_lean(i)
		_chains.append(c)
		_chain_tips.append(tip)
	_beard = pivot(Vector3(0, -0.115, 0.125), head)
	_beard_tip = pivot(Vector3(0, -0.21, 0.035), _beard)
	_mantle = pivot(Vector3(0, 0.66, -0.12), torso)
	_neckerchief = pivot(Vector3(0, 0.60, 0.15), torso)
	acts_recall = true
	stride = 0.58
	foot_lift = 0.105
	motion_style({
		"breath_rate": 1.75, "breath": 1.25, "sway_rate": 1.3, "sway": 0.42,
		"fidget": "glance", "fidget_every": 6.3, "fidget_len": 1.8,
		"bounce": 0.46, "hip_roll": 0.51, "swagger": 1.15, "nod": 0.3, "tilt": 0.1,
		"atk_lean": 0.3, "atk_twist": 0.08, "atk_recoil": 0.2, "atk_follow": 3.4,
		"cast_snap": 2.4, "cast_accent": "recoil", "cast_amp": 0.18,
	})


## How chain `i` stands at rest, and its second half on the first.
static func chain_lean(i: int) -> Vector3:
	var side := 1.0 if i % 2 == 0 else -1.0
	return Vector3(-0.35, 0, -side * (0.62 if i < 2 else 1.25))


static func tip_lean(i: int) -> Vector3:
	var side := 1.0 if i % 2 == 0 else -1.0
	return Vector3(0.45, 0, side * (0.55 if i < 2 else 0.95))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	for i in _chains.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var drift := sin(time * 1.15 + i * 1.7)
		var late := sin(time * 1.15 + i * 1.7 - 0.9)
		_chains[i].rotation = chain_lean(i) + Vector3(0.10 * drift + 0.14 * walk - 0.20 * attack_kick, 0, side * (0.08 * late + 0.30 * cast)) * live
		_chain_tips[i].rotation = tip_lean(i) + Vector3(0.14 * late - 0.25 * attack_kick, 0, side * (0.14 * drift - 0.35 * cast)) * live
	_beard.rotation = Vector3(-0.05 + 0.05 * sin(time * 1.3) - 0.16 * walk + 0.15 * attack_kick, 0, 0.05 * sin(time * 0.9) + 0.07 * walk * sin(gait_phase)) * live
	_beard_tip.rotation = Vector3(0.07 * sin(time * 1.3 - 0.8) - 0.12 * walk, 0, 0.08 * sin(time * 0.9 - 0.8) + 0.10 * walk * sin(gait_phase - 0.6)) * live
	_mantle.rotation = Vector3(0.05 + 0.25 * move_blend + 0.04 * sin(time * 1.4) + 0.2 * cast, 0, 0.05 * walk * sin(gait_phase)) * live
	_neckerchief.rotation = Vector3(-0.10 * sin(time * 1.9) - 0.2 * walk, 0, 0.12 * sin(time * 1.5)) * live
	_grapnel.rotation = Vector3.ZERO
	if dying or _anchor.visible or _r_t < 1.15:
		return
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(windup_blend, attack_kick)) * 4.0)
	var still := idle_weight() * free
	var haul := walk * free
	var f := flourish_t()
	var tug := sin(PI * ease01(f / 0.22)) + sin(PI * ease01((f - 0.26) / 0.22))
	tug *= flourish() * free
	var listen := ease01((f - 0.42) / 0.2) * flourish()
	var nod := sin(PI * ease01((f - 0.68) / 0.21)) * listen
	torso.rotation.x += 0.33 * haul - 0.27 * still - 0.29 * tug + 0.37 * listen
	head.rotation.x += 0.36 * still - 0.24 * haul + 0.43 * listen + 0.42 * nod
	head.rotation.z += 0.36 * listen
	var brace := 0.23 if form == 3 else 0.1
	leg_l.rotation.z += brace * still
	leg_r.rotation.z -= brace * still
	_arm(arm_r, Vector3(-1.3 - 0.47 * tug, 0, -0.23), still)
	_arm(arm_l, Vector3(-1.32 - 0.2 * tug, 0.18, -0.49), still)
	_arm(arm_r, Vector3(0.47 + 0.12 * sin(gait_phase - 0.8), 0, -0.29), haul)
	_arm(arm_l, Vector3(-0.8 - 0.56 * step, 0, 0.27), haul)
	for i in 4:
		var snake := time * 2.5 - i * 1.9
		var side := 1.0 if i % 2 == 0 else -1.0
		var coil := still * (1.0 if form == 2 else 0.22)
		_chains[i].rotation.z += side * (0.44 * sin(snake) * coil + 0.31 * tug)
		_chain_tips[i].rotation.x += 0.68 * cos(snake - 0.9) * coil - 0.6 * haul
		_chain_tips[i].rotation.z -= side * (0.67 * sin(snake - 1.1) * coil + 0.28 * tug)
	var drag := Vector3(-0.45, 0.39 + 0.03 * sin(2.0 * gait_phase), -0.81)
	var rest := Vector3(-0.45, (0.43 if form == 3 else 0.13) + 0.23 * tug, 0.61)
	var delta_hook := rest.lerp(drag, walk) - _fist()
	_direct_line(delta_hook, free)
	_set_line(lerpf(-_grapnel.position.y, delta_hook.length(), free))
	var grip := hips.basis * torso.basis * arm_r.basis * hand_r.basis * _line.basis
	_grapnel.quaternion = Quaternion.IDENTITY.slerp(grip.get_rotation_quaternion().inverse(), free)


func _fist() -> Vector3:
	return hips.transform * torso.transform * arm_r.transform * hand_r.transform * _line.position


# The five torus meshes at the end of the prop are the loose chain.
# Keep them in model space while the iron itself goes below the surface.
func _links(hook: Node3D, a: Vector3, b: Vector3, feed: float, wrap: float, slack: float) -> void:
	var span := b - a
	var along := span.normalized()
	var align := Basis(Quaternion(Vector3.UP, along)) if span.length() > 0.01 else Basis.IDENTITY
	for i in 5:
		var link := hook.get_child(hook.get_child_count() - 5 + i) as Node3D
		var u := (i + 0.5 + feed) / 5.0
		var coil := TAU * u
		var at := a.lerp(b, u) + Vector3(0, -slack * sin(PI * u), 0)
		at += Vector3(cos(coil), 0, sin(coil)) * wrap * 0.12
		if i == 4 and slack > 0.0:
			at = b + Vector3(0, 0, 0.018)
		var radius := 1.42 + 1.3 * wrap + (1.55 if i == 4 and slack > 0.0 else 0.0)
		var stretch := maxf(1.6, 2.91 * span.length())
		var facing := align * Basis(Vector3.UP, 0.31 + 1.35 * (i % 2)) * Basis(Vector3.RIGHT, PI * 0.5)
		if i == 4 and slack > 0.0:
			facing = Basis(Vector3.RIGHT, 1.19)
		link.transform = hook.transform.affine_inverse() * Transform3D(facing * Basis.from_scale(Vector3(radius, radius, stretch)), at)


func _recall_pose(w: float) -> void:
	var anchor: Node3D = props["anchor"]
	var hook: Node3D = props["anchor/hook"]
	var water: Node3D = props["anchor/water"]
	anchor.visible = w > 0.0
	anchor.scale = Vector3.ONE
	hook.visible = true
	water.visible = true
	water.scale = Vector3.ONE
	_line.visible = w < 0.5
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t / maxf(0.1, recall_t + recall_left - 1.5)
	var wind := ease01((t - 0.1) / 0.21)
	var drop := ease01((t - 0.33) / 0.17)
	var rush := ease01((t - 0.36) / 0.14)
	var snap := ease01((1.5 - recall_left) / 0.14)
	var breath := sin(PI * ease01((1.36 - recall_left) / 0.42))
	var dive := ease01((0.98 - recall_left) / 0.56)
	var gone := ease01((0.78 - recall_left) / 0.38)
	var lift := ease01((0.43 - recall_left) / 0.43)
	var rattle := sin(23.0 * recall_t) * rush * (1.0 - snap)
	var wrap := sin(PI * wind)
	water.scale = Vector3.ONE * maxf(0.01, w * ease01(t / 0.23) * (1.0 - 0.77 * lift + 0.035 * rattle))
	water.position = Vector3(0, 0.71 * lift, 0)
	hook.position = Vector3(-0.21, 1.03 - 2.14 * drop, 0.56)
	hook.rotation = Vector3(0, 0.28 * sin(time * 3.1) * (1.0 - drop), 0.21 * wrap)
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.14 * snap + 0.1 * breath - 1.02 * dive, -0.12 * rush + 0.4 * dive), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 - 0.41 * rush + 0.35 * snap - 0.28 * breath + 1.33 * dive, 0.32 * wrap, -0.11 * rattle), w)
	head.rotation.x = lerpf(head.rotation.x, 0.55 - 0.55 * breath, w)
	_arm(arm_r, Vector3(-1.33 + 0.27 * cos(TAU * wind) + 0.28 * snap - 0.57 * dive, 0, 0.32 * sin(TAU * wind) - 0.12 * rush), w)
	_arm(arm_l, Vector3(-1.22 + 1.73 * drop, 0, -0.47 + 1.42 * drop), w)
	hips.scale = Vector3.ONE * (1.0 - 0.985 * gone * w)
	hips.visible = gone * w < 0.98
	if fx != null:
		fx.visible = hips.visible
	var end := _fist()
	var first := Vector3(-0.21, maxf(0.04, hook.position.y), 0.56)
	var feed := (0.5 - fposmod(recall_t * 7.0, 1.0)) * rush * (1.0 - snap)
	_links(hook, first, end, feed, wrap, 0.08 * (1.0 - snap))
	anchor.scale = Vector3.ONE * maxf(0.01, w)
	hook.visible = gone * w < 0.98


func _death_extra(d: float) -> void:
	super(d)
	rotation = Vector3.ZERO
	position.y = 0.0
	var knees := ease01(d / 0.27)
	var skid := ease01((d - 0.34) / 0.19)
	var slack := ease01((d - 0.57) / 0.18)
	var fall := ease01((d - 0.65) / 0.33)
	hips.position = Vector3(0.39 * fall, lerpf(hip_height, 0.26, knees) + 0.05 * fall, -0.18 * knees + 0.36 * skid - 0.21 * fall)
	hips.rotation = Vector3(0, 0, 1.49 * fall)
	torso.rotation = Vector3(-0.29 * knees + 0.38 * slack, -0.14 * skid, 0)
	head.rotation = Vector3(0.25 * slack, 0.26 * fall, 0)
	leg_l.rotation = Vector3(1.4 * knees, 0, 0.14 * fall)
	leg_r.rotation = Vector3(1.41 * knees - 1.01 * fall, 0, 0)
	arm_l.rotation = Vector3(-1.22 * knees + 0.94 * slack, 0, -0.63 * knees + 0.81 * slack - 0.53 * fall)
	arm_r.rotation = Vector3(-1.16 - 0.32 * skid + 0.3 * fall, 0, 0.29 * knees + 0.05 * fall)
	for i in 4:
		_chains[i].rotation.x -= 1.26 * slack
		_chain_tips[i].rotation.x -= 0.72 * slack
	var anchor: Node3D = props["anchor"]
	var hook: Node3D = props["anchor/hook"]
	var water: Node3D = props["anchor/water"]
	_line.visible = false
	anchor.visible = true
	water.visible = false
	hook.visible = true
	hook.position = Vector3(-0.59, 0.86, 0.66)
	hook.rotation = Vector3.ZERO
	_links(hook, hook.position, _fist(), 0.0, 0.0, 0.145 * slack)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
