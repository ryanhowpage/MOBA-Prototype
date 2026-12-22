extends ChampionModel
## Lagrange, Engage/Tank: a broad, squat station-keeper. A gyroscope ring turns
## around the waist (faster while casting, and spun up hard through the
## Transfer Orbit wind-up), folded solar fins on the back open wide for the
## jump, two amber marker buoys ride the shoulders, and a wide visor band
## wraps the head. Teal hull, amber running lights. Each spell has its own
## hand-made pose:
##   Q Lock Point: the right gauntlet comes down overhand like a mallet on a
##                 stake, the gyro snaps level and stops dead.
##   W Co-Orbit: the left arm reaches out flat to the ally and the body turns
##               a quarter round after it, the gyro tipping up on edge.
##   E Mooring Line: the right shoulder buoy fires out along the arm on a
##                   glowing line, then both gauntlets haul it back in while
##                   leaning back on the heels.
##   R Transfer Orbit: stretches up tall like a rocket on the pad, on the
##                     toes with both arms straight up together, the solar
##                     fins snapping fully open and the gyro spinning hard.
## Death: the gyro wobbles, slows and slumps down round the waist, and the
## fins fold flat.

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.2

var _gyro: Node3D
var _gyro_mat: StandardMaterial3D
var _fins: Array[Node3D] = []
var _buoys: Array[Node3D] = []
var _lamp_mat: StandardMaterial3D
var _spin := 0.0
var _line: MeshInstance3D
var _death_spin := 0.0
# Swing pivots for the sculpted mesh: the canvas tabard's front and back
# tails and the coil of mooring rope on the right hip.
var _tabard_f: Node3D
var _tabard_b: Node3D
var _coil: Node3D

const BUOY_REST := Vector3(0, 0.12, 0)
const ARM_LEN := 0.62

const AMBER := Color(1.0, 0.76, 0.29)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	humanoid({"hip": 0.86, "hip_w": 0.18, "leg_w": 0.2, "torso_w": 0.62, "torso_h": 0.5, "torso_d": 0.38, "head_r": 0.15, "arm_w": 0.15})
	lean = 0.08
	# Motion: a station-keeper holding its point: steady measured breaths,
	# a squat rolling plod and a slow drift like a body in orbit; at rest it
	# settles lower and the gyro steadies level. Swings follow through long;
	# every spell sinks it onto its anchor.
	motion_style({
		"breath_rate": 1.7, "breath": 0.8, "sway_rate": 0.75, "sway": 1.4,
		"fidget": "settle", "fidget_every": 10.5, "fidget_len": 2.0,
		"bounce": 0.55, "hip_roll": 0.3, "swagger": 0.5, "crouch": 0.15, "tilt": 0.3,
		"atk_lean": 0.5, "atk_twist": 0.2, "atk_follow": 2.9,
		"cast_snap": 2.0, "cast_accent": "dip", "cast_amp": 1.2,
	})
	_lamp_mat = DarkRelay.glow_mat(AMBER, 2.6)
	_gyro_mat = DarkRelay.glow_mat(tint, 2.4)
	# Wide visor band and a low crest.
	part(box(0.34, 0.06, 0.08), mat_core, Vector3(0, 0.0, 0.12), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.36, 0.1, 0.3), mat_hull, Vector3(0, 0.1, -0.02), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.05, 0.05, 0.3), mat_tint, Vector3(0, 0.17, -0.02), Vector3.ZERO, Vector3.ONE, head)
	# Chest plate with the team bar and a still-point core.
	part(box(0.5, 0.3, 0.06), mat_trim, Vector3(0, 0.3, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.52, 0.05, 0.07), mat_team, Vector3(0, 0.44, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(sphere(0.07), mat_core, Vector3(0, 0.28, 0.24), Vector3.ZERO, Vector3.ONE, torso)
	# Gyroscope ring around the waist: two crossed hoops on a pivot.
	_gyro = pivot(Vector3(0, 0.02, 0), torso)
	part(torus(0.46, 0.53, 28), _gyro_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _gyro)
	part(torus(0.5, 0.54, 28), mat_trim, Vector3.ZERO, Vector3(0, 0, 18), Vector3.ONE, _gyro)
	for i in 4:
		var a := TAU * i / 4.0
		part(box(0.06, 0.06, 0.06), _lamp_mat, Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), Vector3.ZERO, Vector3.ONE, _gyro)
	# Folded solar fins on the back.
	for s in [-1.0, 1.0]:
		var fin := pivot(Vector3(0.14 * s, 0.42, -0.22), torso)
		part(box(0.04, 0.5, 0.26), mat_hull, Vector3(0, 0.12, -0.08), Vector3.ZERO, Vector3.ONE, fin)
		part(box(0.045, 0.44, 0.03), mat_tint, Vector3(0, 0.12, -0.2), Vector3.ZERO, Vector3.ONE, fin)
		fin.rotation_degrees = Vector3(-10, 0, 8 * s)
		_fins.append(fin)
	# Shoulder buoys: amber marker floats with a cap ring.
	for arm in [arm_l, arm_r]:
		var b := pivot(Vector3(0, 0.12, 0), arm)
		part(cyl(0.12, 0.14, 0.18, 10), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, b)
		part(cyl(0.13, 0.13, 0.05, 10), _lamp_mat, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, b)
		part(sphere(0.04), _lamp_mat, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3.ONE, b)
		_buoys.append(b)
	# The mooring line, shown while E's buoy flies: a thin glowing cable
	# down the right arm from the hand to the buoy (both in arm space).
	_line = part(box(0.025, 1.0, 0.025), _lamp_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, arm_r)
	_line.visible = false
	# Heavy mooring gauntlets and wide boots.
	for h in [hand_l, hand_r]:
		part(box(0.2, 0.18, 0.2), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, h)
		part(box(0.21, 0.04, 0.21), mat_tint, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3.ONE, h)
	for leg in [leg_l, leg_r]:
		part(box(0.26, 0.12, 0.34), mat_hull, Vector3(0, -0.8, 0.04), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.27, 0.03, 0.3), mat_tint, Vector3(0, -0.74, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	_tabard_f = pivot(Vector3(0, 0.07, 0.2), hips)
	_tabard_b = pivot(Vector3(0, 0.07, -0.2), hips)
	_coil = pivot(Vector3(-0.2, 0.06, 0.21), hips)


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var winding: bool = c != null and c.get("orbit_windup") != null and c.orbit_windup > 0.0
	var jumping: bool = c != null and c.get("jump_time") != null and c.jump_time > 0.0
	var rate := 1.2 + move_blend * 1.5 + cast_pulse * 6.0
	if winding:
		rate = 14.0
	elif jumping:
		rate = 9.0
	_spin += rate * delta
	_gyro.rotation.y = _spin
	_gyro.rotation.x = sin(time * 0.9) * 0.12 + (0.5 if jumping else 0.0)
	_gyro_mat.emission_energy_multiplier = 2.4 + cast_pulse * 2.5 + (3.0 if winding or jumping else 0.0)
	# Settling at rest: the gyro steadies level and glows brighter.
	var steady := ease01(_flourish() * 2.0)
	_gyro.rotation.x *= 1.0 - steady
	_gyro_mat.emission_energy_multiplier += 1.2 * steady
	# Fins open for the jump and its wind-up.
	var open := 1.0 if (winding or jumping) else cast_pulse * 0.4
	for i in _fins.size():
		var s := -1.0 if i == 0 else 1.0
		_fins[i].rotation_degrees = Vector3(-10 - 20 * open, 0, (8 + 62 * open) * s)
	# Shoulder buoys bob gently.
	for i in _buoys.size():
		_buoys[i].position.y = 0.12 + sin(time * 2.2 + i * PI) * 0.02
	_lamp_mat.emission_energy_multiplier = 2.6 + sin(time * 3.0) * 0.6
	if winding:
		hips.position.y -= 0.08
		arm_l.rotation.z += 0.9
		arm_r.rotation.z -= 0.9
	# Basic attack: a two-handed gauntlet hammer.
	arm_r.rotation.x -= windup_blend * 1.5 + attack_kick * 0.6
	arm_l.rotation.x -= windup_blend * 1.1 + attack_kick * 0.4
	torso.rotation.x += attack_kick * 0.15
	_buoys[1].position = BUOY_REST + Vector3(0, sin(time * 2.2 + PI) * 0.02, 0)
	_line.visible = false
	if cast_pulse <= 0.0:
		return
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Lock Point: the right gauntlet raised high, then brought down
			# overhand like a mallet on a stake; the left fist braced at the
			# hip; the gyro snaps level and stops dead.
			var up := ease01(t / 0.06)
			var down := ease01((t - 0.06) / 0.07)
			_arm(arm_r, Vector3(lerpf(lerpf(-0.6, -2.9, up), -0.75, down), 0.0, -0.12), w)
			_arm(arm_l, Vector3(0.25, 0.0, 0.45), w)
			torso.rotation.x += lerpf(-0.15 * up, 0.38, down) * w
			torso.rotation.y += 0.2 * down * w
			leg_r.rotation.x -= 0.32 * down * w
			leg_l.rotation.x += 0.28 * down * w
			hips.position.y -= 0.05 * down * w
			_gyro.rotation.x = lerpf(_gyro.rotation.x, 0.0, w)
			_spin -= rate * delta * down * w
		"W":
			# Co-Orbit: the left arm reaches out flat to the ally, palm open,
			# and the body turns a quarter round after it; the gyro tips up
			# on edge like an orbit drawn round them both.
			var reach := ease01(t / 0.08)
			_arm(arm_l, Vector3(-0.2, 0.0, 1.5), reach * w)
			_arm(arm_r, Vector3(-1.0, 0.0, 0.45), reach * w)
			hips.rotation.y += 0.85 * reach * w
			torso.rotation.z -= 0.14 * reach * w
			head.rotation.y += 0.4 * reach * w
			leg_l.rotation.z = 0.14 * reach * w
			_gyro.rotation.x = lerpf(_gyro.rotation.x, 1.25, reach * w)
		"E":
			# Mooring Line: the right arm throws out straight and its
			# shoulder buoy fires down the arm on a glowing line, then both
			# gauntlets haul it back in, leaning back on the heels.
			var throw := ease01(t / 0.06)
			var out := ease01(t / 0.12)
			var haul := ease01((t - 0.35) / 0.3)
			var x := lerpf(-1.6 * throw, -0.75, haul)
			_arm(arm_r, Vector3(x, 0.0, -0.05), w)
			_arm(arm_l, Vector3(lerpf(-0.6, -1.0, haul), 0.0, lerpf(0.3, -0.2, haul)), w)
			torso.rotation.x += lerpf(0.2 * throw, -0.28, haul) * w
			torso.rotation.y += 0.15 * haul * w
			leg_l.rotation.x -= 0.32 * haul * w
			leg_r.rotation.x += 0.22 * haul * w
			# The buoy runs from the shoulder out past the hand and back.
			var reach := 1.9 * out * (1.0 - haul) * w
			var buoy_y := BUOY_REST.y - (ARM_LEN + 0.15) * minf(out * 3.0, 1.0) * w - reach
			_buoys[1].position = Vector3(0.0, buoy_y, 0.0)
			var span := -ARM_LEN - buoy_y
			if span > 0.05:
				_line.visible = true
				_line.position = Vector3(0.0, -ARM_LEN - span * 0.5, 0.0)
				_line.scale = Vector3(1.0, span, 1.0)
		"R":
			# Transfer Orbit: stretches up tall like a rocket on the pad,
			# up on the toes with both arms pressed straight up together
			# over the head and the back arched; the fins snap fully open
			# and the gyro tips up, spinning hard.
			var crouch := ease01(t / 0.08)
			var snap_open := ease01(t / 0.12)
			_arm(arm_l, Vector3(-3.0, 0.0, -0.12), crouch * w)
			_arm(arm_r, Vector3(-3.0, 0.0, 0.12), crouch * w)
			hips.position.y += 0.06 * crouch * w
			torso.rotation.x -= 0.22 * crouch * w
			head.rotation.x -= 0.4 * crouch * w
			leg_l.rotation.x += 0.1 * crouch * w
			leg_r.rotation.x += 0.1 * crouch * w
			for i in _fins.size():
				var s := -1.0 if i == 0 else 1.0
				_fins[i].rotation_degrees = _fins[i].rotation_degrees.lerp(Vector3(-40, 0, 85 * s), snap_open * w)
			_gyro.rotation.x = lerpf(_gyro.rotation.x, 0.9, snap_open * w)
			_spin += 10.0 * delta * w
			_gyro_mat.emission_energy_multiplier += 3.0 * w
	_plant_feet()


## Death: the gyro wobbles, slows and slumps down round the waist, and the
## fins fold flat against the back.
func _death_extra(d: float) -> void:
	var slump := ease01((d - 0.2) / 0.5)
	_death_spin += (1.0 - ease01(d / 0.7)) * 0.15
	_gyro.rotation = Vector3(0.12 + 0.3 * slump + sin(d * 20.0) * 0.12 * (1.0 - slump), _spin + _death_spin, 0.15 * slump)
	_gyro.position.y = 0.02 - 0.18 * slump
	for i in _fins.size():
		var s := -1.0 if i == 0 else 1.0
		_fins[i].rotation_degrees = Vector3(-10 + 55 * slump, 0, (8 - 6 * slump) * s)


func on_revive() -> void:
	super.on_revive()
	_death_spin = 0.0
	_gyro.position.y = 0.02
	_gyro.rotation.z = 0.0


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


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm
