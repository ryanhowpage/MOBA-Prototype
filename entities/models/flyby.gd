extends ChampionModel
## Flyby, Engage (Halcyon): a slim probe pilot in a winged flight suit. Deep
## indigo suit with silver piping, a streamlined helmet with a violet visor
## and a short fin on top, two swept silver wings on the shoulder blades,
## and two orbital ring thrusters circling her waist at crossed tilts, each
## with a glowing violet thruster pod.
## Idle: the waist rings orbit slowly and the wings flex. Run: a light,
## quick run, leaning in, wings swept back. Attack: a snap kick. Q Close Pass
## drops into a low dash, arms back; W Delta-V flares the wings and the rings
## blaze; E Retroburn is a back-flip with a thruster burst; R Escape Velocity
## loops (a full turn) and lands a drop-kick. Death: the rings slow and stop
## and she drifts down onto her back.

const SILVER := Color(0.8, 0.82, 0.88)
const VIOLET := Color(0.66, 0.6, 1.0)
## Colored glass that glows a little, so the visor doesn't bloom to white.
const VISOR_GLOW := 0.42

var _ring_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _rings: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _orbit := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var suit := mat_hull  # paint and trim come from ArtDirection
	humanoid({"hip": 0.95, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.6})
	stride = 0.58
	arm_swing = 0.5
	lean = 0.3
	_ring_mat = DarkRelay.glow_mat(VIOLET, 1.0)
	_visor_mat = DarkRelay.glow_mat(VIOLET, VISOR_GLOW)
	var silver := DarkRelay.hull_mat(SILVER.darkened(0.2))
	# Silver piping down the suit, a team band at the waist.
	for s in [-1.0, 1.0]:
		part(box(0.025, 0.46, 0.025), silver, Vector3(0.12 * s, 0.42, 0.11), Vector3(0, 0, 6 * s), Vector3.ONE, torso)
	part(box(0.38, 0.05, 0.24), mat_team, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.28, 0.24, 0.12), mat_trim, Vector3(0, 0.44, -0.15), Vector3.ZERO, Vector3.ONE, torso)
	# Streamlined helmet with a wide visor and a short fin.
	head.position = Vector3(0, 0.8, 0.0)
	part(sphere(0.14, 14), suit, Vector3(0, 0.04, -0.02), Vector3.ZERO, Vector3(0.95, 1.0, 1.25), head)
	part(sphere(0.11, 12), _visor_mat, Vector3(0, 0.03, 0.07), Vector3.ZERO, Vector3(1.0, 0.65, 0.7), head)
	part(box(0.025, 0.08, 0.22), silver, Vector3(0, 0.17, -0.04), Vector3(-12, 0, 0), Vector3.ONE, head)
	# Swept wings on the shoulder blades (hinged at the spine).
	for s in [-1.0, 1.0]:
		var wing := pivot(Vector3(0.08 * s, 0.6, -0.16), torso)
		part(box(0.5, 0.025, 0.16), silver, Vector3(0.27 * s, 0.0, -0.06), Vector3(0, 22 * s, -14 * s), Vector3.ONE, wing)
		part(box(0.44, 0.02, 0.03), _ring_mat, Vector3(0.26 * s, 0.0, -0.15), Vector3(0, 22 * s, -14 * s), Vector3.ONE, wing)
		_wings.append(wing)
	# Two orbital ring thrusters circling the waist at crossed tilts.
	for i in 2:
		var ring := pivot(Vector3(0, 0.24, 0), torso)
		ring.rotation = Vector3(0.35 if i == 0 else -0.35, 0.0, 0.25 if i == 0 else -0.25)
		var spin := pivot(Vector3.ZERO, ring)
		part(torus(0.34, 0.37, 32), _ring_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, spin)
		part(sphere(0.045, 8), silver, Vector3(0.355, 0, 0), Vector3.ZERO, Vector3.ONE, spin)
		part(sphere(0.03, 8), _visor_mat, Vector3(-0.355, 0, 0), Vector3.ZERO, Vector3.ONE, spin)
		_rings.append(spin)
	for arm in [arm_l, arm_r]:
		part(box(0.1, 0.12, 0.1), mat_trim, Vector3(0, -0.56, 0), Vector3.ZERO, Vector3.ONE, arm)
	for leg in [leg_l, leg_r]:
		part(box(0.13, 0.08, 0.26), silver, Vector3(0, -0.91, 0.05), Vector3.ZERO, Vector3.ONE, leg)


func on_revive() -> void:
	super.on_revive()
	rotation = Vector3.ZERO
	position.y = 0.0


func _pose(delta: float) -> void:
	pose_humanoid()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Wings flex at idle and sweep back on the run.
	for i in _wings.size():
		var s := -1.0 if i == 0 else 1.0
		_wings[i].rotation = Vector3(0.0, -0.35 * run * s, 0.08 * sin(time * 1.6) * still * s)
	# Idle: she bobs on her toes like she's about to take off, knees flexing
	# in turn and arms floating out for balance.
	var bob := sin(time * 2.4)
	hips.position.y += 0.05 * absf(bob) * still
	head.rotation.y += 0.35 * sin(time * 0.8) * still
	torso.rotation.z += 0.1 * bob * still
	# Both arms are held off her sides, clear of the rings.
	arm_l.rotation.z += 0.34
	arm_r.rotation.z -= 0.34
	arm_l.rotation.z += 0.3 * (0.5 + 0.5 * sin(time * 1.2)) * still
	arm_r.rotation.z -= 0.3 * (0.5 + 0.5 * sin(time * 1.2 + 1.0)) * still
	torso.rotation.x -= 0.12 * absf(bob) * still
	# Walk: she banks into each step like a turn, arms held out like wings.
	torso.rotation.z += 0.22 * gait_wave() * run
	head.rotation.z -= 0.15 * gait_wave() * run
	arm_l.rotation.z += 0.3 * run
	arm_r.rotation.z -= 0.3 * run
	var rate := 1.2 + 3.0 * run
	var glow := 1.8
	# Attack: a snap kick with the right leg.
	if windup_blend > 0.0:
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.5, windup_blend)
		torso.rotation.x -= 0.1 * windup_blend
	if attack_kick > 0.0:
		var k := sin(PI * minf(attack_kick * 1.4, 1.0))
		leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.5, k)
		torso.rotation.x -= 0.25 * k
		_arm(arm_l, Vector3(-0.8, 0.0, 0.5), k)
		glow += 1.5 * k
	if cast_pulse > 0.0:
		var c := _cast_pose()
		rate += c.x
		glow += c.y
	if not dying:
		rotation.x = 0.0
	_orbit += rate * delta
	_rings[0].rotation.y = _orbit
	_rings[1].rotation.y = -_orbit * 1.3
	_ring_mat.emission_energy_multiplier = glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1


## The ability poses. Returns (extra ring spin, extra glow).
func _cast_pose() -> Vector2:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Close Pass: drops low, leans hard, arms swept back like wings.
			torso.rotation.x += 0.5 * w
			hips.position.y -= 0.12 * w
			_arm(arm_l, Vector3(0.9, 0.0, 0.5), w)
			_arm(arm_r, Vector3(0.9, 0.0, -0.5), w)
			for i in _wings.size():
				_wings[i].rotation.y += (0.5 if i == 0 else -0.5) * w
			return Vector2(8.0 * w, 2.0 * w)
		"W":
			# Delta-V: a sprinter's burst. She drops into a crouch, leans far
			# forward with both arms swept back past her hips, chin up, and
			# the wings flare as the rings blaze.
			for i in _wings.size():
				_wings[i].rotation.z += (-0.5 if i == 0 else 0.5) * w
			var dip := ease01(t / 0.12)
			_arm(arm_l, Vector3(1.0, 0.3, 0.55), dip * w)
			_arm(arm_r, Vector3(1.0, -0.3, -0.55), dip * w)
			torso.rotation.x += 0.55 * dip * w
			head.rotation.x -= 0.4 * dip * w
			hips.position.y -= 0.14 * dip * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, dip * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.45, dip * w)
			return Vector2(10.0 * w, 3.5 * w)
		"E":
			# Retroburn: a full back-flip over the cast, tucked.
			var flip := ease01(clampf(t / 0.7, 0.0, 1.0))
			rotation.x = -TAU * flip * w if w > 0.2 else 0.0
			position.y = 0.4 * sin(PI * flip) * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.2, w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.2, w)
			return Vector2(6.0 * w, 2.5 * w)
		"R":
			# Escape Velocity: a spinning loop round the target, then a drop-kick.
			var loop := ease01(clampf(t / 0.45, 0.0, 1.0))
			var kick := ease01((t - 0.45) / 0.12)
			rotation.y = TAU * loop * (1.0 - kick) * w
			position.y = 0.3 * sin(PI * loop) * w
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.6, kick * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.4, kick * w)
			torso.rotation.x -= 0.4 * kick * w
			return Vector2(12.0 * w, 4.0 * w)
	return Vector2.ZERO


## Death: the rings slow and stop, the wings fold and the glow fades.
func _death_extra(d: float) -> void:
	# Her own fall: knocked out of the air, she spins a half turn and dives
	# forward flat, arms flung ahead and legs trailing.
	var a := ease01(d / 0.3)
	var b := ease01((d - 0.15) / 0.55)
	rotation = Vector3(1.35 * b, -PI * 0.6 * a * death_side, 0.0)
	position.y = 0.25 * sin(PI * clampf(d / 0.55, 0.0, 1.0)) - 0.05 * b
	hips.position = Vector3(0.0, hip_height * (1.0 - 0.15 * a), 0.0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(0.55 * a, 0.0, 0.2 * a)
	leg_r.rotation = Vector3(0.75 * a, 0.0, -0.15 * a)
	torso.rotation = Vector3(-0.3 * b, 0.0, 0.0)
	head.rotation = Vector3(-0.5 * b, 0.0, 0.0)
	_arm(arm_l, Vector3(-2.9, 0.0, 0.35), a)
	_arm(arm_r, Vector3(-2.9, 0.0, -0.35), a)
	var fade := 1.0 - ease01(d / 0.8)
	_orbit += 0.05 * fade
	_rings[0].rotation.y = _orbit
	_rings[1].rotation.y = -_orbit * 1.3
	for i in _wings.size():
		_wings[i].rotation.z = lerpf(_wings[i].rotation.z, (0.6 if i == 0 else -0.6), ease01(d / 0.5))
	_ring_mat.emission_energy_multiplier = 1.8 * fade
	_visor_mat.emission_energy_multiplier = VISOR_GLOW * (1.0 - ease01((d - 0.3) / 0.6))
