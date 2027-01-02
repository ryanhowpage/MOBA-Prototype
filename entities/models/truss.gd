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
	acts_entrance = true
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


func _pose(_delta: float) -> void:
	var glide := move_blend
	var bob := sin(time * 2.2)
	_body.position = Vector3(0, HOVER + bob * 0.05, 0)
	_hull.rotation = Vector3(glide * 0.28, 0, sin(time * 1.4) * 0.04)
	_lens.rotation.y = sin(time * 0.9) * 0.35 * (1.0 - glide)
	_thrust_mat.emission_energy_multiplier = 1.6 + glide * 2.4 + sin(time * 20.0) * 0.3
	_lens_mat.emission_energy_multiplier = 2.6 + windup_blend * 3.0 + cast_pulse * 3.0
	_driver.rotation.x = -windup_blend * 0.5 + attack_kick * 0.6
	_claw.rotation = Vector3.ZERO
	_driver.rotation.y = 0.0
	_driver.rotation.z = 0.0
	_frame.rotation = Vector3.ZERO
	_frame.position.y = 0.15
	_lens.rotation.x = 0.0
	_hull.scale = Vector3.ONE
	for p in _plates:
		p.scale = Vector3.ONE
		p.position = Vector3.ZERO
	if time <= 0.0:
		return

	# Scan along the work line. The claw runs two checks during the loose-bolt wobble.
	var check := flourish()
	var cycle := TAU * flourish_t()
	var pinch := pow(maxf(0.0, sin(2.0 * cycle)), 2.0) * check
	var bank := sin(time * 2.7) * glide
	var fire := attack_kick
	var load_arm := windup_blend * (1.0 - fire)
	var kick := fire * fire
	var rebound := sin(TAU * (1.0 - fire)) * fire
	_body.position.x = 0.055 * bank
	_body.position.z = 0.08 * load_arm - 0.19 * kick
	_body.position.y += 0.045 * fire - 0.035 * load_arm
	_hull.rotation.z += 0.13 * bank - 0.16 * load_arm + 0.19 * fire
	_hull.rotation.y += 0.12 * sin(time * 0.9) * (1.0 - glide) - 0.28 * load_arm + 0.32 * kick
	_hull.rotation.x += 0.1 * load_arm - 0.24 * kick
	_lens.rotation.x = 0.09 * bob + 0.26 * pinch - 0.19 * glide
	_lens.rotation.y *= 1.0 - maxf(load_arm, fire)
	_frame.rotation.z = 0.1 * sin(5.0 * cycle) * check - 0.09 * bank
	_frame.rotation.x = -0.15 * glide + 0.19 * rebound
	_claw.rotation.x = 0.41 * glide - 0.8 * pinch + 0.24 * load_arm - 0.38 * fire
	_claw.rotation.y = -0.23 * pinch - 0.25 * fire
	_driver.rotation.x = 0.32 * glide * (1.0 - load_arm) - 0.69 * load_arm - 0.92 * kick + 0.23 * rebound
	_driver.rotation.y = 0.22 * load_arm - 0.22 * kick
	var blink := pow(maxf(0.0, cos(time * 1.73 - 2.7)), 32.0)
	_shade.rotation.x = -0.17 + 0.88 * maxf(blink + (1.0 - blink) * pinch, fire)
	_beacon.rotation.y = time * 3.1
	var t := cast_t()
	var env := cast_env()
	var strike := ease01(t / 0.16) * env
	var shock := sin((t - 0.16) * 15.0) * strike * (1.0 - t)
	var swing := 0.0
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Plant the girder, brace wide, then back away from the turret.
			var plant := ease01(t / 0.17) * env
			_frame.rotation.x -= 1.96 * plant + 0.14 * shock
			_hull.rotation.x += 0.39 * strike
			_body.position.z -= 0.34 * ease01(t / 0.33) * env
			_body.position.y += 0.13 * strike - 0.07 * shock
			_claw.rotation.y -= 0.95 * strike
			_driver.rotation.y += 0.95 * strike
			_lens.rotation.x += 0.44 * plant
			swing = -0.27 * shock
		"W":
			# Lift, hammer down, then let the pistons take the weight.
			var slam := ease01((t - 0.055) / 0.105) * env
			var hop := sin(PI * clampf(t / 0.12, 0.0, 1.0))
			_body.position.y += 0.19 * hop + (0.5 - _body.position.y) * slam + 0.07 * shock
			_hull.scale += Vector3(0.1, -0.12, 0.1) * slam
			_claw.rotation.x += 0.86 * slam - 0.64 * hop
			_driver.rotation.x += 0.86 * slam - 0.64 * hop
			_frame.position.y += 0.29 * slam
			_frame.rotation.x += 0.22 * slam + 0.15 * shock
			_open_plates(slam, 0.14)
			_shade.rotation.x += 0.78 * slam
			swing = 0.33 * shock
		"E":
			# Sling the mine across the nose, tracking its exit with the eye.
			var wind := ease01(t / 0.055) * env
			var fling := ease01((t - 0.045) / 0.115) * env
			_hull.rotation.y += -0.4 * wind + 1.23 * fling + 0.21 * shock
			_hull.rotation.z += 0.38 * fling
			_body.position.x += 0.23 * fling + 0.06 * shock
			_claw.rotation.x += 0.82 * wind - 2.24 * fling
			_claw.rotation.y += -0.91 * wind + 1.22 * fling
			_driver.rotation.x += 0.83 * wind
			_lens.rotation.y -= 0.58 * fling
			swing = -0.31 * shock
		"R":
			# Raise the mast and flare all four plates before the full revolution.
			_body.position.y += 0.64 * strike + 0.08 * shock
			_hull.rotation.y += TAU * ease01(t / 0.78)
			_lens.rotation.x += 0.93 * strike
			_lens_mat.emission_energy_multiplier += 4.0 * strike
			_frame.position.y += 0.26 * strike
			_claw.rotation.z -= 1.14 * strike
			_driver.rotation.z += 1.14 * strike
			_open_plates(strike, 0.19)
			_beacon.rotation.y += TAU * 2.0 * ease01(t)
			swing = 0.25 * shock
	_hook.rotation.x = -_frame.rotation.x - _hull.rotation.x + 0.09 * sin(time * 2.2 - 0.7) + swing
	_hook.rotation.z = -_hull.rotation.z - _frame.rotation.z + 0.16 * rebound
	_tags.rotation.z = -_hull.rotation.z + 0.16 * sin(time * 2.7 - 0.8) + 0.22 * rebound - swing
	_tags.rotation.x = -_hull.rotation.x - 0.3 * glide + swing


func _open_plates(amount: float, reach: float) -> void:
	for i in _plates.size():
		var a := TAU * (i + 0.5) / 4.0
		_plates[i].position = Vector3(sin(a), -0.12, cos(a)) * reach * amount
		_plates[i].scale = Vector3.ONE * (1.0 + 0.24 * amount)


func _death_extra(d: float) -> void:
	# Keep the floor disc level as the thrusters cut out.
	position.y = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var drop := ease01(d / 0.32)
	var bounce := sin(PI * clampf((d - 0.32) / 0.23, 0.0, 1.0))
	var roll := ease01((d - 0.32) / 0.43)
	var ring := sin(TAU * 2.0 * roll) * (1.0 - roll)
	_body.position = Vector3(-0.46 * roll, lerpf(HOVER, 0.44, drop) + 0.12 * bounce + 0.065 * roll, 0)
	_hull.rotation = Vector3(0, 0, 1.28 * roll + 0.15 * ring)
	_frame.rotation = Vector3(-0.51 * drop, 0, 0.16 * ring)
	_claw.rotation = Vector3(0.68 * drop, 0, 0)
	_driver.rotation = Vector3(0.84 * roll, 0, 0)
	_lens.rotation = Vector3(0.48 * drop, 0, 0)
	_shade.rotation.x = 0.94 * ease01((d - 0.47) / 0.29)
	_hook.rotation = Vector3(0.5 * drop + 0.28 * ring, 0, -1.18 * roll)
	_tags.rotation = Vector3(0, 0, -1.25 * roll + 0.37 * ring)
	var phase := lerp_angle((time - d * DEATH_TIME) * 3.1, 0.0, ease01(d / 0.73))
	_beacon.rotation.y = phase + 1.14 * (1.0 - pow(1.0 - minf(d / 0.46, 1.0), 2.0))
	_thrust_mat.emission_energy_multiplier = 1.6 * (1.0 - drop)
	if skin_id == "truss_master_builder" or skin_id == "truss_toy_blocks":
		_open_plates(ease01((d - 0.31) / 0.14), 0.1)
		return
	# The impact shears the band apart and folds the gantry behind the shell.
	var split := ease01((d - 0.31) / 0.24)
	_open_plates(split, 0.48)
	_body.position = Vector3(-0.14 * roll, lerpf(_body.position.y, 0.296, roll), 0)
	_hull.rotation = Vector3(0.08 * roll, 0.31 * roll, 0.09 * ring)
	_hull.scale.y = 1.0 - 0.48 * roll
	_frame.rotation.x = -1.94 * roll
	_claw.rotation = Vector3(-0.22 * roll, -0.93 * split, -0.47 * split)
	_driver.rotation = Vector3(-0.19 * roll, 0.98 * split, 0.54 * split)
	_fade_glow(1.0 - ease01(d / 0.44))


## Level off, swing the gantry to one side and raise the welding claw on the other.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var lift := ease01((t - 0.12) / 0.29)
	var lock := ease01((t - 0.21) / 0.31)
	var check := sin(PI * ease01((t - 0.34) / 0.28))
	var bob := 0.036 * sin(t * 6.0)
	_body.position.y += (-0.14 + 0.26 * lift + bob) * w
	_hull.rotation.x += (0.32 - 0.42 * lift) * w
	_hull.rotation.z += (0.24 * lift + bob) * w
	_frame.rotation.z -= (1.08 * lock + 0.12 * check) * w
	_frame.position.y += 0.14 * lift * w
	_claw.rotation += Vector3(-1.62 * lift, -0.86 * lift, -0.35 * check) * w
	_driver.rotation.y += 0.87 * lock * w
	_lens.rotation.y = lerpf(_lens.rotation.y, 0.58 * lift - 0.72 * lock, w)
	_shade.rotation.x += 0.51 * check * w
	_hook.rotation.z += (0.84 * lock - 0.31 * check - bob) * w
	_tags.rotation.z -= (0.24 * lift + 0.32 * check) * w
	_beacon.rotation.y += TAU * fposmod(lock, 1.0) * w
