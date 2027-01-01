extends "res://entities/models/stoker.gd"
## Salamander, a skin for Stoker: pivots of its own. They hold parts of the
## skin's mesh (tools/voyager_meshes/skins/stoker_salamander.py).

## Tail joints, each in the one before it (the first in the hips' space).
const TAIL := [Vector3(0, 0.0, -0.15), Vector3(0, -0.2, -0.16), Vector3(0.06, -0.22, -0.11), Vector3(0.14, -0.16, -0.05)]
## The three eggs, in the nest's space (_pack).
const EGGS := [Vector3(0.095, 0.03, -0.155), Vector3(-0.1, 0.015, -0.15), Vector3(0, -0.075, -0.17)]

var _tail_a: Node3D  ## The long thick tail, from the root,
var _tail_b: Node3D
var _tail_c: Node3D
var _tail_d: Node3D  ## to the tip.
var _throat: Node3D  ## The loose throat under the mask's jaw: it swells when he breathes.
var _lid_l: Node3D  ## Eyelids: open at rest, turned down (about 1.7 on X) they close.
var _lid_r: Node3D
var _egg_a: Node3D  ## The eggs in the nest. Egg c rolls out on death.
var _egg_b: Node3D
var _egg_c: Node3D
## The yellow patches: tail, legs, body, mask. On death they go dark in that order.
var _spots: Array[StandardMaterial3D] = []


func _build() -> void:
	super()
	for i in 4:
		_spots.append(DarkRelay.glow_mat(Color("F5B81E"), 0.45))
	_tail_a = pivot(TAIL[0], hips)
	_tail_b = pivot(TAIL[1], _tail_a)
	_tail_c = pivot(TAIL[2], _tail_b)
	_tail_d = pivot(TAIL[3], _tail_c)
	_throat = pivot(Vector3(0, -0.15, 0.13), head)
	_lid_l = pivot(Vector3(0.125, 0.125, 0.115), head)
	_lid_r = pivot(Vector3(-0.125, 0.125, 0.115), head)
	_egg_a = pivot(EGGS[0], _pack)
	_egg_b = pivot(EGGS[1], _pack)
	_egg_c = pivot(EGGS[2], _pack)
	acts_recall = true

var _tail_chain: Array[Node3D] = []
var _old_tail: Array[Basis] = []
var _paint := Color.WHITE
var _light := Color.WHITE


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		for i in 4:
			_old_tail[i] = _tail_chain[i].basis
	super(delta)
	if _tail_chain.is_empty():
		_tail_chain.assign([_tail_a, _tail_b, _tail_c, _tail_d])
		_old_tail.resize(4)
		_paint = _spots[0].albedo_color
		_light = _spots[0].emission
	if time <= 0.0 or dying:
		return
	for s in _spots:
		if sculpted != null and not sculpted.lights.has(s):
			sculpted.lights.append(s)
		s.emission_energy_multiplier = 0.45
	var run := minf(stride_scale, 1.0)
	var busy := maxf(attack_kick, windup_blend)
	if cast_pulse > 0.0:
		busy = maxf(busy, cast_env())
	var w := 0.0 if stunned else ease01(time / 0.38) * (1.0 - ease01(busy / 0.46))
	var glance := ease01(flourish() * 1.32) * w
	var puff := sin(PI * ease01((flourish_t() - 0.37) / 0.42)) * glance
	var breath := sin(time * 2.86)
	var sway := gait_wave(-0.36)
	hips.position.y -= (0.225 - 0.085 * run + 0.028 * breath) * w
	hips.position.x += 0.079 * sway * w
	hips.rotation.y += 0.23 * sway * w
	leg_l.rotation.z += (0.38 - 0.18 * run) * w
	leg_r.rotation.z -= (0.38 - 0.18 * run) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.59 + 0.06 * breath - 0.38 * glance,
			-0.57 * sway + 0.44 * glance, 0.09 * sway - 0.18 * glance), w)
	head.rotation = head.rotation.lerp(Vector3(-0.54 + 0.84 * glance + 0.15 * puff,
			0.21 * sway + 1.88 * glance, -0.18 * glance), w)
	_lay(Vector3(-0.02, 0.21 + 0.06 * sway, 0.43), Vector3(1, 0.18 + 0.15 * sway, 0.12), Vector3(0, 0.56, 1), w)
	_pack.position += Vector3(0.29, 0.17, -0.06) * glance
	_pack.rotation.x += 0.72 * glance
	_fire_mat.emission_energy_multiplier += 1.3 * puff
	_throat.scale = Vector3.ONE * (1.08 + 0.21 * breath + 0.36 * glance - 0.47 * puff)
	_lid_l.rotation.x = 1.7 * pow(maxf(0.0, sin(time * 1.45)), 34.0)
	_lid_r.rotation.x = 1.7 * pow(maxf(0.0, sin((time - 0.23) * 1.45)), 34.0)
	for i in 4:
		var wave := sin(gait_phase - 1.1 * i) * run
		var curl := (1.0 - run) * (0.34 + 0.14 * sin(time * 1.4 - 0.61 * i))
		_tail_chain[i].rotation = Vector3(0.34 if i == 0 else -0.06, 0.60 * wave - curl, 0.14 * wave)
	_egg_c.transform = Transform3D(Basis.IDENTITY, EGGS[2])


func _recall_pose(w: float) -> void:
	var wood: Node3D = props["log"]
	var lid: Node3D = props["log/lid"]
	wood.visible = w > 0.0
	hips.scale = Vector3.ONE
	hips.visible = true
	_tail_a.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		wood.transform = Transform3D.IDENTITY
		lid.rotation.x = 0.0
		return
	var t := recall_t
	var cradle := ease01(t / 0.79) * (1.0 - ease01((3.64 - recall_left) / 0.86))
	var beat := clampf((t - 0.72) / 0.52, 0.0, 3.0)
	var pat := sin(PI * fposmod(beat, 1.0))
	var pick := ease01((3.81 - recall_left) / 0.71)
	var turn := ease01((3.56 - recall_left) / 0.81)
	var crawl := ease01((3.04 - recall_left) / 1.38)
	var duck := ease01(crawl * 1.84)
	var tuck := ease01((2.06 - recall_left) / 0.46)
	var door := pick * (1.0 - ease01((1.83 - recall_left) / 0.33))
	var roll := ease01((1.50 - recall_left) / 1.01)
	var lift := ease01((0.59 - recall_left) / 0.59)
	var size := maxf(0.002, pick * w)
	var pivot_at := Vector3(-0.50 + 0.28 * roll, 0.31 + 0.22 * sin(PI * turn) + 0.83 * lift, 0.15 - 0.30 * roll)
	wood.rotation = Vector3(0, PI * 0.5, -TAU * roll)
	wood.scale = Vector3.ONE * size
	wood.position = pivot_at - wood.basis * Vector3(0, 0.31, 0)
	lid.rotation.x = -1.90 * door * w
	hips.position = hips.position.lerp(Vector3(0.86 * turn - 1.01 * crawl * crawl, 0.62 - 0.33 * duck + 0.026 * pat, 0.15 * turn), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, -PI * 0.5 * turn, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.28 + 1.23 * duck, 0.38 * cradle, -0.13 * cradle), w)
	head.rotation = head.rotation.lerp(Vector3(0.74 * cradle + 0.15 * pat - 0.62 * duck, 0.46 * cradle, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(1.20 * crawl, 0, 0.41), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.29 * crawl, 0, -0.41), w)
	# Bring the nest around the outside of the shoulder. Touch each
	# shell on the downbeat with the free palm, then lift the bark.
	var carry := Vector3(0.30 * cradle + 0.54 * sin(PI * cradle), 0.49 - 0.28 * cradle, -0.36 + 0.83 * cradle)
	_pack.position = _pack.position.lerp(carry, w)
	_pack.rotation = _pack.rotation.lerp(Vector3(1.38 * cradle, 0, 0), w)
	_lay(Vector3(-0.25, 0.28, 0.31), Vector3(-0.14, 0.97 - 0.92 * duck, 0.21 - 1.17 * duck), Vector3(0, 0.48 * duck, 1), w)
	var shell: Vector3 = EGGS[0].lerp(EGGS[1], ease01((beat - 0.56) / 0.84))
	shell = shell.lerp(EGGS[2], ease01((beat - 1.56) / 0.84))
	var touch := _pack.transform * (shell + Vector3(0, 0, -0.11 - 0.17 * (1.0 - pat)))
	var rim := (hips.transform * torso.transform).affine_inverse() * (pivot_at + Vector3(0.51, 0.19, 0.04))
	_free_at = touch.lerp(rim, pick)
	_free = maxf(cradle, pick * (1.0 - crawl)) * w
	_throat.scale = _throat.scale.lerp(Vector3.ONE * (1.05 + 0.17 * pat), w)
	for i in 4:
		var bend := 0.37 * sin(12.0 * t - i) * sin(PI * crawl)
		_tail_chain[i].rotation = _tail_chain[i].rotation.lerp(Vector3(0.95 * duck if i == 0 else 0.0, -0.58 * cradle + bend, 0), w)
	_tail_a.scale = Vector3.ONE * (1.0 + 0.91 * sin(PI * crawl) * w)
	hips.scale = Vector3.ONE * (1.0 - (0.74 * duck + 0.258 * tuck) * w)
	hips.visible = tuck * w < 0.98
	if fx != null:
		fx.visible = crawl * w < 0.38


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var sink := ease01((d - 0.03) / 0.56)
	var chin := ease01((d - 0.39) / 0.34)
	var close := ease01((d - 0.66) / 0.23)
	var blend := ease01(d / 0.27)
	hips.position = Vector3(0, 0.655 - 0.395 * sink, 0.06 * sink)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.58 + 0.83 * sink + 0.08 * chin, 0, 0)
	head.rotation = Vector3(-0.54 - 0.25 * sink + 0.08 * chin, 0.23 * sink, -0.09 * chin)
	leg_l.rotation = Vector3(1.38 * ease01(d / 0.57), 0, 0.37)
	leg_r.rotation = Vector3(1.38 * ease01(d / 0.57), 0, -0.37)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	_pack.position = Vector3(0, 0.50, -0.36)
	_pack.rotation = Vector3(0, 0, -0.33 * sink)
	_scuttle.rotation = Vector3(0.69 * sink, 0, 0)
	_lay(Vector3(-0.02, 0.21, 0.43), Vector3(1, 0.18, 0.12), Vector3(0, 0.56, 1))
	_blend_from(blend)
	_throat.scale = Vector3.ONE * (1.0 - 0.25 * chin)
	_lid_l.rotation.x = 1.7 * close
	_lid_r.rotation.x = 1.7 * ease01((d - 0.59) / 0.24)
	for i in 4:
		var cold := ease01((d - 0.165 * i) / 0.27)
		_spots[i].albedo_color = _paint.lerp(Color("171419"), cold)
		_spots[i].emission = _light.lerp(Color.BLACK, cold)
		_spots[i].emission_energy_multiplier = 0.45 * (1.0 - cold)
		var droop := Vector3(0.61 + 0.25 * sink if i == 0 else 0.11, -0.21 + 0.24 * sin(PI * sink - i), 0)
		_tail_chain[i].basis = _old_tail[i].orthonormalized().slerp(Basis.from_euler(droop), blend)
	var chest := hips.transform * torso.transform
	var rest := Transform3D(Basis(Vector3(0, 0, 1), Vector3.RIGHT, Vector3.UP), Vector3(-0.33, 0.064, 1.36))
	_shovel.transform = chest.affine_inverse() * (chest * _shovel.transform).interpolate_with(rest, ease01(d / 0.48))
	_hold()
	_hot_mat.emission_energy_multiplier = 1.3 * (1.0 - sink)
	_slot_mat.emission_energy_multiplier = 2.0 * (1.0 - close)
	_fire_mat.emission_energy_multiplier = 1.4 * (1.0 - chin)
	# Release the bottom egg over the lip. Its final roll is in floor
	# space so the last breath cannot draw it back toward the nest.
	var nest := chest * _pack.transform
	var fall := clampf((d - 0.28) / 0.40, 0.0, 1.0)
	var roll := 1.0 - pow(1.0 - clampf((d - 0.68) / 0.31, 0.0, 1.0), 2.0)
	var bounce := sin(PI * ease01((d - 0.68) / 0.15)) + 0.32 * sin(PI * ease01((d - 0.83) / 0.11))
	var egg := nest * Transform3D(Basis.IDENTITY, EGGS[2])
	egg.origin.x = lerpf(egg.origin.x, 0.63, fall) + 0.38 * roll
	egg.origin.z = lerpf(egg.origin.z, 0.44, fall) + 0.32 * roll
	egg.origin.y = lerpf(egg.origin.y, 0.086, fall * fall) + 0.22 * sin(PI * fall) + 0.085 * bounce
	egg.basis = egg.basis.orthonormalized().slerp(Basis.IDENTITY, fall) * Basis(Vector3(0.63, 0, -0.77).normalized(), 3.8 * fall + 7.2 * roll)
	_egg_c.transform = nest.affine_inverse() * egg


func on_revive() -> void:
	super()
	for s in _spots:
		s.albedo_color = _paint
		s.emission = _light
		s.emission_energy_multiplier = 0.45
	_egg_c.transform = Transform3D(Basis.IDENTITY, EGGS[2])
	_recall_pose(0.0)
