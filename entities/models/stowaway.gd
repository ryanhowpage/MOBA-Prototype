extends ChampionModel
## Stowaway, Assassin (Drifter): a small hooded scavenger in a patchwork
## suit of faded purple and grey panels stitched with magenta thread, mag-grip
## gloves with glowing pads, a deep hood with two magenta eye-lights in the
## dark, a cargo-strap harness and two hooked knives crossed on her back.
## Idle: a low crouch, glancing left and right. Walk: a quick, light step.
## Attack: alternating slashes with both hook knives. Q Gut Hook is two quick
## hook stabs; W Stow dives forward and curls up (the model hides while she
## rides, see Champion); E Jump Ship bursts up and pounces, knives first;
## R Breakout points a knife at the target, then lunges. Death: she curls up
## and the suit's lights go out one by one.

const GLOW := Color(0.88, 0.48, 1.0)

var _pad_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _thread_mat: StandardMaterial3D
var _knife_l: Node3D
var _knife_r: Node3D
## What hangs and swings on the sculpted mesh: the hood's point, the tarp tail
## behind her and the shipping tag on her left hip.
var _hood_tip: Node3D
var _tarp: Node3D
var _tag: Node3D
## Which hand slashes next (attacks alternate).
var _swing_right := true


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	var suit := DarkRelay.hull_mat(Color(0.3, 0.22, 0.34))
	DarkRelay.add_rim(suit, team_color, 0.04, 2.2)
	mat_hull = suit
	mat_trim = DarkRelay.hull_mat(Color(0.16, 0.14, 0.18))
	humanoid({"hip": 0.78, "hip_w": 0.09, "leg_w": 0.11, "torso_w": 0.32, "torso_h": 0.42, "torso_d": 0.2, "head_r": 0.0, "arm_w": 0.08, "arm_len": 0.5})
	stride = 0.55
	arm_swing = 0.3
	lean = 0.28
	foot_lift = 0.12
	# A skittish little scavenger: fast nervous breaths, glancing back over her
	# shoulder, scurrying low and quick, and every spell snaps forward.
	motion_style({
		"breath_rate": 3.4, "breath": 0.9, "sway_rate": 1.9, "sway": 0.3,
		"fidget": "glance", "fidget_every": 5.2, "fidget_len": 1.3,
		"bounce": 0.2, "swagger": 0.9, "nod": 0.7, "crouch": 0.8, "tilt": 0.4,
		"atk_lean": 0.5, "atk_twist": -0.6, "atk_follow": 6.0,
		"cast_snap": 3.4, "cast_accent": "snap", "cast_amp": 0.8,
	})
	_pad_mat = DarkRelay.glow_mat(GLOW, 1.8)
	_eye_mat = DarkRelay.glow_mat(GLOW.lightened(0.3), 2.4)
	_thread_mat = DarkRelay.glow_mat(GLOW, 1.0)
	var grey := DarkRelay.hull_mat(Color(0.42, 0.42, 0.46))
	var faded := DarkRelay.hull_mat(Color(0.38, 0.27, 0.44))
	# Patchwork panels over the torso, stitched with glowing thread.
	part(box(0.16, 0.16, 0.02), grey, Vector3(-0.07, 0.48, 0.105), Vector3(0, 0, 6), Vector3.ONE, torso)
	part(box(0.13, 0.12, 0.02), faded, Vector3(0.08, 0.36, 0.105), Vector3(0, 0, -8), Vector3.ONE, torso)
	part(box(0.012, 0.18, 0.022), _thread_mat, Vector3(0.005, 0.44, 0.11), Vector3(0, 0, 4), Vector3.ONE, torso)
	part(box(0.16, 0.012, 0.022), _thread_mat, Vector3(-0.07, 0.4, 0.11), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.04, 0.21), mat_team, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Cargo-strap harness: a diagonal strap with a buckle.
	part(box(0.05, 0.46, 0.02), mat_trim, Vector3(0, 0.4, 0.11), Vector3(0, 0, 32), Vector3.ONE, torso)
	part(box(0.05, 0.05, 0.03), grey, Vector3(0.0, 0.4, 0.125), Vector3.ZERO, Vector3.ONE, torso)
	# Two crossed knife sheaths and a small patched cargo pack on her back.
	for side in [-1.0, 1.0]:
		part(box(0.05, 0.32, 0.03), mat_trim, Vector3(0.0, 0.42, -0.115), Vector3(0, 0, 35 * side), Vector3.ONE, torso)
	part(box(0.18, 0.16, 0.08), grey, Vector3(0.0, 0.3, -0.14), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.012, 0.16, 0.082), _thread_mat, Vector3(0.03, 0.3, -0.14), Vector3.ZERO, Vector3.ONE, torso)
	# Deep hood: a rounded cowl pulled forward, open at the front over a dark
	# face with two magenta eye-lights.
	head.position.y += 0.1
	part(sphere(0.155, 14), faded, Vector3(0, 0.02, -0.05), Vector3.ZERO, Vector3(1.0, 1.05, 1.0), head)
	part(torus(0.1, 0.135, 16), faded, Vector3(0, 0.0, 0.07), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.15), head)
	part(sphere(0.105, 12), mat_trim, Vector3(0, -0.01, 0.05), Vector3.ZERO, Vector3(0.95, 1.0, 0.75), head)
	part(prism(0.14, 0.09, 0.12), faded, Vector3(0, 0.13, -0.12), Vector3(-55, 0, 0), Vector3.ONE, head)
	for side in [-1.0, 1.0]:
		part(sphere(0.022, 8), _eye_mat, Vector3(0.042 * side, 0.0, 0.125), Vector3.ZERO, Vector3(1.0, 0.7, 0.6), head)
	# Hood drape over the shoulders.
	part(box(0.36, 0.06, 0.24), faded, Vector3(0, 0.6, -0.01), Vector3(0, 0, 0), Vector3.ONE, torso)
	# Mag-grip gloves with glowing pads, and a hook knife in each hand.
	for arm in [arm_l, arm_r]:
		part(box(0.1, 0.09, 0.1), grey, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, arm)
	for hand in [hand_l, hand_r]:
		part(box(0.085, 0.08, 0.09), mat_trim, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, hand)
		part(box(0.07, 0.015, 0.07), _pad_mat, Vector3(0, -0.035, 0.02), Vector3.ZERO, Vector3.ONE, hand)
	_knife_l = pivot(Vector3(0, -0.03, 0.03), hand_l)
	_knife_r = pivot(Vector3(0, -0.03, 0.03), hand_r)
	for k in [_knife_l, _knife_r]:
		k.rotation_degrees = Vector3(70, 0, 0)
		_knife(k, 1.25)
	# Soft boots with patched toes.
	for leg in [leg_l, leg_r]:
		part(box(0.13, 0.12, 0.19), grey, Vector3(0, -0.72, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	# Last, so the nodes above keep their places.
	_hood_tip = pivot(Vector3(0, 0.12, -0.15), head)
	_tarp = pivot(Vector3(0, 0.15, -0.105), torso)
	_tag = pivot(Vector3(0.165, 0.12, 0.05), torso)


## A hooked knife along the pivot's -Y: grip, blade and a glowing hook edge.
func _knife(k: Node3D, s: float) -> void:
	part(cyl(0.015, 0.018, 0.1 * s, 6), mat_trim, Vector3(0, -0.05 * s, 0), Vector3.ZERO, Vector3.ONE, k)
	part(box(0.026, 0.22 * s, 0.055 * s), DarkRelay.hull_mat(Color(0.78, 0.76, 0.82)), Vector3(0, -0.2 * s, 0), Vector3.ZERO, Vector3.ONE, k)
	part(box(0.028, 0.2 * s, 0.012), _pad_mat, Vector3(0, -0.2 * s, 0.03 * s), Vector3.ZERO, Vector3.ONE, k)
	part(box(0.03, 0.08 * s, 0.035 * s), _pad_mat, Vector3(0, -0.32 * s, 0.035 * s), Vector3(-40, 0, 0), Vector3.ONE, k)


func on_attack() -> void:
	super.on_attack()
	_swing_right = not _swing_right


func on_revive() -> void:
	super.on_revive()
	visible = true


func _pose(delta: float) -> void:
	pose_humanoid()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Low crouch at rest, rising a little to a quick, light step.
	hips.position.y -= lerpf(0.08, 0.05, run)
	torso.rotation.x += lerpf(0.35, 0.22, run)
	head.rotation = Vector3(-torso.rotation.x * 0.7, 0, 0)
	arm_r.rotation = Vector3(lerpf(-0.6, -0.35, run) + gait_wave() * 0.3 * run, 0.0, -0.15)
	arm_l.rotation = Vector3(lerpf(-0.6, -0.35, run) - gait_wave() * 0.3 * run, 0.0, 0.15)
	# Idle: glances left, then right, knives ready.
	var cycle := fmod(time, 4.0)
	var idle_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	if cycle < 1.0:
		head.rotation.y += 0.6 * sin(PI * cycle) * idle_w
	elif cycle > 1.6 and cycle < 2.6:
		head.rotation.y -= 0.6 * sin(PI * (cycle - 1.6)) * idle_w
	# Attack: alternating slashes with each hook knife.
	var right := _swing_right
	_arm(arm_r, Vector3(-1.2, 0.0, -0.7), windup_blend)
	if attack_kick > 0.0:
		var slash := sin(PI * minf(attack_kick * 1.5, 1.0))
		var arm: Node3D = arm_r if right else arm_l
		arm.rotation = Vector3(-1.5 * slash - 0.3, 0.0, lerpf(-0.9, 0.6, slash) * (1.0 if right else -1.0))
		_arm(arm_l, Vector3(-0.9, 0.0, 0.5), slash * 0.6)
		torso.rotation.y += 0.35 * slash
	var glow := 1.8 + 0.8 * windup_blend
	if cast_pulse > 0.0:
		glow += _cast_pose()
	_pad_mat.emission_energy_multiplier = glow
	_thread_mat.emission_energy_multiplier = 0.8 + 0.3 * glow
	_eye_mat.emission_energy_multiplier = 2.0 + 0.4 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.14
	_hang()


## The tarp and the parcel tag stay on her belt and hang down from it however
## far she leans.
func _hang() -> void:
	_tarp.rotation.x = -torso.rotation.x * 0.85
	_tag.rotation.x = _tarp.rotation.x


## The ability poses, over the walk and idle. Returns extra glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Gut Hook: right stab, left stab, quick as a heartbeat.
			var first := sin(PI * clampf(t / 0.2, 0.0, 1.0))
			var second := sin(PI * clampf((t - 0.2) / 0.2, 0.0, 1.0))
			_arm(arm_r, Vector3(-1.7 * first, 0.0, -0.2), w)
			_arm(arm_l, Vector3(-1.7 * second, 0.0, 0.2), w)
			torso.rotation.y += (0.35 * first - 0.35 * second) * w
			return 2.5 * maxf(first, second) * w
		"W":
			# Stow: a forward dive, curling up tight.
			var dive := ease01(t / 0.25)
			hips.position.y -= 0.35 * dive * w
			torso.rotation.x += 1.0 * dive * w
			_arm(arm_l, Vector3(-2.6, 0.0, 0.3), dive * w)
			_arm(arm_r, Vector3(-2.6, 0.0, -0.3), dive * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.2, dive * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.2, dive * w)
			return 1.0 * w
		"E":
			# Jump Ship: bursts up and pounces, both knives first.
			var rise := sin(PI * clampf(t / 0.35, 0.0, 1.0))
			hips.position.y += 0.5 * rise * w
			torso.rotation.x += 0.5 * w
			_arm(arm_l, Vector3(-2.8 + 1.2 * ease01(t / 0.35), 0.0, 0.4), w)
			_arm(arm_r, Vector3(-2.8 + 1.2 * ease01(t / 0.35), 0.0, -0.4), w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.9, rise * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.5, rise * w)
			return 3.0 * w
		"R":
			# Breakout: points a knife at the target, then lunges after it.
			var point := ease01(t / 0.2)
			var lunge := ease01((t - 0.35) / 0.2)
			_arm(arm_r, Vector3(-1.57, 0.0, 0.0), point * w)
			head.rotation.y += 0.1 * point * w
			torso.rotation.x += 0.45 * lunge * w
			_arm(arm_l, Vector3(-1.9, 0.0, 0.5), lunge * w)
			return 3.5 * w
	return 0.0


## Death: she curls up and the suit's lights go out one by one (pads, then
## thread, then the eyes).
func _death_extra(d: float) -> void:
	var curl := ease01(d / 0.6)
	torso.rotation.x += 0.6 * curl
	_arm(arm_l, Vector3(-1.2, 0.0, 0.9), curl)
	_arm(arm_r, Vector3(-1.2, 0.0, -0.9), curl)
	_pad_mat.emission_energy_multiplier = 3.0 * (1.0 - ease01(d / 0.4))
	_thread_mat.emission_energy_multiplier = 1.5 * (1.0 - ease01((d - 0.3) / 0.4))
	_eye_mat.emission_energy_multiplier = 3.0 * (1.0 - ease01((d - 0.6) / 0.5))
	_hang()
