extends "res://entities/models/sharkbite.gd"
## Bone Shark, a skin for Sharkbite: a fossil shark in both shapes. Jarvis and
## the javelins are part of this skin's own mesh (tools/voyager_meshes/skins),
## on the default rig's pivots, so they move as they always did.

var _chin: Node3D  ## Lower jaw on foot, hinged at the back: + on X opens it.
var _ribs_l: Node3D  ## Left ribs, hinged on the backbone: - on Y opens them.
var _ribs_r: Node3D  ## Right ribs: + on Y opens them.
var _dorsal: Node3D  ## The fin of bare rays on his back.
var _wrap: Node3D  ## The anchor chain across his chest.
var _spine_a: Node3D  ## The tail on foot, link by link from the hips ...
var _spine_b: Node3D
var _spine_c: Node3D  ## ... to the end that carries the tail fin.


func _build() -> void:
	super()
	_chin = pivot(Vector3(0, 0.012, -0.02), head)
	_chin.rotation.x = 0.16
	_ribs_l = pivot(Vector3(0.02, 0.47, -0.145), torso)
	_ribs_r = pivot(Vector3(-0.02, 0.47, -0.145), torso)
	_dorsal = pivot(Vector3(0, 0.52, -0.18), torso)
	_wrap = pivot(Vector3(-0.15, 0.735, 0), torso)
	_spine_a = pivot(Vector3(0, 0.01, -0.1), hips)
	_spine_b = pivot(Vector3(0, -0.11, -0.33) - _spine_a.position, _spine_a)
	_spine_c = pivot(Vector3(0, -0.05, -0.57) - Vector3(0, -0.11, -0.33), _spine_b)
	acts_recall = true
	step_scale = 0.82
	foot_lift = 0.155
	motion_style({
		"breath_rate": 2.4, "breath": 0.62, "sway_rate": 1.86, "sway": 0.5,
		"fidget": "twitch", "fidget_every": 6.4, "fidget_len": 1.2,
		"bounce": 0.55, "hip_roll": 0.09, "swagger": 1.8, "nod": -0.5, "crouch": 0.3, "tilt": 0.2,
		"atk_lean": 0.22, "atk_twist": 0.06, "atk_follow": 5.5,
		"cast_snap": 3.2, "cast_accent": "twist", "cast_amp": 0.08,
	})


## The bone Jarvis and javelins are in the sculpted body, so the default ones
## stay empty. The wake keeps its own ring.
func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	if sculpted == null:
		return
	for root in [_shark, _javelin, _sling]:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if mi != _wake:
				mi.mesh = null


func _pose(delta: float) -> void:
	_clear_fossil()
	super(delta)
	if time <= 0.0:
		# Original bind pose starts partway through the tail wave.
		_spine_b.rotation.y = 0.13 * sin(-0.7)
		_spine_c.rotation.y = 1.3 * 0.13 * sin(-1.4)
		return
	var run := minf(stride_scale, 1.0) * (1.0 - idle_weight())
	var strike := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var free := (1.0 - ease01(_form)) * (1.0 - ease01(3.0 * strike))
	var scent := sin(time * 1.86)
	var rattle := pow(absf(sin(gait_phase - 0.44)), 6.0) * run
	var ft := motion.fidget_t(time)
	var chatter := clampf((ft - 0.23) / 0.59, 0.0, 1.0)
	var gape := minf(1.0, 3.6 * flourish()) * (1.0 - smoothstep(0.82, 0.89, ft))
	var bite := gape * (0.82 - 0.68 * pow(sin(PI * 3.0 * chatter), 4.0))
	torso.rotation.x += free * (0.19 + 0.07 * scent - 0.11 * run)
	torso.rotation.y += free * (0.29 * gait_wave(0.46) - 0.18 * scent)
	head.rotation.x += free * (0.19 + 0.11 * sin(time * 3.72) - 0.28 * gape - 0.24 * run)
	head.rotation.z += free * (0.29 * scent - 0.21 * gait_wave(-0.47))
	_arm(arm_l, Vector3(-0.27 - 0.62 * gait_wave(), 0, 0.34 + 0.12 * scent), free)
	_point_spear(Vector3(-0.2, 1.0, 0.12), free * minf(1.0, 4.0 * flourish()))
	_chin.rotation.x = 0.16 + 0.055 * scent + bite + 0.21 * rattle + 0.38 * strike
	var click := smoothstep(-0.25, 0.35, sin(4.4 * time - 0.22))
	_ribs_l.rotation.y = -0.24 * click - 0.17 * rattle - 0.18 * gape
	_ribs_r.rotation.y = 0.24 * click + 0.17 * rattle + 0.18 * gape
	_dorsal.rotation.z = 0.26 * gait_wave(-0.7) + 0.08 * scent
	_wrap.rotation = Vector3(-0.34 * rattle, 0.23 * gait_wave(-0.83), 0.12 * scent + 0.18 * rattle)
	_spine_a.rotation = Vector3(0.11 * scent + 0.14 * run, _swim(run, 0.0), 0)
	_spine_b.rotation = Vector3(0, _swim(run, 0.86), 0)
	_spine_c.rotation = Vector3(0, 1.35 * _swim(run, 1.72), 0)
	if _shark.visible and not dying:
		_jaw.rotation.x += bite * 0.74
		_tail.rotation.y += 0.18 * _swim(run, 0.5)
		_tail_fin.rotation.y += 0.44 * _swim(run, 1.15)


func _swim(run: float, lag: float) -> float:
	return lerpf(0.23 * sin(time * 1.86 - lag), 0.51 * sin(gait_phase - lag), run)


# Keep the hand as the spear's parent while locking its point to the floor.
func _place_spear(target: Transform3D, w: float) -> void:
	var grip := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	_javelin.transform = _javelin.transform.interpolate_with(grip.affine_inverse() * target, w)


func _clear_fossil() -> void:
	if time <= 0.0 or _wrap == null:
		return
	hips.scale = Vector3.ONE
	head.position = Vector3(0, 0.66, 0)
	_wrap.position = Vector3(-0.15, 0.735, 0)
	_shark.rotation = Vector3.ZERO
	_shark.position.x = 0.0
	_shark.position.z = 0.0
	_shark.scale = Vector3.ONE
	_javelin.scale = Vector3.ONE
	if props.has("rift"):
		props["rift"].visible = false


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var mounted := _form >= 0.5
	var plant := smoothstep(0.43, 0.69, t)
	var circle := smoothstep(0.69, recall_t + left - 2.45, t)
	var dive := smoothstep(2.36, 1.21, left)
	var bank := sin(PI * circle)
	var angle := -TAU * circle
	var yaw := Basis(Vector3.UP, angle)
	var radius := 0.59 * smoothstep(0.52, 1.1, t) * (1.0 - 0.58 * dive)
	var center := Vector3(-0.23, 0, 0.10)
	var path := center + yaw * Vector3(radius, 0, 0)
	var rift: Node3D = props["rift"]
	var crack := smoothstep(3.03, 2.2, left) * smoothstep(0.69, 1.25, left)
	rift.visible = crack * w > 0.001
	rift.position = Vector3(0.05, 0, 0.35)
	rift.scale = Vector3(2.1 * crack, 1, 1.94) * maxf(0.001, crack * w)
	if mounted:
		# Transform rider and hull together about the same waterline.
		var tilt := Basis(Vector3.RIGHT, 1.37 * dive) * Basis(Vector3.BACK, 0.42 * bank)
		var hull := Transform3D(yaw * tilt, path + Vector3(0, 0.12 - 1.76 * dive * dive, 0))
		var size := 1.0 - 0.56 * smoothstep(0.0, 0.82, t) - 0.43 * smoothstep(0.67, 1.0, dive)
		hull.basis = hull.basis.scaled(Vector3.ONE * size)
		hips.transform = hips.transform.interpolate_with(hull * hips.transform, w)
		_shark.transform = _shark.transform.interpolate_with(hull * _shark.transform, w)
		_jaw.rotation.x += w * (0.32 * bank + 0.4 * dive)
		_tail.rotation.y += w * 0.4 * sin(t * 6.0)
		_tail_fin.rotation.y += w * 0.51 * sin(t * 6.0 - 1.0)
		_pec_l.rotation.z += 0.35 * w * bank
		_pec_r.rotation.z -= 0.35 * w * bank
		return
	var crouch := smoothstep(0.38, 1.14, t)
	var arch := 0.38 + 0.81 * crouch + 1.66 * dive
	var height := 0.92 - 0.38 * crouch + 0.08 * sin(t * 6.0) * bank - 1.36 * dive * dive
	var scale_in := 1.0 - 0.34 * crouch
	var pose := Transform3D(yaw * Basis(Vector3.RIGHT, arch) * Basis(Vector3.BACK, 0.35 * bank), path + Vector3(0, height, 0))
	pose.basis = pose.basis.scaled(Vector3.ONE * scale_in)
	hips.transform = hips.transform.interpolate_with(pose, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.08, 0.17 * bank, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.3 + 0.46 * dive, 0.13 * sin(t * 4.0), 0), w)
	_chin.rotation.x = lerpf(_chin.rotation.x, 0.36 + 0.21 * sin(t * 5.0), w)
	_arm(arm_r, Vector3(-1.86 + 1.71 * plant, 0, -0.26), w)
	_arm(arm_l, Vector3(-0.41 + 0.55 * crouch, 0, 0.65), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.36 * crouch, 0, 0.21), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.29 * crouch, 0, -0.21), w)
	_spine_a.rotation = _spine_a.rotation.lerp(Vector3(-1.17 * crouch, 0.42 * sin(t * 5.0), 0), w)
	_spine_b.rotation = _spine_b.rotation.lerp(Vector3(-0.25 * dive, 0.51 * sin(t * 5.0 - 0.85), 0), w)
	_spine_c.rotation = _spine_c.rotation.lerp(Vector3(-0.3 * dive, 0.53 * sin(t * 5.0 - 1.7), 0), w)
	var pull := smoothstep(1.16, 0.08, left)
	var spear := Transform3D(Basis(Vector3.RIGHT, PI), center + Vector3(0, 2.06 - 0.62 * plant + 1.16 * pull, 0))
	spear.basis = spear.basis.scaled(Vector3.ONE * (1.0 - 0.999 * smoothstep(0.55, 0.04, left)))
	_place_spear(spear, w * smoothstep(0.0, 0.43, t))


func _death_extra(d: float) -> void:
	# The bones settle in order, with the loose chain falling last.
	position.y = 0.0
	rotation = Vector3.ZERO
	var drop := smoothstep(0.12, 0.56, d)
	var skull := smoothstep(0.02, 0.38, d)
	var ribs := smoothstep(0.23, 0.68, d)
	var chain := smoothstep(0.52, 0.91, d)
	var snap := smoothstep(0.39, 0.5, d) * (1.0 - smoothstep(0.5, 0.55, d))
	var hop := sin(PI * clampf((d - 0.56) / 0.16, 0.0, 1.0))
	_shark.visible = _death_riding and d < 0.42
	_shark.position = Vector3(0, HOVER - 2.4 * smoothstep(0.0, 0.42, d), 0)
	_shark.rotation.x = 0.63 * smoothstep(0.0, 0.36, d)
	_sling.visible = false
	_splash_mesh.visible = false
	_fin_ring.visible = false
	_javelin.visible = not _death_riding
	var start := 2.18 if _death_riding else hip_height
	hips.position = Vector3(0, lerpf(start, 0.145, drop) + 0.058 * hop, -0.12 * drop)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.4 + (PI / 2.0 - 0.4) * drop, 0, 0)
	var frame := hips.transform * torso.transform
	var skull_pose := Transform3D(Basis(Vector3.RIGHT, -0.09 + 0.12 * snap), Vector3(0, 0.21 + 0.065 * snap, 0.98))
	head.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.66, 0)).interpolate_with(frame.affine_inverse() * skull_pose, skull)
	_chin.rotation.x = 0.13 + 0.57 * snap + 0.32 * (1.0 - skull)
	_ribs_l.rotation.y = -0.54 * ribs
	_ribs_r.rotation.y = 0.54 * ribs
	_dorsal.rotation.z = PI * 0.5 * ribs
	for side in [-1.0, 1.0]:
		var arm := arm_l if side > 0 else arm_r
		var leg := leg_l if side > 0 else leg_r
		arm.rotation = Vector3(-0.42 * (1.0 - ribs), 0, side * (0.23 + 0.42 * sin(PI * ribs)))
		leg.rotation = Vector3(PI * 0.5 * drop, side * -0.16 * drop, 0)
		leg.position.y = 0
	_spine_a.rotation = Vector3(0.21 * ribs, 0.0, 0)
	_spine_b.rotation = Vector3(-0.17 * ribs, 0, 0)
	_spine_c.rotation = Vector3(0, 0.42 * sin(PI * ribs), 0)
	var links := Transform3D(Basis(Vector3.BACK, 0.95), Vector3(0.49, 0.07, -0.23))
	_wrap.transform = Transform3D(Basis.IDENTITY, Vector3(-0.15, 0.735, 0)).interpolate_with(frame.affine_inverse() * links, chain)
	_wrap.position.z -= 0.47 * sin(PI * chain)
	_place_spear(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.57, 0.08, -0.6)), ribs)


func on_revive() -> void:
	super()
	_clear_fossil()
	_apply_form(0.0)
