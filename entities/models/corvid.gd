extends ChampionModel
## Corvid, Assassin: a Kestrel recon pilot wired into a swarm of scout drones.
## Slim, in dark recon armor made of overlapping drone shells, each with a
## pinpoint team-colored eye; a narrow visor slit and a crest of folded drone
## wings. Blades of drone shell on both forearms flick out while an attack
## winds up. Each spell has its own hand-made pose:
##   Q Peck Swarm: a falconer's release, the right arm flung up high and
##                 whipped down to point at the target, the left swept back.
##   W Scatter: a sideways break, the body thrown over to her left, both arms
##              flung out flat to that side, every shell blown far off.
##   E Reform: curled tight into a crouch, arms wrapped in, head down, the
##             shells snapping back flat.
##   R Flock Strike: a deep side-on lunge, arms flung straight out in one line
##                   front to back, blades at full length, the shells lifted
##                   off in a cloud and every eye blazing.
## Scatter itself hides the body (StatusFx). Death: the shells drift off her
## and the forearm blades fold away.

var _shells: Array = []
var _eye_mats: Array = []
var _visor_mat: StandardMaterial3D
var _blades: Array = []
## Parts of the sculpted mesh that are free to swing: the two folded wings and
## the wedge tail behind her, and the scout drone perched on her left shoulder.
var _wing_l: Node3D
var _wing_r: Node3D
var _tail: Node3D
var _scout: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "spin"
	death_side = -1.0
	var shell := DarkRelay.hull_mat(Color(0.14, 0.15, 0.2))
	shell.roughness = 0.3
	shell.metallic = 0.5
	DarkRelay.add_rim(shell, team_color, 0.035, 2.0)
	mat_hull = shell
	humanoid({"hip": 0.9, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.38, "torso_h": 0.5, "torso_d": 0.26, "head_r": 0.0, "arm_w": 0.11, "arm_len": 0.58})
	stride = 0.55
	arm_swing = 0.45
	# Motion: wired and quick, shallow fast breaths, stalking low with a big
	# shoulder swing; idle, her head twitches as the drones report in.
	# Strikes whip through and snap back; spells kick her back off the swarm.
	motion_style({
		"breath_rate": 3.2, "breath": 0.6, "sway_rate": 1.8, "sway": 0.5,
		"fidget": "twitch", "fidget_every": 5.5, "fidget_len": 1.2, "bounce": 0.2,
		"hip_roll": 0.1, "swagger": 1.6, "nod": -0.2, "crouch": 0.6, "atk_lean": 0.8,
		"atk_twist": 0.9, "atk_follow": 6.5, "cast_snap": 3.8,
		"cast_accent": "recoil", "cast_amp": 0.9,
	})
	# Overlapping drone-shell plates down the torso and thighs, each with an eye.
	var rows := [[0.5, 3], [0.32, 3], [0.14, 2]]
	for r in rows:
		for i in int(r[1]):
			var x: float = (float(i) - (float(r[1]) - 1.0) / 2.0) * 0.13
			var p := part(box(0.12, 0.1, 0.05), shell, Vector3(x, r[0], 0.15), Vector3(-12, 0, 0), Vector3.ONE, torso)
			_shells.append(p)
			var em := DarkRelay.glow_mat(team_color, 2.0)
			_eye_mats.append(em)
			part(sphere(0.015, 6), em, Vector3(0, 0, 0.03), Vector3.ZERO, Vector3.ONE, p)
	for leg in [leg_l, leg_r]:
		part(box(0.15, 0.2, 0.18), shell, Vector3(0, -0.2, 0.02), Vector3(-8, 0, 0), Vector3.ONE, leg)
		part(box(0.14, 0.1, 0.24), mat_trim, Vector3(0, -0.86, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	# Forearm blades.
	for arm in [arm_l, arm_r]:
		var bl := part(prism(0.03, 0.34, 0.08), DarkRelay.glow_mat(Color(1.0, 0.3, 0.35), 1.2), Vector3(0, -0.36, 0.06), Vector3(180, 0, 0), Vector3.ONE, arm)
		_blades.append(bl)
	part(sphere(0.08, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	part(sphere(0.08, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Folded drone wings on the back.
	for s in [-1.0, 1.0]:
		part(prism(0.04, 0.5, 0.2), shell, Vector3(0.12 * s, 0.4, -0.2), Vector3(-20, 0, 25 * s), Vector3.ONE, torso)
	# Narrow helmet with a visor slit and a crest of three small drones.
	head = pivot(Vector3(0, 0.78, 0.01), torso)
	part(sphere(0.17, 12), shell, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.05, 1.1), head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.3, 0.35), 2.0)
	part(box(0.22, 0.03, 0.04), _visor_mat, Vector3(0, 0.02, 0.17), Vector3.ZERO, Vector3.ONE, head)
	for i in 3:
		part(box(0.06, 0.04, 0.14), shell, Vector3(0, 0.18 + i * 0.03, -0.04 - i * 0.07), Vector3(-20 - i * 10, 0, 0), Vector3.ONE, head)
	# Last, so the nodes above keep their places.
	_wing_l = pivot(Vector3(0.105, 0.57, -0.18), torso)
	_wing_r = pivot(Vector3(-0.105, 0.57, -0.18), torso)
	_tail = pivot(Vector3(0, -0.02, -0.14), hips)
	_scout = pivot(Vector3(0.202, 0.706, 0.0), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-windup_blend * 1.2 - attack_kick * 0.5 + step * 0.4, 0, -0.1)
	var blade_len := 1.0 + windup_blend * 0.6 + attack_kick * 0.4
	var t := cast_t()
	var w := cast_env()
	var lift := 0.0
	var eye := 2.0
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Peck Swarm: a falconer's release, upright: the right arm flung
			# up high, then whipped down to point at the target, the left arm
			# swept back behind her; the shells push off.
			var go := ease01(t / 0.08)
			var whip := ease01((t - 0.03) / 0.09)
			torso.rotation.y += 0.3 * go * w
			torso.rotation.x += 0.12 * whip * w
			leg_r.rotation.x -= 0.25 * go * w
			leg_l.rotation.x += 0.15 * go * w
			_arm(arm_r, Vector3(lerpf(-2.7, -1.45, whip), 0.0, -0.1), go * w)
			_arm(arm_l, Vector3(0.75, 0.0, 0.3), go * w)
			lift = 0.1 * go * w
			eye += 3.0 * w
		"W":
			# Scatter: a sideways break, the body thrown over to her left,
			# both arms flung out flat to that side, the right leg kicked out
			# the other way and the head ducked; every shell blown far off.
			var burst := ease01(t / 0.08)
			torso.rotation.z += 0.5 * burst * w
			torso.rotation.y += 0.3 * burst * w
			hips.position.x += 0.08 * burst * w
			leg_r.rotation.z = -0.45 * burst * w
			leg_l.rotation.z = 0.05 * burst * w
			_arm(arm_l, Vector3(-0.2, 0.0, 1.5), burst * w)
			_arm(arm_r, Vector3(-1.3, 0.0, 1.0), burst * w)
			head.rotation.x += 0.25 * burst * w
			lift = 0.17 * burst * w
			eye += 4.0 * w
		"E":
			# Reform: curled tight into a crouch, arms wrapped in, head down,
			# the shells snapping back flat against her.
			var curl := ease01(t / 0.08)
			hips.position.y -= (0.05 * curl * w) * (1.0 - move_blend)
			torso.rotation.x += 0.65 * curl * w
			head.rotation.x += 0.4 * curl * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, curl * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.2, curl * w)
			_arm(arm_l, Vector3(-1.0, 0.0, -0.8), curl * w)
			_arm(arm_r, Vector3(-1.0, 0.0, 0.8), curl * w)
			lift = -0.025 * curl * w
			blade_len *= 1.0 - 0.5 * curl * w
			eye += 1.0 * w
		"R":
			# Flock Strike: a deep side-on lunge, right shoulder leading, both
			# arms flung straight out sideways so they make one line front to
			# back through the turned body; blades at full length, the shells
			# lifted off in a cloud and every eye blazing.
			var strike := ease01(t / 0.1)
			hips.position.y -= (0.05 * strike * w) * (1.0 - move_blend)
			hips.rotation.y += 0.3 * strike * w
			torso.rotation.y += 1.0 * strike * w
			torso.rotation.x += 0.15 * strike * w
			head.rotation.y -= 1.0 * strike * w
			leg_l.rotation.z = 0.4 * strike * w
			leg_r.rotation.z = -0.3 * strike * w
			_arm(arm_r, Vector3(0.0, 0.0, -1.5), strike * w)
			_arm(arm_l, Vector3(0.0, 0.0, 1.5), strike * w)
			blade_len += 0.8 * strike * w
			lift = 0.2 * strike * w
			eye += 6.0 * w
	# The drones reporting in: her shells flick out with each twitch.
	var f := flourish()
	if f > 0.0:
		lift += 0.07 * absf(roundf(sin(TAU * 4.0 * flourish_t()) * 1.5) / 1.5) * f
		eye += 1.5 * f
	for b in _blades:
		b.scale = Vector3(1, blade_len, 1)
	for i in _shells.size():
		var p: Node3D = _shells[i]
		p.position.z = 0.15 + lift * (1.0 + float(i % 3) * 0.5)
	for m in _eye_mats:
		m.emission_energy_multiplier = eye + sin(time * 4.0) * 0.4
	_visor_mat.emission_energy_multiplier = eye
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## The shells drift off her one by one as she spins down, and the forearm
## blades fold away.
func _death_extra(d: float) -> void:
	for i in _shells.size():
		var p: Node3D = _shells[i]
		var off := ease01((d - 0.05 * float(i % 4)) / 0.6)
		p.position.z = 0.15 + 0.22 * off * (1.0 + float(i % 3) * 0.4)
	for b in _blades:
		b.scale = Vector3(1, lerpf(1.0, 0.15, ease01(d / 0.4)), 1)
