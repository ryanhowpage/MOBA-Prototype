extends "res://entities/models/ferrite.gd"
## Meteor Golem, a skin for Ferrite: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _boulder_l: Node3D  ## The shoulder boulders, their crystals and team lights.
var _boulder_r: Node3D
var _slabs: Array[Node3D] = []  ## Crater slabs floating behind his shoulders: right, middle, left.
## Pebbles that circle him. They move by position round `torso`; `_orbit` is
## the angle of the first one, `pebble_speed` how fast they go and
## `pebble_reach` how far out (1 is at rest).
var _pebbles: Array[Node3D] = []
var _orbit := 0.0
var pebble_speed := 0.35
var pebble_reach := 1.0

const SLABS: Array[Vector3] = [Vector3(-0.29, 0.8, -0.36), Vector3(0, 0.95, -0.38), Vector3(0.29, 0.8, -0.36)]


func _build() -> void:
	super()
	_boulder_l = pivot(Vector3(0.42, 0.66, -0.02), torso)
	_boulder_r = pivot(Vector3(-0.43, 0.68, -0.03), torso)
	for at in SLABS:
		_slabs.append(pivot(at, torso))
	for i in 8:
		_pebbles.append(pivot(pebble_at(i, 0.0), torso))
	acts_recall = true
	step_scale = 1.16
	foot_lift = 0.155
	motion_style({
		"breath_rate": 1.55, "breath": 1.2, "sway_rate": 0.68, "sway": 0.8,
		"fidget": "settle", "fidget_every": 8.5, "fidget_len": 2.6, "bounce": 0.83,
		"hip_roll": 0.2, "swagger": 0.65, "nod": 0.4, "crouch": 0.2, "tilt": 0.5,
		"atk_lean": 0.8, "atk_twist": 0.3, "atk_recoil": 0.3, "atk_follow": 2.5,
		"cast_snap": 2.0, "cast_accent": "recoil", "cast_amp": 1.4,
	})


## Where pebble `i` is when the ring has turned by `angle`.
func pebble_at(i: int, angle: float) -> Vector3:
	var a := angle + TAU * i / 8.0 + 0.3 * sin(i * 2.1)
	var r := (0.80 + 0.10 * sin(i * 4.7)) * pebble_reach
	return Vector3(sin(a) * r, 0.42 + 0.42 * sin(i * 2.6), cos(a) * r * 0.86)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		# The sculpted mesh was bound with offsets on the satellites.
		for i in 8:
			_pebbles[i].position = pebble_at(i, 0) + Vector3.UP * 0.035 * sin(i * 1.9)
			_pebbles[i].rotation = Vector3(i, i * 2.0, 0)
		for i in 3:
			_slabs[i].position = SLABS[i] + Vector3.UP * 0.022 * sin(i * 1.4)
			_slabs[i].rotation.z = 0.03 * sin(i)
		_boulder_r.position.y = 0.68 + 0.008 * sin(0.8)
		return
	hips.scale = Vector3.ONE
	head.position = Vector3(0, 0.68, 0.04)
	var push := maxf(attack_kick, cast_env() if cast_pulse > 0.0 else 0.0)
	var free := 1.0 - ease01(maxf(windup_blend, push) * 3.0)
	var run := minf(1.0, stride_scale)
	var rock := gait_wave(-0.35)
	var knock := pow(absf(sin(gait_phase - 0.34)), 8.0) * run
	var inhale := sin(time * 1.55)
	var grind := 0.5 + 0.5 * inhale
	var ft := motion.fidget_t(time)
	var grip := minf(1.0, flourish() * 3.0)
	var weigh := sin((ft - 0.3) * TAU * 2.45)
	var toss := smoothstep(0.55, 0.72, ft) * (1.0 - smoothstep(0.72, 0.92, ft))
	_plant(0.22 * free * (1.0 - run))
	hips.position.x += 0.135 * rock * free
	torso.rotation += Vector3(0.14 + 0.12 * run - 0.08 * inhale, 0.12 * grip, -0.23 * rock) * free
	head.rotation += Vector3(-0.13 + 0.25 * grip - 0.54 * toss, -0.82 * grip, 0.18 * grip + 0.13 * rock) * free
	_arm(arm_l, Vector3(-0.21 - 0.47 * gait_wave(-0.6), 0, 0.27 + 0.09 * grind), free)
	_arm(arm_r, Vector3(-0.17 + 0.47 * gait_wave(-0.6), 0, -0.27 - 0.09 * grind), free)
	_arm(arm_r, Vector3(-1.72 - 0.27 * weigh - 0.62 * toss, -0.23, -0.29), grip)
	var heart := pow(maxf(0.0, sin(time * 3.1)), 8.0)
	_crystal(0.44 + 2.25 * heart + 1.2 * push)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var shoulder := _boulder_l if i == 0 else _boulder_r
		var shift := 0.055 * sin(time * 1.55 - i * 0.61) - 0.078 * knock + 0.062 * side * rock
		shoulder.position = Vector3(0.42, 0.66, -0.02) if i == 0 else Vector3(-0.43, 0.68, -0.03)
		shoulder.position += Vector3(side * (0.04 * grind + 0.05 * push), shift, 0)
		shoulder.rotation = Vector3(0.12 * rock, side * 0.21 * grind, side * (shift * 2.4 + 0.18 * push))
	for i in 3:
		var lag := sin(time * 1.55 - i * 0.48)
		_slabs[i].position = SLABS[i] + Vector3(0, 0.068 * lag + 0.12 * push - 0.11 * knock, -0.12 * run)
		_slabs[i].rotation = Vector3(-0.21 * knock, 0, 0.11 * lag - 0.23 * rock)
	# One revolution per flourish period lets the same large stone meet his hand.
	if not dying:
		_orbit = time * TAU / motion.fidget_every
	var palm := arm_r.transform * (hand_r.position + Vector3(0, -0.10, 0.235))
	var hold := smoothstep(0.11, 0.29, ft) * (1.0 - smoothstep(0.68, 0.94, ft)) * grip
	for i in 8:
		var p := pebble_at(i, _orbit + 0.3 * push)
		p.y += 0.077 * sin(time * 2.4 + i * 1.9) - 0.10 * knock
		p.z -= run * (0.32 + 0.12 * sin(i * 2.1))
		if i == 2:
			p = p.lerp(palm, hold)
			p.y += 0.59 * sin(PI * smoothstep(0.68, 0.94, ft)) * grip
		_pebbles[i].position = p
		_pebbles[i].rotation = Vector3(time * 0.7 + i, time * 1.3 + i, 0)


func _crystal(power: float) -> void:
	if sculpted == null:
		return
	for light in sculpted.lights:
		if light.emission.is_equal_approx(Color("FF9AE8")):
			light.emission_energy_multiplier = ArtDirection.CORE_ENERGY * power
			light.albedo_color = light.emission * Color(1, 1, 1, 1).lerp(Color(0.1, 0.06, 0.09), 1.0 - minf(power, 1.0))


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var tuck := smoothstep(0.0, 0.98, t)
	var charge := smoothstep(0.7, 1.9, t)
	var launch := smoothstep(1.0, 0.0, left)
	var stretch := smoothstep(0.99, 0.47, left)
	var curl := tuck * (1.0 - stretch)
	var bob := sin(PI * smoothstep(3.45, 2.06, left)) + 0.66 * sin(PI * smoothstep(2.06, 1.02, left))
	var shake := charge * (1.0 - stretch) * (0.32 + 0.68 * smoothstep(4.1, 1.0, left))
	var quiver := shake * sin(43.0 * t)
	var y := hip_height - 0.45 * curl + 0.24 * bob + 0.72 * launch
	hips.position = hips.position.lerp(Vector3(0.036 * quiver, y + 0.022 * shake * sin(32.0 * t), 0), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, TAU * launch, 0.043 * quiver), w)
	hips.scale = hips.scale.lerp(Vector3(1.0 - 0.32 * stretch, 1.0 + 0.38 * stretch, 1.0 - 0.32 * stretch) * (1.0 - 0.999 * smoothstep(0.31, 0.01, left)), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.48 * curl, 0.06 * quiver, 0), w)
	head.position = head.position.lerp(Vector3(0, 0.68 - 0.18 * curl, 0.04 + 0.08 * curl), w)
	head.rotation = head.rotation.lerp(Vector3(0.89 * curl - 0.74 * stretch, 0, 0), w)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		var shoulder := _boulder_l if i == 0 else _boulder_r
		_arm(arm, Vector3(-0.81 * curl - 2.91 * stretch, -side * 0.47 * curl, -side * 0.35 * curl), w)
		leg.rotation = leg.rotation.lerp(Vector3(0.94 * curl, 0, side * 0.48 * curl), w)
		shoulder.position = shoulder.position.lerp(Vector3(side * (0.43 - 0.10 * stretch), 0.63 - 0.12 * curl, 0.15 * curl), w)
		shoulder.rotation = shoulder.rotation.lerp(Vector3(0, -side * 0.6 * curl, side * 0.36 * curl), w)
	for i in 3:
		_slabs[i].position = _slabs[i].position.lerp(SLABS[i] + Vector3(0, -0.25 * curl, 0.08 * curl), w)
	for i in 8:
		var spin := maxf(0.0, t - (0.21 if i % 2 else 1.06))
		var p := pebble_at(i, _orbit + 0.61 * spin * spin)
		p.y += 0.1 * sin(spin * 6.0 + i) - 0.56 * stretch
		_pebbles[i].position = _pebbles[i].position.lerp(p * (1.0 - 0.56 * stretch), w)
	_crystal(lerpf(0.44 + 2.25 * pow(maxf(0.0, sin(time * 3.1)), 8.0), 1.0 + charge * 3.0 + 1.6 * shake, w))


# Drop in model space so a rock that has landed stays planted while its
# parent continues to fall. Each impact gets a shorter secondary hop.
func _land_rock(node: Node3D, frame: Transform3D, target: Vector3, angles: Vector3, u: float) -> void:
	var fall := clampf(u, 0.0, 1.0)
	var hop := sin(PI * clampf((u - 1.0) / 0.36, 0.0, 1.0))
	var start := frame * node.transform
	var at := start.origin.lerp(target, fall * fall) + Vector3.UP * (0.085 * hop)
	var turn := start.basis.get_rotation_quaternion().slerp(Quaternion.from_euler(angles), fall)
	node.transform = frame.affine_inverse() * Transform3D(Basis(turn.normalized()), at)


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	_jaw.rotation.x = -0.12 - 0.21 * smoothstep(0.18, 0.46, d)
	_tags.rotation = Vector3(-0.43 * smoothstep(0.29, 0.61, d), 0, 0)
	var blink := 1.0 - smoothstep(0.0, 0.09, d) + 2.1 * sin(PI * smoothstep(0.1, 0.22, d))
	_crystal(maxf(0.0, blink))
	var fall := pow(smoothstep(0.34, 0.72, d), 2.0)
	var hop := sin(PI * smoothstep(0.72, 0.86, d))
	hips.position = Vector3(0, lerpf(hip_height, 0.25, fall) + 0.06 * hop, 0.12 * fall)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(-1.41 * fall, 0, 0.07 * hop)
	var frame := hips.transform * torso.transform
	head.rotation = Vector3(0.54 * smoothstep(0.09, 0.24, d), 0, 0)
	_land_rock(head, frame, Vector3(0.06, 0.17, 0.84), Vector3(-0.4, 0.3, -0.66), (d - 0.16) / 0.31)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		var shoulder := _boulder_l if i == 0 else _boulder_r
		arm.rotation = Vector3(-0.12, 0, 0.26 * side)
		leg.rotation = Vector3(-1.35 * fall, 0.53 * side * fall, 0.19 * (1.0 - fall) * side)
		leg.position.y = 0
		_land_rock(shoulder, frame, Vector3(side * 0.74, 0.23, 0.16), Vector3(0.43, side * 0.51, -side * 0.91), (d - 0.24 - 0.046 * i) / 0.31)
	for i in 3:
		_land_rock(_slabs[i], frame, Vector3((i - 1) * 0.46, 0.13, -0.94), Vector3(1.43, i * 0.47, 0), (d - 0.2 - 0.048 * i) / 0.35)
	for i in 8:
		var p := _pebbles[i]
		var start := pebble_at(i, _orbit)
		var landed := Vector3(start.x, 0.052, start.z)
		var roll := 1.0 - pow(1.0 - smoothstep(0.59, 0.985, d), 2.0)
		if i == 2:
			landed = Vector3(0.49 + 0.67 * roll, 0.07, 0.61 + 0.26 * roll)
		p.position = frame.affine_inverse() * (start + Vector3.UP * hip_height)
		_land_rock(p, frame, landed, Vector3(i, i * 0.7, 0), (d - 0.24 - 0.025 * (i % 3)) / 0.29)
		if i == 2:
			p.rotate_object_local(Vector3.BACK, -11.0 * roll)


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	head.position = Vector3(0, 0.68, 0.04)
	_crystal(0.44 + 2.25 * pow(maxf(0.0, sin(time * 3.1)), 8.0))
