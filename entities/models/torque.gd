extends ChampionModel
## Torque, Fighter (Kestrel): a squat, wide drill-rig mech on stubby legs in
## scuffed safety-orange plates with black hazard stripes, a vertical flywheel
## taller than his head on his back (amber rim glow that brightens and spins
## faster with stored spin) and a spanner as long as he is tall. Idle: the
## flywheel idles and he rolls the spanner on his shoulder. Walk: a heavy,
## stomping gait. Attack: a two-handed overhead spanner blow. Q Spanner Swing
## is a wide two-handed sweep; W Clutch slams a lever on his chest and the
## gears lock; E Lug Wrench hooks forward with the spanner jaw and hauls
## back; R Redline overspins the flywheel red while he roars and stamps.
## Death: the flywheel winds down and he slumps forward.

const AMBER := Color(1.0, 0.69, 0.0)
const REDLINE := Color(1.0, 0.25, 0.12)

var _rim_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _wheel: Node3D
var _spanner: Node3D
var _lever: Node3D
var _spin := 0.0
## New pivots for his animations; nothing moves them yet. The bucket jaw under
## his cab, the rain caps on his two exhausts, the hoist chain on the front of
## his belt and the rag tucked in at the back.
var _jaw: Node3D
var _cap_l: Node3D
var _cap_r: Node3D
var _chain: Node3D
var _rag: Node3D
## Seconds since the last Redline cast (the wheel glows red while it lasts).


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	var plate := DarkRelay.hull_mat(Color(0.86, 0.42, 0.08))
	DarkRelay.add_rim(plate, team_color, 0.04, 2.2)
	mat_hull = plate
	mat_trim = DarkRelay.hull_mat(Color(0.12, 0.11, 0.1))
	humanoid({"hip": 0.72, "hip_w": 0.2, "leg_w": 0.24, "torso_w": 0.78, "torso_h": 0.6, "torso_d": 0.5, "head_r": 0.0, "arm_w": 0.2, "arm_len": 0.62})
	stride = 0.45
	arm_swing = 0.2
	lean = 0.1
	foot_lift = 0.08
	# Motion: a deep, slow engine breath and a heavy stomp that rocks the rig
	# side to side; now and then he squares up, chest out, and the
	# flywheel revs. Blows lean in and follow through long; every spell coils
	# and unwinds through the hips.
	motion_style({
		"breath_rate": 1.5, "breath": 1.6, "sway_rate": 0.6, "sway": 0.9,
		"fidget": "chest", "fidget_every": 9.0, "fidget_len": 2.4, "bounce": 0.8,
		"hip_roll": 0.4, "swagger": 0.7, "tilt": 0.7, "crouch": 0.1, "atk_lean": 0.9,
		"atk_twist": 0.2, "atk_follow": 2.4, "cast_snap": 1.9, "cast_accent": "twist",
		"cast_amp": 1.3,
	})
	_rim_mat = DarkRelay.glow_mat(AMBER, 1.6)
	_lamp_mat = DarkRelay.glow_mat(AMBER.lightened(0.2), 2.0)
	var steel := DarkRelay.hull_mat(Color(0.5, 0.5, 0.53))
	var dark := DarkRelay.hull_mat(Color(0.2, 0.19, 0.18))
	# Hazard stripes across the chest and a team band at the waist.
	for i in 5:
		part(box(0.07, 0.16, 0.02), mat_trim, Vector3(-0.28 + 0.14 * i, 0.32, 0.26), Vector3(0, 0, 35), Vector3.ONE, torso)
	part(box(0.74, 0.05, 0.48), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# A low cab on top in place of a head: a slit window with an amber lamp.
	head.position = Vector3(0, 0.86, 0.04)
	part(box(0.42, 0.22, 0.34), plate, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.34, 0.05, 0.02), _lamp_mat, Vector3(0, 0.02, 0.175), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.44, 0.03, 0.36), mat_trim, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, head)
	# Chest clutch lever (W slams it down).
	_lever = pivot(Vector3(0.22, 0.6, 0.27), torso)
	part(cyl(0.025, 0.025, 0.2, 6), steel, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, _lever)
	part(sphere(0.045, 8), _lamp_mat, Vector3(0, 0.21, 0), Vector3.ZERO, Vector3.ONE, _lever)
	# Heavy shoulder blocks.
	for arm in [arm_l, arm_r]:
		part(box(0.28, 0.18, 0.3), plate, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.24, 0.16, 0.24), dark, Vector3(0, -0.62, 0.0), Vector3.ZERO, Vector3.ONE, arm)
	# Vertical flywheel on his back, taller than his head.
	var mount := pivot(Vector3(0, 0.62, -0.34), torso)
	part(box(0.16, 0.5, 0.12), dark, Vector3(0, -0.1, 0.05), Vector3.ZERO, Vector3.ONE, mount)
	_wheel = pivot(Vector3(0, 0.25, -0.05), mount)
	part(cyl(0.5, 0.5, 0.09, 24), steel, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _wheel)
	part(torus(0.44, 0.52, 28), _rim_mat, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1.0, 1.25, 1.0), _wheel)
	for k in 4:
		part(box(0.06, 0.9, 0.06), dark, Vector3.ZERO, Vector3(45 * k, 0, 0), Vector3.ONE, _wheel)
	part(cyl(0.1, 0.1, 0.14, 12), _lamp_mat, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _wheel)
	# Stubby armored legs with wide feet.
	for leg in [leg_l, leg_r]:
		part(box(0.32, 0.12, 0.38), dark, Vector3(0, -0.68, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.27, 0.2, 0.27), plate, Vector3(0, -0.3, 0.02), Vector3.ZERO, Vector3.ONE, leg)
	# The giant spanner in the right hand: handle down the arm, jaw on top.
	_spanner = pivot(Vector3(0, -0.05, 0.08), hand_r)
	part(box(0.08, 1.3, 0.06), steel, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	part(box(0.09, 0.3, 0.07), mat_trim, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	part(box(0.36, 0.12, 0.08), steel, Vector3(0, 1.12, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	for side in [-1.0, 1.0]:
		part(box(0.08, 0.2, 0.08), steel, Vector3(0.14 * side, 1.24, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	part(box(0.2, 0.02, 0.09), _rim_mat, Vector3(0, 1.06, 0), Vector3.ZERO, Vector3.ONE, _spanner)
	_jaw = pivot(Vector3(0, -0.05, 0.16), head)
	_cap_l = pivot(Vector3(0.36, 0.97, -0.315), torso)
	_cap_r = pivot(Vector3(-0.36, 0.97, -0.315), torso)
	_chain = pivot(Vector3(0.2, 0.1, 0.27), hips)
	_rag = pivot(Vector3(-0.18, 0.12, -0.205), hips)


func on_revive() -> void:
	super.on_revive()
	_wheel.rotation.x = 0.0


## Stored Flywheel spin, 0..1 of the cap (from the champion, when it has one).
func _spin_share() -> float:
	var c := get_parent() as Champion
	if c == null or not TorqueKit.owns(c):
		return 0.0
	var cap := c.spectator_spin_cap if c.spectator_spin_cap > 0.0 else TorqueKit.cap(c)
	return clampf(c.spin / maxf(cap, 1.0), 0.0, 1.0)


func _pose(delta: float) -> void:
	pose_humanoid()
	_lever.rotation.x = 0.0
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var c := get_parent() as Champion
	var red := c != null and c.redline_time > 0.0
	var share := _spin_share()
	# Heavy stomp: the whole body drops on each footfall.
	hips.position.y -= 0.04 * absf(gait_wave()) * run
	torso.rotation.z += 0.05 * gait_wave() * run
	arm_l.rotation = Vector3(-0.35 - gait_wave() * 0.15 * run, 0.0, 0.12)
	arm_r.rotation = Vector3(-0.5 + gait_wave() * 0.15 * run, 0.0, -0.1)
	# Idle: the spanner rests on his shoulder and rolls.
	var idle_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	_arm(arm_r, Vector3(-2.4, 0.0, -0.3), idle_w * 0.8)
	torso.rotation.y += 0.06 * sin(time * 1.3) * idle_w
	# Attack: a two-handed overhead blow.
	_arm(arm_r, Vector3(-2.9, 0.0, -0.2), windup_blend)
	_arm(arm_l, Vector3(-2.7, 0.0, 0.3), windup_blend)
	if attack_kick > 0.0:
		var blow := sin(PI * minf(attack_kick * 1.3, 1.0))
		_arm(arm_r, Vector3(-0.6, 0.0, -0.1), blow)
		_arm(arm_l, Vector3(-0.7, 0.0, 0.2), blow)
		torso.rotation.x += 0.3 * blow
	var glow := 1.4 + 1.8 * share + 0.6 * windup_blend
	if cast_pulse > 0.0:
		glow += _cast_pose()
	# The flywheel idles, and spins faster as spin builds (much faster in Redline).
	_spin += delta * (2.0 + 10.0 * share + (14.0 if red else 0.0))
	# The flywheel surges as he squares up, chest out (idle flourish), as
	# an offset so the spin comes back to where it was.
	_wheel.rotation.x = _spin + 1.2 * flourish()
	var col := AMBER.lerp(REDLINE, 1.0 if red else 0.0)
	_rim_mat.emission = col
	_rim_mat.albedo_color = col
	_rim_mat.emission_energy_multiplier = glow * (1.5 if red else 1.0)
	_lamp_mat.emission_energy_multiplier = 1.6 + 0.4 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08


## The ability poses, over the walk and idle. Returns extra rim glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Spanner Swing: a wide two-handed horizontal sweep.
			var sweep := ease01(t / 0.3)
			_arm(arm_r, Vector3(-1.5, lerpf(1.2, -1.2, sweep), -0.4), w)
			_arm(arm_l, Vector3(-1.4, lerpf(1.0, -1.2, sweep), 0.4), w)
			torso.rotation.y += lerpf(0.7, -0.8, sweep) * w
			return 2.0 * w
		"W":
			# Clutch: slams the chest lever down; gears lock with a jolt.
			var slam := ease01(t / 0.15)
			_lever.rotation.x = -1.4 * slam * w
			_arm(arm_l, Vector3(-1.2 + 0.6 * slam, 0.0, -0.6), w)
			hips.position.y -= 0.06 * sin(PI * clampf(t / 0.3, 0.0, 1.0)) * w
			return 1.5 * w
		"E":
			# Lug Wrench: hooks forward with the spanner jaw, then hauls back.
			var reach := sin(PI * clampf(t / 0.25, 0.0, 1.0))
			var haul := ease01((t - 0.2) / 0.3)
			_arm(arm_r, Vector3(-1.6 * reach - 0.6 * haul, 0.0, -0.1), w)
			torso.rotation.y -= 0.5 * haul * w
			torso.rotation.x += 0.2 * reach * w - 0.15 * haul * w
			return 1.5 * w
		"R":
			# Redline: arms thrown wide, a roar, then a stamp.
			var roar := ease01(t / 0.2)
			var stamp := sin(PI * clampf((t - 0.3) / 0.25, 0.0, 1.0))
			_arm(arm_l, Vector3(-1.2, 0.0, 1.3), roar * w)
			_arm(arm_r, Vector3(-1.2, 0.0, -1.3), roar * w)
			head.rotation.x -= 0.3 * roar * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.8, stamp * w)
			hips.position.y -= 0.08 * stamp * w
			return 4.0 * w
	return 0.0


## Death: the flywheel winds down, its glow fading, and he slumps forward.
func _death_extra(d: float) -> void:
	var wind := 1.0 - ease01(d / 1.2)
	_spin += 0.2 * wind
	_wheel.rotation.x = _spin
	_rim_mat.emission_energy_multiplier = 3.0 * wind
	_lamp_mat.emission_energy_multiplier = 2.0 * (1.0 - ease01((d - 0.5) / 0.6))
