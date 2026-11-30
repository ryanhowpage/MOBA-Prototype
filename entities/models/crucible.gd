extends ChampionModel
## Crucible, Warden: a heavy foundry worker in half-melted furnace plate with
## a glowing grill in the chest, crucible-ladle gauntlets still hot, and a
## slow ring of violet glass shards orbiting her waist. The ring spins faster
## and the grill flares on a cast; the ladles glow on a wind-up.

var _ring: Node3D
var _grill_mat: StandardMaterial3D
var _ladle_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "sweep:r", "W": "bless:l", "E": "throw:r", "R": "plant:r"}
	death_style = "side"
	death_side = -1.0
	humanoid({"hip": 0.95, "hip_w": 0.17, "leg_w": 0.21, "torso_w": 0.66, "torso_h": 0.62, "torso_d": 0.38, "head_r": 0.0, "arm_w": 0.17, "arm_len": 0.6})
	stride = 0.4
	# Small helmet with a slit.
	part(box(0.26, 0.3, 0.26), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.18, 0.03, 0.03), mat_core, Vector3(0, 0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# Pauldrons and the chest furnace grill.
	for side in [-1.0, 1.0]:
		part(sphere(0.2, 10), mat_hull, Vector3(0.42 * side, 0.74, 0), Vector3.ZERO, Vector3(1, 0.7, 1), torso)
	part(box(0.68, 0.05, 0.4), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	_grill_mat = DarkRelay.glow_mat(tint, 1.8)
	for i in 3:
		part(box(0.32, 0.035, 0.03), _grill_mat, Vector3(0, 0.48 + i * 0.07, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	# Ladle gauntlets: a bowl at each hand, glowing inside.
	_ladle_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.3), 1.5)
	for hand in [hand_l, hand_r]:
		part(cyl(0.17, 0.09, 0.14, 10), mat_hull, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, hand)
		part(cyl(0.14, 0.14, 0.01, 10), _ladle_mat, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3.ONE, hand)
	# The orbiting glass ring with shards.
	_ring = pivot(Vector3(0, 1.0, 0), self)
	var ring_mat := glass_mat(DarkRelay.NEBULA.lightened(0.25), 0.55, 1.6)
	part(torus(0.82, 0.86, 32), ring_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1), _ring)
	var shard_mat := glass_mat(DarkRelay.NEBULA.lightened(0.35), 0.85, 2.0)
	for i in 5:
		var a := i * TAU / 5.0
		part(prism(0.1, 0.18, 0.1), shard_mat, Vector3(cos(a) * 0.84, 0, sin(a) * 0.84), Vector3(0, -rad_to_deg(a), 0), Vector3.ONE, _ring)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var lift := ease01(cast_pulse * 1.3)
	arm_l.rotation = Vector3(-0.35 - lift * 0.9 - step * 0.2, 0, 0.32)
	arm_r.rotation = Vector3(-0.35 - lift * 0.9 + step * 0.2 - attack_kick * 0.6, 0, -0.32)
	_ring.rotation.y = time * (0.6 + cast_pulse * 4.0)
	_ring.position.y = 1.0 + sin(time * 1.3) * 0.05
	_grill_mat.emission_energy_multiplier = 1.8 + cast_pulse * 3.0
	_ladle_mat.emission_energy_multiplier = 1.5 + windup_blend * 2.0 + attack_kick * 1.5
