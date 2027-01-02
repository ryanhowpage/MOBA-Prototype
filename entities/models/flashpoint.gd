extends ChampionModel
## Flashpoint, Mage: a bulky, rounded insulated suit, the widest of the mages,
## with two tall back vents and a ball of plasma cupped at the chest inside a
## heat halo. The plasma pushes forward on an attack; on a cast the vents
## blaze peach and the ball swells. Each spell has its own hand-made pose:
##   Q Vent Flare: hunches over with hands on knees so the back vents point
##                 at the sky, and they blast tall jets of flame.
##   W Plasma Bolt: a two-handed shove that sends the ball flying straight
##                  out from the chest; a new one swells back between the hands.
##   E Heat Shield: lifts the ball over the helmet and the halo spreads out
##                  flat above her like a wide, spinning umbrella.
##   R Core Meltdown: knees bent, hands cupped round a core that swells huge,
##                    the suit bloating, head thrown back, shaking harder and
##                    harder with every vent roaring.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.19

var _plasma: Node3D
var _ball: MeshInstance3D
var _ball_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _halo: MeshInstance3D
var _flames: Array[Node3D] = []
var _halo_spin := 0.0
## Residual Heat from 0 to 1 (FlashpointFx.heat): the ball and the vents glow with it.
var heat := 0.0
## The quilted heat flaps on each hip and the cut coolant hoses under the pack
## hang from these: turn them to swing them.
var _flap_l: Node3D
var _flap_r: Node3D
var _hoses: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "spin"
	humanoid({"hip": 0.82, "hip_w": 0.16, "leg_w": 0.19, "torso_w": 0.5, "torso_h": 0.6, "torso_d": 0.38, "head_r": 0.18, "arm_w": 0.16, "arm_len": 0.5})
	stride = 0.45
	# Motion: a bulky suit that waddles with its steps, breathing quick and
	# hot; idle, she puffs her chest out. Plasma shots shove her back; every
	# spell lifts her up behind the swelling ball.
	motion_style({
		"breath_rate": 2.6, "breath": 1.3, "sway_rate": 1.0, "sway": 1.0,
		"fidget": "chest", "fidget_every": 7.5, "fidget_len": 1.8, "bounce": 0.4,
		"hip_roll": 0.4, "swagger": 0.9, "nod": -0.3, "tilt": 0.7, "atk_lean": 0.4,
		"atk_recoil": 0.8, "atk_follow": 4.0, "cast_snap": 2.6,
		"cast_accent": "rise", "cast_amp": 1.0,
	})
	# Padded, rounded body over the box torso.
	part(sphere(0.38, 14), mat_hull, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1.05, 1.0, 0.85), torso)
	part(torus(0.34, 0.39, 18), mat_team, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1.05, 0.4, 0.85), torso)
	# Scorched visor band with one bright slit.
	part(torus(0.15, 0.19, 14), mat_trim, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.5, 1), head)
	part(box(0.14, 0.025, 0.04), mat_core, Vector3(0, 0.02, 0.17), Vector3.ZERO, Vector3.ONE, head)
	# Two tall back vents.
	_vent_mat = DarkRelay.glow_mat(tint, 1.0)
	for s in [-1.0, 1.0]:
		part(cyl(0.08, 0.1, 0.75, 8), mat_hull, Vector3(0.16 * s, 0.85, -0.28), Vector3(-8, 0, 0), Vector3.ONE, torso)
		part(cyl(0.07, 0.07, 0.04, 8), _vent_mat, Vector3(0.16 * s, 1.23, -0.33), Vector3(-8, 0, 0), Vector3.ONE, torso)
		# Flame jets that shoot out of the vents on Vent Flare and Meltdown.
		var fl := pivot(Vector3(0.16 * s, 1.25, -0.335), torso)
		fl.rotation.x = deg_to_rad(-8)
		part(cyl(0.0, 0.075, 0.6, 8), _vent_mat, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, fl)
		fl.visible = false
		_flames.append(fl)
	# Plasma at the chest, between the hands.
	_plasma = pivot(Vector3(0, 0.45, 0.38), torso)
	_ball_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.45), 3.0)
	_ball = part(sphere(0.13, 12), _ball_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _plasma)
	_halo = part(torus(0.17, 0.2, 18), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _plasma)
	for hand in [hand_l, hand_r]:
		part(sphere(0.09, 8), mat_trim, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, hand)
	_flap_l = pivot(Vector3(0.3, 0.16, 0), hips)
	_flap_r = pivot(Vector3(-0.3, 0.16, 0), hips)
	_hoses = pivot(Vector3(0, 0.3, -0.36), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	torso.scale = Vector3.ONE
	# Preserve the original mesh bind pose. In motion the furnace coils
	# point inward, allowing for the elbow bend added by SculptedBody.
	arm_l.rotation = Vector3(-1.0, 0.5, 0.15)
	arm_r.rotation = Vector3(-1.0, -0.5, -0.15)
	_plasma.position = Vector3(0, 0.45, 0.38)
	var push := ease01(attack_kick / 0.83)
	var draw := windup_blend * (1.0 - push)
	var breath := sin(time * 2.6) * idle_weight()
	if time > 0.0:
		var reach := -0.78 - 0.5 * push - 0.02 * draw - 0.028 * breath
		var yaw := -0.18 + 0.24 * push + 0.08 * draw
		var curl := -0.09 - 0.10 * push
		arm_l.rotation = Vector3(reach, yaw, curl)
		arm_r.rotation = Vector3(reach, -yaw, -curl)
		_plasma.position += Vector3(0, 0.09 * push + 0.01 * draw, 0.18 * push + 0.02 * draw)
		torso.rotation.x += 0.13 * draw - 0.115 * push
		head.rotation.x += 0.12 * push
	_halo.position = Vector3.ZERO
	_ball.visible = true
	var t := cast_t()
	var w := ease01(t / 0.19) * cast_env()
	var after := sin(PI * ease01((t - 0.16) / 0.58))
	var s := 1.0 + draw * 0.3 + sin(time * 9.0) * 0.05 + 0.4 * heat
	var halo_s := 1.0 + 0.15 * draw
	var vent := 1.0 + 5.0 * w + windup_blend + 4.0 * heat
	var jet := 0.0
	var flat := 0.0
	var pace := minf(stride_scale, 1.0)
	var sway := sin(gait_phase - 0.57) * pace
	var ripple := sin(2.0 * gait_phase - 0.87) * pace
	torso.rotation.z += 0.071 * step
	head.rotation.z -= 0.055 * sway
	_flap_l.rotation = Vector3.ZERO
	_flap_r.rotation = Vector3.ZERO
	_hoses.rotation = Vector3.ZERO
	if time > 0.0:
		var fan := 0.09 * pace + 0.11 * after
		_flap_l.rotation = Vector3(0.24 * sway + 0.09 * ripple, 0.0, fan)
		_flap_r.rotation = Vector3(-0.24 * sway + 0.09 * ripple, 0.0, -fan)
		_hoses.rotation = Vector3(0.14 * ripple + 0.045 * breath + 0.23 * push - 0.26 * after, 0.0, -0.24 * sway)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Drop into the padded suit. A second pressure wave rocks the stacks.
			var pulse := sin(TAU * 2.0 * t) * w
			torso.rotation.x += 0.68 * w + 0.09 * pulse
			head.rotation.x -= 0.43 * w
			hips.position.y -= 0.043 * w
			_arm(arm_l, Vector3(-0.27, -0.13, -0.12), w)
			_arm(arm_r, Vector3(-0.27, 0.13, 0.12), w)
			_plasma.position.z -= 0.065 * w
			jet = ease01((t - 0.045) / 0.13) * cast_env() * (1.0 + 0.16 * pulse)
			s += 0.29 * w
			vent += 4.0 * jet
		"W":
			# Thrust, release, extinguish in flight, then rekindle at the nozzle.
			var shove := ease01(t / 0.135) * cast_env()
			var fly := ease01((t - 0.085) / 0.15)
			var refill := ease01((t - 0.27) / 0.38)
			_arm(arm_l, Vector3(-1.44, 0.13 + 0.31 * after, -0.22), shove)
			_arm(arm_r, Vector3(-1.44, -0.13 - 0.31 * after, 0.22), shove)
			torso.rotation.x += (0.26 - 0.47 * after) * shove
			leg_l.rotation.x -= 0.29 * shove
			leg_r.rotation.x += 0.21 * shove
			if t < 0.25:
				_plasma.position.z += 0.15 * shove + 1.39 * fly
				s *= 1.0 - 0.98 * ease01((t - 0.18) / 0.06)
			else:
				s *= 0.02 + 0.98 * refill
			halo_s *= minf(1.0, s + 0.04)
		"E":
			# Keep the core low as the halo opens into the steam ring.
			if time > 0.0:
				flat = ease01(t / 0.19) * w
				_plasma.position.y -= 0.14 * flat
				_plasma.position.z += 0.08 * flat
				halo_s += (2.86 + 0.38 * after) * w
				s += 0.28 * w
		"R":
			# Let the coils open with the growing core, then shake under pressure.
			var pressure := ease01(t / 0.74)
			var swell := w * (0.77 + 0.23 * pressure)
			hips.position.y -= 0.043 * w
			leg_l.rotation.z = 0.25 * w
			leg_r.rotation.z = -0.25 * w
			_arm(arm_l, Vector3(-0.90, 0.14, 0.15), swell)
			_arm(arm_r, Vector3(-0.90, -0.14, -0.15), swell)
			torso.rotation.x -= 0.23 * w
			torso.rotation.z += sin(time * 55.0) * (0.022 + 0.06 * pressure) * w
			head.rotation.x -= 0.5 * w
			torso.scale = Vector3.ONE * (1.0 + 0.15 * swell)
			_plasma.position.z += 0.08 * swell
			s += 2.16 * swell
			halo_s += (2.15 + 1.06 * (1.0 - pressure)) * w
			jet = w * (0.68 + 0.44 * pressure)
			vent += 8.0 * swell
	if time > 0.0:
		# Cast-only previews have no kit event. Use the same stroke for both.
		if act == "steam" and act_t < 0.5 and (cast_pulse <= 0.0 or cast_key == "E"):
			_vent_stroke(act_t)
		elif cast_key == "E" and cast_pulse > 0.0:
			_vent_stroke(t * cast_len)
	_ball.scale = Vector3.ONE * s
	_ball_mat.emission_energy_multiplier = 2.5 + windup_blend * 2.0 + attack_kick * 2.0 + cast_pulse * 3.0 + 3.0 * heat
	# The halo stands upright and turns; Heat Shield lays it down flat.
	_halo_spin = fmod(time * 2.0 + TAU * ease01(t), TAU)
	# Chest out, proud: the vents puff and the heat halo spreads.
	var f := flourish()
	if f > 0.0:
		halo_s += 0.18 * f
		vent += 2.0 * f
	_halo.rotation = Vector3(PI * 0.5 * (1.0 - flat), _halo_spin, 0.0)
	_halo.scale = Vector3.ONE * halo_s
	_vent_mat.emission_energy_multiplier = vent
	for fl in _flames:
		fl.visible = jet > 0.05
		fl.scale = Vector3(1.0, maxf(jet, 0.05) * (1.0 + sin(time * 37.0) * 0.12), 1.0)
	if cast_pulse > 0.0:
		_feet_on_floor()


## What the back vents hang from, and where their mouths are in it.
func stacks() -> Node3D:
	return torso


func stack_tops() -> Array:
	return _flames.map(func(f: Node3D) -> Vector3: return f.position)


## The chest snaps open first. The cuffs sweep wide on the way down,
## then the hanging hoses whip forward as the arms come back to the core.
func _vent_stroke(sec: float) -> void:
	var brace := ease01(sec / 0.065) * ease01((0.35 - sec) / 0.22)
	var sweep := ease01((sec - 0.012) / 0.078) * ease01((0.46 - sec) / 0.28)
	var flare := sin(PI * ease01(sec / 0.16))
	var rebound := sin(PI * ease01((sec - 0.14) / 0.31))
	var trail := sin(TAU * ease01((sec - 0.035) / 0.465))
	torso.rotation.x += -0.24 * brace + 0.13 * rebound
	head.rotation.x += 0.17 * brace - 0.08 * rebound
	var back := 0.88 - 0.32 * rebound
	var spread := 0.68 + 0.39 * flare
	_arm(arm_l, Vector3(back, 0.0, spread), sweep)
	_arm(arm_r, Vector3(back, 0.0, -spread), sweep)
	_flap_l.rotation.z += 0.41 * sweep + 0.13 * trail
	_flap_r.rotation.z -= 0.41 * sweep + 0.13 * trail
	_hoses.rotation.x += 0.62 * trail


## Keeps the soles on the floor when a cast pose sinks the hips: a leg
## whose sole would dip below the floor swings further the way it leans
## (a straight pair splits: left forward, right back) until the sole's four
## corners clear.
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


## Death: the plasma ball drifts up out of her hands, swells and pops, and
## the heat halo drops to the floor at her feet.
func _death_extra(d: float) -> void:
	var rise := ease01(d / 0.5)
	_plasma.position = Vector3(0, 0.45 + 0.5 * rise, 0.38 + 0.2 * rise)
	_ball.scale = Vector3.ONE * (1.0 + 1.2 * rise)
	_ball.visible = d < 0.5
	var drop := ease01((d - 0.19) / 0.46)
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var carrier := body * hips.transform * torso.transform * _plasma.transform
	var ring := Transform3D(Basis.IDENTITY, Vector3(-0.76, 0.03, 0.38))
	var start := carrier * _halo.transform
	_halo.transform = carrier.affine_inverse() * start.interpolate_with(ring, drop)
	_hoses.rotation.z += 0.34 * sin(PI * ease01(d / 0.75))


func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	# Roll the reactor onto one palm, free arm counterbalancing it.
	var roll := ease01((t - 0.12) / 0.42)
	var loft := sin(PI * ease01((t - 0.16) / 0.46))
	leg_l.rotation.z += 0.35 * w
	leg_r.rotation.z -= 0.35 * w
	leg_l.rotation.x += 0.24 * w
	leg_r.rotation.x -= 0.24 * w
	hips.position.y -= 0.05 * w
	_feet_on_floor()
	torso.rotation += Vector3(0.12 - 0.21 * roll, -0.36 * roll, -0.13 * roll) * w
	_arm(arm_l, Vector3(-1.58 - 0.24 * loft, 0.67, 0.42), roll * w)
	_arm(arm_r, Vector3(0.34, 0, -0.89), roll * w)
	_plasma.position += Vector3(0.89 * roll, 0.38 * roll + 0.31 * loft + 0.035 * sin(t * 6.0) * roll, 0.02 * roll) * w
