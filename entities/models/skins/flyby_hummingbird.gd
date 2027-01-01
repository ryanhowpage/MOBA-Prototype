extends "res://entities/models/flyby.gd"
## Hummingbird (Deep Space): Flyby. Pivots of the skin's own, for the animators.
## Her wings are the base model's `_wings` (0 right, 1 left; rotation.y sweeps
## them back, rotation.z lifts them) and the vine loops its `_rings`.

## The outer half of wing i, from the wrist. rotation.z bends the tip up
## (left: positive), rotation.y folds it back (left: positive).
var _tips: Array[Node3D] = []
var _tail: Node3D  ## The tail fan, at the small of her back. rotation.x lifts it (positive).
## Its five feathers, from her right to her left. rotation.z opens the fan.
var _fan: Array[Node3D] = []
var _throat: Node3D  ## The shimmering throat patch. A little scale makes it flash.


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		_tips.append(pivot(Vector3(0.17 * s, 0.12, -0.05), _wings[_tips.size()]))
	_tail = pivot(Vector3(0, 0.1, -0.1), torso)
	for i in 5:
		_fan.append(pivot(Vector3(0.022 * (i - 2), 0, -0.004 * absi(i - 2)), _tail))
	_throat = pivot(Vector3(0, 0.66, 0.08), torso)
	acts_recall = true
	motion_style({
		"breath_rate": 3.1, "breath": 0.25, "sway_rate": 1.8, "sway": 0.15,
		"fidget": "nod", "fidget_every": 6.4, "fidget_len": 1.35,
		"atk_lean": -0.3, "atk_twist": 0.24, "atk_follow": 3.65,
		"cast_snap": 3.2, "cast_accent": "hop", "cast_amp": 0.48,
	})


const BEAT := TAU * 8.4
const PETALS := ["flower/p1", "flower/p2", "flower/p3", "flower/p4", "flower/p5"]
var _last_beat := 0.0
var _last_bank := 0.0
var _last_chest := Vector3.ZERO
var _last_head := Vector3.ZERO
var _last_left := Vector3.ZERO
var _last_right := Vector3.ZERO
var _last_boot_l := Vector3.ZERO
var _last_boot_r := Vector3.ZERO
var _busy := 0.0  ## How much an ability holds her body, 0 to 1.


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_last_beat = time - delta
		_last_bank = hips.rotation.z
		_last_chest = torso.rotation
		_last_head = head.rotation
		_last_left = arm_l.rotation
		_last_right = arm_r.rotation
		_last_boot_l = leg_l.rotation
		_last_boot_r = leg_r.rotation
	super(delta)
	if time <= 0.0 or dying:
		return
	var fly := ease01(minf(stride_scale, 1.0))
	# Follows the ability instead of jumping to it, and stays for the whole
	# swing: the cast's pulse is over long before she lets go.
	_busy = move_toward(_busy, maxf(cast_env() if cast_pulse > 0.0 else 0.0, hold_w if hold == "swing" else 0.0), delta * 12.0)
	var action := maxf(ease01(maxf(attack_kick, windup_blend) / 0.38), ease01(_busy))
	var free := 1.0 - action
	var t := fposmod(time, 3.2)
	var dash := ease01((t - 0.42) / 0.19) - 1.85 * ease01((t - 1.24) / 0.23) + 0.85 * ease01((t - 2.31) / 0.18)
	var bank := sin(PI * ease01((t - 0.36) / 0.32)) - sin(PI * ease01((t - 1.17) / 0.36)) + sin(PI * ease01((t - 2.24) / 0.31))
	var still := (1.0 - fly) * (1.0 - recall_w)
	var sip := flourish()
	var dip := sip * ease01((0.88 - flourish_t()) / 0.32)
	var flash := sip * sin(PI * ease01((flourish_t() - 0.39) / 0.48))
	dash *= still * (1.0 - sip)
	bank *= still * (1.0 - sip)
	# The hips stop first. The head sights the next dart before the chest turns.
	hips.position = hips.position.lerp(Vector3(0.235 * dash, hip_height + 0.16 + 0.055 * fly + 0.035 * absf(bank) - 0.11 * dip, -0.09 * fly + 0.07 * dip), free)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0, -0.23 * bank), free)
	torso.rotation = torso.rotation.lerp(Vector3(0.18 + 0.65 * fly + 0.53 * dip, -0.19 * dash, 0.07 * dash), free)
	head.rotation = head.rotation.lerp(Vector3(-0.17 - 0.52 * fly + 0.43 * dip - 0.26 * flash, 0.4 * bank - 0.16 * dash, 0.14 * bank), free)
	_arm(arm_l, Vector3(-0.41 + 1.27 * fly - 0.34 * dip, -0.18, 0.69 - 0.28 * fly + 0.18 * bank), free)
	_arm(arm_r, Vector3(0.18 + 0.88 * fly - 0.59 * dip, 0.15, -0.54 - 0.16 * bank), free)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.26 + 0.84 * fly, 0, 0.08), free)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.49 + 0.75 * fly, 0, -0.055), free)
	leg_l.position.y *= action
	leg_r.position.y *= action
	# A brief spread-wing hold interrupts the otherwise continuous figure eight.
	var hold := still * ease01((t - 0.78) / 0.055) * ease01((1.06 - t) / 0.065)
	_beat(time * BEAT, hold, fly, bank, action)
	_tail.rotation = Vector3(0.31 + 0.48 * fly + 0.35 * dip + 0.24 * action, -0.25 * bank, 0.16 * dash)
	_fan_out(0.13 + 0.13 * still * (1.0 + sin(time * 3.9)) + 0.16 * absf(bank) + 0.14 * action)
	_throat.scale = Vector3.ONE * (1.0 + 0.48 * flash)
	_vines(time, fly, action)


func _vines(clock: float, fly: float, action: float) -> void:
	var turn := 1.33 * clock + 0.31 * sin(4.3 * clock) * fly + 0.5 * action
	_rings[0].rotation.y = turn
	_rings[1].rotation.y = -1.3 * turn


func _beat(phase: float, hold: float, fly: float, bank: float, action: float) -> void:
	var up := lerpf(sin(phase), 0.63, hold)
	var sweep := (1.0 - hold) * cos(phase)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var wing := Vector3(0.18 * sweep, side * (0.13 + 0.47 * sweep + 0.22 * fly), side * (0.77 * up - 0.26) + 0.16 * bank)
		_wings[i].rotation = wing.lerp(_wings[i].rotation, action)
		_tips[i].rotation = Vector3(0, side * (0.16 + 0.22 * sweep), side * (0.34 * up - 0.38 * sweep)) * (1.0 - 0.65 * action)


func _fan_out(spread: float) -> void:
	for i in 5:
		_fan[i].rotation.z = (i - 2) * spread


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var flower: Node3D = props["flower"]
	flower.visible = w > 0.0
	hips.scale = Vector3.ONE
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		flower.scale = Vector3.ONE
		return
	var grow := ease01(recall_t / 0.86)
	var dart := ease01((recall_t - 0.44) / 0.3) - 2.0 * ease01((recall_t - 1.19) / 0.37) + ease01((recall_t - 1.97) / 0.28)
	var enter := ease01((1.5 - recall_left) / 0.76)
	var close := ease01((1.03 - recall_left) / 0.63)
	var drop := ease01((0.42 - recall_left) / 0.42)
	var drink := ease01((recall_t - 2.32) / 0.48) * ease01((recall_left - 1.45) / 0.54)
	var pulse := 0.5 - 0.5 * cos((recall_t - 2.8) * 5.1)
	var bloom := ease01((recall_t - 2.6) / 0.58)
	var nod := 0.05 * sin(recall_t * 4.1) + 0.09 * drink * pulse
	flower.position = Vector3(0, -0.27 * drop, 0.98) * w
	var size := maxf(0.001, w * (1.0 - drop))
	flower.scale = Vector3(size, size * maxf(0.001, grow + 0.085 * sin(PI * ease01((recall_t - 0.75) / 0.37))), size)
	props["flower/bloom"].rotation = Vector3(nod + 0.56 * close, 0, -0.21 * dart) * w
	for i in 5:
		var opening := 0.66 * ease01((recall_t - 0.22 - 0.045 * i) / 0.65) + 0.69 * bloom
		props[PETALS[i]].rotation.x = (opening + 0.045 * sin(recall_t * 4.1 + i) * grow) * (1.0 - close) * w
	# Approach from outside the petals. The beak meets the trumpet before it opens.
	var perch := Vector3(0.57 * dart, 1.17 + 0.09 * sin(3.7 * recall_t) * (1.0 - drink) - 0.13 * drink + 0.035 * pulse, -0.31 + 0.11 * drink)
	hips.position = hips.position.lerp(perch.lerp(Vector3(0, 1.47, 0.92), enter), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, -0.49 * dart, -0.24 * dart), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.22 + 0.53 * drink + 0.62 * enter, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.11 - 0.42 * drink + 0.13 * pulse, -0.16 * dart, 0.14 * dart), w)
	_arm(arm_l, Vector3(0.25 + 0.61 * drink, 0, 0.76 - 0.55 * enter), w)
	_arm(arm_r, Vector3(0.31 + 0.55 * drink, 0, -0.76 + 0.55 * enter), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.56 + 0.44 * drink, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.77 + 0.34 * drink, w)
	_throat.scale = _throat.scale.lerp(Vector3.ONE * (1.0 + 0.38 * drink * pulse), w)
	hips.scale = Vector3.ONE * (1.0 - 0.997 * enter * w)
	hips.visible = enter * w < 0.96
	if fx != null:
		fx.visible = enter * w < 0.42


func _death_extra(d: float) -> void:
	# Lose lift over a few lengthening strokes. Integrate the slowing beat
	# from its phase at impact so it never reverses or starts over.
	var brake := clampf(d / 0.53, 0.0, 1.0)
	var elapsed := DEATH_TIME * 0.53 * (1.0 - pow(1.0 - brake, 3.0)) / 3.0
	var sink := ease01((d - 0.07) / 0.54)
	var roll := ease01((d - 0.22) / 0.5)
	var curl := ease01((d - 0.37) / 0.45)
	var reach := ease01(d / 0.23) * (1.0 - ease01((d - 0.34) / 0.33))
	var tuck := ease01((d - 0.51) / 0.45)
	var land := sin(PI * ease01((d - 0.61) / 0.17))
	var release := ease01(d / 0.36)
	position.y = 0.0
	rotation = Vector3.ZERO
	hips.position = Vector3.UP * hip_height + _fall_start
	hips.position = hips.position.lerp(Vector3(-0.22, 0.24, 0.12), sink)
	hips.position.y += 0.035 * land
	hips.rotation = Vector3(0, -0.44 * roll, _last_bank * (1.0 - release) + 1.49 * roll)
	torso.rotation = _last_chest.lerp(Vector3(0.27 + 0.31 * curl, 0.08, 0), release)
	head.rotation = _last_head.lerp(Vector3(-0.34 * reach + 0.38 * curl, 0.09, 0.05), release)
	leg_l.rotation = _last_boot_l.lerp(Vector3(-0.43 - 0.61 * curl, 0, 0.01), sink)
	leg_r.rotation = _last_boot_r.lerp(Vector3(-0.25 - 0.47 * curl, 0, 0.02), sink)
	_arm(arm_l, _last_left.lerp(Vector3(-0.99 - 1.15 * reach, -0.43 * curl, 0.68 * reach - 0.31 * curl), ease01(d / 0.21)), 1.0)
	_arm(arm_r, _last_right.lerp(Vector3(-1.29, 0.24, 0.22), release), 1.0)
	_beat((_last_beat + elapsed) * BEAT, 0.0, 0.0, 0.0, 0.0)
	# The lower wing trails along the floor. The upper one wraps over the chest.
	var under := ease01((d - 0.23) / 0.34)
	_wings[0].rotation = _wings[0].rotation.lerp(Vector3(0.21, -0.42, 1.98), under)
	_tips[0].rotation = _tips[0].rotation.lerp(Vector3(0, -0.15, 0.19), under)
	_wings[1].rotation = _wings[1].rotation.lerp(Vector3(-0.27, -1.05, -0.83), tuck)
	_tips[1].rotation = _tips[1].rotation.lerp(Vector3(-0.08, -0.36, -0.63), tuck)
	_tail.rotation = Vector3(0.38 + 0.51 * sink, -0.14 * roll, 0)
	_fan_out(lerpf(0.32, 0.065, sink))
	_throat.scale = Vector3.ONE * (1.0 + 0.18 * reach)
	_vines(_last_beat + elapsed, 0.0, 0.0)
	_ring_mat.emission_energy_multiplier = 1.8 * (1.0 - sink)
	_visor_mat.emission_energy_multiplier = VISOR_GLOW * (1.0 - curl)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
