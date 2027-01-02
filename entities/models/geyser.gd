extends ChampionModel
## Geyser, Engage (Drifter): a low six-legged crawler from an ice moon. A
## domed shell of pale blue-white frost plates split by glowing cyan cracks,
## three steam vents on its back, a small armored head low at the front with
## two cyan eye slits, and six jointed legs splayed wide like a crab's.
## Idle: the vents breathe slow puffs of steam and the cracks pulse. Walk: a
## quick tripod skitter (three legs plant while the other three step).
## Attack: rears its front legs and stabs them down. Q Crackline slams both
## front legs into the ground; W Steam Mantle opens the vents and wraps the
## shell in a white steam dome; E Blowhole crouches and rides a steam column
## up and down; R Cryovolcano rears up high and stamps, every crack flaring.
## Death: the legs fold under, the cracks go dark and frost seals the shell.

const ICE := Color(0.44, 0.55, 0.66)
const CYAN := Color(0.56, 0.91, 1.0)
const STEAM := Color(0.92, 0.96, 1.0)
const HIP := 0.46
## Portrait framing (tools/champion_portraits): the whole shell, not a head crop.
var portrait_span := 1.95

var _body: Node3D
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
## Leg i belongs to tripod 0 or 1 (front-left, mid-right, back-left step together).
var _tripod: Array[int] = []
var _crack_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _vents: Array[Node3D] = []
var _vent_flaps: Array[Node3D] = []
## Steam puffs: [mesh, material, vent index, phase offset].
var _puffs: Array = []
## White steam dome shown around the shell on Steam Mantle.
var _mantle: MeshInstance3D
var _mantle_mat: StandardMaterial3D
## Steam column under him on Blowhole.
var _jet: MeshInstance3D
var _jet_mat: StandardMaterial3D
## Frost crust that seals the shell on death.
var _frost: MeshInstance3D
var _frost_mat: StandardMaterial3D
## Loose pieces of the sculpted model: his two feelers (on the head), the
## settlers' survey tag on the broken drill bit in his shell, and his tail.
var _feeler_l: Node3D
var _feeler_r: Node3D
var _tag: Node3D
var _tail: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	hip_height = HIP
	stride = 0.5
	step_scale = 1.4
	var plate := DarkRelay.hull_mat(ICE)
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	var under := DarkRelay.hull_mat(Color(0.14, 0.2, 0.27))
	DarkRelay.add_rim(under, team_color, 0.03, 1.6)
	mat_trim = DarkRelay.hull_mat(Color(0.09, 0.12, 0.17))
	_crack_mat = DarkRelay.glow_mat(CYAN, 2.4)
	_eye_mat = DarkRelay.glow_mat(CYAN.lightened(0.3), 3.0)
	_body = pivot(Vector3(0, HIP, 0))
	# A crab from the ice: slow, shallow breaths, the shell yawing and
	# rolling through its skitter and nodding into each step, squatting low
	# now and then to vent. The stab pitches the shell in; spells brace it.
	motion_body = _body
	motion_style({
		"breath_rate": 1.1, "breath": 0.6, "sway_rate": 0.5, "sway": 0.4,
		"fidget": "dip", "fidget_every": 7.0, "fidget_len": 1.9,
		"bounce": 0.4, "hip_roll": 0.6, "swagger": 1.8, "nod": 0.5,
		"atk_lean": 0.9, "atk_follow": 3.2,
		"cast_snap": 2.3, "cast_accent": "brace", "cast_amp": 0.7,
	})
	# Belly: a dark flattened hull the legs hang from, with a team band.
	part(sphere(0.5, 18), under, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 0.36, 1.2), _body)
	part(torus(0.52, 0.57, 28), mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1.0, 0.5, 1.2), _body)
	# The frost dome: pale plates, a ridge down the spine, overlapping scales.
	part(sphere(0.55, 22), plate, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.0, 0.62, 1.18), _body)
	for k in 3:
		var rz := 0.3 - 0.3 * k
		part(box(0.12, 0.05, 0.2), DarkRelay.hull_mat(ICE.lightened(0.12)), _dome_point(Vector2(0, rz)) + Vector3(0, 0.0, 0), Vector3(-rz * 70.0, 0, 0), Vector3.ONE, _body)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var z := 0.36 - 0.36 * k
			part(sphere(0.2, 10), DarkRelay.hull_mat(ICE.darkened(0.08)), Vector3(0.36 * side, 0.2, z), Vector3(0, 0, 30 * side), Vector3(1.0, 0.35, 1.2), _body)
	# Glowing cracks across the dome (segments laid on its surface).
	var cracks := [
		[Vector2(0.0, 0.62), Vector2(0.18, 0.3), Vector2(0.08, 0.0), Vector2(0.3, -0.3), Vector2(0.22, -0.6)],
		[Vector2(-0.05, 0.55), Vector2(-0.28, 0.32), Vector2(-0.2, 0.05), Vector2(-0.42, -0.12)],
		[Vector2(0.18, 0.3), Vector2(0.42, 0.24)],
		[Vector2(-0.2, 0.05), Vector2(-0.02, -0.25), Vector2(-0.16, -0.55)],
	]
	for path in cracks:
		for i in range(path.size() - 1):
			_crack(path[i], path[i + 1])
	# Head: a small armored wedge low at the front with two eye slits and mandibles.
	head = pivot(Vector3(0, 0.02, 0.6), _body)
	part(sphere(0.2, 12), plate, Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 0.6, 0.9), head)
	for side: float in [-1.0, 1.0]:
		part(box(0.07, 0.025, 0.03), _eye_mat, Vector3(0.07 * side, 0.04, 0.17), Vector3(0, 0, -12 * side), Vector3.ONE, head)
		part(prism(0.05, 0.16, 0.05), mat_trim, Vector3(0.08 * side, -0.08, 0.17), Vector3(150, 0, 10 * side), Vector3.ONE, head)
	# Steam vents on the back: short stacks with a glowing throat and a flap.
	var vent_spots := [Vector3(0.0, 0.36, -0.28), Vector3(-0.22, 0.28, -0.12), Vector3(0.22, 0.28, -0.12)]
	for i in vent_spots.size():
		var v := pivot(vent_spots[i], _body)
		v.rotation_degrees = Vector3(-18, 0, -18 * signf(vent_spots[i].x))
		part(cyl(0.07, 0.09, 0.16, 10), mat_trim, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, v)
		part(cyl(0.05, 0.05, 0.02, 10), _crack_mat, Vector3(0, 0.145, 0), Vector3.ZERO, Vector3.ONE, v)
		var flap := pivot(Vector3(0, 0.15, -0.07), v)
		part(box(0.15, 0.02, 0.14), plate, Vector3(0, 0.0, 0.07), Vector3.ZERO, Vector3.ONE, flap)
		_vents.append(v)
		_vent_flaps.append(flap)
		for p in 3:
			var m := glass_mat(STEAM, 0.0, 0.4)
			var puff := part(sphere(0.07, 8), m, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, v)
			_puffs.append([puff, m, i, p / 3.0 + i * 0.21])
	# Six legs, splayed wide: a hip joint (swings fore/aft), a thigh rising out
	# to the knee and a shin angled down to a frosted point.
	var zs := [0.36, 0.0, -0.36]
	for row: int in 3:
		for side: float in [-1.0, 1.0]:
			var leg := pivot(Vector3(0.38 * side, -0.02, zs[row]), _body)
			leg.rotation_degrees.y = -(22.0 - 22.0 * row) * side
			part(box(0.36, 0.08, 0.09), mat_trim, Vector3(0.17 * side, 0.1, 0), Vector3(0, 0, 32 * side), Vector3.ONE, leg)
			part(sphere(0.06, 8), under, Vector3(0.33 * side, 0.2, 0), Vector3.ZERO, Vector3.ONE, leg)
			var shin := pivot(Vector3(0.33 * side, 0.2, 0), leg)
			part(cyl(0.045, 0.03, 0.5, 6), plate, Vector3(0.08 * side, -0.24, 0), Vector3(0, 0, 18 * side), Vector3.ONE, shin)
			part(cyl(0.0, 0.03, 0.14, 6), _crack_mat, Vector3(0.16 * side, -0.52, 0), Vector3(180, 0, -18 * side), Vector3.ONE, shin)
			_legs.append(leg)
			_shins.append(shin)
			# Tripods: front-left, mid-right, back-left step together.
			var left := side < 0.0
			_tripod.append(0 if (row == 1) != left else 1)
	# Steam dome (W), steam column (E) and death frost, hidden until needed.
	_mantle_mat = glass_mat(STEAM, 0.0, 0.8)
	_mantle = part(sphere(0.85, 22), _mantle_mat, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(1.0, 0.7, 1.15), _body)
	_mantle.visible = false
	_jet_mat = glass_mat(STEAM, 0.0, 1.0)
	_jet = part(cyl(0.32, 0.18, 1.0, 14), _jet_mat, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, _body)
	_jet.visible = false
	_frost_mat = glass_mat(Color(0.85, 0.95, 1.0), 0.0, 0.25)
	_frost = part(sphere(0.6, 18), _frost_mat, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.05, 0.7, 1.25), _body)
	_frost.visible = false
	# Pivots for the sculpted model's loose pieces. Keep them last: a node in
	# the middle would renumber the ones after it.
	_feeler_l = pivot(Vector3(0.10, 0.10, 0.10), head)
	_feeler_r = pivot(Vector3(-0.10, 0.10, 0.10), head)
	_tag = pivot(Vector3(-0.575, 0.52, 0.262), _body)
	_tail = pivot(Vector3(0, 0.05, -0.62), _body)


## A glowing crack segment on the dome between two points given in dome
## (x, z) coordinates; y follows the dome's surface.
func _crack(a: Vector2, b: Vector2) -> void:
	var pa := _dome_point(a)
	var pb := _dome_point(b)
	var mid := (pa + pb) * 0.5
	var n := _dome_point(Vector2((a.x + b.x) * 0.5, (a.y + b.y) * 0.5)) - Vector3(0, 0.08, 0)
	var mi := part(box(0.035, 0.03, pa.distance_to(pb) + 0.03), _crack_mat, mid, Vector3.ZERO, Vector3.ONE, _body)
	mi.basis = Basis.looking_at(pb - pa, n.normalized())


func _dome_point(p: Vector2) -> Vector3:
	var rx := 0.55
	var rz := 0.55 * 1.18
	var ry := 0.55 * 0.62
	var k := clampf(1.0 - (p.x * p.x) / (rx * rx) - (p.y * p.y) / (rz * rz), 0.0, 1.0)
	return Vector3(p.x, 0.08 + ry * sqrt(k) + 0.008, p.y)


func on_revive() -> void:
	super.on_revive()
	_frost.visible = false
	_mantle.visible = false
	_jet.visible = false
	_crack_mat.emission_energy_multiplier = 2.4


func _pose(delta: float) -> void:
	var still := idle_weight()
	var run := minf(stride_scale, 1.0)
	var breathe := sin(time * 1.7)
	# Body: rides low, bobs on every step of the skitter, breathes when idle.
	var wave := sin(gait_phase)
	_body.position = Vector3(0, HIP + wave * wave * stride_scale * 0.03 + breathe * 0.012 * still, 0)
	_body.rotation = Vector3(0, 0, gait_wave() * 0.03)
	head.rotation = Vector3(0, sin(time * 0.6) * 0.15 * still, 0)
	_vent_motion(run, still)
	# Tripod gait: each leg swings fore/aft about its hip and lifts on the step.
	# Signs (side = -1 left, +1 right): rotation.y * side > 0 swings the foot
	# back, rotation.z * side > 0 raises the thigh, shin rotation.z * side < 0
	# folds the foot in under the body.
	var swing := wave * walk_stride() * minf(stride_scale, 1.3)
	for i in _legs.size():
		var first := _tripod[i] == 0
		var lp := leg_pose(0.0 if first else PI)
		# Round the tripod's turn without changing its reach at contact.
		lp.x = lerpf(lp.x, swing if first else -swing, 0.45)
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := i / 2
		_legs[i].rotation = Vector3(0, (-deg_to_rad(22.0 - 22.0 * row) + lp.x * 0.9) * side, lp.y * 0.35 * side)
		_shins[i].rotation = Vector3(0, 0, -lp.y * 0.3 * side)
	var crack := 2.0 + 0.5 * sin(time * 2.3) * still
	var vent_flow := 0.35 + 0.3 * still
	var flap_open := 0.15 + 0.15 * still
	# Attack: the front pair rears back on the windup and stabs down on release.
	var rear := ease01(windup_blend) * (1.0 - ease01(attack_kick * 3.0))
	var stab := ease01(attack_kick * 1.35)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_legs[i].rotation.z += (0.81 * rear - 0.14 * stab) * side
		_legs[i].rotation.y -= 0.48 * stab * side
		_shins[i].rotation.z += (0.3 * rear - 0.16 * stab) * side
	_body.rotation.x -= 0.18 * rear - 0.1 * stab
	# The whole shell rocks back on the windup and lunges into the stab.
	if not dying:
		_body.rotation.x -= 0.3 * rear - 0.08 * stab
		_body.position.z += -0.1 * rear + 0.3 * stab
		_body.position.y += 0.05 * rear + 0.05 * stab
	crack += 1.2 * windup_blend
	# Abilities.
	_mantle.visible = false
	_jet.visible = false
	if cast_pulse > 0.0 and not dying:
		var t := cast_t()
		var w := ease01(t / 0.08) * cast_env()
		match cast_key:
			"Q":
				# Crackline: both front legs high, then slammed into the ground.
				var up := ease01(t / 0.085)
				var slam := ease01((t - 0.085) / 0.105)
				for i in 2:
					var side := -1.0 if i == 0 else 1.0
					_legs[i].rotation.z += lerpf(0.88 * up, -0.08, slam) * side * w
					_shins[i].rotation.z += lerpf(0.34 * up, -0.12, slam) * side * w
				_body.rotation.x += lerpf(-0.3 * up, 0.18, slam) * w
				_body.position.z += 0.14 * slam * w
				_body.position.y += 0.045 * sin(PI * slam) * w
				crack += 2.5 * slam * w
			"W":
				# Steam Mantle: vents fly open. The steam itself is GeyserFx's:
				# a plain dome here only looked like a white lens over the shell.
				flap_open = lerpf(flap_open, 0.79, w)
				vent_flow = lerpf(vent_flow, 2.5, w)
				_body.position.y -= 0.05 * w
			"E":
				# Blowhole: crouch, ride the steam column up, legs tucked, drop back.
				# (GeyserFx.jet draws the column.)
				var crouch := 1.0 - ease01(t / 0.12)
				var air := ease01((t - 0.07) / 0.13) * (1.0 - ease01((t - 0.42) / 0.44))
				_body.position.y += -0.12 * crouch * w + 0.55 * air + 0.06 * sin(PI * t) * air
				for i in _legs.size():
					var side := -1.0 if i % 2 == 0 else 1.0
					_legs[i].rotation.z -= 0.35 * air * side
					_shins[i].rotation.z -= 0.8 * air * side
				vent_flow = lerpf(vent_flow, 2.0, air)
			"R":
				# Cryovolcano: rears up high on the back legs, then stamps down.
				var up := ease01(t / 0.095)
				var stamp := ease01((t - 0.095) / 0.105)
				var lift := up * (1.0 - stamp)
				_body.rotation.x -= 0.55 * lift * w
				_body.position.y += 0.22 * lift * w - 0.045 * stamp * w + 0.09 * sin(PI * ease01((t - 0.2) / 0.25))
				for i in 4:
					var side := -1.0 if i % 2 == 0 else 1.0
					_legs[i].rotation.z += (0.84 * lift - 0.08 * stamp) * side * w
				crack += (2.0 * up + 3.5 * stamp) * w
				vent_flow = lerpf(vent_flow, 3.0, w)
				flap_open = lerpf(flap_open, 0.89, w)
	# Dip flourish: as the shell squats, the legs splay up out of its way
	# and the vents gush.
	var squat := ease01(2.0 * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend))
	for i in _legs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		_legs[i].rotation.z += 0.22 * squat * side
	# Limit the combined step, attack and spell lifts, including overlaps.
	for i in 2:
		_legs[i].rotation.z = clampf(_legs[i].rotation.z, -0.92, 0.92)
	if time > 0.0:
		# The survey tag hangs ahead of the right middle knee. Turn it
		# forward as the joint rises, countering the shell's pitch.
		var knee := clampf(-_legs[2].rotation.z, 0.0, 1.0)
		var lag := gait_wave(-0.82)
		var flick := sin(PI * attack_kick)
		var twitch := sin(time * 3.6)
		var pulse := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
		_tag.rotation = Vector3(clampf(-_body.rotation.x - 0.21 - knee * 0.56 + 0.10 * lag
			- 0.26 * flick, -0.95, -0.04), 0.0, -_body.rotation.z + 0.09 * twitch)
		_tail.rotation = Vector3(0.12 * breathe + 0.46 * pulse - 0.29 * flick,
			0.32 * lag + 0.14 * sin(time * 1.7 - 0.7), 0.0)
		var fold := 0.34 * rear - 0.44 * stab + 0.3 * pulse
		_feeler_l.rotation = Vector3(fold + 0.18 * twitch, 0.13 * breathe + 0.2 * lag, 0.0)
		_feeler_r.rotation = Vector3(fold + 0.18 * sin(time * 3.6 - 0.8), -0.15 * breathe + 0.2 * lag, 0.0)
	flap_open += 0.48 * squat
	vent_flow += 1.5 * squat
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	# Vents and their steam puffs.
	for i in _vent_flaps.size():
		_vent_flaps[i].rotation.x = -flap_open + sin(time * 3.0 + i) * 0.05 * still
	for p in _puffs:
		var mi: MeshInstance3D = p[0]
		var m: StandardMaterial3D = p[1]
		var ph := fposmod(time * 0.78 + 0.16 * (vent_flow - 0.65) + float(p[3]), 1.0)
		mi.position = Vector3(sin(ph * 5.0 + float(p[2])) * 0.03, 0.18 + ph * (0.35 + 0.25 * vent_flow), 0)
		mi.scale = Vector3.ONE * (0.6 + 1.8 * ph) * (0.7 + 0.2 * minf(vent_flow, 2.0))
		m.albedo_color.a = 0.0 if dying else (0.45 * sin(PI * ph) * minf(vent_flow, 1.5))
	_crack_mat.emission_energy_multiplier = crack
	_eye_mat.emission_energy_multiplier = 2.4 + 0.3 * crack


## His own whole-body motion. Walking: a crab-like skitter, the shell
## yawing and rolling with each tripod step and dipping twice a stride.
## Idle: pressure builds under the shell (it tilts back and rises), then
## vents with a little drop and shudder, every 2.6 s; between vents he
## turns slowly to watch the ground.
func _vent_motion(run: float, still: float) -> void:
	if dying:
		return
	var ph := gait_phase
	var p := fposmod(time / 2.6, 1.0)
	var build := ease01(p / 0.8)
	var vent := sin(PI * clampf((p - 0.8) / 0.2, 0.0, 1.0))
	var press := build * (1.0 - ease01((p - 0.8) / 0.05))
	var shudder := sin(time * 40.0) * 0.03 * vent
	# On the shell (everything hangs from it), so the model's own root stays
	# free for the death fall.
	var bounce := sin(2.0 * ph)
	_body.rotation += Vector3(
		(-0.15 * press + 0.1 * vent) * still + 0.07 * bounce * run,
		0.3 * sin(time * 0.35) * still + 0.14 * sin(ph) * run,
		shudder * still + 0.08 * cos(ph) * run)
	_body.position += Vector3(
		0.04 * sin(ph) * run,
		(0.08 * press - 0.05 * vent) * still + 0.028 * bounce * bounce * run,
		0.0)


## Death: the legs fold under him, the cracks go dark first, then frost
## creeps over the shell and he freezes where he sank (no tip-over).
func _death_extra(d: float) -> void:
	var fold := ease01(d / 0.5)
	var freeze := ease01((d - 0.35) / 0.5)
	_feeler_l.rotation = _feeler_l.rotation.lerp(Vector3(0.75, -0.36, 0.0), fold)
	_feeler_r.rotation = _feeler_r.rotation.lerp(Vector3(0.75, 0.36, 0.0), fold)
	_tail.rotation *= 1.0 - fold
	_tag.rotation = _tag.rotation.lerp(Vector3(-0.35, 0.0, 0.0), fold)
	_body.position.y = lerpf(_body.position.y, HIP, fold)
	head.rotation *= 1.0 - fold
	for flap in _vent_flaps:
		flap.rotation.x = lerpf(flap.rotation.x, 0.58, freeze)
	# A last burst of steam lifts the shell before it sinks, turning, into
	# the crust.
	var burst := sin(PI * clampf(d / 0.3, 0.0, 1.0))
	rotation = Vector3(0.05 * fold - 0.22 * burst, 0.6 * fold * death_side, 0.04 * fold * death_side + sin(d * 50.0) * 0.05 * burst)
	scale = Vector3.ONE
	position.y = -0.3 * fold + 0.18 * burst
	for i in _legs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		_legs[i].rotation.z = 0.35 * fold * side
		_shins[i].rotation.z = -0.9 * fold * side
	_crack_mat.emission_energy_multiplier = 2.4 * (1.0 - ease01(d / 0.35))
	_eye_mat.emission_energy_multiplier = 3.0 * (1.0 - ease01((d - 0.1) / 0.3))
	_mantle.visible = false
	_jet.visible = false
	_frost.visible = freeze > 0.0
	_frost.scale = Vector3(1.05, 0.7, 1.25) * lerpf(0.7, 1.02, freeze)
	_frost_mat.albedo_color.a = 0.55 * freeze


## Brace on four legs and unfurl the front pair as the vents pop in sequence.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var rise := ease01((t - 0.12) / 0.34)
	var bob := sin(PI * ease01((t - 0.32) / 0.31))
	var pitch := 0.32 * rise + 0.08 * bob + 0.024 * sin(6.0 * t)
	_body.rotation.x = lerpf(_body.rotation.x, 0.1 * (1.0 - rise) - pitch, w)
	_body.position.y = lerpf(_body.position.y, HIP - 0.07 + 0.16 * rise + 0.03 * bob, w)
	head.rotation.x += 0.22 * rise * w
	for i in _legs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var lift := ease01((t - 0.14 - 0.065 * (i % 2)) / 0.31)
		if i < 2:
			_legs[i].rotation.z += (0.16 + 0.74 * lift) * side * w
			_shins[i].rotation.z += (0.74 * lift + 0.21 * bob) * side * w
			_legs[i].rotation.y += 0.42 * lift * side * w
		else:
			var brace := 0.13 - (0.35 if i < 4 else 0.06) * rise
			_legs[i].rotation.z += brace * side * w
	for i in _vent_flaps.size():
		_vent_flaps[i].rotation.x -= 1.05 * ease01((t - 0.24 - i * 0.07) / 0.18) * w
	_feeler_l.rotation.x -= (0.4 * rise + 0.26 * bob) * w
	_feeler_r.rotation.x -= (0.4 * rise + 0.26 * bob) * w
