extends ChampionModel
## Truss, Mage: a small round Halcyon construction drone hovering a hand's
## width off the deck. A dented girder-green sphere hull with one amber lens
## eye, a folding truss frame clamped to its back, two short arms (a welding
## claw on the left, a rivet driver on the right) and thruster ports under
## it. Idle: a slow bob and a lens scan. Walking: it glides with a forward
## tilt and brighter thrusters. Each ability has its own pose in _pose().

const HOVER := 0.75
const AMBER := Color("FFB000")

var _body: Node3D
var _hull: Node3D
var _lens: Node3D
var _lens_mat: StandardMaterial3D
## The amber hazard glow (stripes, plate strips, frame bar); the sculpted mesh uses it too.
var _amber_mat: StandardMaterial3D
var _frame: Node3D
var _claw: Node3D
var _driver: Node3D
var _thrust_mat: StandardMaterial3D
var _plates: Array[Node3D] = []
## Swing pivots for the sculpted mesh: the welding shade hinged over the lens,
## the crane hook on the frame's tip, his crew's tool tags and the beacon's
## turning shield.
var _shade: Node3D
var _hook: Node3D
var _tags: Node3D
var _beacon: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	hip_height = HOVER
	var amber := DarkRelay.glow_mat(AMBER, 1.8)
	_amber_mat = amber
	var shadow := DarkRelay.glow_mat(team_color, 1.0)
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.albedo_color.a = 0.3
	part(torus(0.28, 0.42, 24), shadow, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.05, 1))
	_body = pivot(Vector3(0, HOVER, 0))
	# Motion: a sturdy, dented work drone, slow even thrum and a heavy glide
	# that pitches and waddles on its thrusters; now and then it wobbles like a
	# loose bolt. The driver kicks it back; every spell is a little hop.
	motion_body = _body
	motion_style({
		"breath_rate": 1.9, "breath": 1.0, "sway_rate": 1.0, "sway": 0.8,
		"fidget": "wobble", "fidget_every": 9.5, "fidget_len": 1.8,
		"bounce": 0.5, "hip_roll": 0.2, "swagger": 1.3, "nod": 0.5, "crouch": 0.4, "tilt": 0.5,
		"atk_lean": 0.2, "atk_twist": 0.3, "atk_recoil": 0.6, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.8,
	})
	_hull = pivot(Vector3.ZERO, _body)
	# The sphere hull, with a band of plates that lock outward as Dug In stacks.
	part(sphere(0.42, 18), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.92, 1), _hull)
	part(torus(0.38, 0.45, 24), mat_trim, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.35, 1), _hull)
	for i in 4:
		var plate := pivot(Vector3.ZERO, _hull)
		plate.rotation.y = TAU * (i + 0.5) / 4.0
		part(box(0.24, 0.2, 0.06), mat_trim, Vector3(0, -0.12, 0.4), Vector3(-18, 0, 0), Vector3.ONE, plate)
		part(box(0.18, 0.03, 0.065), amber, Vector3(0, -0.06, 0.41), Vector3(-18, 0, 0), Vector3.ONE, plate)
		_plates.append(plate)
	# Hazard stripes and stencil-number panel on top.
	part(box(0.5, 0.04, 0.1), amber, Vector3(0, 0.36, -0.05), Vector3(0, 0, 0), Vector3.ONE, _hull)
	part(box(0.16, 0.12, 0.02), mat_tint, Vector3(0.22, 0.2, 0.33), Vector3(-25, 30, 0), Vector3.ONE, _hull)
	# The lens: a socket, the amber eye and a glint ring.
	_lens = pivot(Vector3(0, 0.06, 0.36), _hull)
	part(cyl(0.15, 0.17, 0.08, 16), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _lens)
	_lens_mat = DarkRelay.glow_mat(AMBER, 3.0)
	part(sphere(0.1, 12), _lens_mat, Vector3(0, 0, 0.04), Vector3.ZERO, Vector3(1, 1, 0.6), _lens)
	part(torus(0.11, 0.13, 16), mat_team, Vector3(0, 0, 0.05), Vector3(90, 0, 0), Vector3.ONE, _lens)
	# The folding truss frame on its back.
	_frame = pivot(Vector3(0, 0.15, -0.38), _hull)
	for x in [-0.14, 0.14]:
		part(box(0.04, 0.7, 0.04), mat_trim, Vector3(x, 0.3, 0), Vector3.ZERO, Vector3.ONE, _frame)
	for k in 4:
		part(box(0.28, 0.03, 0.03), mat_tint, Vector3(0, 0.05 + k * 0.17, 0), Vector3(0, 0, 32 if k % 2 == 0 else -32), Vector3.ONE, _frame)
	part(box(0.34, 0.06, 0.06), amber, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3.ONE, _frame)
	# Arms: the welding claw (left) and the rivet driver (right).
	_claw = pivot(Vector3(-0.4, -0.05, 0.1), _hull)
	part(cyl(0.04, 0.05, 0.3, 8), mat_trim, Vector3(0, -0.12, 0.08), Vector3(60, 0, 0), Vector3.ONE, _claw)
	part(box(0.04, 0.06, 0.14), mat_hull, Vector3(-0.03, -0.2, 0.26), Vector3(0, 12, 0), Vector3.ONE, _claw)
	part(box(0.04, 0.06, 0.14), mat_hull, Vector3(0.03, -0.2, 0.26), Vector3(0, -12, 0), Vector3.ONE, _claw)
	_driver = pivot(Vector3(0.4, -0.05, 0.1), _hull)
	part(cyl(0.04, 0.05, 0.3, 8), mat_trim, Vector3(0, -0.12, 0.08), Vector3(60, 0, 0), Vector3.ONE, _driver)
	part(cyl(0.06, 0.06, 0.18, 10), mat_hull, Vector3(0, -0.2, 0.26), Vector3(90, 0, 0), Vector3.ONE, _driver)
	part(cyl(0.025, 0.025, 0.08, 6), mat_core, Vector3(0, -0.2, 0.38), Vector3(90, 0, 0), Vector3.ONE, _driver)
	# Thrusters underneath.
	_thrust_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.5), 2.0)
	for i in 3:
		var a := TAU * i / 3.0
		part(cyl(0.06, 0.08, 0.06, 8), _thrust_mat, Vector3(sin(a) * 0.2, -0.38, cos(a) * 0.2), Vector3.ZERO, Vector3.ONE, _hull)
	# Last, so the nodes above keep their numbers.
	_shade = pivot(Vector3(0, 0.15, 0.13), _lens)
	_hook = pivot(Vector3(0, 0.665, -0.17), _frame)
	_tags = pivot(Vector3(-0.485, -0.02, -0.07), _hull)
	_beacon = pivot(Vector3(0.18, 0.36, -0.15), _hull)


func _pose(delta: float) -> void:
	# Idle bob and lens scan; gliding tilts it forward and lights the thrusters.
	_body.position = Vector3(0, HOVER + sin(time * 2.2) * 0.05, 0)
	_hull.rotation = Vector3(move_blend * 0.28, 0, sin(time * 1.4) * 0.04)
	_lens.rotation.y = sin(time * 0.9) * 0.35 * (1.0 - move_blend)
	_thrust_mat.emission_energy_multiplier = 1.6 + move_blend * 2.4 + sin(time * 20.0) * 0.3
	_lens_mat.emission_energy_multiplier = 2.6 + windup_blend * 3.0 + cast_pulse * 3.0
	# The rivet driver kicks back on each attack (an arc bolt).
	_driver.rotation.x = -windup_blend * 0.5 + attack_kick * 0.6
	_claw.rotation = Vector3.ZERO
	_driver.rotation.y = 0.0
	_driver.rotation.z = 0.0
	_frame.rotation = Vector3.ZERO
	_frame.position.y = 0.15
	# Idle flourish (wobble): the folding frame rattles on its clamp and the
	# welding claw snaps twice, checking itself over.
	var fw := flourish()
	if fw > 0.0:
		var ft := flourish_t()
		_frame.rotation.z += 0.1 * sin(TAU * 5.0 * ft) * fw
		_claw.rotation.x -= 0.4 * maxf(0.0, sin(TAU * 2.0 * ft)) * fw
	_lens.rotation.x = 0.0
	_hull.scale = Vector3.ONE
	for p in _plates:
		p.scale = Vector3.ONE
		p.position = Vector3.ZERO
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Arc Turret: the back frame swings out and down behind him like
			# a tripod being planted, the hull pitching forward against it,
			# both arms spread wide to set the legs, as he backs off.
			var plant := ease01(t / 0.16)
			_frame.rotation.x = -1.9 * plant * env
			_hull.rotation.x += 0.4 * plant * env
			_body.position.z = -0.3 * env
			_body.position.y += 0.12 * plant * env
			_claw.rotation.y = 0.8 * plant * env
			_driver.rotation.y = -0.8 * plant * env
			_lens.rotation.x = 0.5 * plant * env
		"W":
			# Blast Wall: bobs up, then slams his hull into the deck, the
			# plates bursting out, both arms hammering the floor and the
			# back frame shooting up straight like the rising wall.
			var slam := ease01((t - 0.06) / 0.1)
			var rise := 1.0 - ease01((t - 0.55) / 0.35)
			var hop := sin(PI * clampf(t / 0.1, 0.0, 1.0)) * (1.0 - slam)
			_body.position.y = lerpf(HOVER, 0.47, slam * rise) + 0.2 * hop
			_hull.scale = Vector3(1.0 + 0.14 * slam * env, 1.0 - 0.14 * slam * env, 1.0 + 0.14 * slam * env)
			_claw.rotation.x = 1.0 * slam * env
			_driver.rotation.x += 1.0 * slam * env
			_frame.position.y = 0.15 + 0.3 * slam * env
			_frame.rotation.x = 0.25 * slam * env
			for k in _plates.size():
				var a := TAU * (k + 0.5) / 4.0
				_plates[k].position = Vector3(sin(a), -0.2, cos(a)) * 0.14 * slam * env
				_plates[k].scale = Vector3.ONE * (1.0 + 0.3 * slam * env)
		"E":
			# Tripwire: banks and turns into the throw, the claw winding back
			# then flinging the puck out sideways, the lens tracking it and
			# the rivet driver tucked out of the way.
			var wind := ease01(t / 0.04)
			var fling := ease01((t - 0.04) / 0.1)
			_hull.rotation.y += lerpf(-0.4 * wind, 0.75, fling) * env
			_hull.rotation.z += 0.35 * fling * env
			_body.position.x = 0.18 * fling * env
			_claw.rotation.x = lerpf(1.0 * wind, -1.5, fling) * env
			_claw.rotation.y = lerpf(0.6 * wind, -0.3, fling) * env
			_driver.rotation.x += 0.9 * env
			_lens.rotation.y = -0.6 * fling * env
		"R":
			# Keystone: rises higher, spins once and beams power down from the
			# lens, plates locking outward and the frame raised like a mast.
			var up := ease01(t / 0.18)
			_body.position.y += 0.6 * up * env
			_hull.rotation.y = TAU * ease01(t / 0.7)
			_lens.rotation.x = 0.9 * up * env
			_lens_mat.emission_energy_multiplier += 4.0 * env
			_frame.position.y = 0.15 + 0.2 * up * env
			_claw.rotation.z = -0.6 * up * env
			_driver.rotation.z = 0.6 * up * env
			for p in _plates:
				p.scale = Vector3.ONE * (1.0 + 0.35 * up * env)


## Death: thrusters cut out, he drops and rolls, and the hull plates pop open.
func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.4)
	_body.position.y = lerpf(HOVER, 0.4, fall)
	_hull.rotation.z = lerpf(0.0, 1.4, ease01((d - 0.3) / 0.6))
	_body.position.x = lerpf(0.0, 0.5, ease01((d - 0.3) / 0.6))
	_thrust_mat.emission_energy_multiplier = lerpf(2.0, 0.0, fall)
	var pop := ease01((d - 0.8) / 0.25)
	for i in _plates.size():
		_plates[i].position = Vector3(sin(TAU * i / 4.0), 0.1, cos(TAU * i / 4.0)) * 0.25 * pop
