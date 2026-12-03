extends ChampionModel
## Accretor, Tank: a debris-collecting hauler who grows the longer a fight
## runs. A squat, heavy frame with a dark gravity core in the chest ringed in
## copper light, oversized scoop hands, plated shins, and a tilted disk of
## captured rubble circling him. The disk fattens with each piece of debris
## shielding him (Accrete stacks) so you can read how much he has soaked.
## Poses: Q pulls both scoops in to the core as the disk collapses inward;
## W hunches and slams the fists together, plates flaring; E tucks into a
## forward roll; R raises the arms wide and crushes them down as the disk
## spins up and contracts. Basic attack: a heavy scoop swing.

var _disk: Node3D
var _tilt: Node3D
var _core_ring: MeshInstance3D
var _core_mat: StandardMaterial3D
var _plates: Array[Node3D] = []
var _rocks: Array[Node3D] = []
var _cast_age := 9.0
var _stacks_shown := 0.0


func _build() -> void:
	ability_anims = {"Q": "pull:r", "W": "guard", "E": "lunge", "R": "power"}
	death_style = "crumple"
	humanoid({"hip": 0.86, "hip_w": 0.2, "leg_w": 0.23, "torso_w": 0.72, "torso_h": 0.62, "torso_d": 0.46, "head_r": 0.0, "arm_w": 0.19, "arm_len": 0.62})
	stride = 0.42
	step_scale = 1.25
	lean = 0.1
	arm_swing = 0.3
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


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	_cast_age = 0.0


func _pose(delta: float) -> void:
	_cast_age += delta
	pose_humanoid()
	var p := cast_pulse
	var spin := 0.9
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
	arm_r.rotation.x -= windup_blend * 1.9 - attack_kick * 0.6
	torso.rotation.y -= windup_blend * 0.25 - attack_kick * 0.35
	for pl in _plates:
		pl.scale = Vector3.ONE
	_tilt.position = Vector3(0, 1.2, 0)
	if p > 0.0:
		match cast_key:
			"Q":
				# Gather: both scoops reach out then haul in to the core; the disk collapses.
				var reach := sin(minf(_cast_age, 0.5) / 0.5 * PI) * p
				arm_l.rotation = Vector3(-1.4 * p, 0, 0.6 * reach)
				arm_r.rotation = Vector3(-1.4 * p, 0, -0.6 * reach)
				g = 1.0 - 0.45 * p
				spin = 0.9 + 6.0 * p
			"W":
				# Dense: hunch, fists together, shoulder plates flare.
				torso.rotation.x += 0.3 * p
				arm_l.rotation = Vector3(-1.2 * p, 0, -0.5 * p)
				arm_r.rotation = Vector3(-1.2 * p, 0, 0.5 * p)
				for pl in _plates:
					pl.scale = Vector3.ONE * (1.0 + 0.35 * p)
				hips.position.y -= 0.08 * p
			"E":
				# Roll: tuck into a ball and tumble forward.
				var t := clampf(_cast_age / 0.45, 0.0, 1.0)
				hips.rotation.x = TAU * ease01(t) * (1.0 if p > 0.4 else 0.0)
				hips.position.y -= 0.35 * sin(t * PI) * minf(p * 2.0, 1.0)
				arm_l.rotation = Vector3(-2.0 * p, 0, 0.2)
				arm_r.rotation = Vector3(-2.0 * p, 0, -0.2)
				leg_l.rotation.x = -1.2 * p
				leg_r.rotation.x = -1.2 * p
			"R":
				# Core Collapse: arms thrown wide, then crushed down; the disk
				# spins up, rises and contracts hard onto him.
				var up := clampf(_cast_age / 0.25, 0.0, 1.0)
				var down := clampf((_cast_age - 0.25) / 0.2, 0.0, 1.0)
				arm_l.rotation = Vector3(-2.4 * up * (1.0 - down) * p - 0.6 * down * p, 0, (1.0 - down) * 1.0 * p)
				arm_r.rotation = Vector3(-2.4 * up * (1.0 - down) * p - 0.6 * down * p, 0, -(1.0 - down) * 1.0 * p)
				torso.rotation.x += 0.35 * down * p
				g = 1.0 + 0.5 * up * (1.0 - down) * p - 0.5 * down * p
				spin = 0.9 + 10.0 * p
				_tilt.position.y = 1.2 + 0.3 * p
	_disk.rotation.y += delta * spin
	_disk.scale = Vector3(g, thick, g)
	for i in _rocks.size():
		_rocks[i].position.y = ((i % 2) * 0.05 - 0.02) + sin(time * 2.0 + i) * 0.03 * thick
	if stunned:
		_tilt.rotation.z = 0.12 + sin(time * 8.0) * 0.1
	else:
		_tilt.rotation.z = 0.12
