extends ChampionModel
## Glass, Assassin: a slender, upright figure with sharp crystal shoulder
## plates and a faceted helmet, a fan of four orchid knives in the left hand
## and two more knives hovering beside the body. The knife hand flicks on an
## attack; on a cast the hovering knives whirl wide.

var _fan: Node3D
var _hover: Array[Node3D] = []
var _orbit := 0.0


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "throw:r", "W": "vanish", "E": "spin", "R": "sweep:l"}
	death_style = "crumple"
	death_side = -1.0
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.55, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.62})
	# Faceted helmet: a low-poly sphere with a hard-edged visor.
	part(sphere(0.15, 6), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.15, 1), head)
	part(prism(0.16, 0.07, 0.04), mat_core, Vector3(0, -0.01, 0.13), Vector3(0, 0, 180), Vector3.ONE, head)
	# Angular crystal shoulders.
	for s in [-1.0, 1.0]:
		part(prism(0.22, 0.3, 0.2), mat_tint, Vector3(0.24 * s, 0.76, 0), Vector3(0, 0, -35 * s), Vector3.ONE, torso)
	part(box(0.37, 0.04, 0.23), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Fan of four knives in the left hand.
	_fan = pivot(Vector3(0, -0.05, 0.04), hand_l)
	for i in 4:
		var k := pivot(Vector3.ZERO, _fan)
		k.rotation.z = deg_to_rad(-30 + i * 20)
		part(prism(0.06, 0.32, 0.02), mat_tint, Vector3(0, -0.2, 0), Vector3(0, 0, 180), Vector3.ONE, k)
	# Two knives hovering beside the body.
	for i in 2:
		var h := pivot(Vector3(0, 1.3, 0))
		part(prism(0.07, 0.34, 0.02), mat_tint, Vector3(0.55, 0, 0), Vector3(90, 0, 0), Vector3.ONE, h)
		_hover.append(h)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.5 - step * 0.2 - windup_blend * 1.1 + attack_kick * 1.2, 0, 0.3)
	_fan.rotation.x = -0.6
	_orbit += delta * (1.2 + cast_pulse * 9.0)
	for i in _hover.size():
		var h := _hover[i]
		h.rotation.y = _orbit + PI * i
		h.position.y = 1.3 + sin(time * 2.0 + i * PI) * 0.08
		var r := 1.0 + cast_pulse * 0.6
		h.scale = Vector3(r, 1, r)
