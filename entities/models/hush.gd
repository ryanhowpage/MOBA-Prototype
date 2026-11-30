extends ChampionModel
## Hush, Assassin: a small comms tech crouched low with an oversized headset
## whose earcups are cracked open, twin short blades held low, and violet
## static crawling over her. Static flickers on and off; on a cast she leans
## in and two faint after-images trail behind her.

var _static: Array[MeshInstance3D] = []
var _ghosts: Array[Node3D] = []
var _blade_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "throw:l", "W": "spin", "E": "vanish:l", "R": "lunge:r"}
	death_style = "crumple"
	death_side = -1.0
	humanoid({"hip": 0.82, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.44, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.08, "arm_len": 0.5})
	lean = 0.3
	# Oversized headset: a band and two big cracked earcups.
	part(torus(0.15, 0.18, 16), mat_trim, Vector3(0, 0.04, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.4), head)
	for side in [-1.0, 1.0]:
		part(cyl(0.09, 0.09, 0.08, 10), mat_hull, Vector3(0.17 * side, 0, 0), Vector3(0, 0, 90), Vector3.ONE, head)
		part(box(0.02, 0.1, 0.02), mat_core, Vector3(0.22 * side, 0.01, 0.02), Vector3(0, 0, 30 * side), Vector3.ONE, head)
	part(box(0.18, 0.03, 0.04), mat_core, Vector3(0, 0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.36, 0.04, 0.24), mat_team, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Twin blades.
	_blade_mat = DarkRelay.glow_mat(tint, 2.0)
	for hand in [hand_l, hand_r]:
		part(box(0.03, 0.04, 0.38), _blade_mat, Vector3(0, -0.02, 0.18), Vector3.ZERO, Vector3.ONE, hand)
	# Static dashes that flicker over the body.
	var st_mat := DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.35), 2.2)
	for i in 6:
		_static.append(part(box(0.14, 0.012, 0.012), st_mat, Vector3(0.0, 0.25 + i * 0.08, 0.12), Vector3.ZERO, Vector3.ONE, torso))
	# Faint after-images, shown only right after a cast.
	var ghost_mat := glass_mat(DarkRelay.NEBULA, 0.18, 0.8)
	for i in 2:
		var g := pivot(Vector3.ZERO, self)
		part(box(0.34, 0.55, 0.2), ghost_mat, Vector3(0, 1.05, 0), Vector3.ZERO, Vector3.ONE, g)
		part(sphere(0.14, 8), ghost_mat, Vector3(0, 1.5, 0), Vector3.ZERO, Vector3.ONE, g)
		_ghosts.append(g)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var lunge := ease01(cast_pulse * 1.5)
	torso.rotation.x += 0.15 + lunge * 0.3
	arm_l.rotation = Vector3(-0.9 - attack_kick * 0.8, 0, 0.3)
	arm_r.rotation = Vector3(-0.9 - windup_blend * 0.4 - attack_kick * 0.4, 0, -0.3)
	for i in _static.size():
		var on := fmod(time * 7.0 + i * 0.37, 1.0) < 0.45
		_static[i].visible = on
		_static[i].position.x = sin(time * 13.0 + i * 2.1) * 0.08
	for i in _ghosts.size():
		var g := _ghosts[i]
		g.visible = cast_pulse > 0.05
		g.position = Vector3((i * 2 - 1) * 0.22, 0, -0.35 - i * 0.2) * (0.5 + cast_pulse)
