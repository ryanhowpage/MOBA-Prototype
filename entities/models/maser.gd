extends ChampionModel
## Maser, Marksman (Halcyon): a slim beam technician in a white sealed suit with
## green piping, a smooth helmet with one upright slit, a short cape of copper
## mesh and a pack with a listening dish. The weapon is a two-pronged tuning
## fork as long as they are tall, held low like a rifle, with a crystal rod
## alight between the prongs. Idle: tilts the helmet to listen to the rod while
## the dish hunts for a signal. Attack: the fork comes level and shivers, less
## with every In Phase stack. Q Long Pulse braces the stock on the shoulder and
## the rod floods with light until the beam goes; W Hold The Note rolls the
## grip, the cape lifts and the collars run up the prongs; E Kick Pulse stabs
## the fork at the floor and jumps back off the blast; R Standing Wave plants
## a wide stance and holds the fork dead level. Death: the note stops, they
## go over sideways and the fork slides out of their hands.

const GREEN := Color("2CF0A2")
## The visor slit of the Copper Wire skin.
const AMBER := Color("FFB347")
## Both arms bend for real: an upper arm, a forearm and a fist under each
## shoulder, solved every frame so the fists stay on the fork's two grips.
const UPPER := 0.3
const FORE := 0.3
const SHOULDER_GIVE := 0.06
## Where the hands hold the fork (fork space: +Z is the way it points), and
## how far each grip's handle leans.
const GRIP_R := Vector3(0, -0.105, -0.1)
const GRIP_L := Vector3(0, -0.1, 0.3)
const LEAN_R := 0.24
const LEAN_L := -0.06
## The fork on the chest: held low, and up on the shoulder.
const LOW := Vector3(-0.2, 0.33, 0.13)
const HIGH := Vector3(-0.17, 0.47, 0.12)
## How far (radians) the chest turns side-on behind the fork.
const BLADE := 0.55
## The collars' places along the prongs, and how far they run for W.
const COLLARS := [0.62, 0.78, 0.94]

var _fork: Node3D
var _collars: Array[Node3D] = []
var _rod_mat: StandardMaterial3D
var _slit_mat: StandardMaterial3D
var _up_l: Node3D
var _fore_l: Node3D
var _fist_l: Node3D
var _up_r: Node3D
var _fore_r: Node3D
var _fist_r: Node3D
## Loose parts: the copper cape and the dish on its mast.
var _cape: Node3D
var _dish: Node3D
## How much of the fork each hand holds: 1 on the grip, 0 hanging loose.
var _left := 1.0
var _right := 1.0
## Long Pulse's charge, 0..1, set by the kit's drawing code while Q is held.
var charge := 0.0
## In Phase, 0..1 of a full count: the fork steadies and the rod whitens.
var in_phase := 0.0
## Seconds of Hold The Note left, as far as the body shows it.
var note := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	humanoid({"hip": 0.98, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.35, "torso_h": 0.54, "torso_d": 0.23,
		"head_r": 0.0, "arm_w": 0.085, "arm_len": 0.6})
	stride = 0.52
	lean = 0.12
	motion_style({
		"breath_rate": 1.7, "breath": 0.7, "sway_rate": 0.8, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 6.4, "fidget_len": 2.4, "bounce": 0.0,
		"hip_roll": 0.1, "swagger": 0.8, "nod": -0.3, "crouch": 0.15,
		"atk_lean": 0.0, "atk_recoil": 0.0, "atk_twist": 0.0, "atk_follow": 3.8,
		"cast_snap": 2.8, "cast_accent": "brace", "cast_amp": 0.4,
	})
	var panel := paint2()
	var pipe := accent_mat()
	var copper := DarkRelay.hull_mat(Color("B4683A"))
	_rod_mat = DarkRelay.glow_mat(GREEN, 2.4)
	_slit_mat = DarkRelay.glow_mat(AMBER if skin_id == "maser_copper_wire" else GREEN, 2.6)
	# Chest plate with the resonator, belt light, pack.
	part(box(0.26, 0.3, 0.04), panel, Vector3(0, 0.48, 0.12), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.05, 0.05, 0.02, 14), mat_team, Vector3(0, 0.53, 0.145), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(box(0.36, 0.035, 0.25), mat_team, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.22, 0.28, 0.11), panel, Vector3(0, 0.5, -0.19), Vector3.ZERO, Vector3.ONE, torso)
	# Smooth helmet, one upright slit.
	part(sphere(0.15, 14), panel, Vector3(0, 0.145, 0), Vector3.ZERO, Vector3(0.9, 1.08, 1.0), head)
	part(box(0.026, 0.17, 0.02), _slit_mat, Vector3(0, 0.15, 0.15), Vector3.ZERO, Vector3.ONE, head)
	for s: float in [-1.0, 1.0]:
		part(cyl(0.035, 0.035, 0.03, 10), pipe, Vector3(0.14 * s, 0.14, -0.02), Vector3(0, 0, 90), Vector3.ONE, head)
	for leg in [leg_l, leg_r]:
		part(torus(0.055, 0.075, 14), pipe, Vector3(0, -0.56, 0.01), Vector3.ZERO, Vector3.ONE, leg)
	_cape = pivot(Vector3(0, 0.39, -0.2), torso)
	part(box(0.36, 0.48, 0.015), copper, Vector3(0, 0, 0), Vector3(8, 0, 0), Vector3.ONE, _cape)
	_dish = pivot(Vector3(0.25, 0.86, -0.33), torso)
	part(cyl(0.15, 0.04, 0.07, 14), panel, Vector3(0, 0.035, 0), Vector3.ZERO, Vector3.ONE, _dish)
	part(sphere(0.02, 8), _rod_mat, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3.ONE, _dish)
	# The fork: stock, body, two prongs one above the other, the rod between.
	_fork = pivot(Vector3(-0.2, 0.33, 0.6), torso)
	part(box(0.06, 0.09, 0.62), panel, Vector3(0, 0, 0.04), Vector3.ZERO, Vector3.ONE, _fork)
	for s: float in [-1.0, 1.0]:
		part(cyl(0.019, 0.022, 0.72, 8), mat_trim, Vector3(0, 0.105 * s, 0.84), Vector3(90, 0, 0), Vector3.ONE, _fork)
	part(cyl(0.018, 0.02, 0.42, 8), _rod_mat, Vector3(0, 0, 0.66), Vector3(90, 0, 0), Vector3.ONE, _fork)
	for z: float in COLLARS:
		var c := pivot(Vector3(0, 0, z), _fork)
		for s: float in [-1.0, 1.0]:
			part(torus(0.02, 0.034, 10), pipe, Vector3(0, 0.105 * s, 0), Vector3(90, 0, 0), Vector3.ONE, c)
		_collars.append(c)
	_up_l = pivot(Vector3.ZERO, arm_l)
	_fore_l = pivot(Vector3(0, -UPPER, 0), _up_l)
	_fist_l = pivot(Vector3(0, -FORE, 0), _fore_l)
	_up_r = pivot(Vector3.ZERO, arm_r)
	_fore_r = pivot(Vector3(0, -UPPER, 0), _up_r)
	_fist_r = pivot(Vector3(0, -FORE, 0), _fore_r)


func on_revive() -> void:
	_left = 1.0
	_right = 1.0
	charge = 0.0
	in_phase = 0.0
	note = 0.0
	super.on_revive()


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if cast_key == "W" and not dying:
		note = maxf(note, 4.0)


# Interrupted moves carry their displacement into the next entry. On
# death save the last live rig before ChampionModel resets the gait.
var _barrel_turn := Vector3.ZERO
var _previous_pulse := 0.0
# The pose a new cast or a stun cut short, and how long it still shows through.
const BLEND := 0.12
var _joints: Array[Node3D] = []
var _from: Array[Transform3D] = []
var _from_at := Vector3.ZERO
var _from_turn := Vector3.ZERO
var _fork_at := Vector3.ZERO
var _blend_left := 0.0
var _was_stunned := false
var _stock := 0.0
var _cape_lift := 0.0
var _start_hips: Transform3D
var _start_torso: Transform3D
var _start_head: Transform3D
var _start_l: Transform3D
var _start_r: Transform3D
var _start_fork: Transform3D
var _start_cape: Vector3
var _start_dish: Vector3
var _start_rod := 0.0


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_start_hips = hips.transform
		_start_torso = torso.transform
		_start_head = head.transform
		_start_l = leg_l.transform
		_start_r = leg_r.transform
		_start_fork = _fork.transform
		_start_cape = _cape.rotation
		_start_dish = _dish.rotation
		_start_rod = _rod_mat.emission_energy_multiplier
	if dying:
		_blend_left = 0.0
	elif (cast_pulse > _previous_pulse and _previous_pulse > 0.0) or stunned != _was_stunned:
		_remember()
		_blend_left = BLEND
	_previous_pulse = cast_pulse
	_was_stunned = stunned
	pose_humanoid()
	if dying:
		return
	if time <= 0.0:
		return
	note = maxf(note - delta, 0.0)
	_left = 1.0
	_right = 1.0
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	# The kit clears charge on the release frame. Let the stock stay
	# seated through that hand-off, even if the charge was cancelled.
	_stock = move_toward(_stock, charge, delta * 5.0) if delta > 0.0 else charge
	var held := ease01(_stock * 6.0)
	var sight := maxf(ease01(windup_blend), ease01(attack_kick / 0.48))
	var aim := maxf(sight, held)
	var kick := ease01((0.81 - attack_kick) / 0.23) * ease01(attack_kick / 0.55) * (1.0 - in_phase)
	# Side-on behind the fork, feet apart, the helmet square to the front.
	torso.rotation.y = torso.rotation.y * 0.4 - BLADE
	head.rotation.y = BLADE
	leg_l.rotation.x -= 0.045 * still
	leg_r.rotation.x += 0.045 * still
	leg_l.rotation.y -= 0.12 * still
	leg_r.rotation.y -= 0.5 * still
	leg_l.rotation.z += 0.1 * still
	leg_r.rotation.z -= 0.12 * still
	hips.position.y -= 0.012 * still
	hips.position.z -= 0.045 * kick
	# The note runs through their hands: loose on the first hit, still at five.
	var shiver := sin(time * 68.0) * attack_kick * (1.0 - in_phase)
	# Keep a bend in the supporting elbow at both ends of the stride.
	var carry := LOW + Vector3(0.035, 0.105, -0.045) * move_blend
	var at := carry.lerp(HIGH, aim)
	at.y += 0.016 * sin(time * 1.7 - 0.6) * still * (1.0 - aim)
	at.z -= 0.105 * kick + 0.05 * held * _stock
	var pitch := (0.15 - 0.09 * move_blend) * (1.0 - aim) - 0.155 * kick + 0.042 * shiver
	var roll := 0.08 * shiver
	var swing := 0.12 * (1.0 - aim) * still * sin(time * 0.8)
	head.rotation.z += 0.17 * aim
	torso.rotation.x += 0.09 * aim - 0.14 * kick
	# Cock an ear toward the crystal. Roll it under the visor, then
	# answer the settled note with one small, delayed nod.
	var listen := still * (1.0 - aim) * (1.0 - cast_env())
	var tune := flourish() * (1.0 - held)
	var beat := flourish_t()
	var nod := sin(PI * clampf((beat - 0.46) / 0.33, 0.0, 1.0)) * tune
	head.rotation.z -= 0.24 * listen + 0.12 * tune
	head.rotation.x += 0.13 * listen + 0.32 * nod
	head.rotation.y -= 0.28 * listen
	at.y += 0.093 * tune
	roll += (0.76 - 0.27 * nod) * tune
	swing += 0.26 * tune
	pitch -= 0.29 * tune
	var rod := 2.0 + 0.35 * sin(time * 2.6) + 1.6 * windup_blend + 3.6 * attack_kick + 1.4 * in_phase + 6.0 * charge
	var slit := 2.6 + 1.2 * flourish() + 2.2 * charge
	var lift := 0.0
	var spread := 0.0
	var brace := held * ease01(_stock) * still
	if held > 0.0:
		# Shoulder the stock first, then open the stance as the note builds.
		head.rotation.x += 0.16 * held
		torso.rotation.z -= 0.16 * brace
		lift += 0.42 * brace
	if note > 0.0:
		var ring := ease01(note / 0.5) * ease01((4.0 - note) / 0.14)
		lift += 0.62 * ring
		rod += 1.2 * ring
		spread = ring
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Let the beam clear before the shoulder absorbs the recoil.
				var hit := ease01((t - 0.11) / 0.14) * (1.0 - ease01((t - 0.26) / 0.56))
				var seat := maxf(held, ease01(t / 0.10)) * w
				at = at.lerp(HIGH, seat)
				at.z -= 0.14 * hit
				pitch = lerpf(pitch, -0.27 * hit, w)
				swing *= 1.0 - w
				torso.rotation.x -= 0.25 * hit
				hips.position.z -= 0.13 * hit * still
				brace = maxf(brace, seat * still * maxf(ease01(_stock), ease01(t / 0.18)))
				rod += 6.0 * w
				lift += 0.78 * hit
			"W":
				# Rolls the grip through a quarter turn and back: the note starts.
				var turn := ease01(t / 0.18) * (1.0 - ease01((t - 0.39) / 0.53))
				roll = (1.65 - 0.36 * t) * turn
				swing += 0.32 * turn
				head.rotation.z -= 0.27 * turn
				torso.rotation.z -= 0.19 * turn
				at = at.lerp(HIGH + Vector3(0.0, 0.02, 0.05), turn)
				pitch = lerpf(pitch, -0.12, turn)
				torso.rotation.x -= 0.1 * turn
				head.rotation.x -= 0.12 * turn
				lift += 0.73 * turn
				slit += 3.0 * turn
				rod += 3.0 * turn
			"E":
				# Fork at the floor, then both boots leave it.
				var stab := ease01(t / 0.14)
				var air := clampf((t - 0.14) / 0.68, 0.0, 1.0)
				var fly := 4.0 * air * (1.0 - air)
				var down := stab * (1.0 - ease01((t - 0.33) / 0.58))
				var land := sin(PI * clampf((t - 0.77) / 0.23, 0.0, 1.0))
				at = at.lerp(Vector3(-0.18, 0.30, 0.15), down)
				pitch = lerpf(pitch, 1.22, down)
				swing *= 1.0 - down
				torso.rotation.x += 0.32 * down - 0.52 * fly + 0.19 * land
				head.rotation.x -= 0.17 * down
				hips.position.y += 0.40 * fly - 0.057 * land - 0.05 * down
				hips.position.z -= 0.24 * fly * still
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.86, fly)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.28, fly)
				leg_r.position.y += 0.12 * fly
				lift += 1.28 * fly
				rod += 6.0 * (1.0 - ease01((t - 0.1) / 0.3))
			"R":
				# Plants the aim and lets the fork do the listening.
				var plant := ease01(t / 0.12) * w
				at = at.lerp(HIGH, plant)
				pitch = lerpf(pitch, 0.0, plant)
				brace = maxf(brace, plant * still)
				swing *= 1.0 - plant
				head.rotation.z += 0.24 * plant
				torso.rotation.z += 0.20 * plant
				torso.rotation.x += 0.08 * plant
				roll *= 1.0 - plant
				spread = maxf(spread, plant)
				lift += (0.90 + 0.16 * sin(PI * t)) * plant
				rod += 7.0 * plant
				slit += 3.0 * plant
	leg_l.rotation.z += 0.29 * brace
	leg_r.rotation.z -= 0.23 * brace
	hips.position.y -= 0.063 * brace
	if stunned:
		pitch += 0.35
		at = LOW
		head.rotation.z = sin(time * 6.0) * 0.12
	var turned := Vector3(pitch, swing, roll)
	if _blend_left > 0.0:
		_blend_left = maxf(0.0, _blend_left - delta)
		var share := ease01(1.0 - _blend_left / BLEND)
		for i in _joints.size():
			_joints[i].transform = _from[i].interpolate_with(_joints[i].transform, share)
		at = _from_at.lerp(at, share)
		turned = _from_turn.lerp(turned, share)
	_fork_at = at
	_place_fork(at, turned)
	for i in _collars.size():
		# Hold The Note: the collars run up the prongs, one after the other.
		var rest: float = COLLARS[i]
		var slide := 0.5 - 0.5 * cos(time * 10.0 - i * 0.92)
		_collars[i].position.z = rest + spread * (0.18 * slide - 0.024)
	_rod_mat.emission_energy_multiplier = rod
	_rod_mat.emission = GREEN.lerp(Color.WHITE, clampf(0.45 * in_phase + 0.5 * charge, 0.0, 0.8))
	_slit_mat.emission_energy_multiplier = slit
	_cape_lift = lerpf(_cape_lift, lift, 1.0 - exp(-delta * 17.0)) if delta > 0.0 else lift
	_trail(run, kick, _cape_lift)


func _remember() -> void:
	if _joints.is_empty():
		_joints.assign([hips, torso, head, leg_l, leg_r])
		_from.resize(_joints.size())
	for i in _joints.size():
		_from[i] = _joints[i].transform
	_from_at = _fork_at
	_from_turn = _barrel_turn


## Puts the fork at `at` (chest space), pointing where the Voyager faces but
## for `turn`, whatever the chest is doing.
func _place_fork(at: Vector3, turn: Vector3) -> void:
	_barrel_turn = turn
	_fork.basis = (hips.basis * torso.basis).inverse() * Basis.from_euler(turn)
	# A steep floor shot can put the forward grip beyond the elbow's
	# reach. Slide the stock toward that shoulder without changing aim.
	var reach := UPPER + FORE + SHOULDER_GIVE - 0.006
	var forward := at + _fork.basis * GRIP_L - arm_l.position
	at += forward.limit_length(reach) - forward
	var rear := at + _fork.basis * GRIP_R - arm_r.position
	_fork.position = at + (rear.limit_length(reach) - rear)


func _trail(run: float, kick: float, lift: float) -> void:
	var drift := sin(time * 1.9 - 0.4)
	_cape.rotation = Vector3(0.05 + 0.025 * drift + 0.56 * run + 0.16 * kick + 0.82 * lift + 0.10 * gait_wave(-1.1),
		0.0, 0.15 * gait_wave(-0.8) + 0.02 * drift)
	# The dish hunts, stops, hunts again; it swings to the front for a shot.
	var hunt := (floorf(time / 2.3) * 1.9 + ease01(fmod(time, 2.3) / 0.6) * 1.9)
	_dish.rotation = Vector3(0.55 + 0.1 * drift, 1.07 * sin(hunt) + BLADE, -0.35).lerp(Vector3(1.15, BLADE, 0.0), clampf(lift, 0.0, 1.0))


func _motion() -> void:
	super()
	if time > 0.0:
		# The shared gait and flourish have moved the shoulders since _pose.
		# Counter the vertical travel at the stock before solving both arms.
		var at := _fork.position
		var carry := move_blend * (1.0 - cast_env())
		var chest := hips.transform * torso.transform
		var rise := hip_height + at.y - (chest * at).y
		at += chest.basis.inverse() * Vector3.UP * rise * carry
		_place_fork(at, _barrel_turn)
	hold_gun()


## Bends both arms so the fists sit on the grips. GunAim calls it too, after
## it has turned the fork onto the shot.
func hold_gun() -> void:
	_hold(arm_r, _up_r, _fore_r, _fist_r, hand_r, GRIP_R, LEAN_R, Vector3(-0.5, -0.35, -1.0), _right)
	_hold(arm_l, _up_l, _fore_l, _fist_l, hand_l, GRIP_L, LEAN_L, Vector3(0.75, -0.9, 0.0), _left)


## One arm, shoulder to grip: the elbow goes toward `pole` (chest space) and
## the wrist follows the forearm round the handle. `w` below 1 lets the arm
## fall back to hanging straight, as the model's shoulder is posed.
func _hold(arm: Node3D, up: Node3D, fore: Node3D, fist: Node3D, hand: Node3D, grip: Vector3, tilt: float, pole: Vector3, w: float) -> void:
	if w <= 0.0:
		up.transform = Transform3D.IDENTITY
		fore.transform = Transform3D(Basis.IDENTITY, Vector3(0, -UPPER, 0))
		fist.transform = Transform3D(Basis.IDENTITY, Vector3(0, -FORE, 0))
		hand.transform = Transform3D(Basis.IDENTITY, Vector3(0, -UPPER - FORE, 0))
		return
	var back := arm.transform.affine_inverse()
	var to := back * (_fork.transform * grip)
	var dir := to.normalized()
	var reach := UPPER + FORE - 0.004
	var give := clampf(to.length() - reach, 0.0, SHOULDER_GIVE)
	var d := clampf(to.length() - give, 0.12, reach)
	var side := dir.cross(back.basis * pole).normalized()
	var out := side.cross(dir)
	var along := (UPPER * UPPER - FORE * FORE + d * d) / (2.0 * d)
	var elbow := dir * along + out * sqrt(maxf(UPPER * UPPER - along * along, 0.0))
	var u := -elbow.normalized()
	var l := (elbow - dir * d).normalized()
	var upper := Transform3D(Basis(side, u, side.cross(u)), dir * give)
	var lower := Transform3D(Basis(side, l, side.cross(l)), dir * give + elbow)
	# The handle runs through the fist, thumb up; the wrist points at the elbow.
	var axis := (back.basis * _fork.basis * Vector3(0, cos(tilt), sin(tilt))).normalized()
	var wrist := (l - axis * l.dot(axis)).normalized()
	var palm := Transform3D(Basis(wrist.cross(axis), wrist, axis), dir * (d + give))
	if w < 1.0:
		upper = Transform3D.IDENTITY.interpolate_with(upper, w)
		lower = Transform3D(Basis.IDENTITY, Vector3(0, -UPPER, 0)).interpolate_with(lower, w)
		palm = Transform3D(Basis.IDENTITY, Vector3(0, -UPPER - FORE, 0)).interpolate_with(palm, w)
	up.transform = upper
	fore.transform = upper.affine_inverse() * lower
	if w >= 1.0:
		# The elbow only hinges. Written as one angle, or a bend past a right
		# angle reads as two half turns that flip sign.
		fore.rotation = Vector3(atan2(fore.basis.y.z, fore.basis.y.y), 0.0, 0.0)
	fist.transform = lower.affine_inverse() * palm
	hand.transform = palm


## The note stops: the rod gutters out, the knees go and the fork slides from
## the hands to lie on the floor in front of them.
func _death_extra(d: float) -> void:
	var fold := ease01(d / 0.28)
	var slip := ease01((d - 0.17) / 0.36)
	var fade := ease01((d - 0.05) / 0.5)
	_left = 1.0 - ease01((d - 0.12) / 0.2)
	_right = 1.0 - ease01((d - 0.22) / 0.2)
	hips.transform = _start_hips.interpolate_with(hips.transform, fold)
	torso.transform = _start_torso.interpolate_with(torso.transform, fold)
	head.transform = _start_head.interpolate_with(head.transform, fold)
	leg_l.transform = _start_l.interpolate_with(leg_l.transform, fold)
	leg_r.transform = _start_r.interpolate_with(leg_r.transform, fold)
	var body := transform * hips.transform * torso.transform
	var droop := Transform3D((hips.basis * torso.basis).inverse() * Basis(Vector3.RIGHT, 0.44), LOW)
	var fork := body * _start_fork.interpolate_with(droop, fold)
	var skid := ease01((d - 0.48) / 0.29)
	var rest := Transform3D(Basis(Vector3.UP, -death_side * (0.92 + 0.41 * skid)) * Basis(Vector3.BACK, PI * 0.5),
		Vector3(-(0.28 + 0.37 * skid) * death_side, 0.058, 0.62 + 0.15 * skid))
	var loose := fork.interpolate_with(rest, slip)
	loose.origin.y += 0.055 * sin(PI * clampf((d - 0.53) / 0.10, 0.0, 1.0))
	_fork.transform = body.affine_inverse() * loose
	_rod_mat.emission_energy_multiplier = _start_rod * (1.0 - ease01(d / 0.18))
	_slit_mat.emission_energy_multiplier = 2.6 * (1.0 - ease01((d - 0.4) / 0.4))
	_cape.rotation = _start_cape.lerp(Vector3(0.05 + 0.1 * sin(PI * d), 0, 0), fade)
	_dish.rotation = _start_dish.lerp(Vector3(0.9, BLADE, -0.35), fade)
	hold_gun()
