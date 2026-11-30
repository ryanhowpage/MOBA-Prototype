extends ChampionModel
## Perihelion, Fighter: a Kestrel sun-grazer pilot. Scorched heat-shield
## shoulders and back plates, heavy gauntlets that glow white-hot, a cracked
## visor and a broken flare halo behind the head. Everything burns brighter
## the closer she is to a fight: wind-ups, casts, Heat Flare (the halo spins
## up and the back plates vent) and Orbit Lock (the halo locks into a ring).

var _hot: StandardMaterial3D
var _vent: StandardMaterial3D
var _halo: Node3D
var _plates: Array[Node3D] = []


func _build() -> void:
	ability_anims = {"Q": "lunge:r", "W": "power", "E": "leap", "R": "pull:l"}
	death_style = "kneel"
	humanoid({"hip": 0.96, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.54, "torso_h": 0.56, "torso_d": 0.32, "head_r": 0.15, "arm_w": 0.14})
	_hot = DarkRelay.glow_mat(tint, 2.0)
	_vent = DarkRelay.glow_mat(tint.lerp(Color("FFF0C8"), 0.5), 1.2)
	# Cracked visor across the face.
	part(box(0.26, 0.06, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.02, 0.1, 0.055), mat_trim, Vector3(0.05, 0.03, 0.135), Vector3(0, 0, 30), Vector3.ONE, head)
	# The broken flare halo: nine prongs with a gap at the bottom.
	_halo = pivot(Vector3(0, 0.05, -0.16), head)
	for i in 9:
		var a := -PI * 0.75 + i * PI * 1.5 / 8.0
		part(prism(0.07, 0.16 + (i % 2) * 0.12, 0.02), _hot, Vector3(sin(a) * 0.3, cos(a) * 0.3, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _halo)
	# Heat-shield shoulders with team rims.
	for s in [-1.0, 1.0]:
		part(sphere(0.22, 10), mat_trim, Vector3(0.36 * s, 0.7, 0), Vector3.ZERO, Vector3(1, 0.7, 1), torso)
		part(torus(0.17, 0.22, 12), mat_team, Vector3(0.36 * s, 0.66, 0), Vector3.ZERO, Vector3(1, 0.5, 1), torso)
	# Three scorched back plates that fan open and vent heat.
	for i in 3:
		var pl := pivot(Vector3((i - 1) * 0.17, 0.62, -0.17), torso)
		part(box(0.14, 0.42, 0.03), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, pl)
		part(box(0.1, 0.32, 0.01), _vent, Vector3(0, -0.2, -0.02), Vector3.ZERO, Vector3.ONE, pl)
		pl.rotation.z = (i - 1) * 0.12
		_plates.append(pl)
	# White-hot gauntlets.
	for h in [hand_l, hand_r]:
		part(box(0.22, 0.26, 0.22), mat_trim, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)
		part(box(0.24, 0.08, 0.24), _hot, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, h)
	part(box(0.3, 0.3, 0.02), _hot, Vector3(0, 0.46, 0.165), Vector3(0, 0, 45), Vector3(0.6, 0.6, 1), torso)


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var flaring: bool = c != null and c.get("flare_time") != null and c.flare_time > 0.0
	var locked: bool = c != null and c.get("lock_time") != null and c.lock_time > 0.0
	var heat := windup_blend * 3.0 + cast_pulse * 4.0 + (2.5 if flaring else 0.0) + (1.5 if locked else 0.0)
	_hot.emission_energy_multiplier = 2.0 + heat + sin(time * 5.0) * 0.3
	_vent.emission_energy_multiplier = 1.2 + (3.0 if flaring else 0.0) + sin(time * 9.0) * (0.6 if flaring else 0.1)
	# The halo spins while she burns and locks into a full ring on Orbit Lock.
	_halo.rotation.z += delta * (6.0 if flaring else 0.4)
	_halo.scale = Vector3.ONE * (1.0 + cast_pulse * 0.4 + (0.25 if locked else 0.0))
	for i in _plates.size():
		_plates[i].rotation.x = -(0.5 if flaring else 0.05) - attack_kick * 0.1
		_plates[i].rotation.z = (i - 1) * (0.35 if flaring else 0.12)
	# Basic attack: a right gauntlet haymaker, the left guarding the face.
	arm_r.rotation.x -= windup_blend * 1.4 + attack_kick * 0.6
	arm_l.rotation.x -= 0.25 + attack_kick * 0.3
