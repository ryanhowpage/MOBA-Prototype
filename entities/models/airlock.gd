extends ChampionModel
## Airlock, Assassin (Kestrel): a tall, thin station-security android built
## into an airlock door. Gloss white panels with frosted pale-blue edges, a
## narrow head with a single horizontal sensor slit, a circular pressure
## door ring on its back (eight panels round a hub, four red warning
## lights), and a long vacuum blade along each forearm.
## Idle: the door ring turns slowly and the warning lights pulse. Walk: a
## smooth glide, feet barely lifting. Attack: a quick forearm slash. Q
## Pressure Cut is a fast cross-body slash; W Overpressure points at the
## target while the ring spins up and vents; E Vent Drag rushes forward,
## both blades out; R Outer Door slams both forearms down and the ring
## flares red. Death: the door ring's panels open outward and it powers down.

const SHELL := Color(0.5, 0.64, 0.78)
const FROST := Color(0.75, 0.92, 1.0)
const ALARM := Color(1.0, 0.28, 0.22)

var _frost_mat: StandardMaterial3D
var _alarm_mat: StandardMaterial3D
var _slit_mat: StandardMaterial3D
## The door ring on its back (spins on its local Z).
var _ring: Node3D
## The ring's eight door panels (slide outward on death and Overpressure).
var _panels: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _spin := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var shell := DarkRelay.hull_mat(SHELL.darkened(0.4))
	DarkRelay.add_rim(shell, team_color, 0.04, 2.2)
	mat_hull = shell
	mat_trim = DarkRelay.hull_mat(Color(0.1, 0.12, 0.15))
	humanoid({"hip": 1.08, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.36, "torso_h": 0.62, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.72})
	stride = 0.45
	arm_swing = 0.18
	lean = 0.22
	foot_lift = 0.03
	_frost_mat = DarkRelay.glow_mat(FROST, 1.6)
	_alarm_mat = DarkRelay.glow_mat(ALARM, 2.4)
	_slit_mat = DarkRelay.glow_mat(FROST.lightened(0.3), 3.0)
	var gloss := DarkRelay.hull_mat(SHELL.darkened(0.15))
	# Chest plates with frosted seams and a team band at the waist.
	part(box(0.3, 0.34, 0.03), gloss, Vector3(0, 0.5, 0.12), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.02, 0.36, 0.035), _frost_mat, Vector3(0, 0.5, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.32, 0.02, 0.035), _frost_mat, Vector3(0, 0.33, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.38, 0.05, 0.24), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Narrow head: a tall rounded box with one sensor slit.
	head.position = Vector3(0, 0.92, 0.0)
	part(box(0.16, 0.26, 0.2), gloss, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.17, 0.035, 0.03), _slit_mat, Vector3(0, 0.07, 0.1), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.05, 0.06, 0.1, 8), mat_trim, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, head)
	# The door ring on the back: a hub, eight door panels, a frosted rim and
	# four red warning lights.
	_ring = pivot(Vector3(0, 0.5, -0.17), torso)
	part(torus(0.36, 0.42, 28), gloss, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring)
	part(torus(0.415, 0.435, 28), _frost_mat, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring)
	part(cyl(0.09, 0.09, 0.06, 14), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring)
	for i in 8:
		var a := TAU * i / 8.0
		var p := pivot(Vector3.ZERO, _ring)
		p.rotation.z = a
		part(box(0.08, 0.24, 0.03), gloss, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, p)
		part(box(0.02, 0.24, 0.035), _frost_mat, Vector3(0.045, 0.22, 0), Vector3.ZERO, Vector3.ONE, p)
		_panels.append(p)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		part(sphere(0.035, 8), _alarm_mat, Vector3(cos(a) * 0.43, sin(a) * 0.43, -0.02), Vector3.ZERO, Vector3.ONE, _ring)
	# Forearm vacuum blades, long and thin, running past the hands.
	for arm in [arm_l, arm_r]:
		part(box(0.11, 0.3, 0.11), gloss, Vector3(0, -0.52, 0), Vector3.ZERO, Vector3.ONE, arm)
		var blade := pivot(Vector3(0, -0.45, 0.07), arm)
		part(box(0.015, 0.62, 0.05), _frost_mat, Vector3(0, -0.24, 0), Vector3.ZERO, Vector3.ONE, blade)
		part(prism(0.015, 0.1, 0.05), _frost_mat, Vector3(0, -0.6, 0), Vector3(180, 0, 0), Vector3.ONE, blade)
		_blades.append(blade)
	for leg in [leg_l, leg_r]:
		part(box(0.12, 0.06, 0.24), mat_trim, Vector3(0, -1.05, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.02, 0.4, 0.02), _frost_mat, Vector3(0.06, -0.55, 0.05), Vector3.ZERO, Vector3.ONE, leg)


func on_revive() -> void:
	super.on_revive()
	for p in _panels:
		p.scale = Vector3.ONE
	_ring.position = Vector3(0, 0.5, -0.17)


func _pose(delta: float) -> void:
	pose_humanoid()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Glide: low steps, body leaned forward and steady, arms held back.
	hips.position.y -= 0.01 * absf(gait_wave()) * run
	torso.rotation.y *= 0.3
	arm_l.rotation = Vector3(0.35 * run - 0.1, 0.0, 0.12)
	arm_r.rotation = Vector3(0.35 * run - 0.1, 0.0, -0.12)
	# The glide keeps the head dead level and dips the chest on each step.
	torso.rotation.x += 0.1 * absf(gait_wave()) * run
	head.rotation.x -= 0.1 * absf(gait_wave()) * run
	hips.rotation.y = 0.0
	# Idle: a sentry's scan. The head snaps left, holds, snaps right, the
	# chest following a beat later, the blades lifting a little on each look.
	var scan := clampf(sin(time * 1.4) * 2.5, -1.0, 1.0)
	var chest := clampf(sin(time * 1.4 - 0.6) * 2.0, -1.0, 1.0)
	head.rotation.y += 0.7 * scan * still
	torso.rotation.y += 0.25 * chest * still
	arm_l.rotation.x -= 0.25 * maxf(scan, 0.0) * still
	arm_r.rotation.x -= 0.25 * maxf(-scan, 0.0) * still
	var spin_rate := 0.4 + 1.6 * run
	var alarm := 1.2 + 0.8 * (0.5 + 0.5 * sin(time * 2.0)) * still
	var frost := 1.6
	# Attack: the right blade drawn back, then a flat slash across.
	if windup_blend > 0.0:
		_arm(arm_r, Vector3(-1.2, 0.9, -0.5), windup_blend)
		torso.rotation.y += 0.3 * windup_blend
		frost += windup_blend
	if attack_kick > 0.0:
		var k := sin(PI * minf(attack_kick * 1.4, 1.0))
		_arm(arm_r, Vector3(-1.3, -0.8, 0.2), k)
		torso.rotation.y -= 0.45 * k
		frost += 2.0 * k
	if cast_pulse > 0.0:
		var c := _cast_pose()
		spin_rate += c.x
		alarm += c.y
		frost += c.z
	_spin += spin_rate * delta
	_ring.rotation.z = _spin
	_alarm_mat.emission_energy_multiplier = alarm
	_frost_mat.emission_energy_multiplier = frost
	if stunned:
		head.rotation.z = sin(time * 7.0) * 0.1


## The ability poses. Returns (extra ring spin, extra alarm glow, extra frost glow).
func _cast_pose() -> Vector3:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Pressure Cut: both blades whip across the body, high to low.
			var cut := ease01(t / 0.1)
			_arm(arm_r, Vector3(lerpf(-2.4, -0.9, cut), lerpf(0.9, -0.9, cut), 0.0), w)
			_arm(arm_l, Vector3(-0.6, 0.0, 0.4), w)
			torso.rotation.y += lerpf(0.4, -0.5, cut) * w
			return Vector3(2.0, 0.0, 3.0 * w)
		"W":
			# Overpressure: a wide braced stance, both blades thrown out to the
			# sides as the ring spins hard and its panels pop out to vent.
			var brace := ease01(t / 0.12)
			_arm(arm_l, Vector3(-0.5, 0.0, 1.45), brace * w)
			_arm(arm_r, Vector3(-0.5, 0.0, -1.45), brace * w)
			leg_l.rotation.z += 0.32 * brace * w
			leg_r.rotation.z -= 0.32 * brace * w
			hips.position.y -= 0.12 * brace * w
			torso.rotation.x -= 0.25 * brace * w
			torso.rotation.y += 0.35 * brace * w
			head.rotation.x -= 0.3 * brace * w
			var vent := sin(PI * clampf((t - 0.15) / 0.4, 0.0, 1.0))
			for p in _panels:
				p.scale = Vector3(1.0, 1.0 + 0.35 * vent * w, 1.0)
			return Vector3(14.0 * w, 2.0 * w, 2.0 * w)
		"E":
			# Vent Drag: a one-arm haul. The right blade reaches out, hooks,
			# and drags back past the hip while the body leans back against
			# the pull and the right foot plants behind.
			var reach := ease01(t / 0.08)
			var haul := ease01((t - 0.1) / 0.2)
			_arm(arm_r, Vector3(lerpf(-1.7, 0.5, haul), 0.0, lerpf(-0.2, -0.35, haul)), reach * w)
			_arm(arm_l, Vector3(-0.3, 0.0, 0.7), reach * w)
			torso.rotation.x -= 0.4 * haul * w
			torso.rotation.y -= 0.35 * haul * w
			hips.position.z -= 0.15 * haul * w
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.55, haul * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.3, haul * w)
			return Vector3(4.0, 0.0, 2.5 * w)
		"R":
			# Outer Door: both forearms raised high, then slammed down; the
			# ring stops dead and every light goes red.
			var up := ease01(t / 0.12)
			var slam := ease01((t - 0.18) / 0.1)
			var x := lerpf(lerpf(0.0, -2.8, up), -0.4, slam)
			_arm(arm_r, Vector3(x, 0.0, -0.3), w)
			_arm(arm_l, Vector3(x, 0.0, 0.3), w)
			torso.rotation.x += 0.3 * slam * w
			hips.position.y -= 0.1 * slam * w
			return Vector3(-0.4 * w, 4.0 * w, 1.5 * w)
	for p in _panels:
		p.scale = Vector3.ONE
	return Vector3.ZERO


## Death: the ring's door panels slide open and the lights die.
func _death_extra(d: float) -> void:
	# Its own shutdown: no fall. The joints unlock and it sinks straight down
	# onto folded legs, turning a slow quarter turn, chin dropping to its
	# chest and the blades hanging.
	var a := ease01(d / 0.6)
	var b := ease01((d - 0.3) / 0.6)
	rotation = Vector3(0.0, 0.8 * b * death_side, 0.0)
	position.y = -0.08 * b
	hips.position = Vector3(0.0, hip_height * (1.0 - 0.55 * a), 0.0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-1.5 * a, 0.0, 0.15 * a)
	leg_r.rotation = Vector3(-1.5 * a, 0.0, -0.15 * a)
	torso.rotation = Vector3(-0.15 * a, 0.0, 0.0)
	head.rotation = Vector3(0.95 * b, 0.0, 0.0)
	_arm(arm_l, Vector3(0.35, 0.0, 0.02), a)
	_arm(arm_r, Vector3(0.35, 0.0, -0.02), a)
	var open := ease01(d / 0.5)
	for p in _panels:
		p.scale = Vector3(1.0, 1.0 + 0.6 * open, 1.0)
	var fade := 1.0 - ease01((d - 0.3) / 0.6)
	_alarm_mat.emission_energy_multiplier = 2.4 * fade * (1.0 if fmod(d * 8.0, 1.0) > 0.4 else 0.3)
	_slit_mat.emission_energy_multiplier = 3.0 * fade
	_frost_mat.emission_energy_multiplier = 1.6 * fade
