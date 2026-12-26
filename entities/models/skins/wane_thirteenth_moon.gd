extends "res://entities/models/wane.gd"
## Thirteenth Moon, a skin for Wane: a navigator under a thin moon, then the
## moon's phases circling behind her, then a silver moon face looking down over
## her shoulders. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/wane_thirteenth_moon.py).

var _moon: Node3D  ## Every form. Facing +Z, above and behind her head: the thin moon, later the silver face.
var _phases: Node3D  ## The ring of moon phases (second and third form). Turns about Z.
var _moons: Array[Node3D] = []  ## Phase 0 (new) to 7, each on the middle of `_phases`: scale one to nothing to put it out (second and third form).
var _lid_l: Node3D  ## The silver face's left eyelid: rotate X 0 (half open) to 0.9 (shut) (third form).
var _lid_r: Node3D  ## Its right eyelid, the same way (third form).
var _cape: Node3D  ## The long cape on her back, in every form. Swings about X.
var _cape_low: Node3D  ## Its lower half, a child of `_cape`, in every form. Swings about X.


func _build() -> void:
	super()
	_moon = pivot(Vector3(0, 1.14, -0.24), torso)
	_phases = pivot(Vector3(0, 1.08, -0.28), torso)
	for i in 8:
		_moons.append(pivot(Vector3.ZERO, _phases))
	_lid_l = pivot(Vector3(0.145, 0.07, 0.1), _moon)
	_lid_r = pivot(Vector3(-0.145, 0.07, 0.1), _moon)
	_cape = pivot(Vector3(0, 0.66, -0.13), torso)
	_cape_low = pivot(Vector3(0, -0.66, -0.12), _cape)
	acts_recall = true
	motion_style({
		"breath_rate": 1.47, "breath": 0.72, "sway_rate": 0.83, "sway": 0.65,
		"fidget": "tilt", "fidget_every": 6.2, "fidget_len": 1.68,
		"bounce": 0.32, "hip_roll": 0.24, "swagger": 0.34, "nod": -0.1,
		"atk_lean": 0.3, "atk_twist": 0.1, "atk_recoil": 0.2, "atk_follow": 3.4,
		"cast_snap": 1.7, "cast_accent": "sway",
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var free := 1.0 - maxf(cast_env(), ease01(2.4 * maxf(windup_blend, attack_kick)))
	var still := idle_weight() * free
	var drift := sin(1.51 * time)
	var glance := ease01((sin(1.65 * time - 0.77) - 0.12) * 1.52) if form == 2 else 0.0
	var u := flourish_t()
	var hush := (ease01(u / 0.31) - ease01((u - 0.72) / 0.28)) * still
	var look := (-0.49 + 0.42 * drift + 1.78 * glance) * still * (1.0 - hush)
	var lag := gait_wave(-1.35)
	var run := move_blend
	var strike := cast_env() + sin(PI * attack_kick)
	torso.rotation = torso.rotation.lerp(Vector3(-0.12 + 0.22 * run + 0.23 * hush,
			0.29 + 0.52 * run + 0.13 * drift + 0.19 * glance, -0.14 + 0.08 * lag), free)
	head.rotation = head.rotation.lerp(Vector3(-0.36 + 0.41 * run + 0.45 * hush - 0.19 * glance,
			look - 0.76 * run - 0.36 * hush, 0.15 + 0.21 * glance - 0.23 * hush), free)
	_arm(arm_r, Vector3(-0.24 - 0.1 * lag, 0, -0.04), free)
	_arm(arm_l, Vector3(-0.57 + 0.22 * drift - 0.34 * run, -0.63, 0.31 - 0.3 * run), free)
	_arm(arm_r, Vector3(-2.03, 0.17, 0.71), hush)
	arm_r.scale = Vector3(1, 1.0 - 0.53 * hush, 1)
	hand_r.rotation.x = -0.98 * hush
	_sextant.rotation.x -= 0.47 * still * (1.0 - hush)
	_cape.rotation = Vector3(0.05 + 0.16 * run + 0.38 * strike, -0.23 * run, 0.08 * lag)
	_cape_low.rotation = Vector3(0.06 + 0.08 * drift + 0.14 * run + 0.27 * strike,
			-0.16 * run, 0.12 * gait_wave(-2.1))
	_phases.rotation = Vector3(-0.46, -0.54 * run, time * 0.61 - 0.21 * lag)
	_moon.position = Vector3(0.11 * lag, 1.14 + 0.046 * drift + 0.06 * strike, -0.24)
	_moon.rotation = Vector3(-0.29 + 0.38 * head.rotation.x, 0.63 * head.rotation.y - 0.19 * lag, 0.11 * drift)
	var blink := pow(maxf(sin(time * 1.72), 0.0), 86.0)
	_lid_l.rotation.x = 0.9 * blink + 0.24 * hush
	_lid_r.rotation.x = _lid_l.rotation.x


func _recall_pose(w: float) -> void:
	var disc: Node3D = props.get("moon")
	hips.scale = Vector3.ONE
	hips.visible = true
	_moon.scale = Vector3.ONE
	_phases.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if disc == null:
		return
	disc.visible = w > 0.0
	if w <= 0.0:
		_halo.visible = true
		for mote in _motes:
			mote.visible = true
		return
	var shade: Node3D = props["moon/shade"]
	var t := recall_t
	var open := ease01(t / 0.69)
	var turn := ease01((t - 0.56) / 1.12)
	var reach := ease01((t - 1.36) / 0.91)
	var phase := ease01((t - 2.2) / maxf(0.25, t + recall_left - 3.7))
	var thin := ease01((phase - 0.68) / 0.32)
	var dark := ease01((1.48 - recall_left) / 0.49)
	var lift := ease01((1.04 - recall_left) / 0.93)
	var vanish := ease01((0.37 - recall_left) / 0.32)
	var tide := sin(2.34 * t)
	# Collapse towards the last lit edge. Keep the disc centre anchored
	# while its local X axis contracts, then take the rim up with her.
	var edge := -0.55 * phase * (1.0 - thin)
	var radius := maxf(0.003, w * open * (1.0 - vanish))
	disc.basis = Basis(Vector3.RIGHT, -0.81) * Basis.from_scale(Vector3(1.0 - 0.964 * thin, 1, 1) * radius)
	disc.position = Vector3(0, 1.32 + 0.044 * tide + 0.82 * lift, -0.48) - disc.basis * Vector3(0, 1.15, -0.5)
	shade.position.x = 1.4 * (1.0 - phase) + 0.055 * (phase - dark)
	disc.visible = radius > 0.004
	hips.position = hips.position.lerp(Vector3(edge + 0.19 * sin(PI * turn), hip_height + 0.08 * reach + 0.24 * phase + 0.82 * lift, 0.14 * (1.0 - thin) - 0.48 * thin), w)
	hips.rotation.y = lerpf(hips.rotation.y, PI * turn, w)
	hips.scale = Vector3.ONE.lerp(Vector3(1.0 - 0.54 * phase, 1, 1.0 - 0.39 * phase) * (1.0 - 0.6 * phase - 0.397 * thin), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.13 * reach, 0.37 * sin(PI * turn), 0.06 * tide), w)
	head.rotation = head.rotation.lerp(Vector3(-0.37 - 0.09 * tide, 0.89 * sin(PI * turn), 0), w)
	_arm(arm_r, Vector3(-0.19 - 2.27 * reach + 0.09 * tide, 0, -0.97 + 0.61 * reach), w)
	_arm(arm_r, Vector3(-2.97, 0, 0.12), phase * w)
	_arm(arm_l, Vector3(-0.26, 0, 1.05 - 0.84 * turn), w)
	arm_r.scale.y = lerpf(arm_r.scale.y, 1, w)
	hand_r.rotation.x *= 1.0 - w
	_cape.rotation.x += 0.39 * sin(PI * turn) * w
	_moon.scale = Vector3.ONE * (1.0 - 0.997 * open * w)
	_phases.scale = _moon.scale
	hips.visible = thin * w < 0.96
	_halo.visible = open * w < 0.8
	if fx != null:
		fx.visible = open * w < 0.85
	for mote in _motes:
		mote.visible = open * w < 0.85


func _death_extra(d: float) -> void:
	super(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	var seek := ease01(d / 0.16)
	var lower := ease01((d - 0.16) / 0.2)
	var kneel := ease01((d - 0.28) / 0.26)
	var cover := ease01((d - 0.42) / 0.29)
	var rest := ease01((d - 0.65) / 0.29)
	var shut := ease01((d - 0.73) / 0.25)
	hips.position = Vector3(0, hip_height - 0.49 * kneel - 0.25 * rest, -0.16 * kneel)
	hips.rotation = Vector3(1.43 * rest, 0, 0)
	torso.rotation = Vector3(-0.23 * seek + 0.58 * kneel - 0.31 * rest, 0, 0)
	head.rotation = Vector3(-0.67 * seek + 1.12 * lower - 0.37 * rest, 0.84 * rest, 0)
	leg_l.rotation = Vector3(1.15 * (kneel - rest), 0, 0.14)
	leg_r.rotation = Vector3(1.31 * (kneel - rest), 0, -0.14)
	arm_r.scale = Vector3.ONE
	hand_r.rotation = Vector3.ZERO
	arm_r.rotation = Vector3(-0.32 - 1.01 * (seek - lower) - 2.39 * cover, 0, -0.23 - 0.44 * (cover - rest))
	arm_l.rotation = Vector3(-0.6 + 0.49 * lower - 2.58 * cover, 0, 0.28 + 0.54 * (cover - rest))
	_cape.rotation = Vector3(3.26 * cover, 0, 0)
	_cape_low.rotation = Vector3(1.31 * ease01((d - 0.56) / 0.27), 0, 0)
	_phases.scale = Vector3.ONE * (1.0 - 0.997 * lower)
	# Keep the watching face above the cloak as the torso folds forward.
	var body := hips.transform * torso.transform
	_moon.position = _moon.position.lerp(body.affine_inverse() * Vector3(0, 1.95 - 1.18 * rest, 0.38 * rest), kneel)
	_moon.rotation = Vector3(-0.32 - torso.rotation.x - hips.rotation.x - 0.41 * rest, 0, 0)
	_moon.scale = Vector3.ONE * (1.0 - (0.997 if form != 3 else 0.24) * lower)
	_lid_l.rotation.x = 1.08 * shut
	_lid_r.rotation.x = 1.08 * shut


func on_revive() -> void:
	super()
	_recall_pose(0.0)
	arm_r.scale = Vector3.ONE
	hand_r.rotation = Vector3.ZERO
