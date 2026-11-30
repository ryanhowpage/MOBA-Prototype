extends ChampionModel
## Breach, Engage: a huge hunched juggernaut in boarding armor, head sitting
## low between massive shoulders, a breaching ram on the left arm ringed with
## coral charge rings. The chest vent glows as an attack winds up and blazes
## on a cast, and the ram punches forward.

var _ram: Node3D
var _vent_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "lunge:l", "W": "stomp", "E": "power", "R": "leap"}
	death_style = "side"
	humanoid({"hip": 0.9, "hip_w": 0.2, "leg_w": 0.22, "torso_w": 0.72, "torso_h": 0.6, "torso_d": 0.48, "head_r": 0.15, "arm_w": 0.2, "arm_len": 0.62})
	stride = 0.45
	lean = 0.3
	head.position += Vector3(0, -0.14, 0.18)
	# T-shaped visor.
	part(box(0.2, 0.035, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.04, 0.12, 0.05), mat_core, Vector3(0, -0.04, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# Massive shoulder plates.
	for s in [-1.0, 1.0]:
		part(box(0.36, 0.26, 0.5), mat_hull, Vector3(0.38 * s, 0.76, 0), Vector3(0, 0, -12 * s), Vector3.ONE, torso)
	part(box(0.74, 0.05, 0.49), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	_vent_mat = DarkRelay.glow_mat(tint, 0.8)
	part(box(0.26, 0.14, 0.04), _vent_mat, Vector3(0, 0.55, 0.25), Vector3.ZERO, Vector3.ONE, torso)
	# Breaching ram on the left forearm.
	_ram = pivot(Vector3(0, -0.05, 0), hand_l)
	part(cyl(0.16, 0.16, 0.7, 10), mat_hull, Vector3(0, 0, 0.12), Vector3(90, 0, 0), Vector3.ONE, _ram)
	part(cyl(0.2, 0.2, 0.1, 10), mat_trim, Vector3(0, 0, 0.5), Vector3(90, 0, 0), Vector3.ONE, _ram)
	_ring_mat = DarkRelay.glow_mat(tint, 1.4)
	for i in 3:
		part(torus(0.15, 0.19, 14), _ring_mat, Vector3(0, 0, -0.1 + i * 0.16), Vector3(90, 0, 0), Vector3.ONE, _ram)
	part(box(0.22, 0.2, 0.24), mat_trim, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, hand_r)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# The ram arm is carried forward, ready.
	arm_l.rotation.x = -1.2 - windup_blend * 0.2 - attack_kick * 0.35 - cast_pulse * 0.3
	_ram.position.z = attack_kick * 0.3 + cast_pulse * 0.25
	torso.rotation.x += 0.12 + cast_pulse * 0.2
	_vent_mat.emission_energy_multiplier = 0.8 + windup_blend * 3.0 + cast_pulse * 5.0
	_ring_mat.emission_energy_multiplier = 1.2 + windup_blend * 2.0 + cast_pulse * 3.0
