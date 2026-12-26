extends "res://entities/models/rime.gd"
## Frozen Knight, a skin for Rime: plate, a great helm and clear ice up his
## back. Pivots of its own, for the animators:
##   _plume     the frozen plume on the helm, from its socket
##   _tabard    the front of the tabard, from the belt: rotation.x swings it out
##   _tabard_b  the same behind

var _plume: Node3D
var _tabard: Node3D
var _tabard_b: Node3D


func _build() -> void:
	super()
	_plume = pivot(Vector3(0, 0.28, -0.015), head)
	_tabard = pivot(Vector3(0, 0.03, 0.262), torso)
	_tabard_b = pivot(Vector3(0, 0.03, -0.262), torso)
	acts_recall = true
	death_style = "crumple"
	foot_lift = 0.065
	arm_swing = 0.28
	lean = 0.035
	motion_style({
		"breath_rate": 1.2, "breath": 0.35, "sway_rate": 0.55, "sway": 0.2,
		"fidget": "chest", "fidget_every": 6.0, "fidget_len": 1.65,
		"bounce": 0.85, "hip_roll": 0.32, "swagger": 0.52, "nod": 0.35, "tilt": 0.27,
		"atk_lean": 0.6, "atk_twist": 0.3, "atk_recoil": 0.4, "atk_follow": 2.5,
		"cast_snap": 2.65, "cast_accent": "dip", "cast_amp": 0.55,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var swing := gait_wave(-0.6)
	var hit := sin(PI * attack_kick)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := (1.0 - ease01(3.0 * maxf(windup_blend, attack_kick))) * (1.0 - spell)
	var guard := idle_weight() * free
	# The visor turns in two catches. Only then does the shield come up.
	var watch := fposmod(time, 6.0)
	var look := ease01((watch - 0.55) / 0.43) + 0.32 * ease01((watch - 1.12) / 0.13)
	look -= 1.32 * ease01((watch - 2.85) / 0.71)
	var brace := ease01((watch - 1.7) / 0.52) - ease01((watch - 3.55) / 0.36)
	hips.position.x -= 0.035 * guard
	torso.rotation.y -= (0.24 + 0.11 * brace) * guard
	head.rotation = head.rotation.lerp(Vector3(0.06, 0.42 - 0.72 * look, -0.04), guard)
	_arm(arm_r, Vector3(-0.88 - 0.32 * brace, 0.76, -0.14), guard)
	_arm(arm_l, Vector3(-0.21, -0.18, 0.23), guard)

	# Strain against the ice, snap the free arm out, then turn the gauntlet in.
	var u := flourish_t()
	var f := ease01(1.8 * flourish()) * free
	var strain := ease01(u / 0.34)
	var snap := ease01((u - 0.35) / 0.065)
	var lock := ease01((u - 0.46) / 0.16)
	var jerk := (snap - lock) * f
	torso.rotation.y += (0.24 * strain - 0.48 * snap + 0.28 * lock) * f
	head.rotation.y += 0.46 * f
	head.rotation.x += 0.25 * lock * f
	arm_l.rotation += Vector3(-0.56 * strain - 0.42 * lock, -0.55 * lock, 0.21 * strain) * f
	arm_l.rotation += Vector3(0.84, 0.44, 0.73) * jerk
	_crystals.scale *= 1.0 + 0.42 * jerk

	# Ring briefly after each heel lands, with the plume following the ice.
	var phase := fposmod(gait_phase - PI * 0.5, PI)
	var ring := sin(phase * 6.0) * exp(-phase * 1.7) * move_blend
	_crystals.rotation.z += 0.24 * ring - 0.29 * jerk
	arm_r.rotation.x -= 0.23 * move_blend * free
	arm_l.rotation.z += 0.15 * move_blend * free
	_plume.rotation = Vector3(-0.12 * move_blend + 0.08 * swing + 0.16 * hit - 0.1 * windup_blend
			+ 0.18 * spell + 0.28 * jerk, 0, -0.15 * ring + 0.09 * look * guard)
	_tabard.rotation = Vector3(-torso.rotation.x - 0.23 * absf(swing) - 0.11 * stride_scale, 0, -torso.rotation.z)
	_tabard_b.rotation = Vector3(-torso.rotation.x * 0.6 + 0.19 * absf(swing) + 0.14 * stride_scale, 0, -torso.rotation.z)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var ice: Node3D = props["block"]
	ice.visible = w > 0.0
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		ice.scale = Vector3.ONE
		ice.position = Vector3.ZERO
		return

	# Bring the heater shield across first. The helm follows it down.
	var salute := ease01(recall_t / 0.62)
	var bow := ease01((recall_t - 0.55) / 0.85)
	var first := ease01((recall_t - 0.45) / 0.72)
	var middle := ease01((recall_t - 1.6) / maxf(0.6, (recall_t + recall_left - 4.0) * 0.58))
	var seal := ease01((2.64 - recall_left) / 0.84)
	var height := 0.29 * first + 0.35 * middle + 0.52 * seal
	var glide := ease01((1.8 - recall_left) / 0.47) - ease01((1.33 - recall_left) / 0.61)
	var lift := ease01((0.91 - recall_left) / 0.91)
	var drift := Vector3(0.21 * glide, 0.78 * lift, 0) * w
	var breath := sin(recall_t * 3.3) * (1.0 - seal)
	ice.position = drift
	var spread := 0.32 + 0.68 * ease01((recall_t - 0.45) / 0.28)
	ice.scale = Vector3(1.13 * spread, maxf(0.002, height), 1.24 * spread) * maxf(w, 0.001)
	ice.visible = height > 0.0
	hips.scale = Vector3.ONE * (1.0 - 0.1 * middle * w)
	hips.position = hips.position.lerp(Vector3(0, hip_height * hips.scale.y, 0), w) + drift
	hips.rotation *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(0.08 * bow, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.52 * bow - 0.13 * salute + 0.035 * breath, 0, 0), w)
	_arm(arm_r, Vector3(-0.68 - 0.55 * salute, 0.61 + 0.51 * salute, -0.08), w)
	_arm(arm_l, Vector3(-0.07, 0, 0.1), w)
	_plume.rotation = _plume.rotation.lerp(Vector3(-0.24 * bow + 0.06 * breath, 0, 0), w)
	_tabard.rotation *= 1.0 - w
	_tabard_b.rotation *= 1.0 - w
	if fx != null:
		fx.visible = middle * w < 0.95


func _death_extra(d: float) -> void:
	# Fling the shoulder ice off in one piece. Leave the empty suit at attention.
	var burst := ease01(d / 0.22)
	var shock := sin(PI * burst)
	_crystals.position += Vector3(0.77 * burst, 0.32 * shock, -0.16 * burst)
	_crystals.rotation.z = -2.3 * burst
	_crystals.scale = Vector3.ONE * (1.0 + 0.88 * shock - 0.999 * burst)
	for puff in _breath:
		puff.visible = false
	if fx != null:
		fx.visible = false

	# The visor drops alone, then the greaves splay and the cuirass folds over.
	var tip := ease01((d - 0.35) / 0.21)
	var buckle := ease01((d - 0.51) / 0.28)
	var fold := ease01((d - 0.61) / 0.27)
	var bounce := sin(PI * ease01((d - 0.87) / 0.12))
	position.y = 0.0
	hips.position = Vector3(0, hip_height * cos(1.44 * buckle) + 0.14 * buckle + 0.035 * bounce, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.44 * buckle, -0.38 * buckle, 0.3 * buckle)
	leg_r.rotation = Vector3(1.42 * buckle, 0.5 * buckle, -0.27 * buckle)
	torso.rotation = Vector3(-0.14 * shock + 1.44 * fold - 0.08 * bounce, -0.12 * fold, 0.08 * fold)
	head.rotation = Vector3(0.71 * tip - 0.52 * fold + 0.13 * bounce, 0.22 * tip, -0.14 * tip)
	arm_l.rotation = Vector3(-0.14 - 0.28 * shock, 0, 0.14 + 0.48 * shock + 0.97 * buckle)
	arm_r.rotation = Vector3(-0.32 - 0.29 * fold, 0.45, -0.17 - 0.26 * shock - 0.99 * buckle)
	_plume.rotation = Vector3(0.4 * shock - 0.32 * tip + 0.22 * bounce, 0, 0)
	_tabard.rotation = Vector3(-1.38 * buckle - 1.42 * fold, 0, 0)
	_tabard_b.rotation = Vector3(1.42 * buckle - 1.42 * fold, 0, 0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
