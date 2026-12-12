extends ChampionModel
## Roche, Enchanter: a slender figure in a moon-gray suit with a smooth
## round helm, a broken ring of moon debris orbiting at the waist. The
## debris chips fill with silver-teal light as Roche's Tidal Mass grows,
## the ring spins faster on casts and flies wide on Roche Limit. Death: the
## ring collapses and the chips fall like rubble.

var _ring: Node3D
var _chips: Array[MeshInstance3D] = []
var _chip_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _spin := 0.0

const SILVER := Color("E8F0F2")
const TIDE := Color("9FD4CF")
const CHIPS := 9


func _build() -> void:
	ability_anims = {"Q": "throw:r", "W": "bless", "E": "pull:l", "R": "summon"}
	death_style = "crumple"
	humanoid({"hip": 0.88, "hip_w": 0.12, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.155, "arm_w": 0.09, "arm_len": 0.55})
	# Smooth round helm with a crescent visor.
	_visor_mat = DarkRelay.glow_mat(TIDE, 1.8)
	part(box(0.22, 0.05, 0.03), _visor_mat, Vector3(0, 0.02, 0.15), Vector3(0, 0, 0), Vector3.ONE, head)
	part(box(0.14, 0.025, 0.03), _visor_mat, Vector3(0, -0.035, 0.15), Vector3(0, 0, 0), Vector3.ONE, head)
	part(sphere(0.17, 16), mat_trim, Vector3(0, 0.0, -0.01), Vector3.ZERO, Vector3(1, 1, 0.95), head)
	part(box(0.36, 0.035, 0.23), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	# A soft collar and a long tabard panel, moon-gray.
	part(cyl(0.16, 0.2, 0.08, 14), mat_tint, Vector3(0, 0.52, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.2, 0.42, 0.02), mat_tint, Vector3(0, -0.08, 0.125), Vector3.ZERO, Vector3.ONE, torso)
	# The broken debris ring: chips on a tilted orbit, one gap left open.
	_ring = pivot(Vector3(0, 1.0, 0))
	_chip_mat = DarkRelay.glow_mat(TIDE, 1.0)
	for i in CHIPS:
		var ang := TAU * float(i) / float(CHIPS + 2)
		var chip := part(box(0.13, 0.08, 0.1), _chip_mat if i % 3 != 1 else mat_hull,
			Vector3(cos(ang) * 0.65, 0, sin(ang) * 0.65), Vector3(randf() * 40.0, ang * 57.3, randf() * 40.0), Vector3.ONE * (0.8 + 0.1 * (i % 3)), _ring)
		_chips.append(chip)
	# Silver bracers.
	for hand in [hand_l, hand_r]:
		part(cyl(0.06, 0.06, 0.1, 10), DarkRelay.glow_mat(SILVER, 1.0), Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, hand)


func _pose(delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var fill := 0.0
	if champ != null and champ.get("roche_bank") != null and champ.has_method("passive_value"):
		var cap: float = champ.passive_value("bank_cap")
		if cap > 0.0:
			fill = clampf(champ.roche_bank / cap, 0.0, 1.0)
	_chip_mat.emission_energy_multiplier = 0.8 + fill * 2.6 + cast_pulse * 2.0
	_visor_mat.emission_energy_multiplier = 1.4 + fill * 1.2
	_spin += delta * (0.9 + cast_pulse * 6.0 + fill * 0.6)
	_ring.rotation = Vector3(0.28, _spin, 0.12)
	var wide := 1.0 + cast_pulse * (0.9 if cast_key == "R" else 0.3)
	_ring.scale = Vector3(wide, 1, wide)
	_ring.position.y = 1.0 + sin(time * 1.6) * 0.04
	for i in _chips.size():
		_chips[i].position.y = sin(time * 2.0 + i * 1.3) * 0.05
	# A light, open stance; the right hand flicks shards on attacks.
	arm_l.rotation = Vector3(-0.2, 0, 0.35)
	arm_r.rotation = Vector3(-0.35 - windup_blend * 1.0 - attack_kick * 0.6, 0, -0.3)


func _death_extra(d: float) -> void:
	# The ring stops and its chips fall to the floor like rubble.
	for i in _chips.size():
		_chips[i].position.y = -minf(d * 1.6, 1.0) * (0.95 + 0.05 * (i % 3))
