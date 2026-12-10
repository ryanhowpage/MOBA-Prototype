extends ChampionModel
## Wane, Mage: a slender navigator in a long flight coat that flares at the
## hem, pupil-less violet eyes, a dimmed hard-light halo with nebula motes
## drifting through it, and one hand raised as if feeling for currents. The
## halo flares on a cast and the motes swirl faster on a wind-up.

var _halo: Node3D
var _halo_mat: StandardMaterial3D
var _motes: Array[MeshInstance3D] = []


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "throw:r", "W": "plant:l", "E": "vanish", "R": "raise"}
	death_style = "kneel"
	humanoid({"hip": 0.95, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.36, "torso_h": 0.55, "torso_d": 0.22, "head_r": 0.15, "arm_w": 0.08, "arm_len": 0.6})
	stride = 0.35
	lean = 0.08
	# The long coat: a flared skirt below the torso, with a team-lit seam.
	# (On a hip pivot, so the coat follows the legs and keeps them inside.)
	robe = pivot(Vector3.ZERO, hips)
	part(cyl(0.2, 0.36, 0.75, 8), mat_hull, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, robe)
	part(box(0.03, 0.72, 0.03), mat_team, Vector3(0, -0.3, 0.25), Vector3(-9, 0, 0), Vector3.ONE, robe)
	part(box(0.38, 0.05, 0.24), mat_team, Vector3(0, 0.68, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Starfield eyes.
	var eye_mat := DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.35), 3.0)
	for side in [-1.0, 1.0]:
		part(sphere(0.03, 6), eye_mat, Vector3(0.055 * side, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# The halo, tilted a little, with nebula motes.
	_halo = pivot(Vector3(0, 0.28, 0), head)
	_halo_mat = DarkRelay.glow_mat(tint, 1.2)
	part(torus(0.2, 0.23, 20), _halo_mat, Vector3.ZERO, Vector3(10, 0, 0), Vector3(1, 0.3, 1), _halo)
	var mote_mat := DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.25), 2.5)
	for i in 6:
		_motes.append(part(sphere(0.025, 6), mote_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))


func _pose(_delta: float) -> void:
	pose_humanoid()
	robe.rotation = Vector3(-move_blend * 0.06, 0, 0)
	# Right hand raised, feeling for currents; it reaches forward on a cast.
	var reach := ease01(cast_pulse * 1.4) + windup_blend * 0.4
	arm_r.rotation = Vector3(-2.3 - reach * 0.5, 0, -0.35)
	arm_l.rotation = Vector3(-0.2 - step * 0.2, 0, 0.12)
	_halo.rotation.y = time * 0.8
	_halo_mat.emission_energy_multiplier = 1.0 + cast_pulse * 3.0 + windup_blend * 1.0
	var spin := 1.2 + windup_blend * 3.0
	for i in _motes.size():
		var a := time * spin + i * TAU / _motes.size()
		var r := 0.45 + 0.08 * sin(time * 1.7 + i)
		_motes[i].position = Vector3(cos(a) * r, 1.3 + 0.35 * sin(time * 0.9 + i * 1.3), sin(a) * r)
