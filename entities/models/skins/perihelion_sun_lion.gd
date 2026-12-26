extends "res://entities/models/perihelion.gd"
## Sun Lion, a skin for Perihelion: pivots and moves of its own. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins). Her mane of
## metal sun rays does what the default's halo and back plates do: it opens
## and grows with Heat Flare, Orbit Lock and every hit.

const MANE := 11

## Rays round the head, from low on her right over the top to low on her left.
## Each stands on its root along its own +Y: scale.y makes it longer,
## rotation.x > 0 lays it forward, < 0 back.
var _mane: Array[Node3D] = []
var _jaw: Node3D  ## The lion's lower jaw: rotation.x > 0 opens it.
var _shield: Node3D  ## The round sun shield outside her left forearm, face to +X.
var _cape: Array[Node3D] = []  ## Two joints, shoulders and knees: rotation.x > 0 lifts it back.
var _tail: Array[Node3D] = []  ## Three joints, the dark tuft on the last.


func _build() -> void:
	super()
	_jaw = pivot(Vector3(0, -0.085, 0.03), head)
	for i in MANE:
		var a := deg_to_rad(-140.0 + 28.0 * i)
		var ray := pivot(Vector3(sin(a) * 0.165, 0.03 + cos(a) * 0.165, -0.05), head)
		ray.rotation = Vector3(0, 0, -a)
		_mane.append(ray)
	_shield = pivot(Vector3(0.16, 0.17, 0.0), hand_l)
	_cape.append(pivot(Vector3(0, 0.7, -0.19), torso))
	_cape.append(pivot(Vector3(0, -0.58, -0.05), _cape[0]))
	_cape[0].rotation.x = 0.06
	_tail.append(pivot(Vector3(0.05, -0.02, -0.16), hips))
	_tail.append(pivot(Vector3(0.1, -0.24, -0.1), _tail[0]))
	_tail.append(pivot(Vector3(0.16, -0.14, 0.02), _tail[1]))
	acts_recall = true
	motion_style({
		"breath_rate": 1.75, "breath": 1.3, "sway_rate": 1.1, "sway": 0.6,
		"fidget": "bob", "fidget_every": 5.0, "fidget_len": 1.4, "bounce": 0.55,
		"hip_roll": 0.45, "swagger": 1.2, "nod": 0.15, "crouch": 0.12,
		"atk_lean": 0.4, "atk_twist": 0.0, "atk_follow": 3.8, "cast_snap": 3.4,
		"cast_accent": "snap", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	# How far the default's halo opens right now, 0 at rest.
	var fire := maxf(_halo.scale.x - 1.0, 0.0) + 0.35 * maxf(_plates[0].rotation.x - 0.05, 0.0)
	for i in MANE:
		var side := absf(i - 5) / 5.0
		var breath := 0.03 * sin(time * 2.0 - i * 0.55)
		_mane[i].scale = Vector3(1.0 + 0.2 * fire, 1.0 + breath + 0.75 * fire, 1.0)
		_mane[i].rotation.x = 0.05 * sin(time * 1.6 - side * 2.0) - 0.16 * run + 0.3 * fire
	_jaw.rotation.x = 0.03 * sin(time * 1.5) + 0.5 * clampf(fire * 1.6, 0.0, 1.0)
	var lag := gait_wave(-0.8) * run
	_cape[0].rotation = Vector3(0.06 + 0.34 * run + 0.05 * lag + 0.25 * fire, 0.06 * lag, 0.03 * sin(time * 1.2))
	_cape[1].rotation = Vector3(0.18 * run + 0.1 * gait_wave(-1.5) * run + 0.04 * sin(time * 1.6), 0.04 * lag, 0)
	for i in 3:
		_tail[i].rotation = Vector3(0.2 * run, 0.22 * sin(time * 1.7 - i * 0.9), 0.12 * sin(time * 1.3 - i * 0.7))
	_shield.rotation = Vector3.ZERO
	if dying:
		return
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(windup_blend, attack_kick)) * 4.0)
	var fast := ease01((run - 0.54) / 0.45)
	var roll := gait_wave(-0.42) * (1.0 - 0.62 * fast)
	var f := flourish_t()
	var yawn := flourish() * (1.0 - ease01((f - 0.57) / 0.17))
	var shake := flourish() * ease01((f - 0.63) / 0.12) * sin((f - 0.71) * 43.0)
	var proud := idle_weight()
	torso.rotation.x += free * (0.29 * fast - 0.13 * proud - 0.16 * yawn)
	torso.rotation.z += free * (0.16 * roll - 0.07 * proud)
	torso.rotation.y += free * (0.21 * proud + 0.11 * roll)
	head.rotation.x -= free * (0.09 * proud + 0.54 * yawn + 0.32 * fast)
	head.rotation.y += free * (0.49 * shake - 0.19 * proud)
	head.rotation.z += free * (0.21 * shake - 0.11 * roll)
	_arm(arm_l, Vector3(-0.18 - 0.46 * step - 0.3 * fast, 0, 0.22 + 0.27 * yawn), free)
	_arm(arm_r, Vector3(-0.24 + 0.55 * step - 0.39 * fast, 0, -0.15 - 0.49 * yawn), free)
	_jaw.rotation.x += 0.86 * yawn
	for i in MANE:
		var wave := sin(3.8 * time - i * 0.83)
		_mane[i].scale.y += 0.43 * yawn + 0.067 * wave
		_mane[i].rotation.x += 0.09 * wave - 0.23 * fast + 0.22 * shake
	_tail[0].rotation.y += 0.42 * sin(1.8 * time) * proud


# Both poses lower onto the forepaws. Keep the shield beside the left paw
# and let the cape trail along the hind legs instead of through the ground.
func _lion_rest(down: float, chin: float, w: float) -> void:
	var k := down * w
	var slope := 1.23 + 0.32 * chin
	hips.position = hips.position.lerp(Vector3(0, 0.24, -0.32), k)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(1.56, -0.13, 0.12), k)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.54, 0.09, -0.12), k)
	if k > 0.0:
		_feet_on_floor()
	torso.rotation = torso.rotation.lerp(Vector3(slope, 0, 0), k)
	head.rotation = head.rotation.lerp(Vector3(-1.26 + 0.21 * chin, 0, 0), k)
	_arm(arm_l, Vector3(-2.26 - 0.57 * chin, 0, -0.12 - 0.19 * chin), k)
	_arm(arm_r, Vector3(-2.28 - 0.57 * chin, 0, 0.15 + 0.23 * chin), k)
	_shield.rotation = Vector3(1.03 + 0.25 * chin, 0, 1.48) * k
	_cape[0].rotation = _cape[0].rotation.lerp(Vector3(0.22 - 0.32 * chin, 0, 0), k)
	_cape[1].rotation = _cape[1].rotation.lerp(Vector3(-0.10, 0, 0), k)
	for i in 3:
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(0.13, -0.36, 0.48), k)


func _recall_pose(w: float) -> void:
	var sun: Node3D = props["sun"]
	sun.visible = w > 0.0
	sun.scale = Vector3.ONE
	sun.position = Vector3.ZERO
	if w <= 0.0:
		return
	var turn := ease01(recall_t / 1.53)
	var down := ease01((recall_t - 1.43) / 1.27)
	var dusk := ease01(recall_t / maxf(0.1, recall_left + recall_t - 1.1))
	var chin := ease01((1.5 - recall_left) / 0.72)
	var rise := 0.81 * ease01((0.84 - recall_left) / 0.84)
	var stride_turn := sin(turn * TAU * 2.0) * w
	hips.rotation.y = lerp_angle(hips.rotation.y, turn * TAU, w)
	leg_l.position.y += 0.1 * maxf(0, stride_turn)
	leg_r.position.y += 0.1 * maxf(0, -stride_turn)
	_cape[0].rotation.y += 0.58 * sin(turn * PI) * w
	_lion_rest(down, chin, w)
	hips.position.y += rise * w
	head.rotation.y += 0.21 * sin(time * 1.7) * down * (1.0 - chin) * w
	_hot.emission_energy_multiplier *= 1.0 - 0.94 * dusk * w
	# Keep the centre behind her while the disc fills out and sets.
	var radius := 0.16 + 0.84 * ease01(recall_t / 1.32)
	sun.scale = Vector3.ONE.lerp(Vector3(radius, radius, 1.0), w)
	sun.position.z = -0.46 * down * w
	sun.position.y = (2.1 - 0.96 * dusk + rise - 1.2 * radius) * w


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation.x = 0.0
	var roar := sin(PI * ease01(d / 0.37))
	var knees := ease01((d - 0.19) / 0.31)
	var down := ease01((d - 0.41) / 0.35)
	hips.position = Vector3(0, 0.96 - 0.39 * knees, -0.1 * knees)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.76 * knees - 0.21 * roar, 0, 0)
	head.rotation = Vector3(-0.61 * roar - 0.55 * knees, 0, 0)
	leg_l.rotation = Vector3(1.21 * knees, 0, 0.11 * knees)
	leg_r.rotation = Vector3(1.23 * knees, 0, -0.11 * knees)
	arm_l.rotation = Vector3(-0.21 - 0.61 * knees, 0, 0.29 + 0.43 * roar)
	arm_r.rotation = Vector3(-0.31 - 0.54 * knees, 0, -0.29 - 0.43 * roar)
	_lion_rest(down, 1.0, 1.0)
	_jaw.rotation.x = 0.92 * roar
	# Burn from both cheeks to the crown. Only the last ridge is still
	# exposed by the time its light pulses.
	for i in MANE:
		var order := 10 - 2 * absi(i - 5) + (1 if i < 5 else 0)
		var burn := ease01((d - 0.32 - 0.04 * order - (0.12 if i == 5 else 0.0)) / 0.15)
		_mane[i].scale = Vector3.ONE.lerp(Vector3(0.28, 0.065, 0.34), burn)
		_mane[i].scale.y += 0.31 * roar
		_mane[i].rotation.x = 0.19 * roar - 0.31 * burn
	_hot.emission_energy_multiplier += 3.4 * sin(PI * ease01((d - 0.79) / 0.15))


func on_revive() -> void:
	super()
	_recall_pose(0.0)
