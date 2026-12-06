extends ChampionModel
## Kessler, Mage: a lean figure in a patched orbital suit, one oversized
## magnetic glove glowing cyan, and a ring of scrap pieces orbiting her
## torso. The ring spins faster and glows brighter with each Cascade shard;
## on casts the glove flares and the ring flings outward.

var _ring: Node3D
var _scraps: Array[MeshInstance3D] = []
var _glove_mat: StandardMaterial3D
var _scrap_mat: StandardMaterial3D


func _build() -> void:
	ability_anims = {"Q": "throw:r", "W": "pull:r", "E": "bless", "R": "thrust"}
	death_style = "side"
	death_side = 1.0
	humanoid({"hip": 0.88, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.46, "torso_d": 0.22, "head_r": 0.15, "arm_w": 0.08, "arm_len": 0.52})
	# Helmet with a cyan visor slit and scorched foil patches on the suit.
	part(sphere(0.165, 12), mat_trim, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	var foil := DarkRelay.glow_mat(Color(0.75, 0.6, 0.35), 0.4)
	part(box(0.12, 0.1, 0.02), foil, Vector3(-0.08, 0.3, 0.12), Vector3(0, 0, 12), Vector3.ONE, torso)
	part(box(0.09, 0.08, 0.02), foil, Vector3(0.1, 0.15, -0.12), Vector3(0, 0, -8), Vector3.ONE, torso)
	part(box(0.34, 0.04, 0.22), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The magnetic glove on the right hand.
	_glove_mat = DarkRelay.glow_mat(Color("39D0FF"), 2.0)
	part(box(0.17, 0.15, 0.2), mat_hull, Vector3(0, -0.03, 0.03), Vector3.ZERO, Vector3.ONE, hand_r)
	part(cyl(0.06, 0.06, 0.02, 12), _glove_mat, Vector3(0, -0.03, 0.14), Vector3(90, 0, 0), Vector3.ONE, hand_r)
	# The scrap ring orbiting her torso.
	_scrap_mat = DarkRelay.glow_mat(Color(0.78, 0.84, 0.88), 0.8)
	_ring = pivot(Vector3(0, 1.15, 0), self)
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var piece := part(box(0.07 + 0.03 * (i % 3), 0.05, 0.05 + 0.02 * (i % 2)), _scrap_mat if i % 2 == 0 else mat_trim,
			Vector3(cos(ang) * 0.5, 0.05 * sin(ang * 3.0), sin(ang) * 0.5), Vector3(20 * i, 35 * i, 10 * i), Vector3.ONE, _ring)
		_scraps.append(piece)


func _pose(delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var shards := 0
	if champ != null and "passive_stacks" in champ:
		shards = int(champ.passive_stacks)
	_ring.rotation.y += delta * (1.2 + 0.8 * float(shards) + cast_pulse * 6.0)
	_ring.rotation.z = 0.25 * sin(time * 0.7)
	_ring.scale = Vector3.ONE * (1.0 + cast_pulse * 0.6)
	_scrap_mat.emission_energy_multiplier = 0.8 + 0.5 * float(shards) + cast_pulse * 2.0
	_glove_mat.emission_energy_multiplier = 2.0 + cast_pulse * 3.0 + attack_kick * 2.0
	arm_l.rotation = Vector3(-0.2, 0, 0.2)
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.8 - attack_kick * 0.6, 0, -0.25)


func _death_extra(d: float) -> void:
	# The ring scatters and falls; the glove fades.
	_ring.scale = Vector3.ONE * (1.0 + d * 1.5)
	_ring.position.y = maxf(0.1, 1.15 - d * 1.1)
