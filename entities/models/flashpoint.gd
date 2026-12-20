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


func _build() -> void:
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


func _pose(delta: float) -> void:
	pose_humanoid()
	torso.scale = Vector3.ONE
	# Hands cup the plasma.
	arm_l.rotation = Vector3(-1.0 - attack_kick * 0.3, 0.5, 0.15)
	arm_r.rotation = Vector3(-1.0 - attack_kick * 0.3, -0.5, -0.15)
	_plasma.position = Vector3(0, 0.45, 0.38 + attack_kick * 0.25)
	_halo.position = Vector3.ZERO
	_ball.visible = true
	var s := 1.0 + windup_blend * 0.3 + cast_pulse * 0.8 + sin(time * 9.0) * 0.05
	var halo_s := 1.0 + cast_pulse * 0.5
	var vent := 1.0 + cast_pulse * 6.0 + windup_blend
	var jet := 0.0
	var flat := 0.0
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Vent Flare: hunches over, hands on knees, so the back vents point
			# at the sky, and they blast tall jets of flame.
			var hunch := ease01(t / 0.06)
			torso.rotation.x += 0.75 * hunch * w
			head.rotation.x -= 0.45 * hunch * w
			hips.position.y -= 0.04 * hunch * w
			_arm(arm_l, Vector3(-0.55, 0.0, 0.25), hunch * w)
			_arm(arm_r, Vector3(-0.55, 0.0, -0.25), hunch * w)
			_plasma.position.z = lerpf(_plasma.position.z, 0.3, hunch * w)
			jet = ease01((t - 0.03) / 0.06) * w
			vent += 4.0 * jet
		"W":
			# Plasma Bolt: a two-handed shove that sends the ball flying
			# straight out; a new one swells back between the hands.
			var shove := ease01(t / 0.07)
			var fly := ease01((t - 0.02) / 0.1)
			_arm(arm_l, Vector3(-1.5, 0.15, 0.12), shove * w)
			_arm(arm_r, Vector3(-1.5, -0.15, -0.12), shove * w)
			torso.rotation.x += 0.2 * shove * w
			leg_l.rotation.x -= 0.3 * shove * w
			leg_r.rotation.x += 0.2 * shove * w
			_plasma.position.z += 1.6 * fly * (1.0 - ease01((t - 0.12) / 0.01)) * w
			if t > 0.12:
				s *= ease01((t - 0.12) / 0.3)
		"E":
			# Heat Shield: lifts the ball over the helmet and the halo spreads
			# out flat above her like a wide, spinning umbrella.
			var lift := ease01(t / 0.08)
			_arm(arm_l, Vector3(-2.75, 0.0, -0.25), lift * w)
			_arm(arm_r, Vector3(-2.75, 0.0, 0.25), lift * w)
			_plasma.position = _plasma.position.lerp(Vector3(0, 1.38, 0.15), lift * w)
			# Arched out in front of the helmet on the way up and down.
			_plasma.position.z += sin(PI * lift * w) * 0.35
			flat = lift * w
			head.rotation.x -= 0.25 * lift * w
			halo_s += 2.6 * lift * w
		"R":
			# Core Meltdown: knees bent, hands cupped round a core that swells
			# huge, the suit bloating, head thrown back, shaking harder and
			# harder with every vent roaring.
			var brace := ease01(t / 0.08)
			var swell := ease01((t - 0.04) / 0.12)
			var build := ease01(t / 0.9)
			var shake := sin(time * 55.0) * (0.02 + 0.06 * build) * brace * w
			hips.position.y -= 0.03 * brace * w
			leg_l.rotation.z = 0.25 * brace * w
			leg_r.rotation.z = -0.25 * brace * w
			_arm(arm_l, Vector3(-1.1, 0.0, 0.9), brace * w)
			_arm(arm_r, Vector3(-1.1, 0.0, -0.9), brace * w)
			torso.rotation.x -= 0.25 * brace * w
			torso.rotation.z += shake
			head.rotation.x -= 0.5 * brace * w
			torso.scale = Vector3.ONE * (1.0 + 0.15 * swell * w)
			_plasma.position.z = lerpf(_plasma.position.z, 0.42, brace * w)
			s += 1.6 * swell * w
			halo_s += (3.0 * (1.0 - ease01((t - 0.12) / 0.3)) * swell + 0.5) * w
			jet = brace * w
			vent += 8.0 * w
	_ball.scale = Vector3.ONE * s
	_ball_mat.emission_energy_multiplier = 2.5 + windup_blend * 2.0 + attack_kick * 2.0 + cast_pulse * 3.0
	# The halo stands upright and turns; Heat Shield lays it down flat.
	_halo_spin = fmod(_halo_spin + delta * (2.0 + 10.0 * cast_pulse), TAU)
	# Chest out, proud: the vents puff and the heat halo spreads.
	var f := _flourish()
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


## Strength of the motion style's idle flourish right now: 0 while moving,
## winding up, attacking or casting, or with no style.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	return motion.fidget_env(time) * idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)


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
	var drop := ease01((d - 0.1) / 0.4)
	_halo.position = Vector3(0.0, -0.6 * drop, 0.0)
