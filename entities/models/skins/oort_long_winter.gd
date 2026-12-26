extends "res://entities/models/oort.gd"
## Long Winter, a skin for Oort, in three forms: a trapper, the same trapper
## with icicles for a crown, the frost king. Pivots of its own, for the
## animators (a form that has nothing on one leaves it empty):
##   _flap_l, _flap_r   form 1: the ear flaps of the fur hat, from the brow
##   _cape        all forms: short pelts, a frozen fur cape, the king's long cloak
##                (its lower half also follows her legs), from the shoulders;
##                rotation.x swings it out
##   _belt        form 3: five small comets on a ring round her hips; turn it
##                round Y
## The default's _ring carries the crossed snowshoes in form 1 and a great
## snowflake in forms 2 and 3; its _crest[0] to [3] (front to back) carry the
## crown's spikes in forms 2 and 3 and nothing in form 1. For the recall and the
## death: props["drift"], props["shoot"].

var _flap_l: Node3D
var _flap_r: Node3D
var _cape: Node3D
var _belt: Node3D


func _build() -> void:
	super()
	_flap_l = pivot(Vector3(0.20, 0.06, 0), head)
	_flap_r = pivot(Vector3(-0.20, 0.06, 0), head)
	_cape = pivot(Vector3(0, 0.68, -0.22), torso)
	_belt = pivot(Vector3(0, 0.10, 0), hips)
	acts_recall = true
	motion_style({
		"breath_rate": 1.3, "breath": 1.4, "sway_rate": 0.6, "sway": 1.3,
		"fidget": "bob", "fidget_every": 10.0, "fidget_len": 2.8,
		"bounce": 0.65, "hip_roll": 0.4, "swagger": 1.0, "nod": 0.2, "tilt": 0.4,
		"atk_lean": 0.4, "atk_twist": 0.8, "atk_recoil": 0.2, "atk_follow": 2.6,
		"cast_snap": 1.9, "cast_accent": "dip", "cast_amp": 1.3,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var drag := gait_wave(-0.94)
	_flap_l.rotation = Vector3(0.18 * drag, 0, 0.10 + 0.07 * sin(time * 1.9))
	_flap_r.rotation = Vector3(-0.18 * drag, 0, -0.10 - 0.07 * sin(time * 1.9 + 0.6))
	_cape.rotation = Vector3(0.22 * move_blend + 0.05 * drag + 0.03 * sin(time * 1.3) - 0.5 * torso.rotation.x, 0, 0.04 * drag)
	_belt.rotation = Vector3(0.14 + 0.05 * sin(time * 0.6), time * 0.8 + 2.0 * cast_pulse, 0.10)
	_ring.position = Vector3(0, 0.5, -0.24)
	_ring.rotation.x = 0.0
	_ring.rotation.y = 0.0
	_gauntlet.scale = Vector3.ONE
	for spike in _crest:
		spike.scale = Vector3.ONE
	if dying:
		return
	var free := 1.0 - ease01(4.0 * maxf(maxf(windup_blend, attack_kick), cast_pulse))
	var calm := free * idle_weight()
	var warm := flourish() * free
	var f := flourish_t()
	var ice := ease01((f - 0.3) / 0.39) * warm
	if form == 1:
		var stamp := sin(time * 6.1)
		var shiver := sin(time * 28.0) * calm
		leg_l.position.y += 0.13 * pow(maxf(stamp, 0.0), 3) * calm + 0.15 * leg_pose(0.0).y * free
		leg_r.position.y += 0.13 * pow(maxf(-stamp, 0.0), 3) * calm + 0.15 * leg_pose(PI).y * free
		torso.rotation.x += free * 0.21
		torso.rotation.z += 0.035 * shiver
		_arm(arm_l, Vector3(-1.13, -0.92, -0.16), free)
		_arm(arm_r, Vector3(-0.92, 0.86, 0.13), free)
		_flap_l.rotation.z += 0.12 * shiver
		_flap_r.rotation.z -= 0.12 * shiver
	elif form == 2:
		for i in _crest.size():
			_crest[i].scale.y = 1.0 + calm * 0.29 * sin(time * 1.34 - i * 0.24) + 0.39 * ice
		_arm(arm_l, Vector3(-0.31, 0, 0.35), calm)
		_arm(arm_r, Vector3(-0.31, 0, -0.35), calm)
	else:
		hips.position = hips.position.lerp(Vector3(0, 0.92, 0), calm)
		torso.rotation = torso.rotation.lerp(Vector3.ZERO, calm)
		head.rotation = head.rotation.lerp(Vector3(-0.13, 0, 0), calm)
		_arm(arm_l, Vector3(-0.32 - 0.24 * step, 0, 0.29), free)
		_arm(arm_r, Vector3(-0.32 + 0.24 * step, 0, -0.29), free)
		_cape.rotation = _cape.rotation.lerp(Vector3(0.18 * move_blend, 0, -0.09 * drag), free)
		_ring.rotation.z *= 1.0 - calm
		_collar.rotation.y *= 1.0 - calm
		_tongs.rotation *= 1.0 - calm
		_charm.rotation *= 1.0 - calm
		for chain in _chains:
			chain.rotation.z *= 1.0 - calm
	# Frost grows from the existing ice fist, first held between the mitts,
	# then inspected at arm's length by the monarch.
	if form < 3:
		_arm(arm_l, Vector3(-1.81, -0.41, -0.09), warm)
		_arm(arm_r, Vector3(-1.78, 0.37, 0.08), warm)
		head.rotation.x += warm * 0.39
	else:
		_arm(arm_r, Vector3(-1.55, -0.13, -0.34), warm)
		head.rotation = head.rotation.lerp(Vector3(0.25, -0.66, -0.08), warm)
	_gauntlet.scale = Vector3.ONE * (1.0 + 0.44 * ice)
	_gauntlet_mat.emission_energy_multiplier += 3.2 * ice


func _recall_pose(w: float) -> void:
	var drift: Node3D = props["drift"]
	var shoot: Node3D = props["shoot"]
	shoot.visible = false
	shoot.scale = Vector3.ONE
	drift.visible = w > 0.0 and recall_t > 0.67
	drift.scale = Vector3.ONE
	drift.position = Vector3.ZERO
	var sink := ease01((1.5 - recall_left) / 0.72) * w
	hips.visible = sink < 0.92
	var cover := ease01((recall_t - 0.67) / maxf(0.1, recall_t + recall_left - 2.17))
	# Draw the limbs beneath the snow while the hood stays at the surface.
	var tuck := ease01((cover - 0.39) / 0.56) * w
	hips.scale = Vector3.ONE * (1.0 - 0.42 * tuck - 0.41 * sink)
	if fx != null:
		fx.visible = hips.visible and tuck < 0.34
	if w <= 0.0:
		return
	var plant := ease01(recall_t / 1.04)
	var arc := sin(PI * plant)
	var sit := ease01((recall_t - 0.82) / 1.03)
	var lift := 0.82 * ease01((0.78 - recall_left) / 0.78)
	hips.position.y = lerpf(hips.position.y, 0.92 - 0.58 * sit + 0.36 * tuck - 0.32 * sink, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.37, -0.61, 0.22), sqrt(sit) * w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.48, 0.64, -0.24), sqrt(sit) * w)
	leg_l.position.y *= 1.0 - w
	leg_r.position.y *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(0.18 * arc, 0.43 * arc, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.23 * plant - 0.49 * sit + 0.37 * sink, 0.44 * arc, 0), w)
	_arm(arm_l, Vector3(-0.86 * sit + 0.59 * tuck, 0, 0.23 + 1.39 * arc - 0.27 * tuck), w)
	_arm(arm_r, Vector3(-0.49 - 0.43 * sit + 0.61 * tuck, 0, -0.25 + 0.31 * tuck), w)
	_cape.rotation.x = lerpf(_cape.rotation.x, 0.68 * sit, w)
	# Stand the snowshoes or snowflake upright beside her, then bury it.
	var at := Vector3(0.64 * plant + 0.35 * arc, 1.42 - 1.09 * plant + 0.39 * arc, -0.24 + 0.59 * plant)
	var local := (hips.transform * torso.transform).affine_inverse()
	_ring.position = _ring.position.lerp(local * at, w)
	_ring.rotation = _ring.rotation.lerp(Vector3(-0.18 * arc, -0.38 * arc, 0.22 * arc), w)
	_ring.scale *= 1.0 - 0.99 * ease01((cover - 0.36) / 0.38) * w
	drift.scale = Vector3(1.0, maxf(0.01, 0.94 * cover + 0.1 * sink), 1.0) * maxf(0.01, w)
	drift.position.y = lift * w


func _death_extra(d: float) -> void:
	# Lock the stride, then the reaching arm. Tip the whole pose about the toe.
	var freeze := ease01(d / 0.26)
	var tip := ease01((d - 0.39) / 0.34)
	var knock := sin(PI * ease01((d - 0.71) / 0.12))
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(0, 0.94 - 0.54 * tip + 0.045 * knock, 0.29 * tip)
	hips.rotation = Vector3(1.51 * tip - 0.07 * knock, 0, 0)
	torso.rotation = Vector3(0.08 * freeze, 0, 0)
	head.rotation = Vector3(-0.09 * freeze, 0, 0)
	leg_l.rotation = Vector3(-0.17, 0, 0.08)
	leg_r.rotation = Vector3(0.43, 0, -0.07)
	arm_l.rotation = Vector3(-0.38, 0, 0.33 + 1.94 * freeze)
	arm_r.rotation = Vector3(0.09, 0, -0.37)
	_belt.rotation = Vector3(0.14, 0.49 * freeze, 0.1)
	_cape.rotation = Vector3(0.17 - 0.27 * tip, 0, 0)
	_flap_l.rotation = Vector3(0, 0, 0.12)
	_flap_r.rotation = Vector3(0, 0, -0.12)
	_ring.rotation.z = 0.0
	_collar.rotation.y = 0.4 * freeze
	for chain in _chains:
		chain.rotation.z = 0.0
	var helmet := hips.transform * torso.transform * head.transform
	for i in _crest.size():
		var split := ease01((d - 0.67 - 0.022 * i) / 0.21)
		var side := -1.0 if i % 2 == 0 else 1.0
		var target := Vector3(side * (0.38 + 0.16 * i), 0.09, 0.84 + 0.12 * i)
		var p := (helmet * _crest[i].position).lerp(target, split)
		p.y += 0.24 * sin(PI * split)
		_crest[i].position = helmet.affine_inverse() * p
		_crest[i].rotation.z = side * 1.39 * split
	var shoot: Node3D = props["shoot"]
	var grow := ease01((d - 0.72) / 0.26)
	shoot.visible = grow > 0.0
	shoot.scale = Vector3.ONE * maxf(0.01, 1.57 * grow)
	shoot.position = Vector3(0.98, 0, 0.97)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
