extends ChampionModel
## Tachyon, Marksman: a Kestrel gunner whose shots land a beat before she
## fires. Slim, in a short amber-lined flight coat split at the back, with
## twin long-barrel pistols, a chest chronometer whose hand runs backwards,
## a visor with one lens set ahead of the other, and a halo of twelve clock
## ticks turning backwards behind her head. A glassy afterimage of her body
## trails a step behind; it brightens and the ticks race while Causality
## Loop replays her attacks (loop_time). The muzzles flash on every shot and
## on the cast. Each spell has its own move (ability_anims): an aimed shot for
## Echo Round, a long lob for Lead Shot, a hop back for Step Back and a
## power-up for Causality Loop.

var _dial: Node3D
var _ticks: Node3D
var _ghost: Node3D
var _ghost_mat: StandardMaterial3D
var _tick_mat: StandardMaterial3D
var _flashes: Array[MeshInstance3D] = []
var _guns: Array[Node3D] = []
var _coat: Array[Node3D] = []
var _spin := 0.0


func _build() -> void:
	ability_anims = {"Q": "aim:r", "W": "throw:l", "E": "leap", "R": "power"}
	death_style = "back"
	humanoid({"hip": 0.97, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.23, "head_r": 0.15, "arm_w": 0.1, "arm_len": 0.58})
	stride = 0.6
	arm_swing = 0.3
	# Flight coat: shoulder plates, a high collar and two tails split at the back.
	for s in [-1.0, 1.0]:
		part(box(0.16, 0.06, 0.24), mat_trim, Vector3(0.22 * s, 0.62, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		part(box(0.15, 0.015, 0.22), mat_tint, Vector3(0.22 * s, 0.655, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		var tail := pivot(Vector3(0.08 * s, 0.18, -0.12), torso)
		part(box(0.13, 0.55, 0.03), mat_hull, Vector3(0, -0.27, 0), Vector3.ZERO, Vector3.ONE, tail)
		part(box(0.13, 0.03, 0.035), mat_tint, Vector3(0, -0.54, 0), Vector3.ZERO, Vector3.ONE, tail)
		_coat.append(tail)
	part(cyl(0.1, 0.12, 0.08, 10), mat_trim, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Belt with holster loops.
	part(box(0.38, 0.05, 0.25), mat_trim, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.39, 0.012, 0.255), mat_team, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Visor: one lens a step ahead of the other.
	part(box(0.24, 0.06, 0.04), mat_trim, Vector3(0, 0.03, 0.12), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.09, 0.04, 0.04), mat_core, Vector3(0.06, 0.03, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.09, 0.04, 0.04), mat_core, Vector3(-0.06, 0.03, 0.18), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.04, 0.12, 0.12), mat_trim, Vector3(0.16, 0.0, 0.02), Vector3.ZERO, Vector3.ONE, head)
	# Chest chronometer whose hand runs backwards.
	part(cyl(0.1, 0.1, 0.035, 16), mat_trim, Vector3(0, 0.48, 0.125), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(torus(0.085, 0.105, 16), mat_team, Vector3(0, 0.48, 0.135), Vector3(90, 0, 0), Vector3.ONE, torso)
	_dial = pivot(Vector3(0, 0.48, 0.145), torso)
	part(box(0.016, 0.08, 0.01), mat_core, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, _dial)
	# Twelve clock ticks circling behind the head.
	_ticks = pivot(Vector3(0, 0.12, -0.14), head)
	_tick_mat = DarkRelay.glow_mat(tint, 1.8)
	for i in 12:
		var a := TAU * i / 12.0
		var big := i % 3 == 0
		part(box(0.025, 0.07 if big else 0.04, 0.02), _tick_mat, Vector3(sin(a) * 0.27, cos(a) * 0.27, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _ticks)
	# Twin long-barrel pistols.
	for h in [hand_l, hand_r]:
		var g := pivot(Vector3(0, -0.06, 0.04), h)
		g.rotation.x = PI * 0.5
		part(box(0.06, 0.1, 0.2), mat_hull, Vector3(0, 0, 0.06), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.05, 0.12, 0.05), mat_trim, Vector3(0, -0.08, -0.01), Vector3(-15, 0, 0), Vector3.ONE, g)
		part(cyl(0.022, 0.022, 0.46, 8), mat_trim, Vector3(0, 0.02, 0.38), Vector3(90, 0, 0), Vector3.ONE, g)
		part(box(0.015, 0.015, 0.3), mat_tint, Vector3(0, 0.05, 0.3), Vector3.ZERO, Vector3.ONE, g)
		part(cyl(0.035, 0.035, 0.06, 8), mat_tint, Vector3(0, 0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE, g)
		var fl := part(sphere(0.08, 8), DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.4), 4.0), Vector3(0, 0.02, 0.7), Vector3.ZERO, Vector3.ONE, g)
		fl.visible = false
		_flashes.append(fl)
		_guns.append(g)
	# The afterimage: a glassy copy of her silhouette a step behind.
	_ghost_mat = glass_mat(tint.lerp(Color.WHITE, 0.3), 0.12, 1.2)
	_ghost = pivot(Vector3(0, 0, -0.32))
	part(box(0.36, 0.5, 0.2), _ghost_mat, Vector3(0, 1.38, 0), Vector3.ZERO, Vector3.ONE, _ghost)
	part(sphere(0.15, 10), _ghost_mat, Vector3(0, 1.82, 0), Vector3.ZERO, Vector3.ONE, _ghost)
	for s in [-1.0, 1.0]:
		part(box(0.12, 0.92, 0.14), _ghost_mat, Vector3(0.11 * s, 0.5, 0), Vector3.ZERO, Vector3.ONE, _ghost)
		part(box(0.09, 0.55, 0.09), _ghost_mat, Vector3(0.27 * s, 1.28, 0), Vector3(0, 0, 10 * s), Vector3.ONE, _ghost)


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var looping: bool = c != null and c.get("loop_time") != null and float(c.loop_time) > 0.0
	_spin += delta * (-0.6 - (5.0 if looping else 0.0) - cast_pulse * 6.0)
	_ticks.rotation.z = _spin
	_dial.rotation.z = time * 3.0
	_tick_mat.emission_energy_multiplier = 1.6 + (2.0 if looping else 0.0) + cast_pulse * 2.0
	# Guns up: the right one aims on the attack; the left follows on a cast.
	arm_r.rotation = Vector3(-1.35 - windup_blend * 0.15 + attack_kick * 0.4, 0, -0.06)
	arm_l.rotation = Vector3(-0.5 - windup_blend * 0.85 + cast_pulse * 0.2 + step * 0.2, 0, 0.12)
	_flashes[1].visible = attack_kick > 0.55
	_flashes[0].visible = cast_pulse > 0.55 or (looping and attack_kick > 0.55)
	# Coat tails flutter with the walk and fly back on a cast.
	for i in _coat.size():
		_coat[i].rotation.x = 0.15 + move_blend * 0.35 + sin(time * 7.0 + i) * 0.05 * move_blend + cast_pulse * 0.4
	# The afterimage trails a step behind and copies her lean a beat late.
	var g_alpha := 0.06 + (0.3 if looping else 0.0) + cast_pulse * 0.25 + attack_kick * 0.08
	_ghost_mat.albedo_color.a = clampf(g_alpha, 0.0, 0.5)
	_ghost.position = Vector3(0, hips.position.y - hip_height, -0.3 - move_blend * 0.2 - (0.15 if looping else 0.0))
	_ghost.rotation.x = lerpf(_ghost.rotation.x, hips.rotation.x + torso.rotation.x, minf(delta * 6.0, 1.0))
