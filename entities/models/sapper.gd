extends ChampionModel
## Sapper, Fighter (Drifter): a lanky demolitionist in a padded blast suit.
## Burnt-orange quilted suit over soot-black, yellow-and-black warning tape
## round the arms and thighs, a blast helmet with a slit visor and a
## headlamp, a bandolier of demolition charges across the chest (each with a
## blinking red light), and a long-handled breaching hammer with a plunger
## grip at the end of the haft.
## Idle: he tosses a spare charge up and catches it; the charge lights blink.
## Walk: a long, loping stride. Attack: an overhead hammer chop. Q Shaped
## Charge slams the hammer head into the ground; W Blast Jump crouches and
## springs up; E Blast Mat hauls up a woven mat on the left arm and braces
## behind it; R Controlled Demolition slaps a big charge forward and leans
## on the plunger. Death: the charge lights fizzle out, he drops the hammer
## and folds over it.

const ORANGE := Color(0.78, 0.36, 0.1)
const SOOT := Color(0.1, 0.09, 0.09)
const TAPE := Color(0.95, 0.78, 0.12)
const RED := Color(1.0, 0.25, 0.18)

var _glow_mat: StandardMaterial3D
var _blink_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
## The hammer (pivot at the right hand, haft along -Y, head at the far end).
var _hammer: Node3D
var _hammer_head_mat: StandardMaterial3D
## The spare charge he tosses at idle (in the left hand).
var _toss: Node3D
## Woven blast mat on the left forearm, folded flat until Blast Mat.
var _mat: Node3D
## The big R charge and plunger box, hidden until Controlled Demolition.
var _big: Node3D
## Seconds since the last Blast Jump cast.
var _w_t := 99.0
## Seconds since the last Blast Mat cast (the mat stays up 1.5 s).
var _e_t := 99.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	var suit := DarkRelay.hull_mat(ORANGE.darkened(0.35))
	DarkRelay.add_rim(suit, team_color, 0.045, 2.3)
	mat_hull = suit
	mat_trim = DarkRelay.hull_mat(SOOT)
	humanoid({"hip": 1.02, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.42, "torso_h": 0.6, "torso_d": 0.28, "head_r": 0.0, "arm_w": 0.11, "arm_len": 0.7})
	stride = 0.62
	arm_swing = 0.5
	lean = 0.2
	_glow_mat = DarkRelay.glow_mat(Color(1.0, 0.55, 0.22), 1.6)
	_blink_mat = DarkRelay.glow_mat(RED, 2.6)
	_lamp_mat = DarkRelay.glow_mat(Color(1.0, 0.95, 0.8), 2.4)
	_hammer_head_mat = DarkRelay.glow_mat(Color(1.0, 0.5, 0.15), 0.4)
	var tape := DarkRelay.hull_mat(TAPE)
	var steel := DarkRelay.hull_mat(Color(0.42, 0.42, 0.44))
	var quilt := DarkRelay.hull_mat(ORANGE.darkened(0.15))
	# Quilted padding on the chest: three stitched panels, a team band at the belt.
	for i in 3:
		part(box(0.38, 0.12, 0.03), quilt, Vector3(0, 0.36 + 0.15 * i, 0.15), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.46, 0.06, 0.31), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Bandolier of charges, shoulder to hip, each with a blinking red light.
	part(box(0.07, 0.72, 0.02), mat_trim, Vector3(0, 0.48, 0.16), Vector3(0, 0, 38), Vector3.ONE, torso)
	for i in 4:
		var p := Vector3(-0.15 + 0.1 * i, 0.3 + 0.12 * i, 0.18)
		part(box(0.09, 0.07, 0.05), mat_trim, p, Vector3(0, 0, 38), Vector3.ONE, torso)
		part(sphere(0.018, 6), _blink_mat, p + Vector3(0, 0.04, 0.02), Vector3.ZERO, Vector3.ONE, torso)
	# Backpack of spare charges.
	part(box(0.34, 0.36, 0.14), mat_trim, Vector3(0, 0.5, -0.2), Vector3.ZERO, Vector3.ONE, torso)
	for i in 2:
		part(box(0.12, 0.08, 0.04), tape, Vector3(-0.08 + 0.16 * i, 0.56, -0.28), Vector3.ZERO, Vector3.ONE, torso)
	# Blast helmet: rounded shell, slit visor, headlamp, neck padding.
	head.position = Vector3(0, 0.9, 0.0)
	part(cyl(0.12, 0.14, 0.08, 12), quilt, Vector3(0, -0.08, 0), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.17, 14), suit, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 1.05, 1.05), head)
	part(box(0.24, 0.045, 0.04), _glow_mat, Vector3(0, 0.06, 0.16), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.035, 0.04, 0.05, 10), steel, Vector3(0, 0.17, 0.15), Vector3(70, 0, 0), Vector3.ONE, head)
	part(sphere(0.03, 8), _lamp_mat, Vector3(0, 0.18, 0.18), Vector3.ZERO, Vector3.ONE, head)
	# Warning tape bands on the arms and thighs; thick gauntlets.
	for arm in [arm_l, arm_r]:
		part(box(0.125, 0.05, 0.125), tape, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.15, 0.16, 0.15), mat_trim, Vector3(0, -0.66, 0), Vector3.ZERO, Vector3.ONE, arm)
	for leg in [leg_l, leg_r]:
		part(box(0.155, 0.05, 0.165), tape, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.17, 0.12, 0.26), mat_trim, Vector3(0, -0.97, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	# The breaching hammer: long haft, plunger T-grip at the hand end, a heavy
	# steel head with a glowing striking face.
	_hammer = pivot(Vector3(0, -0.04, 0.04), hand_r)
	part(cyl(0.025, 0.025, 1.0, 8), mat_trim, Vector3(0, -0.36, 0), Vector3.ZERO, Vector3.ONE, _hammer)
	part(box(0.16, 0.035, 0.035), tape, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, _hammer)
	part(cyl(0.02, 0.02, 0.1, 6), steel, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, _hammer)
	part(box(0.14, 0.14, 0.32), steel, Vector3(0, -0.86, 0.02), Vector3.ZERO, Vector3.ONE, _hammer)
	part(box(0.15, 0.15, 0.04), _hammer_head_mat, Vector3(0, -0.86, 0.19), Vector3.ZERO, Vector3.ONE, _hammer)
	part(box(0.15, 0.03, 0.33), tape, Vector3(0, -0.79, 0.02), Vector3.ZERO, Vector3.ONE, _hammer)
	# Spare charge in the left hand.
	_toss = pivot(Vector3(0, -0.06, 0.04), hand_l)
	part(box(0.1, 0.07, 0.06), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _toss)
	part(box(0.105, 0.02, 0.065), tape, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _toss)
	part(sphere(0.02, 6), _blink_mat, Vector3(0, 0.045, 0), Vector3.ZERO, Vector3.ONE, _toss)
	# Blast mat: a woven panel on the left forearm, folded edge-on until raised.
	_mat = pivot(Vector3(0.05, -0.42, 0.1), arm_l)
	var weave := DarkRelay.hull_mat(Color(0.22, 0.2, 0.16))
	part(box(0.6, 0.7, 0.04), weave, Vector3(0, 0, 0.0), Vector3.ZERO, Vector3.ONE, _mat)
	for i in 4:
		part(box(0.62, 0.03, 0.05), mat_trim, Vector3(0, -0.27 + 0.18 * i, 0), Vector3.ZERO, Vector3.ONE, _mat)
		part(box(0.03, 0.72, 0.05), mat_trim, Vector3(-0.22 + 0.15 * i, 0, 0), Vector3.ZERO, Vector3.ONE, _mat)
	part(box(0.62, 0.04, 0.05), _glow_mat, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, _mat)
	_mat.scale = Vector3(0.05, 0.05, 0.05)
	# Controlled Demolition: a big charge and a plunger box, shown on cast.
	_big = pivot(Vector3(0, 0, 0.6), self)
	part(box(0.3, 0.22, 0.18), mat_trim, Vector3(0, 0.6, 0.0), Vector3.ZERO, Vector3.ONE, _big)
	part(box(0.31, 0.05, 0.19), tape, Vector3(0, 0.6, 0.0), Vector3.ZERO, Vector3.ONE, _big)
	part(sphere(0.04, 8), _blink_mat, Vector3(0, 0.74, 0.0), Vector3.ZERO, Vector3.ONE, _big)
	_big.visible = false


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key == "W":
		_w_t = 0.0
	elif cast_key == "E":
		_e_t = 0.0


## The Voyager's SapperKit (abilities/sapper_kit.gd), when it has one.
func _kit():
	var c := get_parent()
	if c != null and "sapper" in c:
		return c.get("sapper")
	return null


func on_revive() -> void:
	super.on_revive()
	_w_t = 99.0
	_e_t = 99.0
	_hammer.rotation = Vector3.ZERO
	_hammer.position = Vector3(0, -0.04, 0.04)
	_mat.scale = Vector3(0.05, 0.05, 0.05)
	_big.visible = false
	_toss.visible = true


func _pose(delta: float) -> void:
	pose_humanoid()
	_w_t += delta
	_e_t += delta
	# The kit says how long the mat stays up (recast blows it early); online
	# puppets get the same number from the server.
	var kit = _kit()
	if kit != null:
		var left := float(kit.get("mat_left"))
		if left > 0.0 and _e_t >= 1.5:
			_e_t = 0.4
		elif left <= 0.0 and _e_t < 1.5 and _e_t > 0.3:
			_e_t = 1.5
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# Loping gait: a long stride with a bounce, the shoulders rolling with
	# each step and the head bobbing; the hammer swings.
	hips.position.y += 0.025 * absf(gait_wave()) * run
	torso.rotation.z += 0.2 * gait_wave() * run
	torso.rotation.x += 0.12 * sin(2.0 * gait_phase) * run
	head.rotation.x += 0.18 * absf(gait_wave()) * run
	# Idle: shifts his weight foot to foot and glances down at the charge
	# he's juggling.
	var shift := sin(time * 1.6)
	hips.position.x += 0.05 * shift * still
	torso.rotation.y += 0.32 * shift * still
	head.rotation.x += 0.3 * (0.5 + 0.5 * sin(time * 2.6)) * still
	head.rotation.y -= 0.25 * shift * still
	_hammer.rotation = Vector3(0.9 + 0.25 * gait_wave() * run, 0.0, 0.0)
	arm_r.rotation.x = -0.35 + gait_wave() * 0.35 * run
	# Idle: toss the spare charge up and catch it, about every 2.4 s.
	var toss := fmod(time, 2.4) / 0.7
	var up := sin(PI * clampf(toss, 0.0, 1.0)) * still
	_toss.position = Vector3(0, -0.06 + 0.42 * up, 0.04 + 0.06 * up)
	_toss.rotation.x = TAU * clampf(toss, 0.0, 1.0) * still
	arm_l.rotation.x = (-0.55 - 0.6 * up) * still - gait_wave() * 0.4 * run
	arm_l.rotation.z = 0.1
	_blink_mat.emission_energy_multiplier = 3.2 if fmod(time, 0.8) < 0.12 else 0.6
	var glow := 1.6
	var heat := 0.4
	# Attack: the hammer goes up over the right shoulder, then chops down.
	if windup_blend > 0.0:
		_arm(arm_r, Vector3(-2.7, 0.0, -0.15), windup_blend)
		_hammer.rotation.x = lerpf(_hammer.rotation.x, 0.2, windup_blend)
		torso.rotation.x -= 0.1 * windup_blend
		heat += 1.2 * windup_blend
	if attack_kick > 0.0:
		var chop := sin(PI * minf(attack_kick * 1.3, 1.0))
		_arm(arm_r, Vector3(-1.0, 0.0, -0.05), chop)
		_arm(arm_l, Vector3(-0.9, 0.0, 0.4), chop)
		_hammer.rotation.x = lerpf(_hammer.rotation.x, 1.4, chop)
		# He steps into the blow: left foot forward, hips dropping, a
		# shoulder turn behind the hammer.
		torso.rotation.x += 0.45 * chop
		torso.rotation.y -= 0.4 * chop
		hips.position.y -= 0.12 * chop
		hips.position.z += 0.12 * chop
		leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, chop)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.35, chop)
		heat += 2.0 * chop
	# Blast Jump: a crouch, a spring up and a landing squat over ~0.8 s.
	if _w_t < 0.85 and not dying:
		var crouch := ease01(_w_t / 0.12) * (1.0 - ease01((_w_t - 0.12) / 0.08))
		var air := sin(PI * clampf((_w_t - 0.15) / 0.55, 0.0, 1.0))
		var land := ease01((_w_t - 0.68) / 0.06) * (1.0 - ease01((_w_t - 0.74) / 0.11))
		hips.position.y += -0.18 * crouch + 0.55 * air - 0.14 * land
		leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.9, maxf(air, crouch))
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.5, air)
		_arm(arm_l, Vector3(-2.2, 0.0, 0.4), air)
		_arm(arm_r, Vector3(-2.0, 0.0, -0.4), air)
	# Blast Mat: hauls the mat up on the left arm and braces behind it.
	if _e_t < 1.9 and not dying:
		var raise := ease01(_e_t / 0.15) * (1.0 - ease01((_e_t - 1.5) / 0.25))
		_mat.scale = Vector3.ONE * lerpf(0.05, 1.0, raise)
		_mat.rotation = Vector3(1.57 * raise, 0.0, 0.0)
		_arm(arm_l, Vector3(-1.45, 0.3, 0.2), raise)
		torso.rotation.x += 0.15 * raise
		hips.position.y -= 0.06 * raise
		glow += 1.5 * raise
	else:
		_mat.scale = Vector3(0.05, 0.05, 0.05)
	if cast_pulse > 0.0:
		heat += _cast_pose()
	_hammer_head_mat.emission_energy_multiplier = heat
	_glow_mat.emission_energy_multiplier = glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1


## The Q and R poses, over the walk and idle. Returns extra hammer heat.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Shaped Charge: both hands on the haft, the hammer swung over and
			# slammed head-first into the ground ahead.
			var up := ease01(t / 0.1)
			var slam := ease01((t - 0.1) / 0.12)
			_arm(arm_r, Vector3(lerpf(-2.8, -0.75, slam), 0.0, -0.1), w * up)
			_arm(arm_l, Vector3(lerpf(-2.6, -0.8, slam), 0.0, 0.3), w * up)
			_hammer.rotation.x = lerpf(0.3, 1.5, slam)
			torso.rotation.x += 0.4 * slam * w
			hips.position.y -= 0.08 * slam * w
			return 2.8 * w
		"R":
			# Controlled Demolition: slaps the big charge forward, then crouches
			# and leans both hands down on the plunger grip.
			var slap := ease01(t / 0.12)
			var push := ease01((t - 0.3) / 0.15)
			_big.visible = w > 0.05
			_big.position = Vector3(0, -0.05 * push, 0.55 + 0.2 * slap)
			_arm(arm_l, Vector3(-1.5, 0.0, 0.1), slap * w)
			_arm(arm_r, Vector3(lerpf(-0.6, -1.2, push), 0.2, -0.3), w)
			_hammer.rotation.x = lerpf(_hammer.rotation.x, -0.3, w)
			torso.rotation.x += (0.3 + 0.2 * push) * w
			hips.position.y -= 0.12 * push * w
			_blink_mat.emission_energy_multiplier = 4.0 if fmod(time, 0.2) < 0.1 else 0.5
			return 1.5 * w
	_big.visible = false
	return 0.0


## Death: the charge lights fizzle out one by one, the hammer slips out of
## his hand and falls.
func _death_extra(d: float) -> void:
	# His own fall: blown off his feet onto his backside, sitting slumped
	# with his legs out and his arms dropped, half turned.
	var a := ease01(d / 0.35)
	var b := ease01((d - 0.2) / 0.5)
	rotation = Vector3(-0.35 * b, 0.45 * b * death_side, 0.15 * b * death_side)
	position.y = -0.05 * b
	hips.position = Vector3(0.0, hip_height * (1.0 - 0.62 * a), -0.15 * a)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-1.45 * a, 0.0, 0.25 * a)
	leg_r.rotation = Vector3(-1.3 * a, 0.0, -0.35 * a)
	torso.rotation = Vector3(0.55 * b, 0.0, 0.2 * b)
	head.rotation = Vector3(0.6 * b, 0.0, -0.3 * b)
	_arm(arm_l, Vector3(0.25, 0.0, 0.9), a)
	_arm(arm_r, Vector3(0.1, 0.0, -1.1), a)
	_big.visible = false
	_mat.scale = Vector3(0.05, 0.05, 0.05)
	var drop := ease01((d - 0.15) / 0.35)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, 2.4, drop)
	_hammer.position.y = -0.04 - 0.25 * drop
	var fizz := 1.0 if fmod(d * 9.0, 1.0) > 0.5 else 0.2
	_blink_mat.emission_energy_multiplier = 2.6 * fizz * (1.0 - ease01(d / 0.7))
	_glow_mat.emission_energy_multiplier = 1.6 * (1.0 - ease01((d - 0.3) / 0.6))
	_hammer_head_mat.emission_energy_multiplier = 0.4 * (1.0 - ease01(d / 0.5))
