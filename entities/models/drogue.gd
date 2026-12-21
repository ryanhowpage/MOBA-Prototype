extends ChampionModel
## Drogue, Assassin (Drifter): a lean drop trooper in scorched charcoal
## ablative plates with ember-orange seams, a half-shell heat shield on his
## back with a folded white drogue chute pack on top, heavy shock-piston
## boots and a reinforced piton on the right forearm. Scorched visor. Idle:
## rolls his shoulders and checks the ripcord. Walk: a low, springy step.
## Attack: a forearm-piton jab. Q Pod Spike is a piton punch with a second
## hammer-blow; W Radar Blackout pops chaff canisters off the harness in a
## crouch; E Ripcord slices the chute cords and kicks off; R Drop launches
## straight up out of view, then slams down and the chute pops open. Death:
## the harness vents smoke and the chute spills out over him.

const EMBER := Color(1.0, 0.54, 0.24)
## The open canopy: where it flies over the pack, and its size there. Folded
## away it waits tiny inside the pack, so his mesh is no taller than he is
## (select screens and portraits frame him by its box).
const CHUTE_AT := Vector3(0, 0.7, 0)
const CHUTE_SIZE := Vector3(1.2, 0.45, 1.2)
const CHUTE_FOLDED := 0.03

var _seam_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _piton: Node3D
var _chute: Node3D
var _chute_open: MeshInstance3D
var _canisters: Array = []
var _pistons: Array = []
## Cloth that hangs, for the animators: the banner strip on his left hip and
## the two loose riser straps under the chute pack. Turn them to swing them.
var _sash: Node3D
var _tails: Node3D
## Seconds since the last Drop landing (chute open), and since W's pop.
var _chute_t := 9.0
var _chaff := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var plate := DarkRelay.hull_mat(Color(0.2, 0.21, 0.24))
	DarkRelay.add_rim(plate, team_color, 0.04, 2.2)
	mat_hull = plate
	mat_trim = DarkRelay.hull_mat(Color(0.1, 0.1, 0.12))
	humanoid({"hip": 0.95, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.135, "arm_w": 0.09, "arm_len": 0.58})
	stride = 0.6
	arm_swing = 0.35
	lean = 0.22
	foot_lift = 0.1
	# A drop trooper: quick alert breaths, a low springy step with the head
	# held level, glancing back at his chute pack while he waits. The piton
	# jab drives in and snaps back; every spell starts with a little hop.
	motion_style({
		"breath_rate": 2.9, "breath": 0.9, "sway_rate": 1.5, "sway": 0.9,
		"fidget": "glance", "fidget_every": 6.5, "fidget_len": 1.5,
		"bounce": 0.5, "hip_roll": 0.1, "swagger": 1.1, "nod": -0.5, "crouch": 0.2,
		"atk_lean": 0.8, "atk_twist": 0.35, "atk_follow": 5.6,
		"cast_snap": 3.0, "cast_accent": "hop", "cast_amp": 1.2,
	})
	_seam_mat = DarkRelay.glow_mat(EMBER, 1.6)
	var scorch := DarkRelay.hull_mat(Color(0.14, 0.12, 0.11))
	# Ablative chest plates with ember seams.
	part(box(0.38, 0.32, 0.24), plate, Vector3(0, 0.5, 0.01), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.382, 0.012, 0.242), _seam_mat, Vector3(0, 0.44, 0.01), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.012, 0.3, 0.242), _seam_mat, Vector3(0, 0.5, 0.012), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.35, 0.04, 0.23), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Harness straps and chaff canisters on the chest.
	for side in [-1.0, 1.0]:
		part(box(0.04, 0.42, 0.02), mat_trim, Vector3(0.1 * side, 0.46, 0.13), Vector3(0, 0, 12 * side), Vector3.ONE, torso)
		var can := part(cyl(0.025, 0.025, 0.08, 8), DarkRelay.hull_mat(Color(0.55, 0.57, 0.6)), Vector3(0.12 * side, 0.32, 0.14), Vector3.ZERO, Vector3.ONE, torso)
		_canisters.append(can)
	# Half-shell heat shield on the back, scorched at the rim.
	part(sphere(0.3, 14), scorch, Vector3(0, 0.48, -0.17), Vector3.ZERO, Vector3(1.0, 1.15, 0.45), torso)
	part(torus(0.27, 0.3, 18), _seam_mat, Vector3(0, 0.48, -0.2), Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.15), torso)
	# Folded drogue chute pack on top (white cloth), and the ripcord handle.
	_chute = pivot(Vector3(0, 0.82, -0.2), torso)
	part(box(0.26, 0.1, 0.16), DarkRelay.hull_mat(Color(0.82, 0.82, 0.8)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _chute)
	_chute_open = part(sphere(0.6, 12), glass_mat(Color(0.95, 0.95, 0.92), 0.85, 0.3), Vector3.ZERO, Vector3.ZERO, CHUTE_SIZE * CHUTE_FOLDED, _chute)
	_chute_open.visible = false
	part(box(0.04, 0.04, 0.03), _seam_mat, Vector3(-0.15, 0.62, 0.14), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder plates.
	for arm in [arm_l, arm_r]:
		part(box(0.13, 0.1, 0.14), plate, Vector3(0, 0.0, 0), Vector3(0, 0, 0), Vector3.ONE, arm)
		part(box(0.1, 0.22, 0.1), plate, Vector3(0, -0.4, 0), Vector3.ZERO, Vector3.ONE, arm)
	# The forearm piton on the right arm (points down the arm, -Y).
	_piton = pivot(Vector3(0, -0.45, 0.02), arm_r)
	part(box(0.11, 0.2, 0.12), mat_trim, Vector3(0, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, _piton)
	part(cyl(0.012, 0.035, 0.26, 6), DarkRelay.hull_mat(Color(0.6, 0.6, 0.62)), Vector3(0, -0.2, 0.02), Vector3.ZERO, Vector3.ONE, _piton)
	part(box(0.112, 0.02, 0.122), _seam_mat, Vector3(0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, _piton)
	# Heavy boots with shock pistons.
	for leg in [leg_l, leg_r]:
		part(box(0.15, 0.16, 0.22), mat_trim, Vector3(0, -0.86, 0.04), Vector3.ZERO, Vector3.ONE, leg)
		var p := part(cyl(0.018, 0.018, 0.22, 6), _seam_mat, Vector3(0, -0.66, -0.07), Vector3.ZERO, Vector3.ONE, leg)
		_pistons.append(p)
	# Helmet with a scorched visor glowing ember from below.
	part(sphere(0.145, 12), plate, Vector3(0, 0.02, -0.01), Vector3.ZERO, Vector3(1, 0.95, 1.05), head)
	_visor_mat = glass_mat(Color(0.35, 0.22, 0.16), 0.8, 1.0)
	part(box(0.22, 0.08, 0.05), _visor_mat, Vector3(0, 0.0, 0.115), Vector3(-5, 0, 0), Vector3.ONE, head)
	part(box(0.18, 0.02, 0.04), _seam_mat, Vector3(0, -0.05, 0.12), Vector3.ZERO, Vector3.ONE, head)
	_sash = pivot(Vector3(0.14, 0.16, -0.06), hips)
	_tails = pivot(Vector3(0, 0.76, -0.31), torso)


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key == "W":
		_chaff = 1.0
	elif cast_key == "R":
		var c = get_parent()
		var r = c.abilities.get("R") if c != null and "abilities" in c else null
		_chute_t = -(r.flight_time if r != null and r.flight_time > 0.0 else 1.25)


func on_revive() -> void:
	if not dying:
		return
	# Before super: it poses the model and syncs the sculpted mesh.
	_chute_t = 9.0
	_chaff = 0.0
	_chute_open.visible = false
	_chute_open.position = Vector3.ZERO
	_chute_open.scale = CHUTE_SIZE * CHUTE_FOLDED
	visible = true
	super.on_revive()


func _pose(delta: float) -> void:
	pose_humanoid()
	_chute_t += delta
	_chaff = maxf(_chaff - delta, 0.0)
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Low, springy step: knees bent, hips dipping on each footfall.
	hips.position.y -= (0.05 + 0.03 * absf(gait_wave())) * run
	torso.rotation.x += 0.12 * run
	arm_r.rotation = Vector3(lerpf(-0.3, -0.5, run) + gait_wave() * 0.25 * run, 0.0, -0.08)
	arm_l.rotation = Vector3(lerpf(-0.2, -0.4, run) - gait_wave() * 0.25 * run, 0.0, 0.08)
	head.rotation = Vector3(-torso.rotation.x * 0.6, 0, 0)
	for i in _pistons.size():
		_pistons[i].scale = Vector3(1, 0.85 + 0.15 * absf(gait_wave(0.5 * i)), 1)
	# Idle: rolls his shoulders, then checks the ripcord handle.
	var cycle := fmod(time, 4.5)
	var idle_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	if cycle < 1.2:
		var k := sin(PI * cycle / 1.2) * idle_w
		torso.rotation.z += 0.08 * sin(cycle * TAU * 1.7) * k
		arm_l.rotation.z += 0.15 * k
		arm_r.rotation.z -= 0.15 * k
	elif cycle > 2.0 and cycle < 3.0:
		var k := sin(PI * (cycle - 2.0)) * idle_w
		_arm(arm_r, Vector3(-1.9, 0.0, 0.9), k)
		head.rotation.x += 0.3 * k
		head.rotation.y += 0.3 * k
	# Attack: wind the piton back, then jab it straight out.
	_arm(arm_r, Vector3(-0.9, 0.0, -0.2), windup_blend)
	if attack_kick > 0.0:
		var jab := sin(PI * minf(attack_kick * 1.4, 1.0))
		arm_r.rotation = Vector3(-1.55 * jab - 0.4 * (1.0 - jab), 0.0, 0.0)
		torso.rotation.y += 0.3 * jab
	var glow := 1.6 + 0.8 * windup_blend
	if cast_pulse > 0.0:
		glow += _cast_pose()
	# Drop: hidden while out of sight (the unit is in stasis), then the slam
	# and the chute popping open over him.
	_chute_open.visible = _chute_t > 0.0 and _chute_t < 1.2
	if _chute_open.visible:
		var pop := ease01(_chute_t / 0.15)
		# Never quite zero: the sculpted canopy's bone needs a real basis.
		_chute_open.position = CHUTE_AT
		_chute_open.scale = CHUTE_SIZE * maxf(pop * (1.0 - ease01((_chute_t - 0.9) / 0.3)), 0.001)
		hips.position.y -= 0.3 * (1.0 - ease01(_chute_t / 0.4))
	for can in _canisters:
		can.visible = _chaff <= 0.0 or _chaff > 0.85
	# Glance flourish: as he looks back over his shoulder at the chute the
	# seams and visor warm up.
	glow += 0.9 * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	_seam_mat.emission_energy_multiplier = glow
	_visor_mat.emission_energy_multiplier = 1.0 + 0.5 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## The ability poses, over the walk and idle. Returns extra seam glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Pod Spike: a piton punch, a short pull, then the second hammer-blow.
			var first := sin(PI * clampf(t / 0.3, 0.0, 1.0))
			var second := sin(PI * clampf((t - 0.3) / 0.3, 0.0, 1.0))
			var jab := maxf(first, second)
			_arm(arm_r, Vector3(-1.6 * jab, 0.0, 0.0), w)
			torso.rotation.y += 0.4 * jab * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.5, w)
			return 3.0 * jab * w
		"W":
			# Radar Blackout: crouches and pops the chaff canisters off the harness.
			var crouch := ease01(t * 5.0)
			hips.position.y -= 0.25 * crouch * w
			torso.rotation.x += 0.35 * crouch * w
			_arm(arm_l, Vector3(-0.6, 0.0, 0.9), w)
			_arm(arm_r, Vector3(-0.6, 0.0, -0.9), w)
			return 0.5 * w
		"E":
			# Ripcord: slashes across the chute cords, then kicks off.
			var slash := ease01(t / 0.2)
			_arm(arm_r, Vector3(-2.4 + 1.6 * slash, 0.0, lerpf(0.8, -0.6, slash)), w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.9, ease01((t - 0.15) / 0.15) * w)
			torso.rotation.x += 0.25 * w
			return 1.0 * w
		"R":
			# Drop: a deep crouch and a launch straight up.
			var crouch := ease01(t / 0.15)
			var launch := ease01((t - 0.15) / 0.2)
			hips.position.y -= 0.35 * crouch * (1.0 - launch) * w
			hips.position.y += 2.5 * launch * w
			_arm(arm_l, Vector3(-3.0, 0.0, 0.2), launch * w)
			_arm(arm_r, Vector3(-3.0, 0.0, -0.2), launch * w)
			return 4.0 * w
	return 0.0


## Death: the harness vents (seams flare and die) and the chute spills out.
func _death_extra(d: float) -> void:
	var spill := ease01((d - 0.35) / 0.5)
	_chute_open.visible = spill > 0.0
	_chute_open.position = Vector3(0, 0.2 - 0.5 * spill, 0.4 * spill)
	_chute_open.scale = Vector3(1.3, 0.2, 1.5) * maxf(spill, 0.001)
	_seam_mat.emission_energy_multiplier = 4.0 * (1.0 - ease01(d / 0.6))
