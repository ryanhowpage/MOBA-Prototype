extends "res://entities/models/sable.gd"
## Nightmare, a skin for Sable: a sleeper in a dark robe, then the robe grows
## eyes, then a horse of black mist with a crescent horn. The pivots hold parts
## of the skin's mesh (tools/voyager_meshes/skins/sable_nightmare.py).

## Where the robe's eyes sit: [parent, place, turn about Y and X in degrees, size].
const EYES := [
	["torso", Vector3(0.09, 0.47, 0.165), 20.0, 0.0, 1.0], ["torso", Vector3(-0.1, 0.36, 0.16), -22.0, 0.0, 0.8],
	["torso", Vector3(0.02, 0.24, 0.16), 4.0, 0.0, 0.62], ["cloak", Vector3(-0.15, -0.16, -0.1), 180.0, 0.0, 1.35],
	["cloak", Vector3(0.09, -0.34, -0.13), 180.0, 0.0, 1.8], ["cloak", Vector3(-0.17, -0.56, -0.16), 180.0, 0.0, 1.2],
	["cloak", Vector3(0.14, -0.7, -0.19), 180.0, 0.0, 1.0],
]

var _mask: Node3D  ## The horse's head over the sealed helmet (third form).
var _horse_jaw: Node3D  ## Its lower jaw, a child of `_mask`. Opens about X (third form).
var _mane: Node3D  ## The mane down its neck (third form). Swings about X and Z.
var _tail: Node3D  ## The horse's tail (third form). Swings about X.
var _cap: Node3D  ## The end of the sleeper's nightcap (first form). Swings about X and Z.
var _eyes: Array[Node3D] = []  ## The robe's eyes (second and third form), facing their own +Z. Scale Y to shut one.


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0.04, 0), head)
	_horse_jaw = pivot(Vector3(0, -0.02, 0.08), _mask)
	_mane = pivot(Vector3(0, 0.16, -0.08), _mask)
	_tail = pivot(Vector3(0, 0.1, -0.14), hips)
	_cap = pivot(Vector3(0, 0.2, -0.08), head)
	for e: Array in EYES:
		var eye := pivot(e[1], torso if e[0] == "torso" else _cloak)
		eye.rotation_degrees = Vector3(e[3], e[2], 0)
		_eyes.append(eye)
	acts_recall = true
	death_style = "power_down"
	stride = 0.46
	arm_swing = 0.11
	foot_lift = 0.055
	motion_style({
		"breath_rate": 1.44, "breath": 0.72, "sway_rate": 0.79, "sway": 0.46,
		"fidget": "tilt", "fidget_every": 6.2, "fidget_len": 2.29,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 1.0, "nod": 0.0, "crouch": 0.0,
		"atk_lean": 0.8, "atk_twist": 0.7, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "snap",
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_blade.scale = Vector3.ONE
	_knife.scale = Vector3.ONE
	var free := 1.0 - ease01(4.0 * maxf(maxf(windup_blend, attack_kick), cast_env()))
	var horse := form == 3
	var stare := ease01(flourish() * 2.8)
	var blink := smoothstep(0.61, 0.68, flourish_t()) * stare
	var sway := sin(time * 1.49) * (1.0 - stare)
	var lag := gait_wave(-0.91)
	var paw := pow(maxf(0.0, sin(time * 2.66)), 4.0) * idle_weight() * (1.0 - stare) if horse else 0.0
	var bound := pow(absf(cos(gait_phase)), 1.5) * move_blend if horse else 0.0
	_cap.rotation = Vector3(0.17 * sway + 0.34 * move_blend, 0, 0.34 * cos(time * 1.49) * (1.0 - stare) + 0.29 * lag)
	_mane.rotation = Vector3(0.33 * move_blend + 0.24 * paw, 0, 0.15 * sway + 0.24 * lag)
	_tail.rotation = Vector3(0.21 + 0.63 * move_blend + 0.21 * paw, 0, 0.39 * lag + 0.29 * sway)
	_horse_jaw.rotation.x = 0.09 + 0.36 * attack_kick + 0.38 * cast_env() + 0.23 * paw
	for i in _eyes.size():
		var phase := fmod(time * (0.18 + i * 0.019) + i * 0.37, 1.0)
		var open := smoothstep(0.035, 0.12, absf(phase - 0.5))
		_eyes[i].scale.y = lerpf(0.04 + 0.88 * open, 1.47, stare) * (1.0 - 0.98 * blink)
		_eyes[i].rotation.y = deg_to_rad(EYES[i][2]) + (1.0 - stare) * 0.29 * sin(time * 1.83 + i * 2.1)
	if dying or free <= 0.0:
		return
	hips.position.y += free * (0.18 * bound + 0.055 * stare - 0.043 * move_blend)
	hips.position.x += free * (0.056 * sway - 0.09 * paw)
	leg_l.rotation.x -= 0.73 * paw * free
	leg_l.position.y += 0.17 * paw * free
	# The planted foot keeps its pace. Hold the free one back just past the hip.
	leg_l.rotation.x += 0.17 * leg_pose().y * free
	leg_r.rotation.x += 0.17 * leg_pose(PI).y * free
	torso.rotation = torso.rotation.lerp(Vector3(0.24 * (1.0 - stare) + 0.27 * bound, -0.1 * sway, 0.21 * sway), free)
	head.rotation = head.rotation.lerp(Vector3(0.39 * (1.0 - stare) - 0.24 * bound - 0.32 * paw, 0.21 * sway, -0.18 * sway), free)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.21 + 0.17 * lag - 0.73 * bound, 0, 0.09 - 0.21 * sway), free)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.27 - 0.14 * lag - 0.51 * bound, 0, -0.1 - 0.21 * sway), free)
	_blade.rotation.x = lerpf(_blade.rotation.x, 0.33 * sway, free)
	_hold()


func _recall_pose(w: float) -> void:
	var dark: Node3D = props["dark"]
	var cover: Node3D = props["dark/cover"]
	dark.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var yawn := sin(PI * ease01(recall_t / 1.24))
	var pat := sin(2.0 * PI * clampf((recall_t - 0.88) / 1.05, 0.0, 1.0))
	var bend := ease01((recall_t - 0.73) / 0.58) * (1.0 - ease01((recall_t - 1.8) / 0.48))
	var lie := ease01((recall_t - 1.76) / 1.04)
	var tuck := ease01((recall_t - 2.54) / 0.94)
	var roll := ease01((recall_t - 3.1) / 0.86)
	var flat := ease01((1.5 - recall_left) / 0.6)
	var lift := ease01((1.0 - recall_left) / 1.0)
	var grow := ease01(recall_t / 0.81)
	var breathe := 0.021 * sin(3.3 * recall_t)
	dark.scale = Vector3(1.0 - 0.49 * lift, 1.0, 1.0 - 0.19 * lift) * maxf(0.001, grow * w)
	dark.rotation = Vector3(-0.84 * lift, 0.53 * lift, 0.68 * lift)
	dark.position = Vector3(0.16 * lift, 1.08 * lift, 0)
	cover.rotation.x = lerpf(-0.94 + 0.28 * pat, -0.28 + breathe, tuck) * (1.0 - flat) - 0.21 * lift
	cover.scale.z = 0.54 + 0.46 * tuck
	# The prop has stitched shut lids. Reveal them in order as the robe goes to sleep.
	_lids(dark, recall_t, 0)
	_lids(cover, recall_t, 4)
	var size := (1.0 - 0.26 * lie) * (1.0 - 0.996 * flat)
	hips.scale = Vector3.ONE * lerpf(1.0, size, w)
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.21 * bend - 0.75 * lie - 0.16 * flat, 0.05 * lie), w)
	var bed := Basis(Vector3.RIGHT, 1.51 * lie) * Basis(Vector3.UP, PI * lie - 1.32 * roll)
	hips.quaternion = hips.quaternion.normalized().slerp(bed.get_rotation_quaternion(), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.21 * yawn + 0.82 * bend + 0.16 * pat + 0.16 * roll, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.57 * yawn + 0.24 * tuck, 0.41 * roll, 0), w)
	_horse_jaw.rotation.x += 0.61 * yawn * w
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.32 - 1.56 * yawn - 0.63 * bend - 0.98 * tuck, -0.73 * tuck, 0.37), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.42 - 0.67 * bend - 0.77 * tuck, 0.74 * tuck, -0.31), w)
	reach_for(arm_r, Vector3(0, 0.75, 0.32), yawn * w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.54 * roll, 0, 0.68 * bend), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.32 * roll, 0, -0.68 * bend), w)
	_blade.scale = Vector3.ONE * (1.0 - 0.994 * grow * w)
	_knife.scale = _blade.scale
	_cloak.rotation.x = lerpf(_cloak.rotation.x, -0.22 * lie, w)
	for i in _eyes.size():
		_eyes[i].scale.y = lerpf(_eyes[i].scale.y, 1.0 - 0.98 * ease01((recall_t - 3.17 - 0.14 * i) / 0.33), w)
	if fx != null:
		fx.visible = w * tuck < 0.65


func _lids(sheet: Node3D, elapsed: float, first: int) -> void:
	var index := first
	for i in sheet.get_child_count():
		var stitch := sheet.get_child(i) as Node3D
		if stitch == null or stitch is MeshInstance3D or stitch == props["dark/cover"]:
			continue
		stitch.scale = Vector3.ONE * maxf(0.002, ease01((elapsed - 3.14 - 0.18 * index) / 0.31))
		index += 1


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var start := ease01(d / 0.115)
	var reach := ease01((d - 0.09) / 0.21)
	var sink := ease01((d - 0.29) / 0.41)
	var slump := ease01((d - 0.56) / 0.24)
	var last := sin(TAU * ease01((d - 0.69) / 0.205))
	hips.position = Vector3(0.04 * sink, hip_height + 0.11 * start - 0.91 * sink, 0)
	hips.rotation = Vector3(0, 0, 1.52 * sink)
	hips.scale = Vector3(1.0 - 0.32 * slump, 1.0 - 0.12 * slump, 1.0)
	torso.rotation = Vector3(0.27 - 0.46 * start + 0.47 * reach, 0, 0)
	head.rotation = Vector3(0.32 - 0.83 * start + 0.65 * slump, 0.34 * reach + 0.26 * last, 0)
	leg_l.rotation = Vector3(0.57 * sink, 0, 0.04 * sink)
	leg_r.rotation = Vector3(0.13 * sink, 0, -0.04 * sink)
	arm_l.rotation = Vector3(-0.19 - 1.63 * reach + 0.77 * slump, 0, 0.15 + 0.27 * start)
	arm_r.rotation = Vector3(-0.27 - 1.39 * reach, 0, -0.18 + 0.21 * slump)
	_horse_jaw.rotation.x = 0.48 * (start - sink)
	_cap.rotation = Vector3(-0.35 * start, 0, 0.43 * sink)
	_mane.rotation = Vector3(0.39 * reach, 0, -0.32 * sink)
	_tail.rotation = Vector3(0.13 + 0.41 * sink, 0, 0.12 * sink)
	_blade.scale = Vector3.ONE * (1.0 - 0.996 * reach)
	_knife.scale = _blade.scale
	_cloak.rotation = Vector3(0.41 * sink, 0, 0)
	for i in _eyes.size():
		var order := (i + 6) % 7
		var close := ease01((d - 0.39 - 0.077 * order) / 0.135)
		_eyes[i].scale.y = lerpf(1.0 + 0.58 * start, 0.025, close)
		_eyes[i].rotation.y = deg_to_rad(EYES[i][2]) + (0.69 * last if i == 0 else 0.0)
	if fx != null:
		fx.visible = d < 0.54


func on_revive() -> void:
	super()
	_recall_pose(0.0)
