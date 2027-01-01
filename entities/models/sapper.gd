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
## on the plunger. Death: the charge lights fizzle out and he goes down with
## the hammer still in his fist (the fist is part of the hammer).

const ORANGE := Color(0.78, 0.36, 0.1)
const TAPE := Color(0.95, 0.78, 0.12)
const RED := Color(1.0, 0.25, 0.18)

var _glow_mat: StandardMaterial3D
var _blink_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
## The hammer (pivot at the right hand, haft along -Y, head at the far end).
## His fist is part of it: turn it between about -0.4 and -2.2 on X, so the
## wrist lines up, and never move it off the hand.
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
	var suit := mat_hull  # paint and trim come from ArtDirection
	humanoid({"hip": 1.02, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.42, "torso_h": 0.6, "torso_d": 0.28, "head_r": 0.0, "arm_w": 0.11, "arm_len": 0.7})
	stride = 0.62
	arm_swing = 0.5
	lean = 0.2
	foot_lift = 0.115
	motion_style({
		"breath_rate": 1.85, "breath": 1.22, "sway_rate": 1.6, "sway": 1.15,
		"fidget": "glance", "fidget_every": 6.2, "fidget_len": 1.85,
		"bounce": 0.38, "hip_roll": 0.48, "swagger": 1.08, "nod": 0.21,
		"tilt": 0.5, "crouch": 0.08, "atk_lean": 0.18, "atk_twist": 0.12,
		"atk_recoil": 0.06, "atk_follow": 2.75, "cast_snap": 2.2,
		"cast_accent": "dip", "cast_amp": 0.12,
	})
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
	# Preserve the sculpt's exact bind pose (including signed zero).
	if time == 0.0:
		arm_r.rotation.x = -0.1
		arm_l.rotation.x = -0.55
		arm_l.rotation.z = 0.1
		head.rotation.x = 0.15
		_hammer.rotation = Vector3(-0.75, 0.0, 0.0)
		return
	_big.visible = false
	_mat.rotation = Vector3.ZERO
	_mat.scale = Vector3.ONE * 0.05
	_toss.position = Vector3(0, -0.06, 0.04)
	_toss.rotation = Vector3.ZERO
	_lamp_mat.emission_energy_multiplier = 2.4
	_blink_mat.emission_energy_multiplier = 0.6 + 2.6 * pow(0.5 + 0.5 * cos(time * TAU / 0.8), 12.0)
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var swing := sin(gait_phase) * run
	var lag := sin(gait_phase - 0.82) * run
	torso.rotation.z += 0.11 * swing
	head.rotation.z -= 0.07 * lag
	head.rotation.x += 0.07 * swing * swing
	arm_r.rotation = Vector3(-0.16 + 0.145 * swing, 0.0, -0.13 - 0.07 * run)
	_hammer.rotation = Vector3(-0.76 - 0.43 * run + 0.16 * lag, 0, 0)
	arm_l.rotation = Vector3(-0.62 * still - 0.46 * swing, 0, 0.16 + 0.06 * lag)
	var ready := ease01((still - 0.24) / 0.76) * (1.0 - windup_blend) * (1.0 - attack_kick)
	if cast_pulse > 0.0:
		ready *= 1.0 - cast_env()
	if not dying:
		_juggle(ready)
	_chop()
	var heat := 0.4 + 1.2 * windup_blend + 3.0 * attack_kick
	if _w_t < 0.85 and not dying:
		_blast_jump()
	if _e_t < 1.75 and not dying:
		_brace_mat()
	if cast_pulse > 0.0:
		heat += _cast_pose()
	_hammer_head_mat.emission_energy_multiplier = heat
	_glow_mat.emission_energy_multiplier = 1.6 + 1.5 * _mat.scale.y
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1


func _juggle(ready: float) -> void:
	var t := fmod(time, 2.6)
	var dip := sin(PI * clampf(t / 0.2, 0.0, 1.0))
	var flick := ease01((t - 0.1) / 0.15) * (1.0 - ease01((t - 0.78) / 0.28))
	var catch := sin(PI * clampf((t - 0.78) / 0.3, 0.0, 1.0))
	var u := clampf((t - 0.24) / 0.56, 0.0, 1.0)
	var arc := 4.0 * u * (1.0 - u)
	arm_l.rotation.x += (0.2 * dip - 0.62 * flick + 0.34 * catch) * ready
	arm_l.rotation.z += 0.18 * flick * ready
	torso.rotation.z += 0.09 * (flick - catch) * ready
	head.rotation.y += 0.42 * flick * ready
	head.rotation.x += (0.24 * flick - 0.55 * arc + 0.19 * catch) * ready
	# Gravity is vertical in model space even with a tilted catching hand.
	var palm := sculpted.drawn(hand_l) if sculpted != null else hips.transform * torso.transform * arm_l.transform * hand_l.transform
	_toss.position += palm.basis.inverse() * Vector3(0.36 * arc, 0.85 * arc, -0.14 * arc) * ready
	_toss.rotation.x = 2.4 * sin(PI * u) * ready
	_blink_mat.emission_energy_multiplier += 2.6 * arc * ready


# Once the shared wind-up saturates, finish the downswing on the model clock.
var _raised_at := -1.0


func _chop() -> void:
	if windup_blend <= 0.0 or attack_kick > 0.0:
		_raised_at = -1.0
	elif winding_up and (windup_blend < 1.0 or _raised_at < 0.0):
		# The shared wind-up rises at 8 per second. Date the crest between frames.
		_raised_at = time + (1.0 - windup_blend) / 8.0
	var impact := ease01(attack_kick / 0.62)
	var load_up := ease01(windup_blend) * (1.0 - impact)
	var cut := ease01((time - _raised_at - 0.016) / 0.128) if _raised_at >= 0.0 else 0.0
	var hit := impact + load_up * cut
	var coil := load_up * (1.0 - cut)
	var sweep := sin(PI * ease01((1.0 - attack_kick) / 0.6))
	_arm(arm_r, Vector3(-2.73, 0.0, -0.23), coil)
	_arm(arm_l, Vector3(-1.19, 0.0, 0.65), coil)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, -0.94, coil)
	torso.rotation.x -= 0.18 * coil
	torso.rotation.y -= 0.42 * coil
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.87 + 0.32 * sweep, 0, 0.1), hit)
	_arm(arm_l, Vector3(0.48, -0.15, 0.8), hit)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, -0.43, hit)
	torso.rotation = torso.rotation.lerp(Vector3(0.61 + 0.15 * sweep, 0.055, 0.04), hit)
	head.rotation.x -= 0.42 * hit
	_plant(hit, 0.55, 0.12)


func _plant(weight: float, forward: float, drop: float) -> void:
	hips.position.z = lerpf(hips.position.z, forward, weight)
	hips.position.y = lerpf(hips.position.y, hip_height - drop, weight)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.45, weight)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.52, weight)
	leg_l.position.y *= 1.0 - weight
	leg_r.position.y *= 1.0 - weight


func _blast_jump() -> void:
	var crouch := ease01(_w_t / 0.11) * (1.0 - ease01((_w_t - 0.11) / 0.09))
	var u := clampf((_w_t - 0.16) / 0.51, 0.0, 1.0)
	var air := 4.0 * u * (1.0 - u)
	var land := ease01((_w_t - 0.64) / 0.08) * (1.0 - ease01((_w_t - 0.72) / 0.13))
	var squat := crouch + land
	_plant(squat, 0.12, 0.19)
	hips.position.y += 0.62 * air
	torso.rotation.x += 0.55 * squat - 0.21 * air
	head.rotation.x -= 0.26 * squat
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.24, air)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.93, air)
	_arm(arm_l, Vector3(-2.45, 0, 0.71), air)
	_arm(arm_r, Vector3(-1.84, 0, -0.64), air)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, -1.75, squat)


func _brace_mat() -> void:
	var guard := ease01(_e_t / 0.09) * (1.0 - ease01((_e_t - 1.5) / 0.25))
	_arm(arm_l, Vector3(-1.88, -0.34, -0.1), guard)
	_mat.scale = Vector3.ONE * lerpf(0.05, 1.0, guard)
	_mat.rotation.x = 1.61 * guard
	torso.rotation.x += 0.27 * guard
	head.rotation.x += 0.21 * guard
	_plant(guard * (1.0 - move_blend), 0.06, 0.11)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, -1.44, guard * (1.0 - attack_kick))


func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	if cast_key == "Q":
		var lift := ease01(t / 0.075)
		var slam := ease01((t - 0.075) / 0.105)
		var bounce := sin(PI * clampf((t - 0.22) / 0.26, 0.0, 1.0))
		var hit := slam * w
		_arm(arm_r, Vector3(lerpf(-2.73, -1.4 - 0.16 * bounce, slam), 0.0, 0.09), lift * w)
		_arm(arm_l, Vector3(lerpf(-2.4, -1.35, slam), -0.35, -0.14), lift * w)
		_hammer.rotation.x = lerpf(_hammer.rotation.x, lerpf(-0.95, -0.4, slam), lift * w)
		torso.rotation = torso.rotation.lerp(Vector3(0.86, 0.08, 0), hit)
		head.rotation.x -= 0.31 * hit
		_plant(hit, 0.24, 0.17)
		return 3.4 * hit
	if cast_key == "R":
		var slap := ease01(t / 0.16)
		var push := ease01((t - 0.29) / 0.19)
		var recoil := sin(PI * clampf((t - 0.48) / 0.35, 0.0, 1.0))
		var brace := slap * w
		var size := ease01(t / 0.09) * w
		_big.visible = size > 0.001
		_big.scale = Vector3.ONE * maxf(size, 0.001)
		# Keep the box under the two fists as the T-grip plunges.
		var box_at := Vector3(0.25 - 0.18 * slap - 0.16 * push, 1.1 + 0.28 * slap - 0.77 * push, 0.43 + 0.56 * slap + 0.18 * push)
		_big.position = box_at - Vector3.UP * 0.6 * size
		_arm(arm_l, Vector3(-1.82 + 0.37 * push, -0.32, -0.17), brace)
		_arm(arm_r, Vector3(-1.38 - 0.16 * push, 0.24, 0.09), brace)
		_hammer.rotation.x = lerpf(_hammer.rotation.x, -0.82, brace)
		torso.rotation = torso.rotation.lerp(Vector3(0.24 + 0.55 * push - 0.2 * recoil, 0.12 - 0.15 * push, 0.12 * recoil), brace)
		head.rotation.x -= 0.34 * brace
		_plant(brace, 0.15 + 0.17 * push, 0.09 + 0.18 * push)
		_blink_mat.emission_energy_multiplier += (2.0 + 2.0 * cos(t * TAU * 6.0)) * brace
		return 3.5 * push * w
	return 0.0


func _death_extra(d: float) -> void:
	var buckle := ease01(d / 0.31)
	var fall := ease01((d - 0.22) / 0.48)
	var hit := sin(PI * clampf((d - 0.7) / 0.14, 0.0, 1.0))
	var tuck := buckle * (1.0 - fall)
	position.y = 0.21 * fall + 0.035 * hit
	rotation = Vector3(PI * 0.5 * fall, 0.0, 0.0)
	hips.position = Vector3(0, hip_height - 0.22 * tuck, 0)
	# Slide the boots back as he sprawls, leaving the chest over the ring.
	hips.position -= basis.inverse() * Vector3(0, 0, 0.72 * fall)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-0.86 * tuck, 0, 0.17 * fall)
	leg_r.rotation = Vector3(0.58 * tuck, 0, -0.26 * fall)
	torso.rotation = Vector3(0.41 * tuck, 0, 0)
	head.rotation = Vector3(0.28 * tuck, 0.92 * fall, 0)
	arm_l.rotation = Vector3(-0.62 + 0.88 * fall, 0, 0.16 + 1.0 * fall)
	arm_r.rotation = Vector3(-0.16 * (1.0 - buckle), -PI * 0.5 * buckle, lerpf(-0.13, 0.16, fall))
	_hammer.rotation = Vector3(lerpf(-0.76, -1.35, buckle), 0, 0)
	_big.visible = false
	_mat.scale = Vector3.ONE * 0.05
	var spark := pow(0.5 + 0.5 * cos(TAU * 4.0 * minf(d / 0.46, 1.0)), 3.0)
	_blink_mat.emission_energy_multiplier = (0.3 + 3.2 * spark) * (1.0 - ease01(d / 0.46))
	_lamp_mat.emission_energy_multiplier = 2.4 * (1.0 - ease01((d - 0.25) / 0.14))
	_glow_mat.emission_energy_multiplier = 1.6 * (1.0 - ease01((d - 0.36) / 0.24))
	_hammer_head_mat.emission_energy_multiplier = 0.4 * (1.0 - ease01(d / 0.24))
