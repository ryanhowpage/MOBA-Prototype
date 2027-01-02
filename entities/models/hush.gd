extends ChampionModel
## Hush, Assassin: a small comms tech crouched low with an oversized headset
## whose earcups are cracked open, twin short blades held low, and violet
## static crawling over her. Static flickers on and off; on a cast she leans
## in and two faint after-images show. Each spell has its own hand-made pose:
##   Q Feedback Spike: the left hand clamps her earcup, the right blade jabs
##                     straight out and the static shoots down it.
##   W Dead Air: both earcups snap open, she drops into a wide crouch with
##               her arms flat out low and the static spreads into a ring.
##   E Signal Jump: her body squeezes into a thin, tall glitching line and
##                  her after-images flash up ahead, where she lands.
##   R Dropout: a flying dive with both blades crossed in an X before her
##              face, back leg stretched out, after-images strung out behind.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.11

var _static: Array[MeshInstance3D] = []
var _ghosts: Array[Node3D] = []
var _cups: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _blade_mat: StandardMaterial3D
var _ghost_mat: StandardMaterial3D
## Sculpted mesh pivots: the gloves (they turn with the blades, so each hand
## keeps hold of its grip), and what hangs free: the scarf's tails, the cloth
## at the back of the belt, the radio's antenna and the headset's cut cable.
var _fists: Array[Node3D] = []
var _scarf: Node3D
var _tails: Node3D
var _antenna: Node3D
var _cord: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	death_side = -1.0
	humanoid({"hip": 0.82, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.44, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.08, "arm_len": 0.5})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["shoulders", "shins", "bands"])
	lean = 0.3
	# Motion: wired and jumpy: fast shallow breaths, a low crouching creep
	# with the head held still, and at rest quick jittery twitches as the
	# headset spits static. She darts into each stab and snaps back; every
	# spell snaps her head and shoulders forward.
	motion_style({
		"breath_rate": 3.4, "breath": 0.7, "sway_rate": 2.0, "sway": 0.6,
		"fidget": "twitch", "fidget_every": 5.0, "fidget_len": 1.2,
		"bounce": 0.1, "hip_roll": 0.2, "swagger": 0.8, "nod": -0.3, "crouch": 0.7,
		"atk_lean": 0.8, "atk_twist": 0.4, "atk_follow": 6.5,
		"cast_snap": 3.8, "cast_accent": "snap", "cast_amp": 0.8,
	})
	# Oversized headset: a band and two big cracked earcups.
	part(torus(0.15, 0.18, 16), mat_trim, Vector3(0, 0.04, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.4), head)
	# (The earcups are pivots so they can snap open: _cups[0] right, [1] left.)
	for side in [-1.0, 1.0]:
		var cup := pivot(Vector3(0.17 * side, 0, 0), head)
		part(cyl(0.09, 0.09, 0.08, 10), mat_hull, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, cup)
		part(box(0.02, 0.1, 0.02), mat_core, Vector3(0.05 * side, 0.01, 0.02), Vector3(0, 0, 30 * side), Vector3.ONE, cup)
		_cups.append(cup)
	part(box(0.18, 0.03, 0.04), mat_core, Vector3(0, 0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.36, 0.04, 0.24), mat_team, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Twin blades.
	_blade_mat = DarkRelay.glow_mat(tint, 2.0)
	for hand in [hand_l, hand_r]:
		var b := pivot(Vector3.ZERO, hand)
		part(cyl(0.022, 0.022, 0.14, 8), mat_trim, Vector3(0, -0.02, -0.01), Vector3(90, 0, 0), Vector3.ONE, b)
		part(sphere(0.032, 8), mat_trim, Vector3(0, -0.02, -0.09), Vector3.ZERO, Vector3.ONE, b)
		part(box(0.15, 0.035, 0.035), mat_trim, Vector3(0, -0.02, 0.07), Vector3.ZERO, Vector3.ONE, b)
		part(box(0.02, 0.06, 0.3), _blade_mat, Vector3(0, -0.02, 0.24), Vector3.ZERO, Vector3.ONE, b)
		part(prism(0.06, 0.12, 0.02), _blade_mat, Vector3(0, -0.02, 0.45), Vector3(0, 90, 90), Vector3.ONE, b)
		_blades.append(b)
	# Static dashes that flicker over the body.
	var st_mat := DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.35), 2.2)
	for i in 6:
		_static.append(part(box(0.14, 0.012, 0.012), st_mat, Vector3(0.0, 0.25 + i * 0.08, 0.12), Vector3.ZERO, Vector3.ONE, torso))
	# Faint after-images, shown only right after a cast.
	_ghost_mat = glass_mat(DarkRelay.NEBULA, 0.18, 0.8)
	for i in 2:
		var g := pivot(Vector3.ZERO, self)
		part(box(0.34, 0.55, 0.2), _ghost_mat, Vector3(0, 1.05, 0), Vector3.ZERO, Vector3.ONE, g)
		part(sphere(0.14, 8), _ghost_mat, Vector3(0, 1.5, 0), Vector3.ZERO, Vector3.ONE, g)
		_ghosts.append(g)
	for hand in [hand_l, hand_r]:
		_fists.append(pivot(Vector3.ZERO, hand))
	_scarf = pivot(Vector3(-0.05, 0.575, -0.115), torso)
	_tails = pivot(Vector3(0, 0.12, -0.12), torso)
	_antenna = pivot(Vector3(0.085, 0.47, -0.185), torso)
	_cord = pivot(Vector3(0.166, -0.075, -0.045), head)


## Catch the whisper on one cup, knife up by the cheek, off hand swept back.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var listen := smoothstep(0.13, 0.47, t)
	var trail := smoothstep(0.26, 0.61, t)
	var breath := sin((t - 0.47) * 5.0)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.57, 0, 0.34), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.41, 0, -0.41), w)
	hips.position.y -= minf(_sole_low(leg_l), _sole_low(leg_r)) * w
	torso.rotation += Vector3(0.32 - 0.28 * listen, -0.61 * listen, -0.14) * w
	head.rotation += Vector3(-0.22, 0.46 * listen, -0.27 * listen + 0.04 * breath) * w
	_arm(arm_l, Vector3(-0.65 - 1.19 * listen, -0.22, 0.44 - 0.62 * listen), w)
	_arm(arm_r, Vector3(-0.61 + 1.13 * trail, 0.0, -0.55 - 0.55 * trail), w)
	_blades[0].rotation.x += 0.38 * listen * w
	_blades[1].rotation.y -= 1.04 * trail * w
	for i in _fists.size():
		_fists[i].rotation = _fists[i].rotation.lerp(_blades[i].rotation, w)
	_scarf.rotation.y += (listen - trail) * w
	_cups[0].rotation.z -= 0.23 * listen * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	hips.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	torso.rotation.x += 0.15
	arm_l.rotation = Vector3(-0.9 - attack_kick * 0.8, 0, 0.3)
	arm_r.rotation = Vector3(-0.9 - windup_blend * 0.4 - attack_kick * 0.4, 0, -0.3)
	for i in _cups.size():
		_cups[i].rotation = Vector3.ZERO
		_cups[i].position = Vector3(0.17 * (i * 2 - 1), 0.0, 0.0)
	for b in _blades:
		b.position = Vector3.ZERO
		b.rotation = Vector3.ZERO
	var flicker := 7.0
	var spread := 1.0
	var reach := 0.0
	for i in _ghosts.size():
		var g := _ghosts[i]
		g.visible = cast_pulse > 0.05
		g.position = Vector3((i * 2 - 1) * 0.22, 0, -0.35 - i * 0.2) * (0.5 + cast_pulse)
		g.rotation = Vector3.ZERO
	var t := cast_t()
	var w := cast_env()
	var follow := sin(PI * ease01((t - 0.17) / 0.54))
	var pulse := sin(15.0 * (t - 0.14)) * ease01(t / 0.14) * w * (1.0 - t)
	if time > 0.0 and not dying:
		var run := minf(stride_scale, 1.0)
		var lag := sin(gait_phase - 0.63) * run
		var hit := attack_kick
		var coil := windup_blend * (1.0 - hit)
		var cut := sin(PI * hit)
		var listen := sin(time * 2.1) * idle_weight()
		head.rotation.y += 0.24 * listen + 0.19 * hit
		torso.rotation.y += 0.29 * coil - 0.32 * hit
		arm_l.rotation.x += 0.35 * lag + 0.23 * coil - 0.28 * hit
		arm_r.rotation.x += 0.4 * windup_blend + 0.28 * coil - 0.43 * hit - 0.27 * lag
		arm_r.rotation.z += -0.68 * coil + 0.66 * hit
		arm_l.rotation.z += 0.49 * coil - 0.54 * cut
		_blades[0].rotation.x = 0.83 * hit + 0.16 * listen
		_blades[1].rotation.x = 1.22 * hit - 0.29 * coil
		if cast_pulse <= 0.0 and (hit > 0.0 or windup_blend > 0.0):
			# Draw both points outside the ribs, then drive straight down
			# the lane. Cancel the attack twist added later by MotionStyle.
			var drive := ease01(hit / 0.58)
			var draw := windup_blend * (1.0 - drive)
			var open_out := sin(PI * drive)
			var lean_in := 1.06
			torso.rotation.x = lerpf(torso.rotation.x, lean_in - 0.8 * (0.12 * coil + 0.14 * hit), drive)
			torso.rotation.y = lerpf(torso.rotation.y, 0.12 * coil - 0.16 * hit, drive)
			head.rotation.x -= 0.87 * drive
			_arm(arm_l, Vector3(-0.43, 0.3, 0.65), draw)
			_arm(arm_r, Vector3(-0.43, -0.3, -0.65), draw)
			for i in 2:
				var side := 1.0 if i == 0 else -1.0
				var arm := arm_l if i == 0 else arm_r
				_arm(arm, Vector3(-PI * 0.5 - lean_in, 0, 0.0), drive)
				arm.rotation.z += side * 0.29 * open_out
				var blade := _blades[i]
				blade.rotation.x = lerpf(blade.rotation.x, PI * 0.5, drive)
				blade.rotation.z = -side * 0.12 * drive
			# Leave the rear boot on its mark through the lunge.
			var plant := drive * (1.0 - move_blend)
			hips.position.z += 0.40 * plant
			leg_r.rotation.x += asin(0.40 * plant / hip_height)
			leg_l.rotation.x -= 0.39 * plant
			hips.position.y -= minf(_sole_low(leg_l), _sole_low(leg_r)) * plant
		_scarf.rotation = Vector3(0.46 * run + 0.25 * pulse, -0.42 * torso.rotation.y, 0.24 * lag + 0.3 * cut)
		_antenna.rotation = Vector3(-0.12 * lag + 0.16 * pulse, 0, 0.16 * cut + 0.06 * listen)
		_tails.rotation = Vector3(0.39 * run + 0.13 * lag + 0.28 * hit, 0.15 * lag, -0.31 * pulse)
		_cord.rotation = Vector3(0.27 * run + 0.24 * pulse, 0, -0.22 * listen + 0.37 * cut)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Feedback Spike: the left hand clamps the left earcup, head tipped
			# into it; the right blade jabs dead ahead and the static shoots
			# out along it.
			var snap := ease01(t / 0.125)
			var spike := snap * (1.0 - ease01((t - 0.2) / 0.3))
			_arm(arm_l, Vector3(-2.5, 0.0, -0.5), snap * w)
			_arm(arm_r, Vector3(-1.76 + 0.23 * follow, -0.24, 0.08), snap * w)
			_blades[1].rotation.x = lerpf(_blades[1].rotation.x, 1.54 - 0.16 * follow, snap * w)
			head.rotation.z += 0.3 * snap * w
			torso.rotation.y += (0.29 - 0.23 * follow) * snap * w
			_cups[1].rotation.z = 0.25 * snap * w
			reach = 0.9 * spike * w
			flicker = 20.0
		"W":
			# Dead Air: both earcups snap open, she drops into a wide crouch,
			# arms flat out low over the ground, the static spreading wide.
			var drop := ease01(t / 0.15)
			leg_l.rotation.z = 0.32 * drop * w
			leg_r.rotation.z = -0.32 * drop * w
			_arm(arm_l, Vector3(-0.35, 0.0, 1.35), drop * w)
			_arm(arm_r, Vector3(-0.35, 0.0, -1.35), drop * w)
			head.rotation.x += 0.35 * drop * w
			torso.rotation.x += (0.17 - 0.13 * follow) * drop * w
			_blades[0].rotation.z += 0.56 * drop * w
			_blades[1].rotation.z -= 0.56 * drop * w
			for i in _cups.size():
				var side := float(i * 2 - 1)
				_cups[i].rotation.z = (1.04 + 0.15 * pulse) * side * drop * w
				_cups[i].position.x += 0.06 * side * drop * w
			spread = 1.0 + 4.0 * drop * w
			flicker = 3.0
		"E":
			# Signal Jump: she squeezes into a thin, tall glitching line,
			# arms pinned, and her after-images flash up ahead where she lands.
			var zap := sin(PI * clampf(t / 0.32, 0.0, 1.0))
			var jit := 0.065 * sin(t * 85.0) * zap
			# (Thin through the hips, tall through the torso, so the feet stay
			# on the floor.)
			hips.scale = Vector3(1.0 - 0.65 * zap * w + jit, 1.0, 1.0 - 0.65 * zap * w)
			torso.scale = Vector3(1.0, 1.0 + 0.3 * zap * w, 1.0)
			_arm(arm_l, Vector3(0.0, 0.0, 0.0), zap * w)
			_arm(arm_r, Vector3(0.0, 0.0, 0.0), zap * w)
			head.rotation.y = sin(time * 40.0) * 0.3 * zap * w
			for i in _ghosts.size():
				_ghosts[i].position = Vector3((i * 2 - 1) * 0.1, 0.0, 0.65 + i * 0.55) * ease01(t / 0.13) * w
				_ghosts[i].rotation.y = (i * 2 - 1) * 0.37 * zap
			flicker = 30.0
		"R":
			# Dropout: a flying dive, both blades crossed in an X before her
			# face, back leg stretched out behind, after-images strung out
			# behind her in a line; the earcups flare open.
			var dive := ease01(t / 0.16)
			var land := ease01((t - 0.7) / 0.25)
			var k := dive * (1.0 - land) * w
			hips.position.y += 0.12 * follow * k
			_tails.rotation.x += 0.55 * k
			_scarf.rotation.x += 0.47 * k
			torso.rotation.x += (0.57 + 0.16 * follow) * k
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.65, k)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.0, k)
			_arm(arm_l, Vector3(-2.32 + 0.29 * follow, 0.0, -0.75), dive * w)
			_arm(arm_r, Vector3(-2.32 + 0.29 * follow, 0.0, 0.75), dive * w)
			_blades[0].rotation.x = 1.23 * dive * w
			_blades[1].rotation.x = 1.23 * dive * w
			head.rotation.x -= 0.3 * k
			for i in _cups.size():
				_cups[i].rotation.y = 0.8 * float(i * 2 - 1) * k
			for i in _ghosts.size():
				_ghosts[i].position = Vector3(0.0, -0.15 * k, -0.7 - 0.7 * i) * k
				_ghosts[i].rotation.x = 0.6 * k
			reach = -0.25 * k
			flicker = 14.0
	# Twitching at rest: the static spits harder with each jerk of her head.
	flicker += 10.0 * _flourish()
	for i in _static.size():
		var on := fmod(time * 7.0 + (flicker - 7.0) * t * w + i * 0.37, 1.0) < 0.45
		_static[i].visible = on
		_static[i].position = Vector3(sin(time * 13.0 + i * 2.1) * 0.08 * spread, 0.25 + i * 0.08, 0.12 + reach * (0.4 + i * 0.12))
		_static[i].scale = Vector3(spread, 1.0, 1.0)
	for i in _fists.size():
		_fists[i].rotation = _blades[i].rotation
	if cast_pulse > 0.0:
		_feet_on_floor()
	_tails.rotation.x = -torso.rotation.x * 0.85  # hangs from the belt however far she leans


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


## Death: the earcups pop off the headset and drop, both blades lower
## with the fists, and the static stutters faster and faster, then cuts out.
func _death_extra(d: float) -> void:
	var pop := ease01((d - 0.05) / 0.35)
	var settle := ease01(d / 0.62)
	var kick := sin(PI * ease01((d - 0.18) / 0.49))
	hips.position.y = lerpf(hips.position.y, hip_height * 0.3, settle)
	torso.rotation.z *= 1.0 - settle
	_scarf.rotation = Vector3(0.39 * kick, 0, -0.22 * settle)
	_tails.rotation = Vector3(0.34 * settle, 0, 0.15 * kick)
	_cord.rotation = Vector3(-0.42 * kick, 0, -0.33 * settle)
	_antenna.rotation = Vector3(0.24 * kick, 0, 0.19 * settle)
	for i in _cups.size():
		var side := float(i * 2 - 1)
		_cups[i].position = Vector3((0.17 + 0.15 * pop) * side, -0.3 * pop, 0.05 * pop)
		_cups[i].rotation = Vector3(1.4 * pop, 0.0, 1.8 * side * pop)
	var slip := ease01((d - 0.15) / 0.4)
	for i in _blades.size():
		_blades[i].position = Vector3.ZERO
		_blades[i].rotation = Vector3(0.67 * slip, 0.0, (0.38 if i == 0 else -0.38) * slip)
		_fists[i].rotation = _blades[i].rotation
	for i in _static.size():
		_static[i].visible = d < 0.6 and fmod(d * (10.0 + 50.0 * d) + i * 0.37, 1.0) < 0.4
	for g in _ghosts:
		g.visible = false
	_tails.rotation.x = -torso.rotation.x * 0.85


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm
