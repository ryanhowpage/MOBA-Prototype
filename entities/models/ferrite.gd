extends ChampionModel
## Ferrite, Engage: a Kestrel ore golem. Broad and heavy, built of rust-red
## ore plates over a dark core that glows through the seams, with boulder
## shoulders, a small head sunk between them behind a single slit of core
## light, and fists like ingots. A big horseshoe magnet rides on his back,
## its poles team-lit, and a few iron filings orbit it, spinning faster when
## he casts. Each spell has its own hand-made pose: a two-handed overhead
## chuck that tears a chest plate off and sends it flying (Q); a wide stance,
## palms pressed down, the magnet swung up over his head and the plates
## lifting off his skin (W); a side-on surfing crouch along the rail (E); and
## ingots hugged in as one leg swings up and stamps down, arms bursting out
## and the filings ringing out round his feet (R). He crumples into a heap of
## ore when he falls, and the magnet drops off his back.

var _magnet: Node3D
var _filings: Node3D
var _filing_spin := 0.0
var _plates: Array = []
var _core_mat: StandardMaterial3D
var _seam_mat: StandardMaterial3D
var _pole_mats: Array = []
## Loose pieces: the jaw with its beard of filings (head), the snapped mooring
## chain behind his left hip and the claim tags on his belt (hips).
var _jaw: Node3D
var _chain: Node3D
var _tags: Node3D
## Where the magnet rides on his back (torso space).
const MAGNET_AT := Vector3(0, 0.62, -0.3)


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	var ore := DarkRelay.hull_mat(Color(0.48, 0.26, 0.16))
	ore.roughness = 0.9
	ore.metallic = 0.3
	DarkRelay.add_rim(ore, team_color, 0.04, 2.0)
	mat_hull = DarkRelay.hull_mat(Color(0.12, 0.08, 0.07))
	DarkRelay.add_rim(mat_hull, team_color, 0.04, 2.0)
	humanoid({"hip": 0.9, "hip_w": 0.18, "leg_w": 0.22, "torso_w": 0.62, "torso_h": 0.58, "torso_d": 0.42, "head_r": 0.0, "arm_w": 0.18, "arm_len": 0.64})
	stride = 0.42
	arm_swing = 0.25
	lean = 0.1
	# Motion: ore on legs, deep slow breaths, a low heavy walk that nods the
	# head with each thud; idle, he sinks into his stance and back up.
	# Hooks lean in and hold; every spell knocks him back a touch.
	motion_style({
		"breath_rate": 1.1, "breath": 1.6, "sway_rate": 0.6, "sway": 0.9,
		"fidget": "settle", "fidget_every": 8.5, "fidget_len": 2.6, "bounce": 0.65,
		"hip_roll": 0.2, "swagger": 0.5, "nod": 0.4, "crouch": 0.2, "tilt": 0.5,
		"atk_lean": 0.8, "atk_twist": 0.3, "atk_recoil": 0.3, "atk_follow": 2.5,
		"cast_snap": 2.0, "cast_accent": "recoil", "cast_amp": 1.4,
	})
	_seam_mat = DarkRelay.glow_mat(tint.lerp(Color(1.0, 0.5, 0.2), 0.5), 1.6)
	# Ore plates over the chest and back, the core showing through the seams.
	for i in 6:
		var x := -0.24 + float(i % 3) * 0.24
		var y := 0.18 + float(i / 3) * 0.26
		var pl := part(box(0.22, 0.2, 0.08), ore, Vector3(x, y, 0.22), Vector3(float(i % 2) * 8.0 - 4.0, 0, -12 + i * 5), Vector3.ONE, torso)
		_plates.append(pl)
	for i in 3:
		part(box(0.24, 0.22, 0.08), ore, Vector3(-0.24 + i * 0.24, 0.32, -0.22), Vector3(0, 0, 8 - i * 8), Vector3.ONE, torso)
	part(box(0.5, 0.42, 0.02), _seam_mat, Vector3(0, 0.3, 0.19), Vector3.ZERO, Vector3.ONE, torso)
	_core_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 3.0)
	part(sphere(0.1, 10), _core_mat, Vector3(0, 0.44, 0.27), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.6, 0.05, 0.43), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Boulder shoulders and a small sunken head with one slit of light.
	for s in [-1.0, 1.0]:
		part(sphere(0.2, 8), ore, Vector3(0.38 * s, 0.62, 0), Vector3(0, 20 * s, 0), Vector3(1.0, 0.8, 1.0), torso)
	head = pivot(Vector3(0, 0.68, 0.04), torso)
	part(box(0.24, 0.2, 0.22), ore, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.16, 0.025, 0.02), mat_core, Vector3(0, 0.02, 0.115), Vector3.ZERO, Vector3.ONE, head)
	# Ore greaves and heavy feet.
	for leg in [leg_l, leg_r]:
		part(box(0.26, 0.32, 0.26), ore, Vector3(0, -0.3, 0.02), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.28, 0.12, 0.34), mat_trim, Vector3(0, -0.86, 0.05), Vector3.ZERO, Vector3.ONE, leg)
	# Ingot fists.
	for h in [hand_l, hand_r]:
		part(box(0.26, 0.2, 0.24), ore, Vector3(0, -0.08, 0), Vector3.ZERO, Vector3.ONE, h)
		part(box(0.27, 0.03, 0.25), _seam_mat, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)
	# The horseshoe magnet on his back, with team-lit poles and orbiting filings.
	_magnet = pivot(Vector3(0, 0.62, -0.3), torso)
	part(torus(0.18, 0.28, 18), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 1, 1), _magnet)
	for s in [-1.0, 1.0]:
		var pm := DarkRelay.glow_mat(team_color if s < 0.0 else Color(1.0, 0.35, 0.25), 2.4)
		_pole_mats.append(pm)
		part(box(0.13, 0.13, 0.13), pm, Vector3(0.23 * s, -0.2, 0), Vector3.ZERO, Vector3.ONE, _magnet)
	_filings = pivot(Vector3(0, 0.0, -0.05), _magnet)
	for i in 6:
		var ang := TAU * i / 6.0
		part(box(0.04, 0.04, 0.08), DarkRelay.hull_mat(Color(0.3, 0.3, 0.32)), Vector3(cos(ang) * 0.4, sin(ang * 2.0) * 0.08, sin(ang) * 0.4), Vector3(0, -rad_to_deg(ang), 0), Vector3.ONE, _filings)
	# Loose pieces of the sculpted model, for the animations. They come last:
	# the baked poses count nodes in this order.
	_jaw = pivot(Vector3(0, 0.0, 0.05), head)
	_chain = pivot(Vector3(0.17, 0.0, -0.22), hips)
	_tags = pivot(Vector3(0, -0.02, 0.24), hips)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var env := cast_env()
	# Load the right shoulder behind the ribs, then swing the ingot
	# across the centre line. The off hand checks the turn on recovery.
	var load_up := windup_blend * (1.0 - ease01(attack_kick * 2.8))
	var hit := ease01(attack_kick * 1.48)
	var carry := sin(PI * attack_kick)
	if time > 0.0:
		torso.rotation += Vector3(-0.14 * load_up + 0.24 * hit, -0.62 * load_up + 0.65 * hit, 0.1 * carry)
		arm_r.rotation += Vector3(-0.94 * load_up - 1.88 * hit, -0.41 * load_up - 0.33 * hit + 0.6 * carry,
				-0.94 * load_up - 0.24 * hit)
		arm_l.rotation += Vector3(-1.15 * load_up + 0.56 * hit, -0.48 * load_up, 0.52 * carry)
		head.rotation.y += 0.4 * load_up - 0.45 * hit
		_jaw.rotation.x = -0.28 * carry
		_chain.rotation = Vector3(0.4 * carry, 0.5 * load_up - 0.55 * carry, 0.18 * hit)
		_tags.rotation = Vector3(-0.21 * hit, 0, 0.44 * carry)
	else:
		torso.rotation.y = windup_blend * 0.25 - attack_kick * 0.2
	var spin := time * 1.2
	var settle := flourish()
	var swing_phase := sin(gait_phase - 0.72)
	var pace := swing_phase * stride_scale
	var breath := sin(time * 1.1) * idle_weight()
	if time > 0.0:
		torso.rotation += Vector3(0.13 * settle, -0.08 * pace, 0.055 * pace)
		arm_l.rotation.z += 0.56 * settle
		arm_r.rotation.z -= 0.56 * settle
		_jaw.rotation.x -= 0.1 * (1.0 + breath) * ease01(time / 0.4) + 0.24 * settle
		_chain.rotation += Vector3(0.26 * move_blend, 0.23 * pace, 0.34 * pace - 0.18 * settle)
		_tags.rotation += Vector3(-0.19 * swing_phase * pace, 0, -0.27 * pace + 0.12 * breath)
	var lift := 0.0
	var core := 3.0
	var swarm := 1.0
	var ring_drop := 0.0
	_magnet.position = MAGNET_AT
	_magnet.rotation = Vector3(0.0, 0.0, sin(time * 1.2) * 0.05)
	for i in _plates.size():
		_plates[i].position = _plate_at(i)
	if cast_pulse > 0.0:
		var t := cast_t()
		var drive := ease01(t / 0.16) * env
		var lag := ease01((t - 0.1) / 0.18) * sin(TAU * (t - 0.1)) * env
		var hold := sin(PI * t)
		_chain.rotation += Vector3(0.45 * hold, 0.52 * lag, 0.37 * lag)
		_tags.rotation += Vector3(-0.34 * hold, 0, -0.44 * lag)
		_jaw.rotation.x -= 0.29 * drive
		spin += TAU * ease01(t)
		match cast_key:
			"Q":
				# Lift with the shoulders, heave, then let the fists fall apart.
				var hoist := ease01(t / 0.085)
				var chuck := ease01((t - 0.085) / 0.105)
				var x := lerpf(-2.82, -1.85 + 0.66 * hold, chuck)
				var spread := -0.22 + 0.55 * hold * chuck
				_arm(arm_l, Vector3(x, -0.18, spread), hoist * env)
				_arm(arm_r, Vector3(x, 0.18, -spread), hoist * env)
				torso.rotation.x += (-0.24 * hoist + 0.68 * chuck) * env
				var fly := chuck * (1.0 - ease01((t - 0.42) / 0.52))
				_plates[3].position = _plate_at(3).lerp(Vector3(-0.1, 1.27, 1.72), fly)
				_plates[3].position.y += 0.39 * sin(PI * fly)
				core += 2.0 * drive
			"W":
				# Brace under the rising magnet and press the palms down.
				_plant(0.38 * drive * idle_weight())
				var press := -0.92 + 0.72 * hold
				_arm(arm_l, Vector3(press, 0, 1.02), drive)
				_arm(arm_r, Vector3(press, 0, -1.02), drive)
				head.rotation.x -= 0.18 * drive
				_magnet.position = MAGNET_AT.lerp(Vector3(0, 1.19 + 0.09 * lag, -0.1), drive)
				_magnet.rotation.x = -1.32 * drive
				lift = (0.1 + 0.025 * lag) * drive
				swarm += 1.55 * drive
				core += 3.0 * drive
			"E":
				# Bank into the rail, lead with one fist and trail the chain.
				hips.rotation.y += 1.18 * drive
				_plant(0.41 * drive * idle_weight())
				torso.rotation += Vector3(0.33, -0.58, -0.29 + 0.16 * hold) * drive
				head.rotation.y -= 0.55 * drive
				_arm(arm_l, Vector3(-1.53, -0.6, 0.78), drive)
				_arm(arm_r, Vector3(0.98, 0, -0.81), drive)
				_chain.rotation.z += 0.76 * drive
				_magnet.rotation.x = 0.5 * drive
				swarm += 0.78 * drive
			"R":
				# One planted foot takes the load. The stamp drives the ring,
				# then the shoulders rebound and the plates chatter to rest.
				var stamp := ease01((t - 0.09) / 0.09)
				var knee := ease01(t / 0.085) * (1.0 - stamp)
				var burst := ease01((t - 0.105) / 0.095)
				var shock := stamp * env
				var rattle := sin((t - 0.18) * 44.0) * (1.0 - t) * shock
				leg_r.rotation.x = lerpf(leg_r.rotation.x, -1.1, knee)
				_plant(0.39 * shock * idle_weight())
				torso.rotation.x += -0.24 * knee + 0.29 * shock + 0.055 * rattle
				var grip := ease01(t / 0.075) * env
				var reach := lerpf(-0.52, 1.53 - 0.32 * hold, burst)
				var swing := lerpf(-1.38, -0.44 + 0.24 * lag, burst)
				_arm(arm_l, Vector3(swing, 0, reach), grip)
				_arm(arm_r, Vector3(swing, 0, -reach), grip)
				head.rotation.x -= 0.38 * shock
				_jaw.rotation.x -= 0.32 * shock
				_magnet.position += Vector3(0, 0.15 + 0.06 * rattle, -0.09) * shock
				ring_drop = 1.23 * burst * env
				lift = 0.08 * shock + 0.035 * rattle
				swarm += 2.65 * burst * env
				spin += TAU * ease01(t)
				core += 6.0 * shock
	# The filings ring spins on its own; in the R slam it drops to his feet
	# and is held level with the floor (against the torso pitch) so the wide
	# burst stays above ground.
	_filing_spin = fmod(spin, TAU)
	var level := 0.0
	if cast_pulse > 0.0 and cast_key == "R":
		level = -(torso.rotation.x + _magnet.rotation.x) * env
	_filings.position = Vector3(0.0, -ring_drop, -0.05)
	_filings.basis = Basis(Vector3.RIGHT, level) * Basis(Vector3.UP, _filing_spin) * Basis.from_scale(Vector3(swarm, 1.0, swarm))
	for i in _plates.size():
		_plates[i].position.z += lift * (1.0 + float(i % 2))
	_core_mat.emission_energy_multiplier = core + sin(time * 2.0) * 0.3
	_seam_mat.emission_energy_multiplier = 1.6 + windup_blend * 1.0 + env * 2.0
	# Settling into his stance, the magnet sags back and the core glows.
	var f := flourish()
	if f > 0.0:
		_magnet.rotation.x += 0.16 * f
		_core_mat.emission_energy_multiplier += 1.2 * f
	for m in _pole_mats:
		m.emission_energy_multiplier = 2.4 + env * 2.0
	if stunned:
		head.rotation.z = sin(time * 5.0) * 0.1
	else:
		head.rotation.z = 0.0


func _plant(angle: float) -> void:
	leg_l.rotation.z += angle
	leg_r.rotation.z -= angle
	hips.position.y -= hip_height * (1.0 - cos(angle))


## Rest spot of chest plate `i` (torso space).
static func _plate_at(i: int) -> Vector3:
	return Vector3(-0.24 + float(i % 3) * 0.24, 0.18 + float(i / 3) * 0.26, 0.22)


## The magnet drops off his back as he crumples.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.19) / 0.43)
	var hop := sin(PI * clampf((d - 0.62) / 0.17, 0.0, 1.0))
	var body := transform * hips.transform * torso.transform
	var landing := Vector3(-0.93, 0.13 + 0.13 * hop, -0.35)
	var centre := (body * MAGNET_AT).lerp(landing, fall)
	centre.y += 0.27 * sin(PI * fall)
	var flat := Basis(Vector3.RIGHT, PI * 0.5 - 0.32 * hop)
	# Interpolate the scaled model frame and the ground frame separately from rotation.
	var turn := body.basis.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), fall)
	var basis_at := Basis(turn.normalized()).scaled(body.basis.get_scale().lerp(Vector3.ONE, fall))
	_magnet.transform = body.affine_inverse() * Transform3D(basis_at, centre)
	var phase := fposmod(1.2 * (time - d * DEATH_TIME), TAU)
	_filings.basis = Basis(Vector3.RIGHT, -PI * 0.5 * fall) * Basis(Vector3.UP, phase * (1.0 - fall))
	_jaw.rotation.x = -0.35 * fall
	_tags.rotation = Vector3(-0.55 * fall, 0, 0.16 * hop)
	_chain.rotation = Vector3(0.8 * fall, 0, 0.45 * fall + 0.24 * hop)


func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	# The ore locks together with a single heavy knuckle clap.
	var close := ease01((t - 0.16) / 0.22)
	var shock := sin(PI * ease01((t - 0.38) / 0.22))
	var settle := ease01((t - 0.43) / 0.33)
	_plant((0.41 + 0.11 * shock) * w)
	torso.rotation += Vector3(0.2 - 0.33 * close + 0.17 * shock, -0.33 * (1.0 - close), 0.06 * settle) * w
	var spread := 1.07 - 1.07 * close + 0.1 * settle
	var reach := -0.55 - 0.58 * close - 0.13 * shock + 0.04 * sin(5.0 * t)
	_arm(arm_l, Vector3(reach, -0.4 * close, spread), w)
	_arm(arm_r, Vector3(reach, 0.4 * close, -spread), w)
	_magnet.rotation.x += (-0.45 * shock + 0.21 * settle) * w
