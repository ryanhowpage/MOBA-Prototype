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
	if cast_pulse > 0.0:
		lights = _cast_pose()
	_load_mat.emission_energy_multiplier = lights


## The ability poses, over the walk and idle. The container hangs off the
## torso; returns the load-light glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Heave: drives off head-down in a long stride, both fists low
			# and forward like a sled push, the container pitching forward.
			var go := ease01(t / 0.08)
			torso.rotation.x += 0.6 * go * w
			hips.position.y -= (0.05 * go * w) * (1.0 - move_blend)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.8, go * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.65, go * w)
			_arm(arm_l, Vector3(-1.0, 0.0, -0.2), go * w)
			_arm(arm_r, Vector3(-1.0, 0.0, 0.2), go * w)
			head.rotation.x -= 0.45 * go * w
			_crate.rotation.x += 0.3 * go * w
			_crate.position.z += 0.1 * go * w
			return 1.0 + 3.0 * w
		"W":
			# Ballast Plating: the left hand reaches back over the shoulder
			# and hauls the container up high behind his head while the right
			# fist thumps his chest; he stands tall, turned a little to the
			# left, chest out like armor, and every load light flares.
			var hunker := ease01(t / 0.1)
			var thump := sin(PI * clampf((t - 0.06) / 0.12, 0.0, 1.0))
			hips.position.y += 0.02 * hunker * w
			torso.rotation.x -= 0.15 * hunker * w
			torso.rotation.y += 0.3 * hunker * w
			_arm(arm_l, Vector3(-2.9, 0.0, 0.15), hunker * w)
			_arm(arm_r, Vector3(-1.05 - 0.25 * thump, 0.0, 0.85), hunker * w)
			head.rotation.y -= 0.25 * hunker * w
			leg_r.rotation.x -= 0.15 * hunker * w
			_crate.position = CRATE_AT.lerp(Vector3(0.0, 1.12, -0.46), hunker * w)
			return 1.0 + 7.0 * hunker * w
		"E":
			# Dead Weight: bows forward and shrugs the container off his back
			# so it slides down onto the deck behind him with a thud, both
			# arms swinging back past his hips; on the thud he rocks upright.
			var drop := ease01(t / 0.1)
			var thud := sin(PI * clampf((t - 0.08) / 0.12, 0.0, 1.0))
			hips.position.y -= (0.03 * thud * w) * (1.0 - move_blend)
			torso.rotation.x += (0.45 * drop - 0.2 * thud) * w
			head.rotation.x -= 0.3 * drop * w
			leg_l.rotation.x -= 0.2 * drop * w
			leg_r.rotation.x += 0.15 * drop * w
			_arm(arm_l, Vector3(0.95, 0.0, 0.2), drop * w)
			_arm(arm_r, Vector3(0.95, 0.0, -0.2), drop * w)
			_crate.position = CRATE_AT.lerp(Vector3(0.0, 0.1, -0.75), drop * w)
			_crate.rotation.x -= 0.15 * thud * w
			return 1.0 + 4.0 * thud * w + 1.0 * w
		"R":
			# Jettison: heaves the whole container up over his head and
			# hurls it out ahead, then charges after it head-down.
			var heave := ease01(t / 0.07)
			var hurl := ease01((t - 0.07) / 0.08)
			var charge := ease01((t - 0.15) / 0.15)
			_arm(arm_l, Vector3(lerpf(lerpf(-0.6, -3.0, heave), -1.6, hurl), 0.0, 0.25), w)
			_arm(arm_r, Vector3(lerpf(lerpf(-0.6, -3.0, heave), -1.6, hurl), 0.0, -0.25), w)
			torso.rotation.x += (-0.25 * heave * (1.0 - hurl) + 0.3 * hurl + 0.25 * charge) * w
			hips.position.y -= (0.05 * hurl * w) * (1.0 - move_blend)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, charge * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.6, charge * w)
			head.rotation.x -= 0.3 * charge * w
			var over := CRATE_AT.lerp(Vector3(0.0, 1.65, 0.0), heave)
			# The throw target is set against the torso's forward pitch, so the
			# container flies level out ahead instead of dipping into the floor.
			var ahead := Basis(Vector3.RIGHT, -torso.rotation.x) * Vector3(0.0, 1.0, 2.6)
			_crate.position = CRATE_AT.lerp(over.lerp(ahead, hurl), w)
			_crate.rotation.x = lerpf(_crate.rotation.x, -1.2 * heave - 1.6 * hurl, w)
			return 1.0 + 6.0 * w
	return 1.0


## Death: the straps give and the container slides off his back and tips
## over behind him, its load lights dying.
func _death_extra(d: float) -> void:
	var slide := ease01((d - 0.15) / 0.5)
	_crate.position = CRATE_AT + Vector3(0.0, -0.75 * slide, -0.35 * slide)
	_crate.rotation = Vector3(-0.9 * slide, 0.0, 0.3 * slide)
	_load_mat.emission_energy_multiplier = 3.0 * float(fmod(d * 10.0, 1.0) < 0.5) * (1.0 - slide)
