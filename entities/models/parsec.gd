extends ChampionModel
## Parsec, Engage: a long-jump trooper. A big twin-thruster jump pack with
## swept stabilizer wings, a ram-prow helmet, a riot shield on the left arm
## and shock-absorber shins. The thrusters burn while he runs, flare on every
## cast and roar at full length during Parsec Jump; the shield locks forward
## for Bulwark.

var _pack: Node3D
var _jets: Array[MeshInstance3D] = []
var _jet_mat: StandardMaterial3D
var _shield: Node3D


func _build() -> void:
	ability_anims = {"Q": "lunge:l", "W": "stomp", "E": "leap", "R": "summon"}
	death_style = "forward"
	humanoid({"hip": 0.96, "hip_w": 0.14, "leg_w": 0.16, "torso_w": 0.48, "torso_h": 0.56, "torso_d": 0.3, "head_r": 0.15, "arm_w": 0.12})
	lean = 0.3
	# Ram-prow helmet and visor slit.
	part(cyl(0.0, 0.16, 0.3, 4), mat_tint, Vector3(0, 0.03, 0.2), Vector3(90, 0, 0), Vector3(1, 1, 0.8), head)
	part(box(0.22, 0.04, 0.05), mat_core, Vector3(0, -0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# Jump pack: twin thrusters and swept wings.
	_jet_mat = DarkRelay.glow_mat(tint, 3.2)
	_pack = pivot(Vector3(0, 0.5, -0.24), torso)
	part(box(0.5, 0.46, 0.2), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _pack)
	part(box(0.52, 0.05, 0.21), mat_team, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, _pack)
	for s in [-1.0, 1.0]:
		part(cyl(0.11, 0.13, 0.56, 10), mat_hull, Vector3(0.2 * s, 0.02, -0.12), Vector3.ZERO, Vector3.ONE, _pack)
		part(cyl(0.09, 0.13, 0.1, 10), mat_tint, Vector3(0.2 * s, -0.3, -0.12), Vector3.ZERO, Vector3.ONE, _pack)
		part(prism(0.5, 0.26, 0.03), mat_hull, Vector3(0.52 * s, 0.14, -0.1), Vector3(0, 0, -72 * s), Vector3.ONE, _pack)
		_jets.append(part(cyl(0.09, 0.0, 0.6, 8), _jet_mat, Vector3(0.2 * s, -0.66, -0.12), Vector3.ZERO, Vector3.ONE, _pack))
	# Riot shield on the left forearm.
	_shield = pivot(Vector3(0.06, -0.05, 0.08), hand_l)
	part(box(0.05, 0.5, 0.36), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.055, 0.42, 0.04), mat_team, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.055, 0.04, 0.3), mat_tint, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, _shield)
	# Shock-absorber shins.
	for leg in [leg_l, leg_r]:
		part(cyl(0.11, 0.11, 0.26, 8), mat_trim, Vector3(0, -0.66, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(cyl(0.115, 0.115, 0.04, 8), mat_tint, Vector3(0, -0.6, 0), Vector3.ZERO, Vector3.ONE, leg)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var jumping: bool = c != null and c.get("jump_time") != null and c.jump_time > 0.0
	var f := maxf(move_blend * 0.7, cast_pulse) * (0.85 + sin(time * 31.0) * 0.15)
	if jumping:
		f = 1.6 + sin(time * 40.0) * 0.2
	for j in _jets:
		j.scale = Vector3(1, maxf(f, 0.05), 1)
		j.position.y = -0.36 - 0.3 * maxf(f, 0.05)
		j.visible = f > 0.06
	_jet_mat.emission_energy_multiplier = 3.2 + (3.0 if jumping else cast_pulse * 2.0)
	hips.position.y += cast_pulse * 0.35
	# Basic attack: a shield-backed right hook.
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
	arm_l.rotation.x -= 0.6
	_shield.rotation.y = attack_kick * 0.3
