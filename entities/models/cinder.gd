extends ChampionModel
## Cinder, Assassin: a Drifter courier who came in too steep and never cooled
## down. Lean and fast, in scorched heat-shield armor split by glowing seams,
## a swept fin of ember shards down her back, a narrow re-entry helmet with a
## white-hot visor slit, and long heat blades along both forearms. Thruster
## heels flare when she dashes.
##
## Each spell has its own hand-made pose:
##   Q Ember Slash: both blades cocked to her left, then one flat sweep
##                  across to the right, hips turning with it.
##   W Flashover: a wide squat, both arms flexed out to the sides with the
##                blades up, shaking; every seam flashes white while the
##                fin shards fan out sideways.
##   E Re-entry: tucks into a burning ball, knees to chest, heels blazing,
##               like a capsule coming in.
##   R Burnout: lifts off on her heel thrusters, back arched, head thrown
##              back, blades swept low behind and the fin standing on end,
##              shaking with heat the whole way.
## Her basic attack alternates slashes from each blade.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.13

var _blade_mat: StandardMaterial3D
var _seam_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _heel_mat: StandardMaterial3D
var _fin: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _swing := 0
## The two scorched tails of her courier's sash, hanging from the back of the
## belt. Nothing swings them yet: they are there for her animations.
var _sash_l: Node3D
var _sash_r: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	var scorch := DarkRelay.hull_mat(Color(0.16, 0.1, 0.09))
	scorch.roughness = 0.8
	DarkRelay.add_rim(scorch, team_color, 0.035, 2.0)
	mat_hull = scorch
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.5, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1, "arm_len": 0.6})
	lean = 0.3
	stride = 0.7
	arm_swing = 0.5
	# Never cools down: fast shallow breaths, a low hunting run with the
	# head held level, springing on her toes while she waits. Slashes whip
	# through and snap straight back; every spell throws her body into it.
	motion_style({
		"breath_rate": 3.4, "breath": 1.1, "sway_rate": 1.9, "sway": 0.7,
		"fidget": "bounce", "fidget_every": 8.2, "fidget_len": 1.0,
		"bounce": 0.3, "hip_roll": 0.2, "swagger": 1.5, "nod": -0.6, "crouch": 0.3,
		"atk_lean": 0.5, "atk_twist": 0.4, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "lean", "cast_amp": 1.1,
	})
	_seam_mat = DarkRelay.glow_mat(Color(1.0, 0.5, 0.2), 2.0)
	_blade_mat = DarkRelay.glow_mat(Color(1.0, 0.45, 0.15), 2.2)
	_heel_mat = DarkRelay.glow_mat(Color(1.0, 0.65, 0.3), 1.0)
	# Heat-shield plates with glowing seams between them.
	for i in 4:
		part(box(0.36, 0.1, 0.035), mat_trim, Vector3(0, 0.26 + i * 0.12, 0.125), Vector3(-8, 0, 0), Vector3.ONE, torso)
		part(box(0.37, 0.015, 0.03), _seam_mat, Vector3(0, 0.32 + i * 0.12, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.02, 0.48, 0.03), _seam_mat, Vector3(0, 0.42, 0.135), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.4, 0.04, 0.26), mat_team, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Swept fin of ember shards down the back.
	for i in 5:
		var f := pivot(Vector3(0, 0.66 - i * 0.1, -0.13 - i * 0.025), torso)
		part(prism(0.06, 0.32 - i * 0.04, 0.05), _blade_mat, Vector3(0, 0.12, 0), Vector3(-40, 0, 0), Vector3.ONE, f)
		_fin.append(f)
	# Re-entry helmet: narrow, swept back, with a white-hot visor slit.
	head = pivot(Vector3(0, 0.8, 0.02), torso)
	part(sphere(0.15, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.0, 1.25), head)
	part(prism(0.12, 0.2, 0.08), mat_trim, Vector3(0, 0.05, -0.16), Vector3(-75, 0, 0), Vector3.ONE, head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.85, 0.6), 3.0)
	part(box(0.2, 0.025, 0.04), _visor_mat, Vector3(0, 0.01, 0.17), Vector3.ZERO, Vector3.ONE, head)
	# Heat blades along both forearms.
	for arm in [arm_l, arm_r]:
		var b := pivot(Vector3(0, -0.4, 0.06), arm)
		part(prism(0.035, 0.55, 0.1), _blade_mat, Vector3(0, -0.12, 0), Vector3(170, 0, 0), Vector3.ONE, b)
		part(box(0.05, 0.12, 0.08), mat_trim, Vector3(0, 0.08, -0.02), Vector3.ZERO, Vector3.ONE, b)
		_blades.append(b)
	part(sphere(0.07, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	part(sphere(0.07, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Shin guards and thruster heels.
	for leg in [leg_l, leg_r]:
		part(box(0.14, 0.3, 0.06), mat_trim, Vector3(0, -0.62, 0.08), Vector3.ZERO, Vector3.ONE, leg)
		part(cyl(0.04, 0.06, 0.1, 8), _heel_mat, Vector3(0, -0.91, -0.1), Vector3(-70, 0, 0), Vector3.ONE, leg)
	_sash_l = pivot(Vector3(0.065, 0.13, -0.125), hips)
	_sash_r = pivot(Vector3(-0.065, 0.13, -0.125), hips)


func _strike_variant() -> bool:
	return (_swing == 0) != _preview_hit


func on_attack() -> void:
	super.on_attack()
	_swing = 1 - _swing


func _pose(_delta: float) -> void:
	pose_humanoid()
	torso.position.y = 0.0
	# Restless guard. Leave the mesh fingerprint at time zero untouched.
	if time > 0.0 and not dying:
		var heat := sin(time * 5.6) * idle_weight()
		var beat := sin(TAU * 3.0 * flourish_t())
		var spring := flourish() * beat * beat
		# Let the torso take the fast part of each bounce so the knees
		# can follow without snapping straight between beats.
		var give := 0.018 * ease01(2.0 * flourish()) * beat * beat
		hips.position.y += give
		torso.position.y = -give
		var ready := ease01(time / 0.25) * idle_weight()
		torso.rotation.x += 0.13 * ready + 0.04 * heat
		torso.rotation.y += 0.14 * sin(time * 2.8) * ready
		head.rotation.x -= 0.09 * ready
		arm_l.rotation += Vector3(-0.34 * ready - 0.19 * heat, 0, 0.22 * ready + 0.32 * spring)
		arm_r.rotation += Vector3(0.18 * ready + 0.15 * heat, 0, -0.24 * ready - 0.32 * spring)
		arm_l.rotation.x += 0.26 * move_blend
		arm_r.rotation.x += 0.26 * move_blend
	# The last blade finishes its stroke even if the other is already drawing.
	# Keep the windup envelope on cancellation, suppressing it only at contact.
	var incoming := arm_l if _strike_variant() else arm_r
	var outgoing := arm_r if _strike_variant() else arm_l
	var side := 1.0 if _strike_variant() else -1.0
	var turn := 0.0
	if time > 0.0 and (windup_blend > 0.0 or attack_kick > 0.0):
		var attack_weight := 1.0 - cast_env()
		var stance := 1.0 - move_blend
		var draw := attack_weight * windup_blend * (1.0 - ease01(attack_kick / 0.29))
		var hit := attack_weight * ease01(attack_kick / 0.55)
		var cut := ease01((0.88 - attack_kick) / 0.55)
		var plant := hit * (0.58 + 0.42 * attack_kick) * stance
		var front := leg_r if side > 0.0 else leg_l
		var rear := leg_l if side > 0.0 else leg_r
		# The winding arm becomes the cutting arm on release. Let the
		# shoulder lead, then carry the edge across the far cheek.
		turn = side * (0.52 * draw + (0.58 + 0.31 * cut) * hit)
		hips.position.z += 0.4 * plant
		hips.position.y -= 0.045 * plant
		rear.rotation.x += asin(0.4 * plant / hip_height)
		front.rotation.x -= 0.055 * plant
		front.position.y += 0.08 * sin(PI * plant)
		hips.rotation.y += 0.16 * turn
		torso.rotation.y = lerpf(torso.rotation.y, 0.0, hit) + turn
		torso.rotation.x = lerpf(torso.rotation.x, 0.72, hit * stance) - 0.11 * draw * stance
		head.rotation.y -= turn * 0.74
		head.rotation.x -= 0.49 * hit * stance
		_arm(incoming, Vector3(-1.87, side * 0.2, side * 1.16), draw)
		_arm(outgoing, Vector3(-0.78, 0.0, side * 0.12), draw)
		_arm(incoming, Vector3(0.74, 0.0, side * 0.68), hit)
		# The common attack twist is right-handed. Cancel its bias so
		# left and right cuts reach the same line through the target.
		if motion != null:
			torso.rotation.y -= motion.atk_twist * 0.4 * attack_kick * attack_weight
		var sweep := side * (-0.68 + 0.62 * cut)
		_arm(outgoing, Vector3(-2.13 + 0.26 * cut, 0.0, sweep), hit)
	var seam := 2.0 + sin(time * 5.0) * 0.3 + windup_blend
	var blade := 2.2 + windup_blend * 3.0 + attack_kick * 2.0
	var heel := 1.0 + move_blend * 2.0
	var fin_x := 0.0
	var fin_z := 0.0
	for b in _blades:
		b.position = Vector3(0, -0.4, 0.06)
		b.rotation = Vector3.ZERO
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Ember Slash: both blades cocked to her left at shoulder height,
			# then one flat sweep across to the right, hips turning with it.
			var cock := ease01(t / 0.08)
			var cut := ease01((t - 0.03) / 0.1)
			var sweep := ease01((t - 0.065) / 0.125)
			var reach := cock * w * (1.0 - 0.35 * ease01((t - 0.22) / 0.56))
			_arm(arm_l, Vector3(-1.42, 0.0, lerpf(1.0, -0.48, sweep)), reach)
			_arm(arm_r, Vector3(-1.65, 0.0, lerpf(0.7, -1.02, sweep)), reach)
			torso.rotation.y += lerpf(0.56, -0.67, sweep) * reach
			head.rotation.y -= lerpf(0.4, -0.54, sweep) * reach
			hips.rotation.y += lerpf(0.24, -0.27, sweep) * reach
			torso.rotation.x += 0.2 * sin(PI * t) * w
			blade += 6.0 * cut * w
		"W":
			# Flashover: she drops into a wide squat and flexes both arms out to
			# the sides, elbows high and blades up, shaking with heat; every seam
			# flashes white and the fin shards fan out sideways.
			var flex := ease01(t / 0.15)
			var flash := ease01((t - 0.04) / 0.06) * (1.0 - ease01((t - 0.3) / 0.5))
			var shake := sin(time * 60.0) * 0.04 * flash
			hips.position.y -= 0.05 * flex * w
			leg_l.rotation = Vector3(leg_l.rotation.x * (1.0 - flex * w), 0, 0.35 * flex * w)
			leg_r.rotation = Vector3(leg_r.rotation.x * (1.0 - flex * w), 0, -0.35 * flex * w)
			_arm(arm_l, Vector3(-0.2 + shake, 0.0, 1.55 + 0.46 * flash), flex * w)
			_arm(arm_r, Vector3(-0.2 - shake, 0.0, -1.55 - 0.46 * flash), flex * w)
			torso.rotation.x -= 0.1 * flex * w
			head.rotation.x -= 0.2 * flash * w
			fin_z = 0.92 * flash * w
			seam += 9.0 * flash * w
			heel += 2.0 * flash * w
		"E":
			# Re-entry: tucks into a burning ball, knees to chest, arms around
			# her shins, heels blazing: a capsule coming in.
			var tuck := ease01(t / 0.16) * (1.0 - ease01((t - 0.55) / 0.3))
			hips.position.y += (0.24 + 0.12 * sin(PI * t)) * tuck * w
			torso.rotation.z += 0.42 * sin(TAU * t) * tuck * w
			hips.rotation.y += 0.48 * sin(PI * t) * tuck * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.45, tuck * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.3, tuck * w)
			torso.rotation.x += 0.65 * tuck * w
			head.rotation.x += 0.35 * tuck * w
			_arm(arm_l, Vector3(-0.75, 0.0, 0.05), tuck * w)
			_arm(arm_r, Vector3(-0.75, 0.0, -0.05), tuck * w)
			fin_x = 0.4 * tuck * w
			heel += 7.0 * w
		"R":
			# Burnout: lifts off on her heel thrusters, back arched, head
			# thrown back, blades swept low behind her and the fin standing on
			# end, shaking with heat the whole way.
			var lift := ease01(t / 0.12)
			var down := ease01((t - 0.8) / 0.2)
			var k := lift * (1.0 - down) * w
			var shake := sin(time * 47.0) * 0.04 * k
			hips.position.y += (0.38 + 0.09 * sin(TAU * t)) * k + shake * 0.5
			torso.rotation.y += 0.34 * sin(TAU * t) * k
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.15, k)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.3, k)
			torso.rotation.x -= 0.35 * k
			torso.rotation.z += shake
			head.rotation.x -= 0.4 * k
			_arm(arm_l, Vector3(0.83, 0.0, 0.84 + 0.32 * sin(PI * t)), lift * w)
			_arm(arm_r, Vector3(0.83, 0.0, -0.84 - 0.32 * sin(PI * t)), lift * w)
			fin_x = -0.7 * k
			seam += 6.0 * w
			blade += 6.0 * w
			heel += 10.0 * w
	if time > 0.0:
		_sash_pose(t, w, turn)
	for i in _fin.size():
		_fin[i].position = Vector3(0, 0.66 - i * 0.1, -0.13 - i * 0.025)
		_fin[i].rotation = Vector3(sin(time * 6.0 + i) * 0.05 + move_blend * 0.25 + fin_x, 0.0, fin_z * (i - 2.0) * 0.5)
	# Bounce flourish: the heel thrusters puff on every spring.
	heel += 3.0 * absf(sin(TAU * 3.0 * (motion.fidget_t(time) if motion != null else 0.0))) * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	_seam_mat.emission_energy_multiplier = seam
	_blade_mat.emission_energy_multiplier = blade
	_heel_mat.emission_energy_multiplier = heel
	_visor_mat.emission_energy_multiplier = 3.0 + cast_pulse * 3.0
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
	if cast_pulse > 0.0:
		_feet_on_floor()


## Independent cloth phases follow the stride and carry past the end of each turn.
func _sash_pose(t: float, w: float, turn: float) -> void:
	var run := move_blend
	var drift := sin(time * 3.8) * 0.12
	var trail := 0.1 * ease01(time / 0.3) + 0.93 * run
	var lash := -0.54 * turn + 0.28 * sin(gait_phase - 1.2) * run
	if cast_pulse > 0.0:
		var lag := ease01((t - 0.05) / 0.21) * w
		match cast_key:
			"Q":
				lash += sin((t - 0.15) * TAU) * 0.88 * lag
			"W":
				trail += 0.5 * lag
			"E", "R":
				trail = lerpf(trail, 1.24, lag)
				lash += 0.42 * sin(TAU * t) * lag
	_sash_l.rotation = Vector3(trail + drift, lash, 0.22 * sin(time * 4.6) + lash)
	_sash_r.rotation = Vector3(trail * 0.86 + 0.12 * sin(time * 4.1), lash * 0.8, drift + lash * 0.78)


## Keep the soles above the floor while the hips sink.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	var side := signf(leg.rotation.x)
	if side == 0.0:
		side = 1.0 if leg == leg_l else -1.0
	for i in 40:
		if _sole_low(leg) >= 0.0:
			return
		leg.rotation.x += 0.03 * side


## The lowest point of a leg's sole (ChampionModel.humanoid: toe 1.25,
## heel 0.55 and half width 0.525 leg widths), in the model's frame.
func _sole_low(leg: Node3D) -> float:
	var b := hips.basis * Basis.from_euler(leg.rotation)
	var base := hips.position.y + (hips.basis * leg.position).y
	var low := INF
	for c in 4:
		var x := LEG_W * 0.525 * (1.0 if c % 2 == 0 else -1.0)
		var z := LEG_W * (1.25 if c < 2 else -0.55)
		low = minf(low, base + (b * Vector3(x, -hip_height, z)).y)
	return low


## Death: the fin shards snap off one by one and drop, and the forearm
## blades sag off her arms as she cools.
func _death_extra(d: float) -> void:
	for i in _fin.size():
		var k := ease01((d - 0.1 - i * 0.08) / 0.3)
		_fin[i].position = Vector3(0.08 * (i - 2.0) * k, 0.66 - i * 0.1 - 0.35 * k, -0.13 - i * 0.025 - 0.25 * k + 0.13 * sin(PI * k))
		_fin[i].rotation = Vector3(-1.2 * k, 0.0, (0.9 if i % 2 == 0 else -0.9) * k)
	var settle := ease01((d - 0.25) / 0.48)
	_sash_l.rotation = _sash_l.rotation.lerp(Vector3(0.18, 0, 0.63), settle)
	_sash_r.rotation = _sash_r.rotation.lerp(Vector3(0.11, 0, -0.48), settle)
	var sag := ease01((d - 0.2) / 0.4)
	for i in _blades.size():
		_blades[i].rotation = Vector3(0.9 * sag, 0.0, (0.5 if i == 0 else -0.5) * sag)


func _entrance_pose(w: float) -> void:
	# Uncoil from crossed blades into a banked, trailing knife edge.
	var bank := ease01((entrance_t - 0.1) / 0.32)
	var slash := ease01((entrance_t - 0.19) / 0.34)
	var snap := sin(PI * slash)
	var plant := (0.39 + 0.13 * bank) * w
	leg_l.rotation.z += plant
	leg_r.rotation.z -= plant
	hips.position.y -= hip_height * (1.0 - cos(plant)) - 0.065 * sin(plant)
	hips.position.x -= 0.12 * bank * w
	torso.rotation += Vector3(0.42 - 0.19 * bank, 0.38 - 0.94 * bank, 0.29 * bank) * w
	head.rotation += Vector3(-0.24, 0.48 * bank, -0.2 * bank) * w
	_arm(arm_l, Vector3(-1.26 + 1.95 * slash, 0, -0.58 + 1.39 * slash), w)
	_arm(arm_r, Vector3(-1.83 + 1.48 * slash, 0, 0.63 - 2.85 * slash - 0.23 * snap), w)
