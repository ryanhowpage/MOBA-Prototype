extends ChampionModel
## Perihelion, Fighter: a Kestrel sun-grazer pilot. Scorched heat-shield
## shoulders and back plates, heavy gauntlets that glow white-hot, a cracked
## visor and a broken flare halo behind the head. Everything burns brighter
## the closer she is to a fight: wind-ups, casts, Heat Flare (the halo spins
## up and the back plates vent) and Orbit Lock (the halo locks into a ring).
## She walks with a long, forward-leaning boxer's stride. Each spell has its
## own hand-made pose:
##   Q Swing In: a looping hook, skipping in sideways with the torso wound
##               right and the right gauntlet coming round flat at shoulder
##               height from her side to the front.
##   W Heat Flare: bows deep with both arms flung down and back so the back
##                 plates face the sky and vent as they fan open and the
##                 halo flares.
##   E Aphelion: springs back out, chest leaning away, both legs swinging
##               forward and the arms shoving down in front as the hips lift.
##   R Orbit Lock: shoots the left hand out to latch on, then pivots a full
##                 turn on the spot around it, leaning out with the right
##                 fist cocked, the halo swelling into a ring.
## Death: the halo slides down behind her head and the back plates fold shut.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.17

var _hot: StandardMaterial3D
var _vent: StandardMaterial3D
var _halo: Node3D
var _flare_spin := 0.0
var _plates: Array[Node3D] = []
## The gold foil heat blanket at her hips hangs from these: turn them to swing
## it. The two front panels ride on the thighs, the back one on the hips.
var _foil_l: Node3D
var _foil_r: Node3D
var _foil_b: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	kneel_pitch = 0.7  # the robe tears in a deeper slump
	humanoid({"hip": 0.96, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.54, "torso_h": 0.56, "torso_d": 0.32, "head_r": 0.15, "arm_w": 0.14})
	# A long, driving stride, leaning in like a boxer closing distance.
	stride = 0.5
	foot_lift = 0.09
	arm_swing = 0.5
	lean = 0.24
	# Motion: a fighter's quick breath, light on her feet, bouncing like a
	# boxer between rounds while the gauntlets pulse hotter. A long, driving
	# stride with the shoulders rolling; hooks whip through and every spell
	# snaps her head and shoulders in.
	motion_style({
		"breath_rate": 3.0, "breath": 1.1, "sway_rate": 1.8, "sway": 1.3,
		"fidget": "bounce", "fidget_every": 5.0, "fidget_len": 1.4, "bounce": 0.4,
		"hip_roll": 0.3, "swagger": 1.6, "nod": 0.2, "crouch": 0.3, "tilt": 0.1,
		"atk_lean": 0.4, "atk_twist": 0.0, "atk_follow": 3.8, "cast_snap": 3.4,
		"cast_accent": "snap", "cast_amp": 1.2,
	})
	_hot = DarkRelay.glow_mat(tint, 2.0)
	_vent = DarkRelay.glow_mat(tint.lerp(Color("FFF0C8"), 0.5), 1.2)
	# Cracked visor across the face.
	part(box(0.26, 0.06, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.02, 0.1, 0.055), mat_trim, Vector3(0.05, 0.03, 0.135), Vector3(0, 0, 30), Vector3.ONE, head)
	# The broken flare halo: nine prongs with a gap at the bottom.
	_halo = pivot(Vector3(0, 0.05, -0.16), head)
	for i in 9:
		var a := -PI * 0.75 + i * PI * 1.5 / 8.0
		part(prism(0.07, 0.16 + (i % 2) * 0.12, 0.02), _hot, Vector3(sin(a) * 0.3, cos(a) * 0.3, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _halo)
	# Heat-shield shoulders with team rims.
	for s in [-1.0, 1.0]:
		part(sphere(0.22, 10), mat_trim, Vector3(0.36 * s, 0.7, 0), Vector3.ZERO, Vector3(1, 0.7, 1), torso)
		part(torus(0.17, 0.22, 12), mat_team, Vector3(0.36 * s, 0.66, 0), Vector3.ZERO, Vector3(1, 0.5, 1), torso)
	# Three scorched back plates that fan open and vent heat.
	for i in 3:
		var pl := pivot(Vector3((i - 1) * 0.17, 0.62, -0.17), torso)
		part(box(0.14, 0.42, 0.03), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, pl)
		part(box(0.1, 0.32, 0.01), _vent, Vector3(0, -0.2, -0.02), Vector3.ZERO, Vector3.ONE, pl)
		pl.rotation.z = (i - 1) * 0.12
		_plates.append(pl)
	# White-hot gauntlets.
	for h in [hand_l, hand_r]:
		part(box(0.22, 0.26, 0.22), mat_trim, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)
		part(box(0.24, 0.08, 0.24), _hot, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, h)
	part(box(0.3, 0.3, 0.02), _hot, Vector3(0, 0.46, 0.165), Vector3(0, 0, 45), Vector3(0.6, 0.6, 1), torso)
	_foil_l = pivot(Vector3(-0.03, 0.1, 0.14), leg_l)
	_foil_r = pivot(Vector3(0.03, 0.1, 0.14), leg_r)
	_foil_b = pivot(Vector3(0, 0.1, -0.14), hips)


# Online the construct owns the visual lifetime, including early removal.
var orbit_lock_visual: Construct


## Touch the hot gauntlets together, then throw the heat shields wide.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var open := smoothstep(0.2, 0.46, t)
	var vent := smoothstep(0.27, 0.59, t)
	var flare := open - smoothstep(0.41, 0.68, t)
	var breath := 0.04 * sin(5.2 * (t - 0.46))
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.22, 0, 0.52), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.26, 0, -0.48), w)
	hips.position.y -= minf(_sole_low(leg_l), _sole_low(leg_r)) * w
	torso.rotation += Vector3(0.25 - 0.44 * open + breath, -0.23 * open, 0.0) * w
	head.rotation += Vector3(0.19 - 0.24 * open, 0.23 * vent, 0.0) * w
	var spread := -0.48 + 1.75 * open + 0.14 * flare
	_arm(arm_l, Vector3(-1.41 - 0.93 * open, 0, spread), w)
	_arm(arm_r, Vector3(-1.41 - 0.93 * open, 0, -spread), w)
	_halo.rotation.z += (2.2 * vent + 0.28 * flare) * w
	for i in _plates.size():
		_plates[i].rotation.z += (i - 1) * 0.77 * vent * w
		_plates[i].rotation.x += (0.49 * vent + 0.29 * flare) * w
	_foil_b.rotation.x += 0.55 * (open - vent) * w


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var flaring: bool = c != null and c.get("flare_time") != null and c.flare_time > 0.0
	var locked: bool = c != null and c.get("lock_time") != null and c.lock_time > 0.0
	if is_instance_valid(orbit_lock_visual):
		locked = not orbit_lock_visual.is_queued_for_deletion() and orbit_lock_visual._target_ok()
	var heat := windup_blend * 3.0 + cast_pulse * 4.0 + (2.5 if flaring else 0.0) + (1.5 if locked else 0.0)
	_hot.emission_energy_multiplier = 2.0 + heat + sin(time * 5.0) * 0.3
	# The gauntlets flare on each bounce of her idle flourish.
	_hot.emission_energy_multiplier += 1.5 * absf(sin(TAU * 3.0 * flourish_t())) * flourish()
	_vent.emission_energy_multiplier = 1.2 + (3.0 if flaring else 0.0) + sin(time * 9.0) * (0.6 if flaring else 0.1)
	# The halo spins while she burns and locks into a full ring on Orbit Lock.
	if flaring:
		# Puppets receive an active bit, not a countdown.
		_flare_spin = fposmod(_flare_spin + TAU * delta, TAU)
	_halo.rotation.z = time * 0.4 + _flare_spin
	_halo.scale = Vector3.ONE * (1.0 + cast_pulse * 0.4 + (0.25 if locked else 0.0))
	_halo.position = Vector3(0, 0.05, -0.16)
	for i in _plates.size():
		_plates[i].rotation.x = (0.5 if flaring else 0.05) + attack_kick * 0.1
		_plates[i].rotation.z = (i - 1) * (0.35 if flaring else 0.12)
	# Basic attack: a right gauntlet haymaker, the left guarding the face.
	arm_l.rotation.x -= 0.25
	if time > 0.0 and not dying:
		_boxer()
		_blanket()
	var t := cast_t()
	var w := cast_env()
	var settle := ease01((t - 0.2) / 0.5)
	var arc := sin(PI * settle)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Swing In: a looping hook. She skips in sideways, torso wound right,
			# and the right gauntlet comes round flat at shoulder height in a wide
			# arc from her side to the front; the back plates flare with the swing.
			var go := ease01(t / 0.06)
			var hook := ease01((t - 0.04) / 0.12)
			torso.rotation.y += lerpf(-0.75, 0.68, hook) * go * w
			torso.rotation.z -= (0.19 + 0.12 * arc) * go * w
			_arm(arm_r, Vector3(-1.69 + 0.42 * settle, 0.0, lerpf(-1.45, -0.25, hook) + 0.59 * arc), go * w)
			_arm(arm_l, Vector3(-1.19 + 1.6 * hook, 0.0, 0.72), go * w)
			head.rotation.y -= 0.3 * hook * go * w
			hips.position.x += (0.11 - 0.17 * hook) * go * w
			hips.position.y -= 0.055 * go * w
			leg_l.rotation.z = 0.22 * go * w
			leg_r.rotation.z = -0.12 * go * w
			for i in _plates.size():
				_plates[i].rotation.z += (i - 1) * (0.54 + 0.18 * arc) * hook * w
		"W":
			# Heat Flare: she bows deep, arms flung straight down and back with
			# the fists open, so the back plates face the sky and vent; the halo
			# swells as the heat goes out.
			var bow := ease01(t / 0.08)
			var vent := ease01((t - 0.06) / 0.12)
			torso.rotation.x += (0.79 - 0.27 * settle) * bow * w
			head.rotation.x -= 0.25 * bow * w
			hips.position.z -= 0.08 * bow * w
			_arm(arm_l, Vector3(0.62 - 0.4 * settle, 0.0, 0.99 + 0.33 * arc), bow * w)
			_arm(arm_r, Vector3(0.62 - 0.4 * settle, 0.0, -0.99 - 0.33 * arc), bow * w)
			leg_l.rotation.x += 0.12 * bow * w
			leg_r.rotation.x += 0.12 * bow * w
			for i in _plates.size():
				_plates[i].rotation.x += (0.82 - 0.25 * settle) * vent * w
				_plates[i].rotation.z += (i - 1) * (0.62 + 0.18 * arc) * vent * w
			_halo.scale *= 1.0 + (0.32 - 0.22 * settle) * vent * w
			_hot.emission_energy_multiplier += 3.0 * vent * w
		"E":
			# Aphelion: springs back out, legs swinging forward, arms shoving down.
			var push := ease01(t / 0.16)
			var hop := sin(PI * clampf(t / 0.6, 0.0, 1.0))
			torso.rotation.x -= (0.51 - 0.39 * settle) * push * w
			head.rotation.x += 0.25 * push * w
			_arm(arm_l, Vector3(-1.02 + 0.93 * settle, 0.0, 0.69 + 0.5 * arc), push * w)
			_arm(arm_r, Vector3(-1.02 + 0.93 * settle, 0.0, -0.69 - 0.5 * arc), push * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.81 + 0.74 * settle, push * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.25 + 0.42 * settle, push * w)
			hips.position.y += 0.21 * hop * w
			hips.position.z -= (0.14 - 0.1 * settle) * push * w
			for pl in _plates:
				pl.rotation.x += 0.15 * push * w
		"R":
			# Orbit Lock: the left hand latches on, then a full turn round it.
			var latch := ease01(t / 0.09)
			var turn := ease01((t - 0.12) / 0.45)
			_arm(arm_l, Vector3(-1.55, 0.0, 0.15), latch * w)
			_arm(arm_r, Vector3(-2.12 + 1.6 * arc, 0.0, -0.73 - 0.69 * arc), latch * w)
			# (Done before the pose fades, so the turn never unwinds.)
			hips.rotation.y += TAU * turn
			torso.rotation.z -= (0.28 + 0.23 * arc) * latch * w
			torso.rotation.x += 0.12 * latch * w
			hips.position.y -= 0.08 * latch * w
			leg_l.rotation.z = 0.12 * latch * w
			leg_r.rotation.z = -0.12 * latch * w
			_halo.scale *= 1.0 + (0.45 + 0.2 * arc) * latch * w
			_halo.rotation.z += TAU * ease01(t / 0.78)
	if cast_pulse > 0.0:
		_feet_on_floor()


func _blanket() -> void:
	# Each front flap already rides a thigh. Only lift it clear of the leg.
	var pace := minf(stride_scale, 1.0)
	var sway := sin(gait_phase - 0.75) * pace
	var flutter := (0.025 + 0.018 * sin(time * 3.0 - 0.7)) * ease01(time / 0.28)
	var t := cast_t()
	var trail := sin(PI * ease01((t - 0.05) / 0.84)) if cast_pulse > 0.0 else 0.0
	var turn := trail if cast_key == "R" or cast_key == "Q" else 0.0
	var lift := flutter + pace * 0.12 + trail * 0.18 + 0.07 * sin(PI * attack_kick)
	_foil_l.rotation = Vector3(-lift - 0.1 * sway, 0, 0.38 * turn + 0.05 * pace)
	_foil_r.rotation = Vector3(-lift + 0.1 * sway, 0, -0.18 * turn - 0.05 * pace)
	_foil_b.rotation = Vector3(2.0 * flutter + 0.26 * pace + 0.12 * sway * sway + 0.48 * trail, -0.32 * turn, 0.2 * sway - 0.46 * turn)


func _boxer() -> void:
	var breath := sin(time * 3.0)
	var guard := ease01(time / 0.28)
	var beat := sin(TAU * 3.0 * flourish_t())
	var bounce := flourish() * beat * beat
	var pace := minf(stride_scale, 1.0)
	arm_l.rotation.x -= guard * (0.61 + 0.09 * breath + 0.55 * bounce - 0.2 * pace)
	arm_r.rotation.x -= guard * (0.58 - 0.08 * breath + 0.85 * bounce - 0.18 * pace)
	torso.rotation.y -= guard * (0.17 + 0.1 * breath) * (1.0 - pace)
	head.rotation.y -= torso.rotation.y * 0.65
	torso.rotation.z -= 0.07 * pace * cos(gait_phase)
	# Draw the glove wide of the ribs, then drive across the centre line.
	var hit := ease01(attack_kick / 0.78)
	var coil := ease01(windup_blend) * (1.0 - ease01(attack_kick / 0.25))
	var cross := sin(PI * attack_kick)
	var twist := -0.49 * coil + 0.51 * hit + 0.27 * cross
	torso.rotation.y += twist
	head.rotation.y -= twist * 0.72
	torso.rotation.x += 0.18 * hit + 0.09 * cross
	_arm(arm_r, Vector3(-0.45, 0, -1.12), coil)
	_arm(arm_r, Vector3(-1.83, 0, -0.3 + 0.55 * cross), hit)
	_arm(arm_l, Vector3(-1.32, 0, -0.16), coil)
	_arm(arm_l, Vector3(0.45, 0, 0.45), hit)
	hips.position.z += 0.07 * hit - 0.04 * coil


## Keeps the soles on the floor when a cast pose sinks the hips: a leg that
## would push its foot through the floor swings out until it fits.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	# The sole's four corners (from ChampionModel.humanoid: toe 1.25, heel
	# 0.55 and half width 0.525 leg widths) must stay above the floor; if
	# one would dip below, the leg swings further the way it already leans
	# (a straight pair splits: left forward, right back) until the whole
	# sole clears, so the legs' average pitch, which tilts robes, stays even.
	var side := signf(leg.rotation.x)
	if side == 0.0:
		side = 1.0 if leg == leg_l else -1.0
	for i in 40:
		if _sole_low(leg) >= 0.0:
			return
		leg.rotation.x += 0.03 * side


## The lowest point of a leg's sole, in the model's frame.
func _sole_low(leg: Node3D) -> float:
	var b := hips.basis * Basis.from_euler(leg.rotation)
	var base := hips.position.y + (hips.basis * leg.position).y
	var low := INF
	for c in 4:
		var x := LEG_W * 0.525 * (1.0 if c % 2 == 0 else -1.0)
		var z := LEG_W * (1.25 if c < 2 else -0.55)
		low = minf(low, base + (b * Vector3(x, -hip_height, z)).y)
	return low


func _death_extra(d: float) -> void:
	# The halo slides down behind her head and the plates fold shut.
	var sag := ease01((d - 0.12) / 0.54)
	var fold := sin(PI * ease01(d / 0.48))
	_foil_l.rotation = Vector3(-0.09 * fold, 0, 0.06 * fold)
	_foil_r.rotation = Vector3(-0.09 * fold, 0, -0.06 * fold)
	_foil_b.rotation = Vector3(0.45 * fold + 0.08 * sag, 0, 0)
	_halo.rotation.z = lerp_angle((time - d * DEATH_TIME) * 0.4, 0.0, sag) if sag < 1.0 else 0.0
	_halo.position = Vector3(0, 0.05 - 0.32 * sag, -0.16 - 0.04 * sag)
	_halo.scale = Vector3.ONE * (1.0 - 0.3 * sag)
	for i in _plates.size():
		_plates[i].rotation = Vector3(0.05 + 0.32 * fold, 0, (i - 1) * (0.12 + 0.27 * fold) * (1.0 - sag))
