extends ChampionModel
## Kite, Marksman: a small, quick figure with one arm always raised to steer,
## a drone rack on the back and three diamond drones with mint eyes circling.
## Mint afterburn streaks flare at the heels when moving. On an attack one
## drone darts forward. Each spell has its own hand-made pose:
##   Q Drone Volley: the steering arm snaps down at the target and the three
##                   drones line up in a column along the shot.
##   W Boost Pack: a speed-skater crouch, arms swept back, heel jets blazing,
##                 drones tucked in behind her.
##   E Recoil Blast: a palm shove that rocks her back on her rear leg, the
##                   drones blown outward.
##   R Swarm Barrage: wide stance, steering arm thrust up at the zone, the
##                    drones climbing high overhead and dipping in turn.

var _drones: Array[Node3D] = []
var _streaks: Array[MeshInstance3D] = []
var _orbit := 0.0
var _dart := 0
var _antenna: Node3D  # whip aerial on the right ear cup
var _tail_l: Node3D  # kite tails under the drone rack
var _tail_r: Node3D
var _ribbons: Array[Node3D] = []  # a short tail under each drone


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	humanoid({"hip": 0.82, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.48, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.09, "arm_len": 0.52})
	# Small and quick: fast breaths and a busy sway, a skater's low lean
	# into the run, looking about while her drones circle. Shots barely move
	# her; every spell starts with a little hop.
	motion_style({
		"breath_rate": 3.3, "breath": 1.3, "sway_rate": 2.0, "sway": 1.0,
		"fidget": "look", "fidget_every": 6.0, "fidget_len": 1.6,
		"bounce": 0.7, "swagger": 0.9, "nod": 0.2, "crouch": 0.4, "tilt": 0.1,
		"atk_lean": 0.1, "atk_twist": -0.3, "atk_recoil": 0.1, "atk_follow": 5.2,
		"cast_snap": 3.4, "cast_accent": "hop", "cast_amp": 1.0,
	})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["chest", "shoulders", "shins"])
	part(box(0.18, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.37, 0.04, 0.23), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Drone rack on the back: three empty cradles.
	part(box(0.4, 0.45, 0.08), mat_trim, Vector3(0, 0.45, -0.16), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.08, 0.02, 0.06), mat_tint, Vector3(-0.12 + i * 0.12, 0.62, -0.21), Vector3.ZERO, Vector3.ONE, torso)
	# Afterburn streaks at the heels.
	var streak_mat := DarkRelay.glow_mat(tint, 2.0)
	for leg in [leg_l, leg_r]:
		_streaks.append(part(cyl(0.035, 0.0, 0.3, 6), streak_mat, Vector3(0, -0.78, -0.18), Vector3(-80, 0, 0), Vector3.ONE, leg))
	# Three diamond drones.
	for i in 3:
		var d := pivot(Vector3(0, 1.3, 0))
		var body := pivot(Vector3(0.75, 0, 0), d)
		part(sphere(0.13, 4), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.7, 1.3), body)
		part(sphere(0.035, 6), mat_core, Vector3(0, 0, 0.14), Vector3.ZERO, Vector3.ONE, body)
		_drones.append(d)
	# Hanging pieces of the sculpted mesh (kept last, so no other node moves).
	_antenna = pivot(Vector3(-0.172, 0.03, -0.045), head)
	_tail_l = pivot(Vector3(0.135, 0.235, -0.205), torso)
	_tail_r = pivot(Vector3(-0.135, 0.235, -0.205), torso)
	for d in _drones:
		_ribbons.append(pivot(Vector3(-0.2, -0.01, 0), d.get_child(0)))


func on_attack() -> void:
	super.on_attack()
	_dart = (_dart + 1) % 3


func _pose(delta: float) -> void:
	pose_humanoid()
	# Left arm raised, steering the swarm.
	arm_l.rotation = Vector3(-2.4 - windup_blend * 0.3, 0, 0.3)
	var burn := move_blend
	_orbit += delta * (1.4 + cast_pulse * 2.0 + move_blend * 0.8)
	for i in _drones.size():
		var d := _drones[i]
		d.rotation = Vector3(0.0, _orbit + TAU * i / 3.0, 0.0)
		d.position = Vector3(0.0, 1.3 + sin(time * 3.0 + i * 2.0) * 0.1, 0.0)
		d.scale = Vector3.ONE
		if i == _dart and attack_kick > 0.0:
			# The attacking drone dives toward the front.
			d.rotation.y = lerp_angle(d.rotation.y, -PI * 0.5, attack_kick)
			d.scale = Vector3.ONE * (1.0 + attack_kick * 0.8)
	# Look flourish: the steering hand turns with her gaze and the drones
	# climb to follow it.
	var steer := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	arm_l.rotation.y += 0.4 * sin(TAU * (motion.fidget_t(time) if motion != null else 0.0)) * steer
	for d in _drones:
		d.position.y += 0.12 * steer
	if cast_pulse > 0.0:
		burn = maxf(burn, _cast_pose())
	for s in _streaks:
		var f := burn * (0.8 + sin(time * 30.0) * 0.2)
		s.scale = Vector3(1, maxf(f, 0.01), 1)
		s.visible = burn > 0.05
	# The poses scale a drone's pivot to move it in and out. The drone itself
	# keeps its shape and only grows or shrinks a little.
	for d in _drones:
		var size := 1.0 + (d.scale.x - 1.0) * (0.6 if d.scale.x < 1.0 else 0.3)
		(d.get_child(0) as Node3D).scale = Vector3.ONE * size / d.scale


## The ability poses, over the walk and idle. Drones orbit pivots at the
## model's center; rotation.y = -PI/2 puts one straight ahead. Returns how
## hard the heel afterburners fire.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Drone Volley: the steering arm snaps down to point at the target
			# and all three drones line up in a column along the shot.
			var snap := ease01(t / 0.1)
			_arm(arm_l, Vector3(-1.6, 0.0, 0.05), snap * w)
			_arm(arm_r, Vector3(0.5, 0.0, -0.3), w)
			torso.rotation.x += 0.15 * snap * w
			torso.rotation.y -= 0.3 * snap * w
			leg_l.rotation.x -= 0.3 * w
			leg_r.rotation.x += 0.2 * w
			for i in _drones.size():
				var d := _drones[i]
				d.rotation.y = lerp_angle(d.rotation.y, -PI * 0.5, snap * w)
				d.position.y = lerpf(d.position.y, 1.05, snap * w)
				var r := 1.0 + (0.35 + 0.55 * i) * snap * w
				d.scale = Vector3(r, 1.0, r)
			return 0.0
		"W":
			# Boost Pack: drops into a speed-skater crouch, arms swept back,
			# heel jets blasting; the drones tuck in tight behind her.
			var pop := ease01(t / 0.1)
			hips.position.y -= 0.13 * pop * w
			torso.rotation.x += 0.5 * pop * w
			head.rotation.x -= 0.35 * pop * w
			leg_l.rotation.x -= 0.35 * pop * w
			leg_r.rotation.x += 0.35 * pop * w
			_arm(arm_l, Vector3(0.85, 0.0, 0.25), pop * w)
			_arm(arm_r, Vector3(0.85, 0.0, -0.25), pop * w)
			for i in _drones.size():
				var d := _drones[i]
				d.rotation.y = lerp_angle(d.rotation.y, PI * 0.5 + (i - 1) * 0.5, pop * w)
				d.position.y = lerpf(d.position.y, 0.95 + 0.12 * i, pop * w)
				var r := 1.0 - 0.6 * pop * w
				d.scale = Vector3(r, 1.0, r)
			return 2.5 * pop * w
		"E":
			# Recoil Blast: the right palm shoves out and the kick rocks her
			# back on a braced rear leg; the drones are blown outward.
			var blast := ease01(t / 0.08)
			var rock := ease01((t - 0.05) / 0.12)
			_arm(arm_r, Vector3(-1.55, 0.0, 0.05), blast * w)
			_arm(arm_l, Vector3(0.7, 0.0, 0.5), blast * w)
			torso.rotation.x -= 0.32 * rock * w
			head.rotation.x += 0.2 * rock * w
			hips.position.z -= 0.06 * rock * w
			leg_l.rotation.x -= 0.25 * rock * w
			leg_r.rotation.x += 0.45 * rock * w
			for i in _drones.size():
				var d := _drones[i]
				var r := 1.0 + 1.1 * blast * w
				d.scale = Vector3(r, 1.0, r)
				d.position.y += 0.15 * blast * w
			return 0.8 * blast * w
		"R":
			# Swarm Barrage: a wide stance, the steering arm thrust up and
			# forward at the zone, the right flung out; the drones climb high
			# over the target, wheel fast and dip in turn as they strafe.
			var go := ease01(t / 0.12)
			hips.position.y -= 0.08 * go * w
			leg_l.rotation.z = 0.2 * go * w
			leg_r.rotation.z = -0.2 * go * w
			torso.rotation.x -= 0.12 * go * w
			head.rotation.x -= 0.45 * go * w
			_arm(arm_l, Vector3(-2.15, 0.0, 0.0), go * w)
			_arm(arm_r, Vector3(-0.2, 0.0, -1.35), go * w)
			for i in _drones.size():
				var d := _drones[i]
				var wheel := -PI * 0.5 + sin(time * 7.0 + TAU * i / 3.0) * 0.8
				d.rotation.y = lerp_angle(d.rotation.y, wheel, go * w)
				var dip := maxf(sin(time * 14.0 + i * 2.1), 0.0) * 0.4
				d.position.y = lerpf(d.position.y, 2.4 - dip, go * w)
				var r := 1.0 + 0.9 * go * w
				d.scale = Vector3(r, 1.0, r)
			return 0.5 * go * w
	return 0.0
