extends "res://entities/models/cadence.gd"
## Siren Song, a skin for Cadence: the fins at her head open and close with her
## breath and flare on every note. The fins of the skirt hang on _fins (long
## behind, like a tail), her hair on _braid.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _fin_l: Node3D  ## The fin at the left of the head.
var _fin_r: Node3D  ## The right one.
var _crest: Node3D  ## The fin along the top.


func _build() -> void:
	super()
	_fin_l = pivot(Vector3(0.150, 0.01, -0.035), head)
	_fin_r = pivot(Vector3(-0.150, 0.01, -0.035), head)
	_crest = pivot(Vector3(0, 0.12, -0.10), head)
	acts_recall = true
	death_style = "kneel"
	foot_lift = 0.052
	lean = 0.23
	motion_style({
		"breath_rate": 1.55, "breath": 0.65, "sway_rate": 1.25, "sway": 0.5,
		"fidget": "sway", "fidget_every": 6.0, "fidget_len": 2.0,
		"bounce": 0.04, "hip_roll": 0.45, "swagger": 0.7, "nod": 0.12, "tilt": 0.2,
		"atk_lean": 0.2, "atk_twist": 0.5, "atk_follow": 4.5,
		"cast_snap": 2.8, "cast_accent": "rise", "cast_amp": 0.45,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.36) if dying else ease01(time / 0.32)
	var note := maxf(cast_env(), maxf(windup_blend, attack_kick))
	var free := live * (1.0 - ease01(note * 4.0))
	var rest := idle_weight() * free
	var swim := minf(stride_scale, 1.0) * free
	var tide := time * 1.48
	var drift := sin(tide) * rest
	var bank := sin(gait_phase - 0.3) * swim
	var trail := sin(gait_phase - 1.25) * swim
	var u := flourish_t()
	var play := flourish() * live
	var stroke := smoothstep(0.32, 0.57, u)
	var fan := play * smoothstep(0.31, 0.55, u)

	# Let the current catch the hips first. Counter-roll the planted legs.
	var roll := 0.105 * drift
	hips.rotation.z += roll
	leg_l.rotation.z -= roll
	leg_r.rotation.z -= roll
	torso.rotation.z += -0.24 * sin(tide - 0.45) * rest + 0.19 * bank - 0.13 * fan
	torso.rotation.y += -0.24 * rest + 0.18 * drift - 0.21 * trail
	torso.rotation.x += 0.085 * cos(tide) * rest + 0.105 * cos(gait_phase - 0.6) * swim
	head.rotation += Vector3(0.12 * rest - 0.21 * swim - 0.36 * fan,
			0.22 * rest + 0.15 * trail, 0.21 * sin(tide - 1.05) * rest - 0.16 * trail)

	# Lift the picking hand up the strings before sweeping back down.
	_arm(arm_l, Vector3(-1.04 + 0.08 * cos(tide), -0.48, 0.04), rest)
	_lyre.rotation = _lyre.rotation.lerp(Vector3(1.16, 0.31, 0.12 - 0.32 * fan), rest)
	_pluck(lerpf(0.26 + 0.035 * sin(tide * 2.0), 0.42 - 0.29 * stroke, play), rest)
	_arm(arm_l, Vector3(-1.18 + 0.17 * trail, 0.12, 0.49), swim)
	_arm(arm_r, Vector3(0.67 + 0.32 * trail, 0.0, -0.79 + 0.26 * bank), swim)

	var ripple := sin(tide - 1.55) * rest + trail
	_braid.rotation.z += 0.33 * ripple - 0.3 * fan
	var spread := 0.14 * ripple + 0.52 * fan + 0.33 * note * live
	_ears(0.09 * live + 0.42 * swim - spread, 0.13 * ripple + 0.32 * fan)
	_crest.rotation.x = 0.13 * ripple - 0.35 * swim + spread
	for i in range(3, 6):
		var side := float(4 - i)
		var lag := sin(gait_phase - 1.6 + side * 0.53) * swim
		_fins[i].rotation.x -= 0.42 * swim + 0.17 * lag + 0.45 * fan + 0.16 * note * live
		_fins[i].rotation.z = 0.19 * ripple + 0.19 * lag - side * (0.28 * fan + 0.15 * swim)


func _ears(sweep: float, lift: float) -> void:
	_fin_l.rotation = Vector3(0, sweep, lift)
	_fin_r.rotation = Vector3(0, -sweep, -lift)


## Aim in the shoulders' frame so the fingertip follows the moving sound box.
func _pluck(height: float, weight: float) -> void:
	var target := arm_l.transform * hand_l.transform * _lyre.transform * Vector3(-0.055, height, -0.025)
	var reach := target - arm_r.position
	_arm(arm_r, Vector3(-atan2(Vector2(reach.x, reach.z).length(), -reach.y),
			atan2(reach.x, reach.z), 0.0), weight)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("wave"):
		return
	var wave: Node3D = props["wave"]
	var curl: Node3D = props["wave/curl"]
	wave.visible = w > 0.0
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		wave.transform = Transform3D.IDENTITY
		curl.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.6, -0.7))
		return

	# Draw breath, then conduct the swell with the free hand.
	var t := recall_t
	var sing := smoothstep(0.08, 0.82, t)
	var swell := sin(t * 3.1)
	var exit := 1.5 - recall_left
	var break_over := smoothstep(0.05, 0.93, exit)
	var sink := smoothstep(0.82, 1.49, exit)
	var take := smoothstep(0.49, 0.91, exit)
	_arm(arm_r, Vector3(-0.72 - 2.03 * sing + 0.16 * swell, -0.24,
			-1.18 + 0.62 * sing + 0.16 * cos(t * 3.1)), w)
	_arm(arm_l, Vector3(-1.14 - 0.19 * swell, 0.12, 0.69), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 - 0.4 * sing + 0.41 * take,
			0.24 * swell, -0.18 + 0.13 * cos(t * 3.1)), w)
	head.rotation = head.rotation.lerp(Vector3(-0.53 * sing + 0.08 * swell, -0.27, 0.14), w)
	hips.position.y += 0.55 * take * w
	hips.position.z -= 0.21 * take * w
	_braid.rotation.z += 0.31 * swell * w
	_ears(lerpf(_fin_l.rotation.y, -0.42, w), lerpf(_fin_l.rotation.z, 0.33 + 0.12 * swell, w))
	for i in range(3, 6):
		_fins[i].rotation.x -= (0.36 + 0.19 * sin(t * 3.1 + i)) * w

	# The lip advances over her before the wall collapses to the floor.
	var size := w * (1.0 - sink)
	wave.visible = size > 0.14
	wave.scale = Vector3(0.95, 1.54 + 0.09 * swell, 1.0) * maxf(0.001, size * smoothstep(0.0, 1.2, t))
	wave.rotation = Vector3(0.045 * swell + 0.19 * break_over, 0.0, 0.074 * cos(t * 3.1))
	wave.position.z = 0.49 * break_over * w
	curl.rotation.x = -0.41 + 0.13 * swell + 1.82 * break_over
	curl.scale.z = 1.0 + 0.53 * break_over
	hips.visible = take * w < 0.86
	if fx != null:
		fx.visible = hips.visible


func _death_extra(d: float) -> void:
	super(d)
	var wilt := ease01(d / 0.41)
	var fold := smoothstep(0.27, 0.81, d)
	var slip := smoothstep(0.73, 0.99, d)
	# Keep the folded shins in place while she bows over the shell.
	# The full kneeling pitch would drive the held instrument underground.
	var bow := smoothstep(0.5, 0.9, d)
	var straighten := 0.76 * bow
	rotation.x -= straighten
	leg_l.rotation.x += straighten
	leg_r.rotation.x += straighten
	hips.position.y -= 0.31 * wilt
	torso.rotation.z += 0.46 * sin(PI * fold) - 0.29 * fold
	head.rotation.z += 0.38 * fold
	_ears(lerpf(_fin_l.rotation.y, 0.89, wilt), lerpf(_fin_l.rotation.z, -0.53, wilt))
	_crest.rotation.x = lerpf(_crest.rotation.x, -0.69, fold)
	for i in range(3, 6):
		_fins[i].rotation.x = lerpf(_fins[i].rotation.x, -1.18, wilt)
		_fins[i].rotation.z = (4 - i) * 0.61 * fold
	_arm(arm_l, Vector3(-0.96, -0.45, 0.06), wilt)
	_lyre.rotation = _lyre.rotation.lerp(Vector3(1.17, 0.31, 0.22), wilt)
	_pluck(0.34 - 0.18 * fold, wilt)
	_arm(arm_r, Vector3(0.42, 0.0, -0.55), slip)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
