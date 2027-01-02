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
## Death: the gyro drops level as the knees buckle and the tanks hit the deck.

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
	acts_entrance = true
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


func _pose(_delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var winding: bool = c != null and c.get("orbit_windup") != null and c.orbit_windup > 0.0
	var jumping: bool = c != null and c.get("jump_time") != null and c.jump_time > 0.0
	var t := cast_t()
	var w := cast_env()
	var start := ease01(t / 0.18) * w
	var steady := ease01(_flourish() * 2.0)
	# The ring turns in its own plane. Q catches it at the angle it had
	# at impact. Transfer Orbit makes a full extra revolution.
	if not dying:
		_spin = 1.2 * time
		if cast_key == "Q":
			_spin -= 1.2 * cast_len * maxf(0.0, t - 0.19) * w
		elif cast_key == "R" and cast_pulse > 0.0:
			_spin += TAU * ease01(t)
		else:
			_spin += 0.52 * sin(PI * t) * start
	_gyro.rotation.y = _spin
	_gyro.rotation.x = sin(time * 0.9) * 0.12
	_gyro.rotation.x *= 1.0 - steady
	_gyro_mat.emission_energy_multiplier = 2.4 + start * 2.5 + 1.2 * steady + (3.0 if winding or jumping else 0.0)
	var open := start * 0.24
	if winding or jumping:
		open = ease01(t / 0.2) if cast_key == "R" else 1.0
	for i in _fins.size():
		var s := -1.0 if i == 0 else 1.0
		_fins[i].rotation_degrees = Vector3(-10 + 22 * open, 0, (8 + 74 * open) * s)
	for i in _buoys.size():
		_buoys[i].position = BUOY_REST + Vector3(0, sin(time * 2.2 + i * PI) * 0.02, 0)
	_lamp_mat.emission_energy_multiplier = 2.6 + sin(time * 3.0) * 0.6
	_line.visible = false
	if time <= 0.0:
		return
	_gyro.rotation.z = 0.0
	_gyro.position.y = 0.02
	# Check the horizon over one shoulder and open the panels a notch
	# as the gyro levels. Let the helmet lead the heavy breastplate.
	head.rotation.y += 0.55 * steady + 0.09 * sin(time * 1.7) * idle_weight()
	torso.rotation.y += 0.25 * steady
	var stride := minf(stride_scale, 1.0)
	for i in _fins.size():
		var s := -1.0 if i == 0 else 1.0
		var lag := 0.06 * sin(gait_phase - 0.6) * stride
		_fins[i].rotation.z += ((0.38 * steady + 0.11 * stride) * s + lag) * (1.0 - open)
	# Both fists wind high. Release drives them down together, then the
	# shoulders take the weight before the elbows draw back.
	var punch := 1.0 - w
	var planted := 1.0 - move_blend
	var hit := punch * ease01(attack_kick / 0.96)
	var draw := punch * ease01(windup_blend) * (1.0 - ease01(attack_kick / 0.4))
	var drive := punch * sin(PI * attack_kick)
	var step := punch * planted * maxf(ease01(windup_blend), ease01(attack_kick / 0.72))
	if step > 0.0:
		# The front boot lands before the blow. Pivot over the rear toe,
		# bringing the hips up behind the fists without sliding that foot.
		var heel := (0.19 * draw + 0.45 * hit) * planted
		var advance := hip_height * sin(heel) + 0.25 * (1.0 - cos(heel))
		hips.position.z += advance
		leg_l.rotation.x += heel
		leg_r.rotation.x -= asin(clampf((0.4 * step - advance) / hip_height, -1.0, 1.0))
		_plant_feet()
		leg_r.position.y += 0.095 * sin(PI * step) - (hips.position.y - _leg_reach(leg_r)) * step
	# Counter the torso pitch at the shoulders. Both fists are level
	# at release, then swing past the contact height on the way back.
	_arm(arm_r, Vector3(-2.64, 0.0, -0.25), draw)
	_arm(arm_l, Vector3(-2.55, 0.0, 0.25), draw)
	var slam := -2.51 + 0.57 * drive
	_arm(arm_r, Vector3(slam, 0.0, 0.21), hit)
	_arm(arm_l, Vector3(slam, 0.0, -0.21), hit)
	torso.rotation.x += 0.93 * hit - 0.18 * draw
	torso.rotation.y -= 0.2 * draw + 0.08 * hit
	head.rotation.x += 0.12 * draw - 0.63 * hit
	_rigging(t, w, stride, drive)
	if winding or jumping:
		# Keep the launch silhouette when the actual channel outlasts R.
		var rise := ease01(t / 0.19) if cast_key == "R" else 1.0
		_arm(arm_l, Vector3(-2.95, 0.0, -0.12), rise)
		_arm(arm_r, Vector3(-2.95, 0.0, 0.12), rise)
		torso.rotation.x -= 0.14 * rise * (1.0 - w)
	if cast_pulse <= 0.0:
		return
	match cast_key:
		"Q":
			# Lock Point: a short backswing, a hard stop on the stake,
			# then recoil through the right shoulder.
			var up := ease01(t / 0.09)
			var down := ease01((t - 0.09) / 0.11)
			var bounce := sin(PI * ease01((t - 0.2) / 0.38))
			_arm(arm_r, Vector3(-2.95 + 2.05 * down - 0.35 * bounce, 0.0, -0.18), up * w)
			_arm(arm_l, Vector3(0.44, 0.0, 0.52), up * w)
			torso.rotation.x += (-0.16 * up + 0.58 * down - 0.14 * bounce) * w
			torso.rotation.y += (-0.42 * up + 0.82 * down) * w
			leg_r.rotation.x -= 0.32 * down * w
			leg_l.rotation.x += 0.28 * down * w
			hips.position.y -= 0.05 * down * w
			_gyro.rotation.x *= 1.0 - down * w
		"W":
			# Offer the left hand first. Turn into the reach, then follow
			# the ally with the visor as the arm sweeps forward.
			var reach := ease01(t / 0.17) * w
			var turn := ease01((t - 0.055) / 0.24) * w
			var arc := ease01((t - 0.18) / 0.35)
			_arm(arm_l, Vector3(-0.3 - 0.5 * arc, 0.0, 1.65 - 0.32 * arc), reach)
			_arm(arm_r, Vector3(-1.32, 0.0, -0.38), turn)
			torso.rotation.y += 0.88 * turn
			torso.rotation.z -= 0.16 * turn
			head.rotation.y += 0.52 * reach - 0.28 * turn
			hips.position.x += 0.035 * turn
			# Bank in the torso's frame, then spin in the hoop's plane.
			# The low edge stays on the reaching side, outside her thigh.
			_gyro.basis = Basis(Vector3.BACK, -0.45 * reach) * Basis(Vector3.UP, _spin)
		"E":
			# Cast from the shoulder. The off hand comes in after the
			# buoy is out, then both elbows pull past the belt.
			var throw := ease01(t / 0.13)
			var out := ease01((t - 0.06) / 0.14)
			var grip := ease01((t - 0.13) / 0.19)
			var haul := ease01((t - 0.34) / 0.34)
			var brace := ease01((t - 0.25) / 0.31)
			_arm(arm_r, Vector3(-1.62 + 1.02 * haul, 0.0, -0.05), throw * w)
			_arm(arm_l, Vector3(-1.38 + 0.78 * haul, 0.0, -0.42 + 0.76 * haul), grip * w)
			torso.rotation.x += (0.23 * throw - 0.56 * brace) * w
			torso.rotation.y += (0.32 * throw - 0.58 * haul) * w
			leg_l.rotation.x -= 0.32 * brace * w
			leg_r.rotation.x += 0.22 * brace * w
			var reach := 1.9 * out * (1.0 - haul) * w
			var buoy_y := BUOY_REST.y - (ARM_LEN + 0.15) * minf(out * 3.0, 1.0) * w - reach
			_buoys[1].position = Vector3(0.0, buoy_y, 0.0)
			var span := -ARM_LEN - buoy_y
			if span > 0.05:
				_line.visible = true
				_line.position = Vector3(0.0, -ARM_LEN - span * 0.5, 0.0)
				_line.scale = Vector3(1.0, span, 1.0)
		"R":
			# Transfer Orbit: compress, reach skyward and let the hinged
			# panels spread behind the shoulders. Spin clear of both legs.
			var rise := ease01((t - 0.035) / 0.155)
			var flare := ease01((t - 0.04) / 0.16) * w
			var stretch := sin(PI * ease01((t - 0.17) / 0.5))
			_arm(arm_l, Vector3(-2.94 - 0.16 * stretch, 0.0, -0.16), rise * w)
			_arm(arm_r, Vector3(-2.94 - 0.16 * stretch, 0.0, 0.16), rise * w)
			hips.position.y += (0.055 + 0.02 * stretch) * rise * w
			torso.rotation.x += (0.14 * sin(PI * rise) - 0.21 * rise) * w
			head.rotation.x -= 0.45 * start
			leg_l.rotation.x += 0.1 * rise * w
			leg_r.rotation.x += 0.1 * rise * w
			for i in _fins.size():
				var s := -1.0 if i == 0 else 1.0
				var wing := Vector3(-58 + 10 * stretch, 12 * s, (84 - 6 * stretch) * s)
				_fins[i].rotation_degrees = _fins[i].rotation_degrees.lerp(wing, flare)
			_gyro.basis = Basis(Vector3.RIGHT, 0.24 * flare) * Basis(Vector3.UP, _spin)
			_gyro_mat.emission_energy_multiplier += 3.0 * flare
	_plant_feet()


## The thighs already push the lower cloth. Swing the hanging sections
## a little later, and let the heavier coil catch up last.
func _rigging(t: float, w: float, stride: float, drive: float) -> void:
	var swing := sin(gait_phase - 0.6) * stride
	var trailing := sin(gait_phase - 1.05) * stride
	var tug := sin(PI * ease01((t - 0.14) / 0.64)) * w
	var pull := drive + tug
	var twist := 0.32 * tug if cast_key == "W" else 0.0
	# Keep the free edge ahead of whichever thigh is leading. Only the
	# right leg lifts the coil. Let both continue to swing after contact.
	var right := _thigh_lift(-leg_r.rotation.x, 0.34 * stride_scale)
	var lead := right + _thigh_lift(-leg_l.rotation.x, 0.34 * stride_scale)
	_tabard_f.rotation = Vector3(-0.92 * lead - 0.13 * swing * swing - 0.24 * pull, -twist, 0.08 * swing)
	_tabard_b.rotation = Vector3(0.25 * stride + 0.16 * trailing * trailing + 0.32 * pull, -twist, -0.15 * trailing)
	_coil.rotation = Vector3(-right - 0.15 * trailing * trailing - 0.28 * pull, -twist, 0.17 * trailing - 0.18 * right - 0.24 * pull)


## Round the handoff between thighs as they pass. Outside the crossover
## the cloth still follows the forward leg exactly.
func _thigh_lift(angle: float, width: float) -> float:
	if absf(angle) >= width:
		return maxf(0.0, angle)
	return (angle + width) * (angle + width) / (4.0 * width)


## The generator coasts to a stop. The hanging panels flare once as
## the knees give, then tuck down along the spine.
func _death_extra(d: float) -> void:
	# The boots slide forward as the knees give. Let the heavy tanks
	# catch the shoulders a beat after the seated impact.
	var slump := ease01((d - 0.08) / 0.51)
	var fall := ease01((d - 0.32) / 0.43)
	var buckle := sin(PI * slump)
	var rebound := sin(PI * clampf((d - 0.75) / 0.16, 0.0, 1.0))
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	position.y = 0.0
	hips.position = Vector3(0, hip_height - 0.61 * slump, -0.32 * slump)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.24 * buckle - 1.43 * fall + 0.1 * rebound, 0, 0)
	head.rotation.x = 0.35 * buckle + 0.12 * fall
	leg_l.position.y = foot_lift * buckle
	leg_r.position.y = foot_lift * 0.83 * buckle
	# The shell and hammock prop the pelvis higher. Keep both heels
	# down while the pack takes the weight.
	var pack := 0.0
	if skin_id == "lagrange_old_shell":
		pack = 0.66
	elif skin_id == "lagrange_hammock":
		pack = 0.28
	var heels := pack * ease01((d - 0.48) / 0.25)
	leg_l.rotation = Vector3(heels - 1.4 * slump - 0.45 * buckle, 0, 0.27 * slump)
	leg_r.rotation = Vector3(heels - 1.37 * slump - 0.34 * buckle, 0, -0.19 * slump)
	_arm(arm_l, Vector3(0.12, 0, 1.05), slump)
	_arm(arm_r, Vector3(0.1, 0, -0.85), slump)
	_fade_glow(1.0 - ease01(d / 0.58))

	# Keep the gyro independent of the falling chest, in model space.
	var drop := ease01((d - 0.09) / 0.36)
	var coast := minf(1.0, d / 0.7)
	_death_spin = 1.2 * DEATH_TIME * 0.7 * (coast - 0.5 * coast * coast)
	var wobble := sin(d * 20.0) * 0.22 * (1.0 - drop)
	var rim := Basis(Vector3.RIGHT, wobble) * Basis(Vector3.UP, _spin + _death_spin)
	# Cancel the baked body lift as the crossed rim touches down.
	var center := Vector3(0, lerpf(hip_height + 0.02, 0.218, drop) - drop * _floor_lift(d), 0)
	_gyro.transform = (hips.transform * torso.transform).affine_inverse() * Transform3D(rim, center)
	var flare := sin(PI * ease01(d / 0.58))
	for i in _fins.size():
		var s := -1.0 if i == 0 else 1.0
		var fold := ease01((d - 0.25 - 0.05 * i) / 0.46)
		_fins[i].rotation_degrees = Vector3(-10 + 16 * flare, 0, (8 + 38 * flare - 6 * fold) * s)
	_tabard_f.rotation.x = -0.35 * slump
	_tabard_b.rotation.x = 0.18 * slump
	_coil.rotation.z = -0.32 * flare - 0.12 * slump


func on_revive() -> void:
	super.on_revive()
	_death_spin = 0.0
	_gyro.position = Vector3(0, 0.02, 0)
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


## Brake on the gyro, then spread the solar vanes into a docking gate.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var brake := sin(PI * ease01(t / 0.38))
	var lock := ease01((t - 0.16) / 0.29)
	var settle := sin(PI * ease01((t - 0.37) / 0.3))
	leg_l.rotation.z += (0.48 + 0.09 * brake) * w
	leg_r.rotation.z -= (0.48 + 0.09 * brake) * w
	hips.position.y = lerpf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)), w)
	torso.rotation += Vector3(0.34 * brake - 0.09 * lock, 0.38 * (1.0 - lock), 0.09 * brake) * w
	head.rotation.x += (-0.18 * brake + 0.08 * settle) * w
	_arm(arm_l, Vector3(-1.16 + 0.69 * lock, 0.0, -0.39 + 1.11 * lock), w)
	_arm(arm_r, Vector3(-1.16 + 0.69 * lock, 0.0, 0.39 - 1.11 * lock), w)
	_gyro.rotation.x += (0.59 * brake - 0.22 * lock) * w
	for i in _fins.size():
		var side := -1.0 if i == 0 else 1.0
		var open := ease01((t - 0.19 - 0.07 * i) / 0.28)
		_fins[i].rotation.z = lerpf(_fins[i].rotation.z, side * (0.08 + 1.17 * open + 0.13 * settle), w)
		_buoys[i].position.y += (0.09 * lock + 0.024 * sin(t * 6.0 + i)) * w
	_coil.rotation.x -= 0.28 * settle * w
