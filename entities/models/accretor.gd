extends ChampionModel
## Accretor, Tank: a debris-collecting hauler who grows the longer a fight
## runs. A squat, heavy frame with a dark gravity core in the chest ringed in
## copper light, oversized scoop hands, plated shins, and a tilted disk of
## captured rubble circling him. The disk fattens with each piece of debris
## shielding him (Accrete stacks) so you can read how much he has soaked.
## Basic attack: a heavy scoop swing. Each spell has its own hand-made pose:
##   Q Gather: both scoops reach out wide, then rake in to the core as he
##             leans back on his heels; the disk collapses inward, spinning.
##   W Dense: sinks into a squat with the fists ground together in front of
##            the core, head pulled down, shoulder plates flaring wide.
##   E Roll: tucks into a ball, head down and arms wrapped forward, while the
##           rubble disk swings upright round him and spins like a wheel.
##   R Core Collapse: throws both arms up and wide, then crushes them down
##                    onto the core; the disk spins up and is blasted out
##                    wide as the core blazes.
## Death: the rubble disk drops and its debris scatters across the floor.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.23

var _disk: Node3D
var _tilt: Node3D
var _core_ring: MeshInstance3D
var _core_mat: StandardMaterial3D
var _plates: Array[Node3D] = []
var _rocks: Array[Node3D] = []
var _stacks_shown := 0.0
## Hanging pieces of the sculpted body: a boot swinging by its laces from the
## hopper, a tow chain on his right hip and Kestrel scrap tags on his left.
var _boot: Node3D
var _chain: Node3D
var _tags: Node3D
## How far the last piece of Core Collapse still has him knocked back.
var _kick := 0.0
var _rock := 0.0


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	humanoid({"hip": 0.86, "hip_w": 0.2, "leg_w": 0.23, "torso_w": 0.72, "torso_h": 0.62, "torso_d": 0.46, "head_r": 0.0, "arm_w": 0.19, "arm_len": 0.62})
	stride = 0.42
	step_scale = 1.25
	lean = 0.1
	arm_swing = 0.3
	# Motion: a slow, heavy hauler, breathing deep through the core; he rolls
	# side to side under the disk's weight and rocks heel to toe while he waits.
	# The scoop swing coils and leans into it; every spell lifts him tall.
	motion_style({
		"breath_rate": 1.3, "breath": 1.7, "sway_rate": 0.6, "sway": 1.2,
		"fidget": "rock", "fidget_every": 10.0, "fidget_len": 2.4, "bounce": 0.6,
		"hip_roll": 0.3, "swagger": 0.6, "nod": -0.2, "tilt": 0.6, "atk_lean": 0.7,
		"atk_twist": 0.5, "atk_follow": 2.6, "cast_snap": 1.9, "cast_accent": "rise",
		"cast_amp": 1.2,
	})
	# A low, armored head sunk between the shoulders with a slit visor.
	part(box(0.3, 0.2, 0.28), mat_hull, Vector3(0, -0.02, 0.02), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.22, 0.035, 0.03), mat_core, Vector3(0, 0.0, 0.17), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.34, 0.05, 0.32), mat_trim, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, head)
	# The gravity core: a black sphere set into the chest with a copper ring.
	var void_mat := DarkRelay.hull_mat(Color(0.02, 0.02, 0.03))
	part(sphere(0.2, 14), void_mat, Vector3(0, 0.5, 0.19), Vector3.ZERO, Vector3.ONE, torso)
	_core_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.3), 3.0)
	_core_ring = part(torus(0.2, 0.25, 18), _core_mat, Vector3(0, 0.5, 0.22), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(box(0.74, 0.05, 0.48), mat_team, Vector3(0, 0.24, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder plates that flare out on Dense.
	for s in [-1.0, 1.0]:
		var pl := pivot(Vector3(0.38 * s, 0.74, 0), torso)
		part(box(0.26, 0.09, 0.42), mat_hull, Vector3(0.06 * s, 0, 0), Vector3(0, 0, -18 * s), Vector3.ONE, pl)
		part(box(0.27, 0.025, 0.43), mat_tint, Vector3(0.06 * s, 0.05, 0), Vector3(0, 0, -18 * s), Vector3.ONE, pl)
		_plates.append(pl)
	# Back hopper where captured scrap piles up.
	part(box(0.5, 0.36, 0.2), mat_trim, Vector3(0, 0.5, -0.3), Vector3(-8, 0, 0), Vector3.ONE, torso)
	for i in 4:
		part(box(0.09 + i * 0.01, 0.08, 0.08), DarkRelay.hull_mat(tint.darkened(0.45)), Vector3(-0.16 + i * 0.1, 0.72, -0.31), Vector3(i * 30, i * 50, 0), Vector3.ONE, torso)
	# Scoop hands.
	for h in [hand_l, hand_r]:
		part(box(0.28, 0.24, 0.28), mat_trim, Vector3(0, -0.06, 0.02), Vector3.ZERO, Vector3.ONE, h)
		part(box(0.3, 0.05, 0.3), mat_tint, Vector3(0, -0.19, 0.03), Vector3.ZERO, Vector3.ONE, h)
		for f in 3:
			part(box(0.06, 0.12, 0.06), mat_hull, Vector3(-0.09 + f * 0.09, -0.22, 0.13), Vector3(25, 0, 0), Vector3.ONE, h)
	# Plated shins.
	for leg in [leg_l, leg_r]:
		part(box(0.26, 0.24, 0.08), mat_trim, Vector3(0, -0.6, 0.13), Vector3.ZERO, Vector3.ONE, leg)
	# The rubble disk.
	_tilt = pivot(Vector3(0, 1.2, 0))
	_tilt.rotation = Vector3(0.22, 0, 0.12)
	_disk = pivot(Vector3.ZERO, _tilt)
	part(torus(0.76, 0.81, 32), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1), _disk)
	part(torus(0.93, 0.96, 32), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1), _disk)
	var rock := DarkRelay.hull_mat(tint.darkened(0.45))
	for i in 12:
		var a := TAU * i / 12.0
		var r := 0.8 + (i % 3) * 0.07
		var sz := 0.07 + (i % 4) * 0.03
		var rk := part(box(sz, sz * 0.8, sz * 1.2), rock if i % 3 != 0 else mat_tint, Vector3(sin(a) * r, (i % 2) * 0.05 - 0.02, cos(a) * r), Vector3(i * 31, i * 47, 0), Vector3.ONE, _disk)
		_rocks.append(rk)
	# Hanging pieces, after every older part and pivot.
	_boot = pivot(Vector3(0.235, 0.65, -0.545), torso)
	_chain = pivot(Vector3(-0.325, 0.02, 0.1), hips)
	_tags = pivot(Vector3(0.325, 0.02, 0.08), hips)


func _pose(delta: float) -> void:
	pose_humanoid()
	var p := cast_pulse
	var spin := 0.0
	var g := 1.0
	# Debris shield pieces (Accrete stacks on the champion) thicken the disk.
	var c = get_parent()
	var stacks: float = float(c.get("passive_stacks")) if c != null and c.get("passive_stacks") != null else 0.0
	_stacks_shown = move_toward(_stacks_shown, stacks, delta * 6.0)
	var thick := 1.0 + _stacks_shown * 0.12
	_core_mat.emission_energy_multiplier = 2.4 + 0.6 * sin(time * 2.0) + _stacks_shown * 0.3 + p * 2.0
	# Heavy idle sway; the scoops hang low.
	arm_l.rotation.z += 0.12
	arm_r.rotation.z -= 0.12
	# Basic attack: a big overhead scoop swing with the right arm.
	if time > 0.0 and not dying:
		var hit := ease01(attack_kick * 1.6)
		var draw := windup_blend * (1.0 - ease01(attack_kick * 3.0))
		var follow := sin(PI * attack_kick)
		_arm(arm_r, Vector3(-2.52, 0, -0.73), draw)
		_arm(arm_r, Vector3(-1.52 + 0.75 * follow, 0, 0.22 + 0.24 * follow), hit)
		_arm(arm_l, Vector3(0.46, 0, 0.9), hit)
		torso.rotation.y += 0.49 * hit - 0.44 * draw
		torso.rotation.x += 0.27 * hit - 0.13 * draw
		head.rotation.y -= 0.32 * hit - 0.27 * draw
		hips.position.z += 0.13 * hit - 0.08 * draw
		_hanging_gear()
	for pl in _plates:
		pl.scale = Vector3.ONE
	_tilt.position = Vector3(0, 1.2, 0)
	_tilt.rotation = Vector3(0.22, 0, 0.12 + (sin(time * 8.0) * 0.1 if stunned else 0.0))
	var t := cast_t()
	var w := cast_env()
	match cast_key if p > 0.0 else "":
		"Q":
			# Gather: scoops reach out wide, then rake in to the core.
			var reach := ease01(t / 0.09)
			var rake := ease01((t - 0.09) / 0.11)
			var z := lerpf(1.28, -0.39, rake)
			_arm(arm_l, Vector3(lerpf(-1.35, -1.15, rake), 0.0, z), reach * w)
			_arm(arm_r, Vector3(lerpf(-1.35, -1.15, rake), 0.0, -z), reach * w)
			torso.rotation.x += (0.18 * reach - 0.49 * rake + 0.14 * sin(PI * t)) * w
			hips.position.z -= 0.05 * rake * w
			leg_l.rotation.x -= 0.2 * rake * w
			leg_r.rotation.x += 0.15 * rake * w
			g = 1.0 + (0.2 * reach * (1.0 - rake) - 0.18 * rake) * w
			spin = TAU * ease01(t)
		"W":
			# Dense: a squat, fists ground together, plates flaring.
			var set := ease01(t / 0.16)
			var grind := sin(TAU * t) * set * w
			torso.rotation.y += 0.25 * grind
			_tilt.rotation.z += 0.24 * grind
			hips.position.y -= 0.05 * set * w
			leg_l.rotation = Vector3(leg_l.rotation.x * (1.0 - set * w), 0, 0.32 * set * w)
			leg_r.rotation = Vector3(leg_r.rotation.x * (1.0 - set * w), 0, -0.32 * set * w)
			torso.rotation.x += 0.28 * set * w
			head.rotation.x += 0.3 * set * w
			if time > 0.0:
				# Cup the load at the core, then bed each side into the pauldrons.
				var press := ease01((t - 0.14) / 0.33)
				var pack := ease01((t - 0.21) / 0.34)
				_arm(arm_l, Vector3(-1.45 - 0.79 * press, -0.89 + 0.27 * press, -0.16), set * w)
				_arm(arm_r, Vector3(-1.45 - 0.79 * pack, 0.89 - 0.27 * pack, 0.16), set * w)
				torso.rotation.x -= 0.34 * press * w
				_tilt.position.y += 0.18 * pack * w
			for pl in _plates:
				pl.scale = Vector3.ONE * (1.0 + 0.4 * set * w)
			g = 1.0 - 0.15 * set * w
		"E":
			# Roll: tucked into a ball while the disk wheels upright ahead.
			var tuck := ease01(t / 0.18)
			hips.position.y -= 0.2 * tuck * w
			torso.rotation.x += (0.75 + 0.16 * sin(TAU * t)) * tuck * w
			head.rotation.x += 0.4 * tuck * w
			_arm(arm_l, Vector3(-1.3, 0.0, -0.35), tuck * w)
			_arm(arm_r, Vector3(-1.3, 0.0, 0.35), tuck * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.45, tuck * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.35, tuck * w)
			_tilt.rotation = _tilt.rotation.lerp(Vector3(0.0, 0.0, PI * 0.5), tuck * w)
			_tilt.position = Vector3(0, lerpf(1.2, 1.1, tuck * w), 0.18 * tuck * w)
			spin = TAU * t
			g = 1.0 - 0.1 * tuck * w
		"R":
			# Core Collapse: arms up and wide, crushed down; the disk blasts out.
			var up := ease01(t / 0.08)
			var down := ease01((t - 0.08) / 0.12)
			var shock := sin(PI * clampf((t - 0.2) / 0.54, 0.0, 1.0))
			var x := lerpf(-2.7, -1.0 - 0.27 * shock, down)
			var z := lerpf(1.0, -0.42 + 0.33 * shock, down)
			_arm(arm_l, Vector3(x, 0.0, z), up * w)
			_arm(arm_r, Vector3(x, 0.0, -z), up * w)
			torso.rotation.x += (-0.25 * up * (1.0 - down) + 0.4 * down) * w
			head.rotation.x += (-0.3 * up * (1.0 - down) + 0.25 * down) * w
			hips.position.y -= 0.14 * down * w
			leg_l.rotation.x -= 0.25 * down * w
			leg_r.rotation.x += 0.2 * down * w
			g = 1.0 + (-0.3 * up * (1.0 - down) + (0.63 + 0.16 * shock) * down) * w
			spin = TAU * 2.0 * ease01(t)
			_tilt.rotation.z += 0.35 * shock * w
			_tilt.position.y = 1.2 + 0.25 * up * w
			_core_mat.emission_energy_multiplier += 3.0 * down * w
	# Rocking heel to toe, he lets the rubble disk see-saw on its tilt.
	var f := flourish()
	if f > 0.0:
		_tilt.rotation.x += 0.14 * sin(TAU * 2.0 * flourish_t()) * f
	_disk.rotation.y = time * 0.9 + spin
	if time > 0.0:
		_tilt.rotation.z += 0.1 * cos(gait_phase - 0.6) * stride_scale
		_tilt.rotation.x += 0.22 * attack_kick - 0.12 * windup_blend
		arm_l.rotation.z += 0.29 * f
		arm_r.rotation.z -= 0.29 * f
		var kick := 0.0
		var rock := 0.0
		if not dying and act == "crush" and act_t < 0.3:
			# Each incoming piece knocks the chest back. The disk and
			# hanging weight overshoot as the scoops close again.
			kick = ease01(act_t / 0.055) * (1.0 - ease01((act_t - 0.055) / 0.16))
			rock = sin(PI * ease01((act_t - 0.065) / 0.235))
		# Pieces land close together: the next blow starts from where the last
		# one left him.
		_kick = maxf(kick, _kick - delta * 10.0)
		_rock = maxf(rock, _rock - delta * 14.0)
		if not dying and (_kick > 0.0 or _rock > 0.0):
			kick = _kick
			rock = _rock
			torso.rotation.x += -0.41 * kick + 0.14 * rock
			head.rotation.x += 0.21 * kick
			arm_l.rotation.z += 0.63 * kick
			arm_r.rotation.z -= 0.63 * kick
			_tilt.rotation.x += 0.31 * kick - 0.24 * rock
			_boot.rotation.x -= 0.57 * rock
	_disk.scale = Vector3(g, thick, g)
	for i in _rocks.size():
		var y := ((i % 2) * 0.05 - 0.02) + sin(time * 2.0 + i) * 0.03 * thick
		_rocks[i].position.y = y
		if time > 0.0:
			var angle := TAU * i / 12.0
			var radius := 0.8 + (i % 3) * 0.07
			_rocks[i].position = Vector3(sin(angle) * radius, y, cos(angle) * radius)
			_rocks[i].rotation = Vector3(deg_to_rad(i * 31) + time * 0.68, deg_to_rad(i * 47), sin(time + i) * 0.38)
	if cast_pulse > 0.0:
		_feet_on_floor()


## The boot swings on long laces, the shorter hip fittings settle sooner.
func _hanging_gear() -> void:
	var walk := minf(stride_scale, 1.0)
	var sway := sin(TAU * (1.0 - attack_kick)) * attack_kick
	sway += sin(TAU * cast_t()) * cast_pulse
	var rock := flourish() * sin(TAU * flourish_t())
	_boot.rotation = Vector3(0.54 * sin(gait_phase - 1.1) * walk + 0.78 * sway + 0.35 * rock,
			0.28 * sway, 0.32 * cos(gait_phase - 1.1) * walk)
	_chain.rotation = Vector3(0.41 * sin(gait_phase - 0.78) * walk - 0.51 * sway, 0, -0.22 * rock)
	_tags.rotation = Vector3(-0.27 * sin(gait_phase - 0.45) * walk + 0.35 * sway, 0, 0.21 * sway)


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
	var sink := ease01(d / 0.7)
	var jolt := sin(TAU * d) * (1.0 - d)
	_boot.rotation = Vector3(-0.8 * sink + 0.46 * jolt, 0, 0.26 * jolt)
	_chain.rotation = Vector3(-0.31 * sink, 0, -0.38 * jolt)
	_tags.rotation = Vector3(-0.24 * sink, 0, 0.28 * jolt)
	# The disk drops to the floor and its debris scatters outward.
	# The body as it falls (its tip and sink, without where it stands).
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var fall := ease01(d / 0.45)
	var start := body * Transform3D(Basis.from_euler(Vector3(0.22, 0, 0.12)), Vector3(0, 1.2, 0))
	var rest := Transform3D(Basis.from_euler(Vector3.ZERO), Vector3(0, 0.08, 0))
	_tilt.transform = body.affine_inverse() * start.interpolate_with(rest, fall)
	# Stall the ring and let the wreckage roll independently beyond its rim.
	_disk.rotation.y = lerp_angle((time - d * DEATH_TIME) * 0.9, 0.0, fall)
	_disk.scale = Vector3.ONE
	for i in _rocks.size():
		var flight := clampf((d - 0.28 - 0.035 * (i % 4)) / 0.46, 0.0, 1.0)
		var scatter := 1.0 - (1.0 - flight) * (1.0 - flight)
		var a := TAU * i / 12.0 + 0.14 * sin(i * 3.7) * scatter
		var r := 0.8 + (i % 3) * 0.07 + (0.41 + 0.13 * (i % 4)) * scatter
		var bounce := absf(sin(TAU * flight)) * (1.0 - flight)
		_rocks[i].position = Vector3(sin(a) * r, 0.32 * bounce, cos(a) * r)
		var initial := (time - d * DEATH_TIME) * 0.68
		var tumble := lerp_angle(initial, 3.2, scatter)
		_rocks[i].rotation = Vector3(deg_to_rad(i * 31) + tumble, deg_to_rad(i * 47),
				lerpf(sin(time + i) * 0.38, 1.0, scatter))


## Scoop the orbit up on one side and let it coast over the opposite shoulder.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var haul := ease01((t - 0.13) / 0.36)
	var coast := ease01((t - 0.24) / 0.48)
	var tug := sin(PI * ease01((t - 0.28) / 0.32))
	var brace := (0.53 - 0.1 * haul) * w
	leg_l.rotation.z += brace
	leg_r.rotation.z -= brace
	hips.position.x -= 0.09 * haul * w
	hips.position.y -= minf(_sole_low(leg_l), _sole_low(leg_r)) * w
	torso.rotation += Vector3(0.32 - 0.42 * haul, 0.46 - 0.8 * haul, -0.22 + 0.36 * haul) * w
	head.rotation.y += (0.54 * haul - 0.28 * coast) * w
	_arm(arm_r, Vector3(-0.58 - 1.94 * haul, -0.23, -0.68 - 0.27 * tug), w)
	_arm(arm_l, Vector3(-0.84 + 1.09 * haul, 0.0, 0.43 + 0.61 * haul), w)
	_tilt.rotation.z += (0.18 - 0.86 * coast - 0.21 * tug) * w
	_tilt.position.y += (0.25 * coast + 0.04 * sin(t * 6.0)) * w
	_disk.rotation.y += 2.18 * coast * w
