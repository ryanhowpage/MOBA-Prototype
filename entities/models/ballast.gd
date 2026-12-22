extends ChampionModel
## Ballast, Tank: a broad hauler in an exo-frame with a full cargo container
## strapped to its back, towering over its small head. Olive load lights run
## along the container's edges and flash on a cast; attacks are a heavy
## right-hand shove. Idle: he hitches the load higher with a shrug. Each spell
## has its own hand-made pose, all built round the container: a head-down
## sled-push drive (Q Heave); one hand hauling it up high, the other fist on his chest (W
## Ballast Plating); bowing to shrug it off onto the deck behind him (E Dead
## Weight); and heaving it overhead, hurling it ahead and charging after it
## (R Jettison). On death the container slides off and tips over.

var _crate: Node3D
var _load_mat: StandardMaterial3D
## Loose things that can swing: the hook and chain on his left hip, the debt
## ledger on his right, and the cargo straps' loose ends on the container.
var _hook: Node3D
var _ledger: Node3D
var _straps: Node3D
## Where the container rides on his back (torso space).
const CRATE_AT := Vector3(0, 0.95, -0.5)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	humanoid({"hip": 0.85, "hip_w": 0.2, "leg_w": 0.22, "torso_w": 0.7, "torso_h": 0.55, "torso_d": 0.4, "head_r": 0.13, "arm_w": 0.17, "arm_len": 0.6})
	livery(["shoulders", "shins"])
	stride = 0.4
	lean = 0.2
	# Hauls the load everywhere: slow, deep breaths, a heavy waddle with
	# the head nodding into each footfall, long sighs under the weight. The
	# shove leans his whole mass in and follows through; spells plant him.
	motion_style({
		"breath_rate": 1.2, "breath": 1.5, "sway_rate": 0.6, "sway": 1.2,
		"fidget": "sigh", "fidget_every": 10.0, "fidget_len": 2.8,
		"bounce": 0.8, "hip_roll": 0.5, "swagger": 0.5, "nod": 0.3, "crouch": 0.1, "tilt": 0.6,
		"atk_lean": 0.6, "atk_twist": 0.3, "atk_follow": 2.6,
		"cast_snap": 1.8, "cast_accent": "brace", "cast_amp": 1.3,
	})
	head.position += Vector3(0, -0.08, 0.06)
	part(box(0.16, 0.04, 0.06), mat_core, Vector3(0, 0.0, 0.12), Vector3.ZERO, Vector3.ONE, head)
	# Hydraulic struts down the outside of each leg.
	for leg in [leg_l, leg_r]:
		var s := 1.0 if leg == leg_l else -1.0
		part(cyl(0.035, 0.035, 0.7, 6), mat_tint, Vector3(0.13 * s, -0.42, -0.02), Vector3.ZERO, Vector3.ONE, leg)
	# Exo-frame shoulders around the head.
	for s in [-1.0, 1.0]:
		part(box(0.18, 0.3, 0.42), mat_trim, Vector3(0.3 * s, 0.82, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.74, 0.05, 0.41), mat_team, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The container, taller than the head, with glowing load-light edges.
	_crate = pivot(Vector3(0, 0.95, -0.5), torso)
	part(box(0.9, 1.25, 0.55), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crate)
	_load_mat = DarkRelay.glow_mat(tint, 1.2)
	for x in [-0.46, 0.46]:
		for z in [-0.28, 0.28]:
			part(box(0.035, 1.26, 0.035), _load_mat, Vector3(x, 0, z), Vector3.ZERO, Vector3.ONE, _crate)
	for y in [-0.63, 0.63]:
		part(box(0.92, 0.035, 0.035), _load_mat, Vector3(0, y, 0.28), Vector3.ZERO, Vector3.ONE, _crate)
		part(box(0.92, 0.035, 0.035), _load_mat, Vector3(0, y, -0.28), Vector3.ZERO, Vector3.ONE, _crate)
	for i in 3:
		part(box(0.8, 0.04, 0.02), mat_trim, Vector3(0, -0.4 + i * 0.4, -0.285), Vector3.ZERO, Vector3.ONE, _crate)
	# Big fists.
	for hand in [hand_l, hand_r]:
		part(box(0.22, 0.2, 0.24), mat_trim, Vector3(0, -0.06, 0.02), Vector3.ZERO, Vector3.ONE, hand)
	_hook = pivot(Vector3(0.3, 0.06, 0.16), hips)
	_ledger = pivot(Vector3(-0.3, 0.06, 0.16), hips)
	_straps = pivot(Vector3(0.0, -0.34, -0.33), _crate)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation.x += -windup_blend * 0.5 - attack_kick * 1.3
	_crate.position = CRATE_AT
	_crate.rotation = Vector3(-move_blend * 0.08 + sin(gait_phase * 2.0) * stride_scale * 0.03, 0.0, 0.0)
	_hook.rotation = Vector3.ZERO
	_ledger.rotation = Vector3.ZERO
	_straps.rotation = Vector3.ZERO
	var lights := 1.0
	# Idle: every 6 s he hitches the container higher with a shrug and
	# settles it back down with a little sway.
	var still := idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var cycle := fmod(time, 6.0)
	if cycle < 1.2:
		var k := sin(PI * cycle / 1.2) * still
		_crate.position.y += 0.08 * k
		_crate.rotation.z = sin(cycle * 9.0) * 0.04 * k
		arm_l.rotation.x -= 0.35 * k
		arm_r.rotation.x -= 0.35 * k
		hips.position.y += 0.02 * k
	# Sigh flourish: as he breathes out under the weight the container sinks
	# a touch and the load lights dim, then both come back up.
	var sigh := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	var out := sin(PI * clampf(((motion.fidget_t(time) if motion != null else 0.0) - 0.5) / 0.5, 0.0, 1.0))
	_crate.position.y -= 0.035 * out * sigh
	lights -= 0.6 * out * sigh
	if time > 0.0:
		var hit := ease01(attack_kick / 0.81)
		var pull := windup_blend * (1.0 - ease01(attack_kick / 0.46))
		var recoil := sin(PI * ease01((1.0 - attack_kick) / 0.52))
		_arm(arm_r, Vector3(0.38, 0.0, -0.48), pull)
		_arm(arm_r, Vector3(-1.47 + 0.18 * recoil, 0.0, 0.28), hit)
		_arm(arm_l, Vector3(-0.9, 0.0, -0.26), pull)
		_arm(arm_l, Vector3(0.51, 0.0, 0.5), hit)
		torso.rotation.y += 0.31 * hit - 0.29 * pull
		torso.rotation.x += 0.21 * hit - 0.08 * pull
		_crate.rotation.x += 0.12 * recoil - 0.06 * pull
		_load_swing(recoil)
	if cast_pulse > 0.0:
		lights = _cast_pose()
	_load_mat.emission_energy_multiplier = lights


## Each loose end trails a different part of the stride. Shorter webbing
## rebounds first, the iron hook swings through and the book settles last.
func _load_swing(recoil: float) -> void:
	var pace := minf(stride_scale, 1.0)
	var roll := sin(gait_phase - 0.56) * pace
	var fall := sin(gait_phase * 2.0 - 0.81) * pace
	var sway := 0.055 * sin(time * 1.2) * idle_weight()
	var t := cast_t()
	var surge := sin(PI * ease01((t - 0.05) / 0.42))
	var tail := sin(TAU * ease01((t - 0.15) / 0.85))
	_crate.rotation.z += 0.075 * roll
	_crate.position.y += 0.025 * fall
	_hook.rotation = Vector3(0.32 * roll - 0.32 * recoil + sway - 0.42 * surge, 0.0, 0.1 * fall + 0.18 * tail)
	_ledger.rotation = Vector3(-0.22 * sin(gait_phase - 0.94) * pace - 0.24 * tail, sway, -0.14 * roll - 0.13 * recoil)
	_straps.rotation = Vector3(0.28 * sin(gait_phase - 0.81) * pace + 0.34 * recoil + 0.53 * tail, 0.0, 0.17 * roll - sway)


## The ability poses, over the walk and idle. The container hangs off the
## torso; returns the load-light glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Heave: drives off head-down in a long stride, both fists low
			# and forward like a sled push, the container pitching forward.
			var go := ease01(t / 0.18)
			var kick := sin(PI * ease01((t - 0.16) / 0.51))
			torso.rotation.x += (0.61 - 0.14 * kick) * go * w
			hips.position.y -= (0.05 * go * w) * (1.0 - move_blend)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.8, go * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.65, go * w)
			_arm(arm_l, Vector3(-1.0, 0.0, -0.2), go * w)
			_arm(arm_r, Vector3(-1.0, 0.0, 0.2), go * w)
			head.rotation.x -= 0.45 * go * w
			_crate.rotation.x += (0.26 - 0.14 * kick) * go * w
			_crate.position.z += 0.1 * go * w
			return 1.0 + 3.0 * go * w
		"W":
			# Ballast Plating: the left hand reaches back over the shoulder
			# and hauls the container up high behind his head while the right
			# fist thumps his chest; he stands tall, turned a little to the
			# left, chest out like armor, and every load light flares.
			# Hook the front corner post first. It sits 0.25 m ahead of the
			# crate centre. The fist is 0.64 m from the left shoulder.
			var reach := ease01(t / 0.135) * ease01((1.0 - t) / 0.37)
			var raise_load := ease01((t - 0.085) / 0.115) * w
			var thump := sin(PI * ease01((t - 0.09) / 0.23))
			var settle := sin(PI * ease01((t - 0.18) / 0.41))
			torso.rotation.x -= 0.15 * raise_load
			torso.rotation.y += 0.3 * raise_load
			_arm(arm_l, Vector3(-3.42 + 0.05 * raise_load, 0.0, -0.038), reach)
			_arm(arm_r, Vector3(-0.77 - 0.21 * thump, 0.0, 0.79), reach)
			head.rotation.y -= 0.25 * raise_load
			var height := 1.23 - 0.056 * settle
			_crate.position = _crate.position.lerp(Vector3(0.0, height, -0.465), raise_load)
			_crate.rotation = _crate.rotation.lerp(Vector3.ZERO, reach)
			return 1.0 + 6.0 * raise_load + 1.5 * thump
		"E":
			# Dead Weight: bows forward and shrugs the container off his back
			# so it slides down onto the deck behind him with a thud, both
			# arms swinging back past his hips; on the thud he rocks upright.
			var drop := ease01(t / 0.2)
			var thud := sin(PI * ease01((t - 0.2) / 0.24))
			hips.position.y -= (0.03 * thud * w) * (1.0 - move_blend)
			torso.rotation.x += (0.45 * drop - 0.2 * thud) * w
			head.rotation.x -= 0.3 * drop * w
			leg_l.rotation.x -= 0.2 * drop * w
			leg_r.rotation.x += 0.15 * drop * w
			_arm(arm_l, Vector3(0.95, 0.0, 0.2), drop * w)
			_arm(arm_r, Vector3(0.95, 0.0, -0.2), drop * w)
			var frame := hips.transform * torso.transform
			var deck := Transform3D(Basis(Vector3.RIGHT, -0.09 * thud), Vector3(0.0, 0.65 + 0.08 * thud, -0.96))
			_crate.transform = _crate.transform.interpolate_with(frame.affine_inverse() * deck, drop * w)
			return 1.0 + 4.0 * thud * w + drop * w
		"R":
			# Jettison: heaves the whole container up over his head and
			# hurls it out ahead, then charges after it head-down.
			var heave := ease01(t / 0.1)
			var hurl := ease01((t - 0.095) / 0.105)
			var charge := ease01((t - 0.19) / 0.18)
			var sweep := ease01(t / 0.1) * w
			_arm(arm_l, Vector3(lerpf(lerpf(-0.6, -3.0, heave), -1.6, hurl), 0.0, 0.25), sweep)
			_arm(arm_r, Vector3(lerpf(lerpf(-0.6, -3.0, heave), -1.6, hurl), 0.0, -0.25), sweep)
			torso.rotation.x += (-0.25 * heave * (1.0 - hurl) + 0.3 * hurl + 0.25 * charge) * w
			hips.position.y -= (0.05 * hurl * w) * (1.0 - move_blend)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, charge * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.6, charge * w)
			head.rotation.x -= 0.3 * charge * w
			var over := CRATE_AT.lerp(Vector3(0.0, 1.65, 0.0), heave)
			# The throw target is set against the torso's forward pitch, so the
			# container flies level out ahead instead of dipping into the floor.
			var ahead := Basis(Vector3.RIGHT, -torso.rotation.x) * Vector3(0.0, 0.82, 1.97 + 0.34 * charge)
			# Follow the same high arc home so the box clears the cab on recovery.
			var flight := hurl * ease01(w / 0.59)
			var stow := ease01((w - 0.02) / 0.57)
			_crate.position = CRATE_AT.lerp(over, stow).lerp(ahead, flight)
			_crate.position.y += 0.39 * sin(PI * flight)
			_crate.rotation.x = lerpf(_crate.rotation.x, -1.2 * heave, stow) - 1.6 * flight
			return 1.0 + 6.0 * sweep
	return 1.0


## Death: the straps give and the container slides off his back and tips
## over behind him, its load lights dying.
func _death_extra(d: float) -> void:
	var slide := ease01((d - 0.12) / 0.49)
	var bump := sin(PI * ease01((d - 0.61) / 0.18))
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var carrier := body * hips.transform * torso.transform
	var rest := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.307 + 0.074 * bump, -1.07))
	var cargo := (carrier * _crate.transform).interpolate_with(rest, slide)
	cargo.origin.z -= 0.34 * sin(PI * slide)
	_crate.transform = carrier.affine_inverse() * cargo
	_hook.rotation.x = -0.63 * slide
	_ledger.rotation.x = -0.46 * slide
	_straps.rotation = Vector3(-0.52 * sin(PI * slide) + 0.32 * bump, 0.0, 0.0)
	_load_mat.emission_energy_multiplier = 3.0 * float(fmod(d * 10.0, 1.0) < 0.5) * (1.0 - slide)
