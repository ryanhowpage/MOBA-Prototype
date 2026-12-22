extends ChampionModel
## Vigil, Fighter: a broad hull guard in square plate with a short shield on
## the left arm and a huge violet crystal fused in place of the right arm,
## cracks glowing up her neck. The crystal flares brighter through a fight:
## on a wind-up, on each hit and most on a cast. Idle: now and then she
## flexes the crystal fist, turning it over and glancing down at it. Each
## spell has its own hand-made pose:
##   Q Close the Gap: hunched behind the raised shield, driving in on the
##                    front foot with the crystal fist cocked low behind.
##   W Breakwater: feet set wide, she clangs the crystal fist into the face
##                 of her shield and the fist swells with light.
##   E Shard Lash: a backhand lash, the crystal arm whipping out across the
##                 body from the left shoulder to the right.
##   R Let It Take Me: arches back with the chest open and both arms flung
##                     down and out, head thrown back, as the crystal grows
##                     over her arm and every crack blazes.
## Death: the crystal fist cracks loose and the shield slips off her arm.

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.18

var _crystal_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _shield: Node3D
## Parts of the sculpted mesh that ride their own node: the left fist (turns
## with the shield's handle, stays on her arm when the shield falls), the two
## coat tails, the watch lamp on her hip and the medics' tag on her chest.
var _fist_l: Node3D
var _tail_l: Node3D
var _tail_r: Node3D
var _lamp: Node3D
var _tag: Node3D

const FIST_REST := Vector3(0, -0.62, 0)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	humanoid({"hip": 0.98, "hip_w": 0.15, "leg_w": 0.18, "torso_w": 0.56, "torso_h": 0.6, "torso_d": 0.32, "head_r": 0.0, "arm_w": 0.14, "arm_len": 0.62})
	# Motion: a hull guard's heavy, planted tread, deep slow breath; now and
	# then she sinks into her guard and brings the shield up. The crystal fist
	# drives through and follows long; every spell drives her forward.
	motion_style({
		"breath_rate": 1.5, "breath": 1.4, "sway_rate": 0.6, "sway": 0.9,
		"fidget": "settle", "fidget_every": 12.0, "fidget_len": 2.0,
		"bounce": 0.4, "hip_roll": 0.1, "swagger": 0.6, "nod": 0.3, "crouch": 0.2, "tilt": 0.2,
		"atk_lean": 0.7, "atk_twist": 0.5, "atk_follow": 2.9,
		"cast_snap": 1.9, "cast_accent": "lean", "cast_amp": 1.2,
	})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["shoulders", "shins", "bands"])
	stride = 0.45
	# Square helmet with a visor line.
	part(box(0.3, 0.32, 0.3), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.04, 0.04), mat_core, Vector3(0, 0.02, 0.16), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.58, 0.05, 0.34), mat_team, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Left pauldron and shield.
	part(sphere(0.17, 10), mat_hull, Vector3(0.36, 0.72, 0), Vector3.ZERO, Vector3(1, 0.7, 1), torso)
	_shield = pivot(Vector3.ZERO, hand_l)
	part(box(0.06, 0.55, 0.42), mat_hull, Vector3(0.08, 0.02, 0.1), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.02, 0.4, 0.04), mat_team, Vector3(0.12, 0.02, 0.1), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.02, 0.04, 0.3), mat_team, Vector3(0.12, 0.08, 0.1), Vector3.ZERO, Vector3.ONE, _shield)
	# The crystal arm: overlapping shards down the right arm to a big fist.
	_crystal_mat = glass_mat(DarkRelay.NEBULA.lightened(0.2), 0.85, 1.4)
	part(prism(0.22, 0.5, 0.2), _crystal_mat, Vector3(0, -0.2, 0), Vector3(180, 0, 0), Vector3.ONE, arm_r)
	part(prism(0.16, 0.34, 0.16), _crystal_mat, Vector3(-0.08, -0.05, 0.02), Vector3(160, 0, 20), Vector3.ONE, arm_r)
	part(box(0.26, 0.28, 0.26), _crystal_mat, Vector3(0, -0.08, 0), Vector3(30, 40, 10), Vector3.ONE, hand_r)
	part(prism(0.12, 0.3, 0.12), _crystal_mat, Vector3(-0.1, 0.25, 0), Vector3(0, 0, 25), Vector3.ONE, arm_r)
	# Cracks creeping up the neck.
	_crack_mat = DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.4), 1.5)
	part(box(0.02, 0.22, 0.02), _crack_mat, Vector3(-0.1, 0.78, 0.12), Vector3(0, 0, 18), Vector3.ONE, torso)
	part(box(0.02, 0.14, 0.02), _crack_mat, Vector3(-0.06, 0.86, 0.13), Vector3(0, 0, -25), Vector3.ONE, torso)
	# Loose pieces, last so no other node moves in the tree.
	_fist_l = pivot(Vector3.ZERO, hand_l)
	_tail_l = pivot(Vector3(0.11, 0.1, -0.19), hips)
	_tail_r = pivot(Vector3(-0.11, 0.1, -0.19), hips)
	_lamp = pivot(Vector3(-0.27, 0.09, -0.09), torso)
	_tag = pivot(Vector3(-0.16, 0.5, 0.235), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.9 - step * 0.2, 0, 0.15)
	var punch := attack_kick * 1.3 - windup_blend * 0.4
	arm_r.rotation = Vector3(-0.5 - punch, 0, -0.18)
	hand_r.position = FIST_REST
	hand_r.rotation = Vector3.ZERO
	hand_r.scale = Vector3.ONE
	_shield.position = Vector3.ZERO
	_shield.rotation = Vector3.ZERO
	var glow := 1.4 + windup_blend * 1.5 + attack_kick * 2.0
	var cracks := 0.0
	# Idle: every few seconds she lifts the crystal fist, turns it over and
	# glances down at it.
	var cycle := fmod(time, 7.5)
	var flex := sin(PI * clampf((cycle - 5.2) / 1.6, 0.0, 1.0)) * idle_weight() * (1.0 - windup_blend)
	if flex > 0.0:
		_arm(arm_r, Vector3(-1.25, 0.0, 0.25), flex)
		hand_r.rotation.y = 1.4 * sin(PI * clampf((cycle - 5.2) / 1.6, 0.0, 1.0)) * flex
		head.rotation.x += 0.3 * flex
		head.rotation.y -= 0.35 * flex
		glow += 0.8 * flex
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Close the Gap: hunched behind the raised shield, driving in
				# on the front foot, the crystal fist cocked low behind her.
				var go := ease01(t / 0.08)
				_arm(arm_l, Vector3(-1.55, 0.0, -0.4), go * w)
				_arm(arm_r, Vector3(0.6, 0.0, -0.3), go * w)
				torso.rotation.x += 0.38 * go * w
				torso.rotation.y += 0.2 * go * w
				head.rotation.x += 0.12 * go * w
				leg_l.rotation.x -= 0.5 * go * w
				leg_r.rotation.x += 0.42 * go * w
				hips.position.y -= 0.12 * go * w
				glow += 1.5 * w
			"W":
				# Breakwater: feet set wide, the crystal fist clangs into the
				# face of the shield held across her chest, and swells.
				var brace := ease01(t / 0.05)
				var clang := ease01((t - 0.05) / 0.05)
				_arm(arm_l, Vector3(-1.4, 0.0, -0.55), brace * w)
				_arm(arm_r, Vector3(lerpf(0.2, -1.25, clang), 0.0, lerpf(-0.3, 0.42, clang)), brace * w)
				_shield.rotation.y = -0.5 * brace * w
				leg_l.rotation.z = 0.2 * brace * w
				leg_r.rotation.z = -0.2 * brace * w
				hips.position.y -= 0.06 * brace * w
				torso.rotation.x += 0.1 * clang * w
				hand_r.scale = Vector3.ONE * (1.0 + 0.4 * clang * w)
				glow += 4.0 * clang * w
				cracks = 1.5 * clang * w
			"E":
				# Shard Lash: a backhand lash, the crystal arm whipping out
				# across the body from the left shoulder to the right.
				var cock := ease01(t / 0.05)
				var lash := ease01((t - 0.05) / 0.08)
				_arm(arm_r, Vector3(lerpf(-1.3, -1.5, lash), 0.0, lerpf(0.95, -1.05, lash)), cock * w)
				_arm(arm_l, Vector3(-0.35, 0.0, 0.5), cock * w)
				torso.rotation.y += lerpf(0.55, -0.5, lash) * cock * w
				hand_r.rotation.x = lerpf(0.0, -0.6, lash) * w
				leg_r.rotation.x += 0.2 * lash * w
				glow += 3.0 * w
			"R":
				# Let It Take Me: arches back with the chest open, both arms
				# flung down and out, head thrown back; the crystal grows over
				# her arm and every crack blazes. Then she leans into the run.
				var arch := ease01(t / 0.12)
				var go := ease01((t - 0.55) / 0.3)
				_arm(arm_l, Vector3(0.45, 0.0, 0.85), arch * w)
				_arm(arm_r, Vector3(0.45, 0.0, -0.85), arch * w)
				torso.rotation.x += lerpf(-0.42 * arch, 0.25, go) * w
				head.rotation.x += lerpf(-0.6 * arch, 0.1, go) * w
				leg_l.rotation.x -= 0.18 * arch * w
				leg_r.rotation.x += 0.18 * arch * w
				_shield.rotation.z = 0.35 * arch * w
				arm_r.scale = Vector3.ONE * (1.0 + 0.3 * arch * w)
				hand_r.scale = Vector3.ONE * (1.0 + 0.6 * arch * w)
				glow += 7.0 * arch * w
				cracks = 5.0 * arch * w
		_plant_feet()
	if not (cast_key == "R" and cast_pulse > 0.0):
		arm_r.scale = Vector3.ONE
	# Idle flourish (settle): sinking into her guard she brings the shield up
	# a hand's width and the cracks smolder (not over her own fist flex).
	var fw := flourish() * (1.0 - flex)
	_shield.position.y += 0.06 * fw
	_shield.rotation.y -= 0.25 * fw
	# The hand turns with the handle it holds, and lets go of it in death.
	_fist_l.transform = Transform3D.IDENTITY if dying else _shield.transform
	cracks += 0.8 * fw
	_crystal_mat.emission_energy_multiplier = glow
	_crack_mat.emission_energy_multiplier = glow + cracks


## Death: the crystal fist cracks off her arm and tumbles loose, and the
## shield slips off and turns flat.
func _death_extra(d: float) -> void:
	var snap := ease01((d - 0.15) / 0.35)
	hand_r.position = FIST_REST + Vector3(-0.12 * snap, 0.12 * snap, 0.16 * snap)
	hand_r.rotation = Vector3(0.9 * snap, 0.4 * snap, 0.6 * snap)
	var slip := ease01((d - 0.3) / 0.4)
	_shield.position = Vector3(0.1 * slip, -0.15 * slip, 0.0)
	_shield.rotation = Vector3(0.0, 0.0, 1.0 * slip)


## Keeps both feet on or above the floor: the legs have no knees, so a
## crouch has to come from spreading them; this lifts the hips back up by
## however far the lowest straight leg would reach below the ground.
func _plant_feet() -> void:
	hips.position.y = maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)))


## The hip height that keeps this leg's whole foot block on or above the
## floor: every corner of it (toe, heel and both sides, from the humanoid()
## foot size), not just the ankle, so a leg swung forward or out never
## sinks its toe into the floor.
func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y
