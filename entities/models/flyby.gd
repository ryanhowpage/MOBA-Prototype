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
## How far she banks on Delta-V, 0 to 1, and the seconds since she began.
var _bank := 0.0
var _bank_t := 0.0
var _orbit := 0.0
var _fall_start := Vector3.ZERO


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var suit := mat_hull  # paint and trim come from ArtDirection
	humanoid({"hip": 0.95, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.6})
	stride = 0.58
	arm_swing = 0.5
	lean = 0.3
	motion_style({
		"breath_rate": 3.1, "breath": 0.78, "sway_rate": 1.8, "sway": 0.72,
		"fidget": "tilt", "fidget_every": 6.8, "fidget_len": 1.35,
		"bounce": 0.28, "swagger": 0.85, "nod": -0.18, "crouch": 0.18,
		"atk_lean": -0.3, "atk_twist": 0.24, "atk_follow": 3.65,
		"cast_snap": 3.2, "cast_accent": "hop", "cast_amp": 0.48,
	})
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
	# Capture the offset once, before the shared pose resets the hips.
	if dying and death_t == 0.0:
		_fall_start = hips.position - Vector3.UP * hip_height
	pose_humanoid()
	leg_r.scale.y = 1.0
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Wings flex at idle and sweep back on the run.
	for i in _wings.size():
		var s := -1.0 if i == 0 else 1.0
		_wings[i].rotation = Vector3(0.0, -0.35 * run * s, 0.08 * sin(time * 1.6) * still * s)
	# Idle: she bobs on her toes like she's about to take off, knees flexing
	# in turn and arms floating out for balance.
	var bob := sin(time * 2.4)
	hips.position.y += 0.018 * bob * bob * still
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
	# The boot is already at full extension when the bash connects.
	if time > 0.0 and not dying:
		var hit := ease01(attack_kick / 0.8)
		var weight := (1.0 - move_blend) * (1.0 - ease01(cast_t() / 0.16) * cast_env())
		var snap := hit * weight
		var draw := windup_blend * (1.0 - hit) * weight
		var arc := sin(PI * snap)
		var hover := flourish()
		# The planted pose takes over faster than the airborne hips can settle.
		var carry := minf(hit, 1.0 - move_blend * move_blend)
		carry = minf(carry, 1.0 - ease01(cast_t() / 0.5) * cast_env())
		hips.position.y += 0.105 * hover + 0.17 * carry + 0.08 * sin(PI * carry)
		hips.position.z += 1.25 * carry - 0.055 * draw
		leg_r.scale.y += 0.13 * snap
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.52, draw)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.73, snap)
		leg_r.rotation.z -= 0.16 * arc
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.56, snap)
		torso.rotation.x -= 0.52 * snap + 0.12 * arc
		torso.rotation.y += 0.19 * snap - 0.27 * draw
		head.rotation.x += 0.36 * snap
		_arm(arm_l, Vector3(-0.85, 0, 0.76), snap)
		_arm(arm_r, Vector3(0.85, 0, -0.68), snap)
		var flick := sin(TAU * flourish_t()) * hover
		_wing_pose(0.53 * run + 0.24 * snap, 0.15 * snap + 0.51 * flick, 0.12 * step)
		glow += 1.5 * snap + 0.72 * hover
	if cast_pulse > 0.0:
		var c := _cast_pose()
		rate += c.x
		glow += c.y
	if time > 0.0 and not dying:
		# A cast can arrive before its hold, or alone in the preview, so the
		# cast's pulse banks her too. Release also casts W: never bank on
		# that pulse. One weight for both, so neither can jump.
		var pulse := cast_key == "W" and cast_pulse > 0.4 and not (act == "fling" and act_t < cast_len)
		_bank = move_toward(_bank, 1.0 if pulse or (hold == "swing" and _kit_holds) else 0.0, delta * 8.0)
		_bank_t = _bank_t + delta if _bank > 0.0 else 0.0
		if _bank > 0.0:
			_swing_bank(ease01(_bank), _bank_t)
		if act == "fling" and act_t < 0.25:
			_push_off(act_t)
	if dying:
		rate *= 1.0 - ease01(death_t / 0.63)
	else:
		_visor_mat.emission_energy_multiplier = VISOR_GLOW
	_orbit += rate * delta
	_rings[0].rotation.y = _orbit
	_rings[1].rotation.y = -_orbit * 1.3
	_ring_mat.emission_energy_multiplier = glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1


func _wing_pose(sweep: float, flare: float, bank: float) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation.y = side * sweep
		_wings[i].rotation.z += side * flare + bank


## The kit advances around +X toward +Z and faces the tangent, so the
## tether always pulls toward local -X. Trail the boots outside the turn.
func _swing_bank(w: float, seconds: float) -> void:
	var load_up := ease01(seconds / 0.15)
	var dip := sin(PI * clampf(seconds / 0.6, 0.0, 1.0))
	hips.position = hips.position.lerp(Vector3(-0.15, 1.13 + 0.11 * dip, 0.04), w)
	hips.rotation.z += (0.34 + 0.18 * load_up) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.26, -0.32, 0.41 + 0.12 * dip), w)
	head.rotation = head.rotation.lerp(Vector3(-0.18, 0.24, -0.39), w)
	_arm(arm_r, Vector3(-1.35, -0.42, -1.23), w)
	_arm(arm_l, Vector3(0.96, 0.0, 0.92), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.67, 0.0, -0.12), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.53 + 0.18 * dip, 0.0, 0.27), w)
	_wing_pose(lerpf(_wings[1].rotation.y, 0.42 + 0.23 * load_up, w), 0.24 * w, -0.31 * w)


## The inside hand lets go, both wings drive down and the trailing leg
## straightens behind her. Blend over the last frames of the bank.
func _push_off(seconds: float) -> void:
	var drive := ease01(seconds / 0.075)
	var w := drive * (1.0 - ease01((seconds - 0.1) / 0.15))
	var beat := sin(PI * seconds / 0.25)
	hips.position = hips.position.lerp(Vector3(0.06, 1.15, 0.33), w)
	hips.rotation.z = lerpf(hips.rotation.z, -0.18, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.85, 0.13, -0.17), w)
	head.rotation = head.rotation.lerp(Vector3(-0.63, 0, 0.1), w)
	_arm(arm_r, Vector3(0.78, 0, -0.81), w)
	_arm(arm_l, Vector3(-1.94, 0, 0.31), w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.04, w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.72, w)
	_wing_pose(lerpf(_wings[1].rotation.y, 0.81, w), (0.54 - 0.96 * drive) * beat, 0.15 * w)


## Return extra thruster speed and glow. Complete rotations about the hips
## independently of the envelope so recovery never unwinds a finished turn.
func _cast_pose() -> Vector2:
	var t := cast_t()
	var w := ease01(t / 0.16) * cast_env()
	var push := sin(PI * t)
	match cast_key:
		"Q":
			# Slip a wing under the pass, the outside hand high for balance.
			torso.rotation += Vector3(0.53, -0.18, -0.57 + 0.19 * push) * w
			head.rotation += Vector3(-0.39, 0.16, 0.33) * w
			_arm(arm_l, Vector3(0.92, 0, 0.71), w)
			_arm(arm_r, Vector3(0.49, 0, -1.05), w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.43, w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.58, w)
			hips.position.x -= 0.18 * w
			hips.position.y = lerpf(hips.position.y, 0.94, w)
			_wing_pose(0.73 * w + _wings[1].rotation.y * (1.0 - w), -0.14 * w, -0.22 * w)
			return Vector2(7.0, 2.4) * w
		"W":
			return Vector2(10.0, 3.5) * w
		"E":
			# Rotate the tucked pilot around her belt, not around the floor.
			var flip := ease01(t / 0.84)
			var tuck := sin(PI * flip)
			hips.rotation.x = -TAU * flip
			hips.position.y += 0.56 * tuck
			hips.position.z -= 0.23 * tuck
			torso.rotation.x -= 0.28 * tuck
			head.rotation.x += 0.35 * tuck
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.13, tuck)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.04, tuck)
			_arm(arm_l, Vector3(-1.3, 0, 0.66), w)
			_arm(arm_r, Vector3(-1.3, 0, -0.66), w)
			_wing_pose(0.94 * w + _wings[1].rotation.y * (1.0 - w), 0.29 * w, 0)
			return Vector2(6.0, 2.5) * w
		"R":
			# Bank through a complete circle. Unfold both boots together
			# as the pilot comes around to face the target again.
			var phase := minf(t / 0.67, 1.0)
			var loop := phase - 0.16 * sin(TAU * phase) / TAU
			var bank := sin(PI * loop)
			var kick := ease01((t - 0.56) / 0.15) * ease01((1.0 - t) / 0.23)
			hips.rotation.y += TAU * loop
			hips.position += Vector3(0.78 * sin(TAU * loop), 0.68 * bank + 0.35 * kick,
					0.69 * (1.0 - cos(TAU * loop)) + 0.63 * kick)
			torso.rotation += Vector3(0.28 * bank - 0.88 * kick, 0, -0.74 * bank)
			head.rotation.x += 0.62 * kick
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.63, bank)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.44, bank)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.54, kick)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.54, kick)
			_arm(arm_l, Vector3(0.6, 0, 1.19), w)
			_arm(arm_r, Vector3(0.6, 0, -1.19), w)
			_wing_pose(_wings[1].rotation.y * (1.0 - w) + 0.61 * bank - 0.29 * kick, 0.34 * w, 0.18 * bank)
			return Vector2(12.0, 4.0) * w
	return Vector2.ZERO


func _death_extra(d: float) -> void:
	# Land chest first so the folded wings stay above the deck.
	var spin := ease01(d / 0.51)
	var fall := ease01((d - 0.15) / 0.48)
	var slide := ease01((d - 0.44) / 0.48)
	var fold := ease01(d / 0.53)
	var lift := sin(PI * clampf(d / 0.63, 0.0, 1.0))
	rotation = Vector3.ZERO
	position.y = 0.0
	hips.rotation = Vector3(PI * 0.5 * fall, -0.64 * PI * spin * death_side, 0)
	hips.position = Vector3(0.36 * slide * death_side, lerpf(hip_height, 0.28, fall) + 0.49 * lift, 0.19 * slide)
	hips.position += _fall_start * (1.0 - ease01(d / 0.12))
	leg_l.rotation = Vector3(0.45 * lift, 0, 0.19 * fold)
	leg_r.rotation = Vector3(0.76 * lift, 0, -0.14 * fold)
	torso.rotation = Vector3.ZERO
	head.rotation = Vector3(-0.34 * fold, 0.39 * fold * death_side, 0)
	arm_l.rotation = Vector3(-2.96 * fold, 0, 0.53)
	arm_r.rotation = Vector3(-2.93 * fold, 0, -0.71)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation = Vector3(-0.48 * fold, 0.42 * fold * side, -1.37 * fold * side)
	var fade := 1.0 - ease01(d / 0.8)
	_ring_mat.emission_energy_multiplier = 1.8 * fade
	_visor_mat.emission_energy_multiplier = VISOR_GLOW * (1.0 - ease01((d - 0.3) / 0.6))
