extends ChampionModel
## Astronaut, Warden: a retro-future EVA suit built like the rest of the
## crew, a dark hull body with the glowing team edge, picked out by bright
## cream suit seams. A round helmet with a mirrored gold visor and a little
## antenna, a life-support pack with thruster vents, a spool of tether line
## on the right hip and a strap of sample vials across the chest. The right
## glove charges while an attack winds up and flashes on release. Each spell
## has its own hand-made pose:
##   Q Safety Tether: whirls the line once overhead with the right arm, then
##                    casts it out forward like a lasso, the left hand
##                    feeding line off the hip spool as it pays out.
##   W Lifeline: digs in with the left boot forward and leans right back,
##               hauling hand over hand as the spool reels in.
##   E Momentum Shot: side-on like a pitcher, the right glove flung up and
##                    forward with the left arm thrown back; the recoil hops
##                    him back and the pack vents puff.
##   R Slingshot Corridor: wide stance, both hands pressed together pointing
##                         down the corridor, then swept apart to the sides
##                         to open it, helmet up, the pack at full burn.
## Death: the spool spins loose, the vents sputter out and the antenna
## sags.

var _visor_mat: StandardMaterial3D
var _glove_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _spool: Node3D
var _vents: Array = []
var _antenna: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	# The shared dark hull and team edge (mat_hull from setup()), so the suit
	# reads like every other Voyager; the white of the suit lives in its seams.
	humanoid({"hip": 0.92, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.5, "torso_h": 0.55, "torso_d": 0.34, "head_r": 0.0, "arm_w": 0.13, "arm_len": 0.6})
	stride = 0.56
	foot_lift = 0.105
	lean = 0.12
	arm_swing = 0.3
	# Motion: heavy-booted and deliberate, breathing slow and deep in the
	# suit, helmet held level; looks round the field now and then. The glove
	# shot kicks him back; every spell sets his boots wide.
	motion_style({
		"breath_rate": 1.6, "breath": 1.5, "sway_rate": 0.8, "sway": 0.8,
		"fidget": "look", "fidget_every": 7.0, "fidget_len": 2.2,
		"bounce": 0.44, "swagger": 0.7, "nod": -0.4,
		"atk_lean": 0.25, "atk_twist": 0.31, "atk_recoil": 0.54, "atk_follow": 2.7,
		"cast_snap": 1.62, "cast_accent": "brace", "cast_amp": 0.38,
	})
	# Chunky boots with a cream cuff, and gloves.
	for leg in [leg_l, leg_r]:
		part(box(0.21, 0.14, 0.3), mat_trim, Vector3(0, -0.85, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.19, 0.03, 0.2), mat_tint, Vector3(0, -0.76, 0.02), Vector3.ZERO, Vector3.ONE, leg)
	part(sphere(0.09, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_glove_mat = DarkRelay.glow_mat(tint, 1.0)
	part(sphere(0.1, 8), _glove_mat, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Cream suit seams down the arms and legs.
	for arm in [arm_l, arm_r]:
		part(box(0.135, 0.03, 0.135), mat_tint, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Chest panel with team-lit status lights, and the team belt.
	part(box(0.26, 0.16, 0.04), mat_trim, Vector3(0, 0.52, 0.18), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.04, 0.03, 0.02), mat_team, Vector3(-0.07 + i * 0.07, 0.54, 0.205), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.51, 0.05, 0.35), mat_team, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Strap of sample vials, shoulder to hip.
	var band := pivot(Vector3(0, 0.45, 0.18), torso)
	band.rotation_degrees = Vector3(0, 0, -38)
	part(box(0.06, 0.6, 0.02), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, band)
	for i in 3:
		part(cyl(0.025, 0.025, 0.08, 6), mat_core, Vector3(0, -0.16 + i * 0.16, 0.025), Vector3.ZERO, Vector3.ONE, band)
	# Life-support pack with two thruster vents.
	part(box(0.42, 0.48, 0.18), mat_hull, Vector3(0, 0.46, -0.26), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.36, 0.05, 0.19), mat_tint, Vector3(0, 0.62, -0.26), Vector3.ZERO, Vector3.ONE, torso)
	_vent_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 1.5)
	for s in [-1.0, 1.0]:
		part(cyl(0.06, 0.07, 0.1, 8), mat_trim, Vector3(0.12 * s, 0.18, -0.28), Vector3.ZERO, Vector3.ONE, torso)
		var v := part(cyl(0.05, 0.0, 0.22, 8), _vent_mat, Vector3(0.12 * s, 0.04, -0.28), Vector3(180, 0, 0), Vector3.ONE, torso)
		_vents.append(v)
	# Tether spool on the right hip.
	_spool = pivot(Vector3(-0.31, 0.1, 0.02), torso)
	part(cyl(0.1, 0.1, 0.08, 10), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	part(torus(0.055, 0.09, 10), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	# Round helmet with a cream collar ring, a mirrored gold visor and a
	# little antenna.
	head = pivot(Vector3(0, 0.84, 0.01), torso)
	part(sphere(0.23, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.19, 0.24, 14), mat_tint, Vector3(0, -0.19, 0), Vector3.ZERO, Vector3(1, 0.4, 1), head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.78, 0.35), 1.2)
	_visor_mat.metallic = 1.0
	_visor_mat.roughness = 0.12
	part(sphere(0.17, 10), _visor_mat, Vector3(0, 0.01, 0.11), Vector3.ZERO, Vector3(1.1, 0.75, 0.95), head)
	_antenna = pivot(Vector3(0.1, 0.16, -0.05), head)
	part(cyl(0.01, 0.01, 0.2, 6), mat_trim, Vector3(0.02, 0.09, 0), Vector3(0, 0, -12), Vector3.ONE, _antenna)
	part(sphere(0.025, 6), mat_team, Vector3(0.04, 0.2, 0), Vector3.ZERO, Vector3.ONE, _antenna)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# setup() records this exact neutral pose before binding the sculpted suit.
	arm_r.rotation = Vector3(0, 0, -0.08)
	_antenna.rotation = Vector3.ZERO
	if time > 0.0 and not dying:
		_suit_motion()
	_glove_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 5.0
	var cast := cast_pulse
	var glove_flash := 0.0
	var spool := time
	var flare := 0.4 + move_blend * 0.4 + cast
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast > 0.0 else "":
		"Q":
			# Safety Tether travels in a high outside arc, then pays out.
			var lift := ease01(t / 0.115)
			var toss := ease01((t - 0.072) / 0.128)
			var pay := ease01((t - 0.2) / 0.58)
			var arc := sin(PI * ease01(t / 0.21)) if t < 0.21 else 0.0
			var coil := Vector3(-2.72, -0.35, -0.68)
			var line := Vector3(-1.57 + 0.36 * pay, -0.27 * pay, -0.12 - 0.36 * pay)
			_arm(arm_r, coil.lerp(line, toss), lift * w)
			arm_r.rotation.z -= 0.62 * arc
			_arm(arm_l, Vector3(-0.68 + 0.61 * toss, 0.0, 0.21 + 0.63 * toss), lift * w)
			torso.rotation.y += (-0.39 * lift + 0.8 * toss - 0.3 * pay) * w
			torso.rotation.x += (0.25 - 0.18 * pay) * toss * w
			head.rotation.y -= 0.31 * toss * w
			leg_r.rotation.x -= 0.29 * toss * w
			leg_l.rotation.x += 0.19 * toss * w
			spool += 2.0 * TAU * ease01((t - 0.07) / 0.77)
		"W":
			# Lifeline catches with both hands. First the hips take the load,
			# then each shoulder in turn reels a length of cable to the hip.
			var catch := ease01(t / 0.14)
			var dig := ease01(t / 0.19) * w
			var pull := ease01((t - 0.14) / 0.3)
			var pass_line := ease01((t - 0.39) / 0.34)
			var haul := pull - pass_line
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.53, dig)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.42, dig)
			hips.position.y -= 0.035 * dig
			hips.position.z -= 0.085 * dig
			torso.rotation.x -= (0.29 + 0.19 * pull - 0.17 * pass_line) * dig
			torso.rotation.y += (0.28 * haul - 0.24 * pass_line) * dig
			head.rotation.x += 0.22 * dig
			_arm(arm_l, Vector3(-1.58 + 1.27 * haul, 0.0, -0.20 + 0.64 * haul), catch * w)
			_arm(arm_r, Vector3(-1.38 - 0.26 * haul + 1.2 * pass_line, 0.0, 0.22 - 0.68 * pass_line), catch * w)
			spool -= 2.0 * TAU * ease01(t / 0.9)
		"E":
			# Momentum Shot leads with the glove. The pack catches the recoil.
			var fire_out := ease01(t / 0.16) * w
			var drift := sin(PI * ease01((t - 0.12) / 0.75)) * w
			torso.rotation.y -= (0.58 - 0.34 * drift) * fire_out
			torso.rotation.z += (0.22 - 0.34 * drift) * fire_out
			torso.rotation.x -= 0.29 * drift
			_arm(arm_r, Vector3(-1.87 - 0.46 * drift, 0.02, -0.39 - 0.41 * drift), fire_out)
			_arm(arm_l, Vector3(0.94 - 0.64 * drift, 0.0, 0.88 + 0.31 * drift), fire_out)
			head.rotation.y += 0.39 * fire_out
			hips.position.z -= 0.09 * drift
			leg_l.rotation.x -= (0.22 + 0.42 * drift) * fire_out
			leg_r.rotation.x += 0.19 * fire_out
			glove_flash = 7.0 * fire_out
			flare += 1.5 * drift
		"R":
			# Frame the corridor, throw both arms past level, then let them drift down.
			var aim := ease01(t / 0.095)
			var open := ease01((t - 0.065) / 0.135)
			var drift := ease01((t - 0.2) / 0.56)
			var spread := lerpf(-0.39, 2.05 - 0.88 * drift, open)
			var reach := -1.48 + open * (0.91 - 0.49 * drift)
			_arm(arm_l, Vector3(reach, 0.0, spread), aim * w)
			_arm(arm_r, Vector3(reach, 0.0, -spread), aim * w)
			var brace := ease01(t / 0.18) * w
			leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.14, 0, 0.44), brace)
			leg_r.rotation = leg_r.rotation.lerp(Vector3(0.12, 0, -0.44), brace)
			hips.position.y -= 0.038 * brace
			head.rotation.x -= (0.27 - 0.2 * drift) * open * w
			torso.rotation.x += (0.19 * aim - 0.41 * open + 0.26 * drift) * w
			flare += (3.0 - 1.8 * drift) * open * w
			spool += TAU * ease01(t / 0.84)
	_glove_mat.emission_energy_multiplier += glove_flash
	_spool.rotation.x = spool
	if cast > 0.0:
		_antenna.rotation.x += sin(TAU * t) * w * 0.34
	for v in _vents:
		v.scale = Vector3(1.0, flare, 1.0)
	_vent_mat.emission_energy_multiplier = 1.2 + cast * 4.0
	_visor_mat.emission_energy_multiplier = 1.0 + sin(time * 1.7) * 0.15 + cast * 1.5
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	if cast_pulse > 0.0:
		_feet_on_floor()


func _suit_motion() -> void:
	# Keep the gait solver's footprint. The tank rolls with the planted boot,
	# the sleeves trail the shoulder and the visor stays on the horizon.
	var travel := minf(stride_scale, 1.0)
	var trail := sin(gait_phase - 0.46) * travel
	var breath := sin(time * 1.6) * (1.0 - travel)
	var scan := flourish()
	var glance := sin(TAU * flourish_t()) * scan
	torso.rotation.y += 0.11 * glance - 0.08 * trail
	torso.rotation.z += 0.045 * trail - 0.046 * scan
	head.rotation.x += 0.11 * scan - 0.02 * breath
	head.rotation.z -= 0.04 * trail
	arm_l.rotation.x += 0.3 * (step - trail) - 0.81 * scan
	arm_l.rotation.z += 0.46 * scan + 0.085 * travel
	arm_r.rotation = Vector3(0.32 * trail - 0.055 * breath, 0.0, -0.08 - 0.10 * travel)
	_antenna.rotation = Vector3(0.12 * trail, 0.0, -0.25 * glance - 0.055 * breath)
	# Draw the charged glove out beside the helmet. At release the shoulder
	# drives it forward, then the heavy forearm drifts below the sight line.
	var wind := ease01(windup_blend)
	var kick := attack_kick
	var follow := 1.0 - kick
	var fire := 1.0 - ease01(follow / 0.94)
	var recoil := sin(PI * ease01(follow / 0.73)) if follow < 0.73 else 0.0
	var load_weight := wind * (1.0 - fire)
	_arm(arm_r, Vector3(-1.08, -0.13, -0.84), load_weight)
	_arm(arm_r, Vector3(-1.62 - 0.28 * recoil, -0.16, -0.16 - 0.21 * recoil), fire)
	arm_l.rotation.z += 0.24 * load_weight + 0.46 * fire
	arm_l.rotation.x += 0.38 * fire - 0.22 * load_weight
	torso.rotation.y += 0.19 * fire - 0.24 * load_weight
	torso.rotation.x -= 0.14 * recoil
	head.rotation.y -= 0.16 * fire - 0.19 * load_weight
	_antenna.rotation.x += 0.29 * recoil - 0.13 * load_weight


## Fit the hips to the lower sole instead of flipping a straight leg forward
## or backward as the cast crosses the walking pose. Ease back to normal gait.
func _feet_on_floor() -> void:
	var at_floor := maxf(_sole_reach(leg_l), _sole_reach(leg_r))
	var support := ease01(cast_t() / 0.13) * cast_env()
	hips.position.y = lerpf(hips.position.y, at_floor, support)


func _sole_reach(leg: Node3D) -> float:
	var up := leg.basis.y.y * hip_height
	var toe := 0.20 if leg.basis.z.y < 0.0 else 0.10
	return up + toe * absf(leg.basis.z.y) + 0.105 * absf(leg.basis.x.y) - leg.position.y


func _death_extra(d: float) -> void:
	# Remove the remaining idle sway as the backpack comes to rest.
	var still := ease01(d / 0.55)
	hips.position.y = lerpf(hips.position.y, hip_height - 0.25, still)
	torso.rotation.z *= 1.0 - still
	# A last reach for the tether, then the pack hits and the arms settle.
	var reach := ease01(d / 0.28) * (1.0 - ease01((d - 0.32) / 0.33))
	var drop := ease01((d - 0.42) / 0.4)
	var impact := sin(PI * ease01((d - 0.64) / 0.24))
	_arm(arm_r, Vector3(-1.63, -0.15, -0.47), reach)
	_arm(arm_l, Vector3(-0.54, 0.0, 0.77), reach)
	_arm(arm_l, Vector3(-0.38 - impact * 0.42, 0.0, 1.15), drop)
	_arm(arm_r, Vector3(-0.56 - impact * 0.73, 0.0, -0.84), drop)
	head.rotation.x += 0.29 * reach + 0.23 * impact
	# An absolute angle gives the same loose reel at every capture rate.
	_spool.rotation.x = lerp_angle(time - d * DEATH_TIME, 0.0, ease01(d)) + 3.0 * TAU * (1.0 - pow(1.0 - d, 3.0))
	var sputter := (1.0 - ease01(d / 0.7)) * (0.6 + 0.4 * sin(d * 70.0))
	for v in _vents:
		v.scale = Vector3(1.0, maxf(0.05, sputter), 1.0)
	_antenna.rotation = Vector3(0.32 * impact, 0.0, -1.1 * ease01(d / 0.6) + 0.18 * impact)


## Find Home above the pad and give a big, slow EVA wave.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var spot := ease01((t - 0.08) / 0.23)
	var wave := ease01((t - 0.15) / 0.34)
	var swing := sin((t - 0.46) * 11.0) * wave * (1.0 - ease01((t - 0.81) / 0.43))
	leg_l.rotation.z += 0.24 * w
	leg_r.rotation.z -= 0.45 * w
	leg_l.rotation.x += 0.38 * w
	hips.position.y = lerpf(hips.position.y, maxf(_sole_reach(leg_l), _sole_reach(leg_r)), w)
	hips.position.x += 0.1 * w
	torso.rotation += Vector3(0.19 - 0.35 * spot, 0.36 * spot, -0.19 * wave + 0.05 * swing) * w
	head.rotation += Vector3(-0.21 * spot, -0.58 * spot, 0.13 * wave) * w
	_arm(arm_r, Vector3(-0.36 - 2.65 * wave, 0.0, -0.48 - 0.32 * swing), w)
	_arm(arm_l, Vector3(0.53 * wave, 0.0, 0.48 + 0.18 * swing), w)
	_antenna.rotation.z += 0.24 * sin((t - 0.55) * 11.0) * wave * w
