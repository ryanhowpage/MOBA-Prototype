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
	acts_entrance = true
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


func _strike_variant() -> bool:
	return _swing_right != _preview_hit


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
	# Keep the export pose. The sculpt already has bent knees at rest.
	hips.position.y -= lerpf(0.08, 0.05, run)
	torso.rotation.x += lerpf(0.35, 0.22, run)
	if time > 0.0:
		var live := ease01(time / 0.22)
		hips.position.y += lerpf(0.08, 0.05, run) * live
		torso.rotation.x -= lerpf(0.21, 0.13, run) * live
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
	# Load the next hand. on_attack flips _swing_right exactly at contact.
	var trailing := time > 0.0 and not dying
	if time > 0.0:
		hand_l.rotation = Vector3.ZERO
		hand_r.rotation = Vector3.ZERO
		if sculpted != null:
			sculpted.stiff.erase(arm_l)
			sculpted.stiff.erase(arm_r)
	if trailing:
		var side := -1.0 if _strike_variant() else 1.0
		# The final sixth of the decaying blend outlasts the attack kick.
		# Ignore that tail so it cannot start a second, wrong-handed draw.
		var draw := ease01((windup_blend - 0.18) / 0.52) if attack_kick <= 0.0 else 0.0
		var free := 1.0 - cast_env()
		var hit := ease01(attack_kick / 0.68) * (1.0 - draw)
		if hit * free > 0.0:
			_hook_strike(side, hit * free, 1.0, ease01((1.0 - attack_kick) / 0.52))
		if draw * free > 0.0:
			_hook_strike(-side, draw * free, 0.92 * ease01((windup_blend - 0.48) / 0.52), 0.0)
		_trailing_cloth(run, side * sin(PI * attack_kick) * free)
	var glow := 1.8 + 0.8 * windup_blend
	if cast_pulse > 0.0:
		glow += _cast_pose()
	_pad_mat.emission_energy_multiplier = glow
	_thread_mat.emission_energy_multiplier = 0.8 + 0.3 * glow
	_eye_mat.emission_energy_multiplier = 2.0 + 0.4 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.14
	_hang(_tarp.rotation.x if trailing else 0.0, _tag.rotation.x if trailing else 0.0)


# Blend a cancelled draw out on the same hand. At high attack speed
# the next draw can start as the opposite arm finishes its follow-through.
func _hook_strike(side: float, weight: float, swing: float, through: float) -> void:
	var blade := arm_l if side > 0.0 else arm_r
	var grip := hand_l if side > 0.0 else hand_r
	var guard := arm_r if side > 0.0 else arm_l
	# Plant the lead foot before the cut. The rear foot stays put.
	var step_in := 0.38 * weight * (1.0 - move_blend)
	hips.position.z += step_in
	hips.position.y -= 0.071 * weight * (1.0 - move_blend)
	var rear := leg_r if side > 0.0 else leg_l
	rear.rotation.x += asin(step_in / 0.78)
	var lead := leg_l if side > 0.0 else leg_r
	lead.position.y += 0.09 * sin(PI * weight) * (1.0 - move_blend)
	var twist := side * lerpf(0.55, -0.88, swing)
	var lean_in := lerpf(0.19, 0.86, swing)
	var chest := Basis(Vector3.RIGHT, lean_in) * Basis(Vector3.UP, twist)
	# The coat rig can carry scale. Blend rotations without feeding a
	# scaled basis into slerp or altering the authored joint scale.
	torso.quaternion = torso.quaternion.normalized().slerp(chest.get_rotation_quaternion(), weight).normalized()
	# The common rig adds its own attack lean and twist after _pose.
	var wind := windup_blend * (1.0 - attack_kick)
	if motion != null:
		torso.rotation.x -= weight * (motion.atk_lean * (0.12 * wind + 0.14 * attack_kick) - motion.atk_recoil * 0.12 * attack_kick)
		torso.rotation.y -= weight * motion.atk_twist * (-0.3 * wind + 0.4 * attack_kick)
		hips.position.z += weight * motion.atk_recoil * 0.05 * attack_kick
	head.rotation.y = lerpf(head.rotation.y, -twist * 0.8, weight)
	head.rotation.x = lerpf(head.rotation.x, -lean_in * 0.7, weight)
	# Aim the blade's -Y downrange, with the hooked +Z edge facing
	# across the cut. Turn the whole glove so the grip stays inside it.
	var sweep := side * (lerpf(1.44, -0.085, swing) - 0.76 * through)
	var reach := Basis(Vector3.UP, sweep) * Basis(Vector3.RIGHT, -1.73 + 0.13 * through)
	var cut := (chest.inverse() * reach).get_rotation_quaternion()
	blade.quaternion = blade.quaternion.normalized().slerp(cut, weight).normalized()
	var hold := Quaternion(Vector3.UP, -side * PI * 0.5) * Quaternion(Vector3.RIGHT, deg_to_rad(-70.0))
	grip.quaternion = Quaternion.IDENTITY.slerp(hold.normalized(), weight).normalized()
	_arm(guard, Vector3(0.42, 0.0, -0.72 * side), weight)
	if sculpted != null:
		sculpted.stiff[blade] = weight


## The tarp and the parcel tag stay on her belt and hang down from it however
## far she leans; the swings (radians) come on top.
func _hang(tarp_swing := 0.0, tag_swing := 0.0) -> void:
	_tarp.rotation.x = tarp_swing - torso.rotation.x * 0.85
	_tag.rotation.x = tag_swing - torso.rotation.x * 0.85


func _trailing_cloth(run: float, cut: float) -> void:
	var beat := sin(gait_phase - 0.64) * run
	var glance := flourish() * sin(TAU * flourish_t())
	var rush := sin(TAU * cast_t()) * cast_pulse
	var stream := ease01(cast_t() / 0.17) * cast_env() if cast_pulse > 0.0 else 0.0
	_hood_tip.rotation = Vector3(0.24 * beat + 0.39 * rush,
			-0.38 * head.rotation.y + 0.46 * cut, 0.34 * glance - 0.27 * beat)
	_tarp.rotation = Vector3(0.52 * run + 0.12 * beat + 0.58 * stream + 0.32 * absf(cut),
			0.35 * beat - 0.56 * cut, -0.31 * rush + 0.18 * glance)
	_tag.rotation = Vector3(-0.48 * beat + 0.53 * rush, 0, 0.44 * cut + 0.16 * glance)
	arm_l.rotation.z += 0.32 * flourish()


## The ability poses, over the walk and idle. Returns extra glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Gut Hook: right stab, left stab, quick as a heartbeat.
			var first := sin(PI * clampf(t / 0.19, 0.0, 1.0))
			var second := sin(PI * clampf((t - 0.13) / 0.23, 0.0, 1.0))
			_arm(arm_r, Vector3(-1.87, 0.0, -0.22), first * w)
			_arm(arm_l, Vector3(-1.87, 0.0, 0.22), second * w)
			torso.rotation.y += (0.5 * first - 0.5 * second) * w
			hips.position.z += 0.11 * (first + second) * w
			return 2.5 * maxf(first, second) * w
		"W":
			# Stow: a forward dive, curling up tight.
			var dive := ease01(t / 0.18) * w
			var tuck := sin(PI * t) * dive
			hips.position.y -= 0.18 * dive
			hips.position.z += 0.24 * dive
			torso.rotation.x += 0.65 * dive + 0.09 * tuck
			head.rotation.x -= 0.87 * dive
			head.rotation.y += 0.22 * dive
			_arm(arm_l, Vector3(-1.94 + 0.42 * tuck, 0.0, 0.68), dive)
			_arm(arm_r, Vector3(-1.94 + 0.42 * tuck, 0.0, -0.68), dive)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.84, dive)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.66, dive)
			return 1.0 * w
		"E":
			# Jump Ship: bursts up and pounces, both knives first.
			var rise := sin(PI * clampf(t / 0.46, 0.0, 1.0))
			var leap := ease01(t / 0.14) * w
			var pounce := ease01((t - 0.075) / 0.125)
			hips.position.y += 0.5 * rise * w
			hips.position.z += 0.19 * leap
			torso.rotation.x += 0.52 * leap
			head.rotation.x -= 0.44 * leap
			_arm(arm_l, Vector3(-2.75 + 0.85 * pounce, 0.0, 0.63), leap)
			_arm(arm_r, Vector3(-2.75 + 0.85 * pounce, 0.0, -0.63), leap)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.9, rise * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.5, rise * w)
			return 3.0 * w
		"R":
			# Breakout: points a knife at the target, then lunges after it.
			var point := ease01(t / 0.085)
			var lunge := ease01((t - 0.085) / 0.115)
			var sweep := sin(PI * clampf((t - 0.2) / 0.62, 0.0, 1.0))
			_arm(arm_r, Vector3(-1.65 - 0.34 * lunge, 0, -0.96 * sweep), point * w)
			hips.position.z += 0.34 * lunge * w
			torso.rotation.y += (0.61 * point - 1.17 * lunge) * w
			head.rotation.y -= (0.49 * point - 0.95 * lunge) * w
			torso.rotation.x += 0.54 * lunge * w
			head.rotation.x -= 0.45 * lunge * w
			_arm(arm_l, Vector3(-2.07, 0.0, 0.42 + 0.61 * sweep), lunge * w)
			leg_l.rotation.x -= 0.43 * lunge * w
			leg_r.rotation.x += 0.49 * lunge * w
			return 3.5 * w
	return 0.0


## Death: she curls up and the suit's lights go out one by one (pads, then
## thread, then the eyes).
func _death_extra(d: float) -> void:
	var custom := skin_id == "stowaway_thing_in_the_walls"
	var curl := ease01(d / 0.6) if custom else ease01(d / 0.47)
	# Curl through the shoulders while keeping the hood opening facing out.
	var settle := ease01((d - 0.34) / 0.53) if custom else ease01((d - 0.19) / 0.54)
	torso.rotation = Vector3(lerpf(0.14, 0.54, curl), 0.04 * curl, 0)
	head.rotation = head.rotation.lerp(Vector3(-0.31, 0.26, -0.04), curl)
	hips.position.y = lerpf(hips.position.y, 0.23, settle)
	_hood_tip.rotation = Vector3(0.42 * curl, lerpf(-0.38 * head.rotation.y, 0.18, settle), 0.33 * settle)
	_tarp.rotation = Vector3(0, 0.21 * settle, 0)
	_tag.rotation = Vector3(0, 0, 0.28 * settle)
	_arm(arm_l, Vector3(-1.02, 0.0, -0.22), curl)
	_arm(arm_r, Vector3(-0.66, 0.0, 0.16), curl)
	# These three channels have their own sequence. _pose restores them on revive.
	_death_glow.erase(_pad_mat)
	_death_glow.erase(_thread_mat)
	_death_glow.erase(_eye_mat)
	_pad_mat.emission_energy_multiplier = 3.0 * (1.0 - ease01(d / 0.4))
	_thread_mat.emission_energy_multiplier = 1.5 * (1.0 - ease01((d - 0.3) / 0.4))
	_eye_mat.emission_energy_multiplier = 3.0 * (1.0 - ease01((d - 0.6) / 0.4))
	_hang(0.87 * curl, -0.53 * curl)
	if custom:
		_hood_tip.rotation.y = 0.18 * settle
		return
	# Roll the tucked knees and shoulder together. The upper hand trails the fall.
	var tilt := PI * 0.5 * settle
	var knock := sin(PI * ease01((d - 0.73) / 0.16))
	hips.rotation = Vector3(0, 0.18 * settle, tilt - 0.08 * knock)
	hips.position.y = lerpf(hip_height, 0.33, curl) + 0.04 * knock
	var brace := sin(PI * ease01(d / 0.53))
	hips.position.y += 0.12 * brace - 0.035 * sin(PI * settle)
	if skin_id == "stowaway_scarecrow" or skin_id == "stowaway_suitcase_monster":
		hips.position.y += 0.085 * curl
	hips.position.x = -0.35 * settle
	leg_l.rotation = Vector3(-0.98 * curl, 0, 0.12 * curl)
	leg_r.rotation = Vector3(-1.18 * curl, 0, -0.1 * curl)
	arm_l.rotation.z += 0.48 * sin(PI * settle)
	_fade_glow(1.0 - curl)


## Slip under the sightline, spread the hooks and peek out from under the hood.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var slip := ease01((t - 0.09) / 0.28)
	var spread := ease01((t - 0.19) / 0.32)
	var peek := ease01((t - 0.37) / 0.26)
	var twitch := sin(PI * ease01((t - 0.51) / 0.28))
	var breath := 0.035 * sin(t * 6.0)
	leg_l.rotation.z += 0.55 * w
	leg_r.rotation.z -= 0.32 * w
	leg_r.rotation.x -= 0.44 * w
	hips.position.y -= 0.095 * w * w
	if skin_id == "stowaway_chimney_ghost":
		hips.position.y -= 0.12 * w
	torso.rotation.x += (0.37 - 0.22 * peek + breath) * w
	torso.rotation.y += (0.36 - 0.86 * slip) * w
	torso.rotation.z += 0.23 * slip * w
	head.rotation.y += (0.81 * peek - 0.28) * w
	head.rotation.x -= (0.33 * peek + breath) * w
	head.rotation.z -= 0.31 * peek * w
	_arm(arm_l, Vector3(-0.87 + 1.45 * spread, 0.0, -0.27 + 1.61 * spread), w)
	_arm(arm_r, Vector3(-1.28 + 0.93 * spread, 0.0, 0.32 - 1.13 * spread + breath), w)
	_hood_tip.rotation.x += (0.34 * twitch - 0.19 * peek) * w
	_tarp.rotation.z -= 0.46 * sin(PI * spread) * w
