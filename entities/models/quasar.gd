extends ChampionModel
## Quasar, Mage: a Drifter beam artillerist wired to a salvaged galactic core.
## A hooded, robed figure with a white-hot core set in her chest, two tilted
## accretion rings turning against each other behind her shoulders, and a
## narrow jet lance standing above and below them. Emitter gauntlets glow on
## both hands. The core burns brighter with each Feed charge (passive_stacks)
## and flares white when full. While she channels her ultimate
## (beam_channel_left) she plants her feet, locks both gauntlets forward, the
## jets stretch long and the rings spin hard. Each spell has its own move
## (ability_anims): a thrust for Pulse, a summoning sweep for Lensing, a
## vanish for Recoil and a power-up for Quasar.

var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _rings: Array[Node3D] = []
var _jets: Node3D
var _jet_mat: StandardMaterial3D
var _gaunt_mats: Array[StandardMaterial3D] = []
var _robe: Node3D
var _spin := 0.0


func _build() -> void:
	ability_anims = {"Q": "thrust:r", "W": "summon", "E": "vanish", "R": "power"}
	death_style = "kneel"
	humanoid({"hip": 0.98, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.56, "torso_d": 0.26, "head_r": 0.0, "arm_w": 0.1})
	stride = 0.42
	arm_swing = 0.2
	# Robe to the floor (sways a little behind the walk).
	_robe = pivot(Vector3(0, 0.05, 0), hips)
	robe = _robe
	part(cyl(0.21, 0.36, 0.9, 14), mat_hull, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, _robe)
	part(cyl(0.365, 0.37, 0.04, 14), mat_team, Vector3(0, -0.86, 0), Vector3.ZERO, Vector3.ONE, _robe)
	part(box(0.06, 0.8, 0.02), mat_tint, Vector3(0, -0.42, 0.27), Vector3(-10, 0, 0), Vector3.ONE, _robe)
	# Hood with a faceplate slit.
	head = pivot(Vector3(0, 0.83, 0.0), torso)
	part(sphere(0.17, 12), mat_hull, Vector3(0, 0.02, -0.02), Vector3.ZERO, Vector3(1, 1.1, 1.15), head)
	part(sphere(0.13, 10), mat_trim, Vector3(0, 0.0, 0.05), Vector3.ZERO, Vector3(1, 1, 0.7), head)
	part(box(0.16, 0.025, 0.04), mat_core, Vector3(0, 0.01, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# Mantle over the shoulders.
	part(cyl(0.18, 0.3, 0.16, 12), mat_trim, Vector3(0, 0.64, 0), Vector3.ZERO, Vector3(1, 1, 0.8), torso)
	# Chest core in a ring housing.
	_core_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.55), 4.0)
	_core = part(sphere(0.11, 14), _core_mat, Vector3(0, 0.46, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(torus(0.12, 0.16, 18), mat_team, Vector3(0, 0.46, 0.14), Vector3(90, 0, 0), Vector3.ONE, torso)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		part(box(0.03, 0.08, 0.03), mat_trim, Vector3(sin(a) * 0.17, 0.46 + cos(a) * 0.17, 0.13), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, torso)
	# Two accretion rings, tilted against each other, behind the shoulders.
	for k in 2:
		var r := pivot(Vector3(0, 0.62, -0.22), torso)
		r.rotation = Vector3(deg_to_rad(80 + k * 20), 0, deg_to_rad(-12 + k * 24))
		part(torus(0.42 + k * 0.12, 0.47 + k * 0.12, 32), mat_tint if k == 0 else mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.25, 1), r)
		for j in 3:
			var a := TAU * j / 3.0 + k
			part(sphere(0.035, 6), mat_core, Vector3(sin(a) * (0.445 + k * 0.12), 0, cos(a) * (0.445 + k * 0.12)), Vector3.ZERO, Vector3.ONE, r)
		_rings.append(r)
	# The jet lance through the rings.
	_jets = pivot(Vector3(0, 0.62, -0.22), torso)
	_jet_mat = glass_mat(tint.lerp(Color.WHITE, 0.4), 0.7, 3.0)
	part(cyl(0.0, 0.05, 0.9, 6), _jet_mat, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, _jets)
	part(cyl(0.05, 0.0, 0.5, 6), _jet_mat, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, _jets)
	# Emitter gauntlets.
	for h in [hand_l, hand_r]:
		part(cyl(0.065, 0.055, 0.14, 10), mat_trim, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, h)
		var gm := DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.3), 2.0)
		_gaunt_mats.append(gm)
		part(sphere(0.055, 10), gm, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, h)
		part(torus(0.05, 0.07, 12), mat_team, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var channel: bool = c != null and c.get("beam_channel_left") != null and float(c.beam_channel_left) > 0.0
	var stacks := 0
	var full := 3
	if c != null and c.get("passive_stacks") != null:
		stacks = int(c.passive_stacks)
		if c.get("data") != null and c.data.passive != null:
			full = maxi(c.data.passive.count, 1)
	var fed := float(stacks) / float(full)
	_spin += delta * (0.8 + fed * 0.8 + (6.0 if channel else 0.0) + cast_pulse * 3.0)
	_rings[0].rotation.y = _spin
	_rings[1].rotation.y = -_spin * 0.7
	_core.scale = Vector3.ONE * (1.0 + fed * 0.35 + windup_blend * 0.3 + cast_pulse * 0.6 + (0.4 if channel else 0.0))
	_core_mat.emission_energy_multiplier = 3.0 + fed * 3.0 + (4.0 if stacks >= full else 0.0) + cast_pulse * 4.0
	var jet := 1.0 + windup_blend * 0.3 + cast_pulse * 0.6 + (1.2 if channel else 0.0) + sin(time * 9.0) * 0.04
	_jets.scale = Vector3(1.0 + cast_pulse * 0.6, jet, 1.0 + cast_pulse * 0.6)
	_robe.rotation.x = -move_blend * 0.12
	for gm in _gaunt_mats:
		gm.emission_energy_multiplier = 1.8 + windup_blend * 2.0 + (4.0 if channel else 0.0)
	if channel:
		# Channeling: feet planted, both gauntlets locked forward on the beam.
		arm_l.rotation = Vector3(-1.5, 0, -0.18)
		arm_r.rotation = Vector3(-1.5, 0, 0.18)
		torso.rotation.x = -0.08
	else:
		arm_l.rotation = Vector3(-0.35 - windup_blend * 0.9, 0, 0.3 - windup_blend * 0.2)
		arm_r.rotation = Vector3(-0.35 - windup_blend * 1.1 + attack_kick * 0.3, 0, -0.3 + windup_blend * 0.25)
