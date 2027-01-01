extends "res://entities/models/broadside.gd"
## Ship Of The Line (Flagship), a skin for Broadside: pivots of its own. The
## pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each form
## fills only its own.

## The masts' feet, in the torso's space: main, her left, her right. The outer
## two lean out by SPLAY.
const MASTS := [Vector3(0, 0.6, -0.36), Vector3(0.24, 0.56, -0.31), Vector3(-0.24, 0.56, -0.31)]
const SPLAY := 0.24

var _hat: Node3D  ## All forms: the newspaper hat, the officer's bicorne, then the gilded one. It floats when she goes under.
var _tail_l: Node3D  ## All forms: the coat's long skirts, left and right of the split at the back. rotation.x swings one back (positive), z out.
var _tail_low_l: Node3D  ## The lower half of each, a joint of its own (a child of the upper half; the same turns).
var _tail_r: Node3D
var _tail_low_r: Node3D
var _masts: Array[Node3D] = []  ## Form 3: main, left, right. Each leans from its foot.
var _canvas: Array[Node3D] = []  ## Form 3: their sails, hung at the top yard (children of the masts). scale.y furls, rotation.x fills them.
var _ports_l: Node3D  ## Form 2 on: the row of gun port lids on each upper skirt, hinged at the top. Swing on rotation.z a little to clap them.
var _ports_r: Node3D
var _lantern: Node3D  ## Form 3: the stern lantern over her belt at the back. Swings on x and z.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.1, 0), head)
	_tail_l = pivot(Vector3(0.11, 0.02, -0.04), hips)
	_tail_low_l = pivot(Vector3(0.05, -0.34, -0.05), _tail_l)
	_tail_r = pivot(Vector3(-0.11, 0.02, -0.04), hips)
	_tail_low_r = pivot(Vector3(-0.05, -0.34, -0.05), _tail_r)
	for at: Vector3 in MASTS:
		var m := pivot(at, torso)
		m.rotation.z = -SPLAY * signf(at.x)
		_masts.append(m)
		_canvas.append(pivot(Vector3(0, 0.54 if at.x == 0.0 else 0.42, 0), m))
	_ports_l = pivot(Vector3(0.1, -0.12, 0), _tail_l)
	_ports_r = pivot(Vector3(-0.1, -0.12, 0), _tail_r)
	_lantern = pivot(Vector3(0, 0.2, -0.2), torso)
	acts_recall = true


var _list_from := Transform3D.IDENTITY
var _chest_from := Vector3.ZERO
var _look_from := Vector3.ZERO


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_list_from = hips.transform
		_chest_from = torso.rotation
		_look_from = head.rotation
	super(delta)
	if time <= 0.0 or dying:
		return
	hips.scale = Vector3.ONE
	_hat.scale = Vector3.ONE
	var run := minf(stride_scale, 1.0)
	var free := 1.0 - maxf(maxf(windup_blend, ease01(attack_kick * 2.0)), cast_env())
	if stunned or _was_loading or _hand_mix > 0.0:
		free = 0.0
	var swell := time * 1.57
	var roll := sin(swell) * (0.12 if form == 2 else 0.087)
	var ft := flourish_t()
	var act := ease01(flourish() * 1.8) * free
	var brim := act * ease01(ft / 0.12) * ease01((0.33 - ft) / 0.14) if form == 1 else 0.0
	var pat := act * ease01((ft - 0.31) / 0.11) * ease01((0.68 - ft) / 0.1)
	var reply := act * ease01((ft - 0.52) / 0.18) * ease01((1.0 - ft) / 0.21)
	var proud := form == 1
	if proud:
		roll = 0.045 * gait_wave()
		leg_l.position.y *= 1.0 + 0.42 * free
		leg_r.position.y *= 1.0 + 0.42 * free
	else:
		roll += 0.075 * run * sin(swell - 0.4)
		leg_l.rotation.z += 0.16 * (1.0 - run) * free
		leg_r.rotation.z -= 0.16 * (1.0 - run) * free
	hips.position.x += 0.39 * roll * free
	hips.rotation.z += 0.35 * roll * free
	torso.rotation = torso.rotation.lerp(Vector3(-0.14 if proud else 0.043 * sin(swell - 0.7), -BLADE + 0.17 * reply, roll), free)
	head.rotation = head.rotation.lerp(Vector3(-0.04 + 0.45 * pat + 0.19 * reply, BLADE - 0.58 * reply, -0.74 * roll + 0.38 * reply), free)
	_hat.rotation = Vector3(0.09 * run + 0.09 * _heat, 0, (0.16 - 0.21 * brim) if proud else -0.055 * roll)
	_gun.rotation.x = lerpf(_gun.rotation.x, (0.04 if proud else 0.12) - 0.17 * reply + 0.06 * roll, free)
	_gun.position.y += free * (0.065 if proud else 0.02 * cos(swell))
	if free > 0.0:
		hold_gun()
		if brim > 0.0:
			_hand_to(head.transform * Vector3(0.236, 0.152, 0.09), Basis.from_euler(Vector3(-1.91, 0, -0.55)), brim)
		elif pat > 0.0:
			var tap := 0.5 + 0.5 * cos(TAU * clampf((ft - 0.4) / 0.2, 0.0, 1.0))
			_hand_to(_gun.transform * (GRIP_L + Vector3(0, 0.13 * tap, -0.06)), _gun.basis * _grip_basis_l(), pat)
	var breeze := 0.34 + 0.14 * sin(swell - 0.6) + 0.47 * run
	_rigging(breeze, roll, _heat * _heat)
	var trail := 0.24 * run + 0.21 * _coat_b.rotation.x
	_tails(trail, 0.1 * gait_wave(-0.94) + 0.45 * roll, 0.08 + 0.17 * run)


# Use the loader's two-bone reach for a prop in the left fist. Nothing is
# loaded or spent. The gun and its right-hand grip stay under hold_gun().
func _hand_to(at: Vector3, turn: Basis, amount: float) -> void:
	_round_turn = turn.orthonormalized()
	_round_at = at + _round_turn * _loader.position
	_feeding = true
	_loose_l = amount
	hold_gun()


func _rigging(wind: float, roll: float, kick: float) -> void:
	for i in 3:
		var side := signf(MASTS[i].x)
		var ripple := 0.07 * sin(time * 2.7 - 0.81 * i)
		_masts[i].rotation = Vector3(-0.06 - 0.12 * wind - 0.13 * kick, 0, -SPLAY * side - 0.84 * roll)
		_canvas[i].rotation.x = 0.41 * wind + ripple + 0.23 * kick
		_canvas[i].scale.y = clampf(0.61 + wind * 0.43 + ripple, 0.48, 1.0)
	_lantern.rotation = Vector3(0.16 * sin(time * 1.7) + 0.23 * kick, 0, -1.22 * roll + 0.13 * sin(time * 2.2))
	var ports := 0.49 * ease01((sin(time * 1.63) + 0.3) / 1.1) + 0.28 * kick
	_ports_l.rotation.z = ports
	_ports_r.rotation.z = -ports


func _tails(trail: float, sway: float, spread: float) -> void:
	_tail_l.rotation = Vector3(trail + sway, 0, spread)
	_tail_r.rotation = Vector3(trail - sway, 0, -spread)
	_tail_low_l.rotation = Vector3(0.55 * trail - sway, 0, 0.42 * spread)
	_tail_low_r.rotation = Vector3(0.55 * trail + sway, 0, -0.42 * spread)


func _recall_pose(w: float) -> void:
	if not props.has("wake"):
		return
	var sea: Node3D = props["wake"]
	var glass: Node3D = props["spyglass"]
	var bow: Node3D = props["wake/bow"]
	sea.visible = w > 0.0
	glass.visible = false
	if fx != null:
		fx.visible = true
	if not dying:
		props["hat"].visible = false
	if w <= 0.0:
		sea.scale = Vector3.ONE
		bow.scale = Vector3.ONE
		return
	var t := recall_t
	var u := clampf(t / maxf(0.1, t + recall_left - 1.5), 0.0, 1.0)
	var draw := ease01((t - 0.08) / 0.46) * ease01((0.64 - u) / 0.11)
	var sight := ease01((t - 0.42) / 0.66) * ease01((0.56 - u) / 0.14)
	var scan := 0.46 * sin(PI * 2.0 * (u - 0.19))
	var home := ease01((u - 0.4) / 0.18)
	var fill := ease01((u - 0.55) / 0.37)
	var sail := ease01((1.5 - recall_left) / 1.5)
	var away := ease01((1.14 - recall_left) / 1.09)
	var radius := maxf(0.001, w * ease01(t / 0.81) * (1.0 - 0.98 * away))
	sea.scale = Vector3.ONE * radius
	sea.position = Vector3(0.53, 0, 0.8) * sail * w
	sea.rotation.y = 0.39 * sail + 0.08 * sin(t * 1.8)
	bow.scale.y = 0.3 + 0.7 * fill
	hips.position = hips.position.lerp(Vector3(0.53 * sail, 1.0 + 0.13 * fill + 0.045 * sin(t * 3.0), 0.8 * sail), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.57 * sail, 0.08 * sin(t * 2.1)), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.29 * fill, -0.24 + scan * 0.43 * sight, -0.14 * fill), w)
	head.rotation = head.rotation.lerp(Vector3(-0.09 * sight - 0.21 * home + 0.35 * fill, 0.24 + scan * 0.57 * sight, 0), w)
	_gun.rotation.x = lerpf(_gun.rotation.x, 0.28 - 0.38 * fill, w)
	hold_gun()
	if draw > 0.0:
		var eye := head.transform * Vector3(0.061, 0.054, 0.156)
		var turn := Basis(Vector3.RIGHT, -0.56).slerp(head.basis.orthonormalized(), sight)
		var origin := Vector3(0.27, 0.22, 0.19).lerp(eye, sight)
		origin.x += 0.19 * sin(PI * sight)
		var show := draw * w
		glass.visible = true
		glass.transform = hips.transform * torso.transform * Transform3D(turn, origin)
		glass.scale = Vector3.ONE * maxf(0.001, show)
		props["spyglass/tube"].position.z = 0.05 + 0.13 * sight
		_hand_to(origin + turn.z * 0.13, turn * _fist_basis(Vector3.BACK, Vector3(0.07, -0.03, 0)), show)
	elif form == 1 and fill > 0.0:
		_hand_to(Vector3(0.59, 0.04, 0.03), Basis.IDENTITY, fill * w)
	for i in 3:
		_canvas[i].scale.y = lerpf(_canvas[i].scale.y, 0.4 + 0.6 * fill, w)
		_canvas[i].rotation.x = lerpf(_canvas[i].rotation.x, 0.62 * fill, w)
	_tail_l.rotation += Vector3(0.51, 0, 0.42) * fill * w
	_tail_r.rotation += Vector3(0.51, 0, -0.42) * fill * w
	hips.scale = Vector3.ONE * (1.0 - 0.992 * away * w)
	# At the horizon only the team-coloured glass catches the light.
	var glint := ease01((away - 0.78) / 0.18) * w
	if glint > 0.0:
		glass.visible = true
		glass.position = hips.position + Vector3.UP * 0.12 * (1.0 - away)
		glass.rotation = Vector3(-0.97, 0, 0)
		var size := glint * (2.4 - 0.98 * away)
		glass.scale = Vector3(size, size, 0.22 * glint)
		props["spyglass/tube"].position.z = 0.18
	if fx != null:
		fx.visible = away * w < 0.91


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var start := ease01(d / 0.23)
	var first := sin(PI * ease01(d / 0.33))
	var second := ease01((d - 0.29) / 0.29)
	var kneel := ease01((d - 0.24) / 0.31)
	var rest := ease01((d - 0.33) / 0.23)
	var plunge := clampf((d - 0.49) / 0.46, 0.0, 1.0)
	var sink := plunge - 0.16 * sin(TAU * plunge) / TAU
	var list := (0.43 * first + 0.57 * second) * death_side
	var down := Vector3(0.09 * list, 1.0 - 0.48 * kneel - 1.82 * sink, 0)
	hips.position = _list_from.origin.lerp(down, start)
	hips.basis = _list_from.basis.orthonormalized().slerp(Basis.IDENTITY, start)
	torso.rotation = _chest_from.lerp(Vector3(0.44 * kneel, -BLADE + 0.27 * kneel, list), start)
	head.rotation = _look_from.lerp(Vector3(0.43 * kneel, 0.25, -0.42 * list), start)
	leg_l.rotation = Vector3(-1.03 * kneel, 0, 0.12 * kneel)
	leg_r.rotation = Vector3(-0.81 * kneel, 0, -0.18 * kneel)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	var chest := hips.transform * torso.transform
	var ground := Transform3D(Basis.from_euler(Vector3(0, 0.66, -0.68)), Vector3(-0.47, 0.16 - 0.52 * sink, 0.22))
	_gun.transform = chest.affine_inverse() * (chest * _gun.transform).interpolate_with(ground, rest)
	_loose_l = ease01((d - 0.41) / 0.13)
	_loose_r = ease01((d - 0.44) / 0.11)
	_free_l = Vector3(-0.42, 0, 0.63)
	_free_r = Vector3(-0.31, 0, -0.45)
	_crossfade()
	hold_gun()
	_tails(0.54 * kneel, 0.14 * list, 0.32 * kneel)
	_ports_l.rotation.z = 0.32 * (1.0 - kneel)
	_ports_r.rotation.z = -_ports_l.rotation.z
	_lantern.rotation = Vector3(-0.24 * kneel, 0, -list)
	_muzzle_mat.emission_energy_multiplier = 0.9 * (1.0 - kneel)
	for i in 3:
		_masts[i].rotation = Vector3(-0.75 * sink, 0, -SPLAY * signf(MASTS[i].x) - 0.48 * list)
		_canvas[i].scale.y = 1.0 - 0.87 * ease01((d - 0.24 - i * 0.073) / 0.29)
		_canvas[i].rotation.x = 0.28 * (1.0 - kneel)
	_hat.rotation = Vector3(0, 0, -0.31 * list)
	if not props.has("hat"):
		return
	# The hat leaves her head at the waterline. Its holder chooses the
	# current form even when the promotion happened during the fall.
	var hat: Node3D = props["hat"]
	var afloat := ease01((d - 0.718) / 0.061)
	var bob := sin(PI * ease01((d - 0.73) / 0.25))
	var detach := chest * head.transform * _hat.position
	hat.visible = afloat > 0.0
	hat.position = detach.lerp(Vector3(-0.22 * death_side, 0.05 + 0.078 * bob, 0.28), afloat)
	hat.rotation = Vector3(0.14 * bob, 0.67 * death_side * sink, -0.19 * bob)
	hat.scale = Vector3.ONE * maxf(0.001, afloat)
	_hat.scale = Vector3.ONE * maxf(0.001, 1.0 - afloat)
	for i in hat.get_child_count():
		hat.get_child(i).visible = i + 1 == form
	var sea: Node3D = props["wake"]
	sea.visible = true
	sea.position = Vector3.ZERO
	sea.rotation.y = 0.42 * sink
	sea.scale = Vector3.ONE * (0.001 + 0.91 * ease01(d / 0.35) - 0.29 * sink)
	props["wake/bow"].scale.y = 0.3
	if fx != null:
		fx.visible = sink < 0.65


func on_revive() -> void:
	super()
	_hat.scale = Vector3.ONE
	hips.scale = Vector3.ONE
	_muzzle_mat.emission_energy_multiplier = 0.9
	if props.has("hat"):
		props["hat"].visible = false
		props["wake"].visible = false
	if fx != null:
		fx.visible = true
