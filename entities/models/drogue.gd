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
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var plate := DarkRelay.hull_mat(Color(0.2, 0.21, 0.24))
	DarkRelay.add_rim(plate, team_color, 0.04, 2.2)
	mat_hull = plate
	mat_trim = DarkRelay.hull_mat(Color(0.1, 0.1, 0.12))
	humanoid({"hip": 0.95, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.135, "arm_w": 0.09, "arm_len": 0.58})
	stride = 0.6
	step_scale = 1.05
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


## Ease through mid-step without changing peak travel at any stride.
func _compression(offset := 0.0) -> float:
	var wave := sin(gait_phase + offset)
	return wave * wave * stride_scale


func _pose(delta: float) -> void:
	pose_humanoid()
	# Carry the extra travel of the longer step so the planted boot stays put.
	leg_l.position.z = -sin(leg_l.rotation.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	leg_r.position.z = -sin(leg_r.rotation.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	_chute_t += delta
	_chaff = maxf(_chaff - delta, 0.0)
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Keep the low dip shallow enough to avoid a second knee fold.
	hips.position.y -= (0.004 + 0.014 * _compression()) * run
	torso.rotation.x += 0.12 * run
	# Slow the piton as the shared elbow reaches full bend at -0.45.
	var swing := sin(gait_phase)
	var reach := gait_wave() * (0.52 + 0.48 * swing * swing)
	arm_r.rotation = Vector3(lerpf(-0.3, -0.45, run) + reach * 0.40 * run, 0.0, -0.08)
	arm_l.rotation = Vector3(lerpf(-0.2, -0.4, run) - gait_wave() * 0.40 * run, 0.0, 0.08)
	head.rotation = Vector3(-torso.rotation.x * 0.6, 0, 0)
	for i in _pistons.size():
		_pistons[i].scale = Vector3(1, 0.85 + 0.15 * _compression(0.5 * i), 1)
	# Idle: rolls his shoulders, then checks the ripcord handle.
	var cycle := fmod(time, 4.5)
	var idle_w := (0.0 if dying else still) * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	if cycle < 1.2:
		var k := sin(PI * cycle / 1.2) * idle_w
		torso.rotation.z += 0.08 * sin(cycle * TAU * 1.7) * k
		arm_l.rotation.z += 0.15 * k
		arm_r.rotation.z -= 0.15 * k
	elif cycle > 2.0 and cycle < 3.0:
		var k := ease01(sin(PI * (cycle - 2.0))) * idle_w * still
		_arm(arm_r, Vector3(-1.9, 0.0, 0.9), k)
		head.rotation.x += 0.3 * k
		head.rotation.y += 0.3 * k
	if time > 0.0:
		var breath := sin(time * 2.9)
		torso.rotation.x += 0.045 * breath * idle_w
		arm_l.rotation.z += 0.09 * (1.0 + breath) * idle_w
		arm_r.rotation.x -= 0.32 * (0.0 if dying else flourish())
		# Follow the planted leg, with the loose risers a beat behind the sash.
		hips.position.x += 0.025 * gait_wave(PI / 2.0)
		torso.rotation.y -= 0.10 * gait_wave()
		_trail(run)
	# Load the piton behind the shoulder. Full extension on contact,
	# then let the shoulder carry through while the arm retracts.
	var load_arm := ease01(windup_blend)
	_arm(arm_r, Vector3(0.55, 0.0, -0.52), load_arm)
	_arm(arm_l, Vector3(-1.0, 0.0, 0.48), load_arm)
	torso.rotation.y -= 0.38 * load_arm
	var jab := ease01(attack_kick * 1.35)
	var follow := sin(PI * attack_kick)
	_arm(arm_r, Vector3(-1.78, 0.0, -0.09), jab)
	_arm(arm_l, Vector3(0.66, 0.0, 0.58), jab)
	torso.rotation.y += 0.46 * jab + 0.15 * follow
	torso.rotation.x += 0.23 * jab
	head.rotation.y -= 0.28 * (jab - load_arm)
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
		var impact := 1.0 - ease01(_chute_t / 0.4)
		_plant(impact)
		torso.rotation.x += 0.65 * impact
		arm_l.rotation.z += 0.85 * impact
		arm_r.rotation.z -= 0.85 * impact
	for can in _canisters:
		can.visible = _chaff <= 0.0 or _chaff > 0.85
	# Glance flourish: as he looks back over his shoulder at the chute the
	# seams and visor warm up.
	glow += 0.9 * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	_seam_mat.emission_energy_multiplier = glow
	_visor_mat.emission_energy_multiplier = 1.0 + 0.5 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## The stance absorbs the drop only while planted. Leave walking legs alone.
func _plant(weight: float) -> void:
	var spread := 0.36 * weight * idle_weight()
	leg_l.rotation.z += spread
	leg_r.rotation.z -= spread
	hips.position.y -= hip_height * (1.0 - cos(spread))


## Delayed waves are sampled from the same phase even on a skipped frame.
func _trail(run: float) -> void:
	var tug := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
	var snap := sin(PI * attack_kick)
	var free := 1.0 - ease01(death_t / 0.65) if dying else 1.0
	_sash.rotation = Vector3(
		0.12 + 0.48 * run + 0.36 * gait_wave(-0.85) + 0.42 * tug,
		0.22 * snap, 0.14 + 0.10 * sin(time * 2.9 - 0.6) + 0.28 * tug) * free
	_tails.rotation = Vector3(
		0.18 + 0.65 * run + 0.23 * gait_wave(-1.35) + 0.58 * tug + 0.32 * snap,
		0.0, 0.13 * sin(time * 2.9 - 1.1) - 0.30 * gait_wave(-1.0) - 0.38 * tug) * free


## The ability poses, over the walk and idle. Returns extra seam glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := ease01(t / 0.14) * cast_env()
	match cast_key:
		"Q":
			# Punch, draw back high, then hammer down across the target.
			var pull := ease01((t - 0.17) / 0.16)
			var hammer := ease01((t - 0.33) / 0.15)
			var hit := (1.0 - pull + hammer) * w
			_arm(arm_r, Vector3(-1.72 - 0.95 * pull + 1.55 * hammer, 0.0, -0.58 * (pull - hammer)), w)
			_arm(arm_l, Vector3(0.45, 0.0, 0.68), hit)
			torso.rotation.y += 0.56 * hit - 0.32 * (pull - hammer)
			torso.rotation.x += (0.18 + 0.34 * hammer) * hit
			return 3.0 * hit
		"W":
			# Brace under the harness, then sweep both arms out with the chaff.
			var fan := ease01((t - 0.05) / 0.14) - 0.55 * ease01((t - 0.24) / 0.42)
			_plant(w)
			torso.rotation.x += (0.72 - 0.35 * fan) * w
			head.rotation.x -= 0.28 * w
			_arm(arm_l, Vector3(-0.72, 0.0, 0.4 + 1.25 * fan), w)
			_arm(arm_r, Vector3(-0.72, 0.0, -0.4 - 1.25 * fan), w)
			return (0.5 + fan) * w
		"E":
			# Cut across the pack, counterbalance with the free arm and kick back.
			var slash := ease01((t - 0.05) / 0.14)
			var kick := ease01((t - 0.13) / 0.19) * cast_env()
			var reach := ease01(t / 0.07) * cast_env()
			_arm(arm_r, Vector3(-2.45 + 2.55 * slash, 0.0, 0.42 - 1.58 * slash), reach)
			_arm(arm_l, Vector3(-1.45, 0.0, 0.25), kick)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.05, kick)
			torso.rotation.y += (0.42 - 1.08 * slash) * reach
			torso.rotation.x += 0.55 * kick
			torso.rotation.z -= 0.34 * kick
			return reach
		"R":
			# Compress, drive both arms overhead, then tuck one knee in flight.
			var launch := ease01((t - 0.065) / 0.135)
			var brace := ease01(t / 0.065) * (1.0 - launch)
			_plant(brace)
			hips.position.y += 2.5 * launch * w
			torso.rotation.x += 0.65 * brace - 0.16 * launch * w
			arm_l.rotation.z += 0.75 * brace
			arm_r.rotation.z -= 0.75 * brace
			_arm(arm_l, Vector3(-2.95, 0.0, 0.46), launch * w)
			_arm(arm_r, Vector3(-2.95, 0.0, -0.46), launch * w)
			leg_l.rotation.x -= 0.68 * launch * w
			leg_r.rotation.x += 0.42 * launch * w
			return 4.0 * w
	return 0.0


## Death: the harness vents (seams flare and die) and the chute spills out.
func _death_extra(d: float) -> void:
	# Unroll from the pack, then flatten the fabric beside the helmet.
	var spill := ease01((d - 0.35) / 0.38)
	var settle := ease01((d - 0.73) / 0.24)
	_chute_open.visible = spill > 0.0
	_chute_open.position = Vector3(0.24, 0.32 - 0.1 * settle, 0.66 - 0.2 * settle) * spill
	_chute_open.scale = Vector3(1.3, 0.32 - 0.12 * settle, 1.0 - 0.35 * settle) * maxf(spill, 0.001)
	_seam_mat.emission_energy_multiplier = 4.0 * (1.0 - ease01(d / 0.6))


## Catch the landing low, sweep the piton across the visor and stand guard.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	var rise := ease01((t - 0.13) / 0.44)
	var check := ease01((t - 0.19) / 0.24)
	var settle := ease01((t - 0.42) / 0.21)
	var breath := sin(4.4 * t)
	var spread := (0.74 - 0.27 * rise) * w
	leg_l.rotation.z += spread
	leg_r.rotation.z -= spread
	hips.position.y -= hip_height * (1.0 - cos(spread)) - 0.063 * sin(spread)
	torso.rotation += Vector3(0.82 - 0.66 * rise + 0.03 * breath, -0.57 * rise, -0.17) * w
	head.rotation += Vector3(-0.43 + 0.36 * rise, 0.58 * settle, 0.11) * w
	_arm(arm_r, Vector3(-0.32 - 2.1 * check + 0.82 * settle, 0, -0.29 + 1.11 * check), w)
	_arm(arm_l, Vector3(0.84 - 0.56 * rise, 0, 1.3 - 0.84 * settle), w)
	_tails.rotation.x += 0.53 * sin(PI * settle) * w
	_sash.rotation.z += (0.39 - 0.22 * settle + 0.09 * breath) * w
