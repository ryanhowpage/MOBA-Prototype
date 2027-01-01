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
	acts_entrance = true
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


## Bank under the steering hand and whistle the drones into a rising echelon.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var bank := smoothstep(0.11, 0.45, t)
	var snap := smoothstep(0.19, 0.48, t)
	var lean_out := 0.06 * sin(5.0 * (t - 0.45))
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.43, 0, 0.23), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.16, 0, -0.46), w)
	hips.position.y -= hip_height * (1.0 - cos(0.48 * w))
	torso.rotation += Vector3(0.25 - 0.16 * bank, -0.28 * bank, 0.37 * bank + lean_out) * w
	head.rotation += Vector3(-0.25, 0.46, -0.27) * bank * w
	_arm(arm_l, Vector3(-1.14 - 1.58 * snap, 0, 0.58), w)
	_arm(arm_r, Vector3(0.42, 0, -0.46 - 1.02 * bank), w)
	for i in _drones.size():
		var gather := smoothstep(0.14 + 0.06 * i, 0.48 + 0.06 * i, t)
		var height := 1.04 + 0.43 * i + 0.045 * sin(t * 6.0 - i)
		_formation(i, 0.47 * (i - 1), height, 1.34, gather * w, t, 0.0)
	_tail_r.rotation.z -= 0.48 * (bank - smoothstep(0.32, 0.69, t)) * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-2.4 - windup_blend * 0.3, 0, 0.3)
	var burn := move_blend
	var steer := flourish() if time > 0.0 else 0.0
	var scan := sin(TAU * flourish_t()) * steer
	var load_up := windup_blend * (1.0 - ease01(attack_kick * 3.0))
	var hit := ease01(attack_kick * 1.42) * ease01((1.0 - attack_kick) * 5.5)
	var flick := sin(PI * attack_kick)
	if time > 0.0:
		arm_l.rotation.x += 0.11 * sin(time * 3.3) + 0.18 * step + 0.86 * hit
		arm_l.rotation.y += 0.54 * scan
		arm_l.rotation.z += 0.26 * steer + 0.22 * flick
		arm_r.rotation.z -= 0.16 * move_blend + 0.26 * load_up
		torso.rotation += Vector3(0.12 * move_blend - 0.11 * load_up + 0.21 * hit,
				0.21 * load_up - 0.24 * hit, -0.09 * step + 0.09 * scan)
		head.rotation.x -= 0.09 * move_blend + 0.09 * hit
	_orbit = time * 1.4
	for i in _drones.size():
		var d := _drones[i]
		d.rotation = Vector3(0.0, _orbit + TAU * i / 3.0, 0.0)
		d.position = Vector3(0.0, 1.3 + sin(time * 3.0 + i * 2.0) * 0.1, 0.0)
		d.scale = Vector3.ONE
		if time > 0.0:
			d.position.y += (0.19 + 0.11 * sin(time * 5.0 + i)) * steer
			d.position.z -= 0.23 * move_blend
			d.rotation.x = 0.14 * sin(time * 3.0 + i * 2.0) + 0.21 * move_blend
			if i == (_dart + 1) % 3:
				d.position.y += 0.31 * load_up
			if i == _dart and attack_kick > 0.0:
				var elapsed := (1.0 - attack_kick) / motion.atk_follow
				var dart := ease01(elapsed / 0.054) * ease01(attack_kick * 2.25)
				d.position.y += 0.31 * (1.0 - ease01(elapsed / 0.054))
				_formation(i, 0, 1.12, 1.95, dart, elapsed)
	if cast_pulse > 0.0:
		burn = maxf(burn, _cast_pose())
	if time > 0.0:
		if act == "recall" and act_t < 0.35 and not dying:
			# Reach out, hook the handle up and pull it back across the chest.
			var beckon := ease01(act_t / 0.065) * (1.0 - ease01((act_t - 0.21) / 0.14))
			var pull := ease01((act_t - 0.065) / 0.125)
			_arm(arm_l, Vector3(-1.52 - 1.16 * pull, -0.76 * pull, 0.12), beckon)
			torso.rotation = torso.rotation.lerp(Vector3(0.18 - 0.31 * pull, -0.34 + 0.72 * pull, 0.08), beckon)
			head.rotation.y -= 0.28 * pull * beckon
		_streamers(burn, flick)
	for s in _streaks:
		var f := burn * (0.8 + sin(time * 30.0) * 0.2)
		s.scale = Vector3(1, maxf(f, 0.01), 1)
		s.visible = burn > 0.05
	# The poses scale a drone's pivot to move it in and out. The drone itself
	# keeps its shape and only grows or shrinks a little.
	for d in _drones:
		var size := 1.0 + (d.scale.x - 1.0) * (0.6 if d.scale.x < 1.0 else 0.3)
		(d.get_child(0) as Node3D).scale = Vector3.ONE * size / d.scale


func _streamers(burn: float, flick: float) -> void:
	var rush := minf(burn, 1.0)
	var whip := sin(time * 7.4) * 0.08 + 0.19 * step
	_antenna.rotation = Vector3(-0.32 * rush + whip + 0.38 * flick, 0, -0.14 * sin(time * 4.3))
	var lift := 0.28 + 0.78 * rush + 0.12 * flick
	_tail_l.rotation = Vector3(lift + 0.12 * sin(time * 5.7), 0, 0.32 + whip)
	_tail_r.rotation = Vector3(lift + 0.15 * sin(time * 5.7 - 1.2), 0, -0.32 + whip)
	for i in _ribbons.size():
		var wave := sin(time * 8.0 - i * 2.1)
		_ribbons[i].rotation = Vector3(0.2 * wave, -0.42 - 0.22 * wave,
				-0.25 - 0.38 * rush - 0.22 * flick)


## Hold the turn direction chosen at launch through the return to orbit.
## A moving angle crossing the back of the circle must not reverse a turn.
func _formation(i: int, yaw: float, height: float, radius: float, weight: float, elapsed: float, heading := -PI * 0.5) -> void:
	var drone := _drones[i]
	var origin := _orbit - elapsed * 1.4 + TAU * i / 3.0
	var turn := angle_difference(origin, heading) + yaw - elapsed * 1.4
	var offset := angle_difference(_orbit + TAU * i / 3.0, drone.rotation.y)
	drone.rotation.y += (turn - offset) * weight
	drone.position.y = lerpf(drone.position.y, height, weight)
	drone.scale = drone.scale.lerp(Vector3(radius, 1, radius), weight)


func _cast_pose() -> float:
	var t := cast_t()
	var w := ease01(t / 0.16) * cast_env()
	var follow := sin(PI * t)
	var elapsed := cast_len * t
	match cast_key:
		"Q":
			# Called home early: the column breaks up as she beckons.
			if act == "recall" and act_t <= elapsed + 0.001:
				w *= 1.0 - ease01(act_t / 0.15)
			# Cut the handle down, then draw it sideways as the column fires.
			_arm(arm_l, Vector3(-1.68 + 0.22 * follow, 0, 0.06 + 0.24 * follow), w)
			_arm(arm_r, Vector3(0.54, 0, -0.55), w)
			torso.rotation += Vector3(0.23, -0.24, 0.08) * w
			for i in _drones.size():
				var surge := sin(PI * clampf((t - 0.07 * i) / 0.65, 0.0, 1.0))
				_formation(i, 0, 1.07 + 0.075 * i, 1.02 + 0.61 * i + 0.28 * surge, w, elapsed)
			return 0.0
		"W":
			if time > 0.0:
				# Send the wedge ahead. The pointing hand leads the shoulder.
				var point := ease01(elapsed / 0.06) * (1.0 - ease01((elapsed - 0.22) / 0.18))
				var lean_in := ease01(elapsed / 0.12) * cast_env()
				var turn := clampf(cast_yaw * 0.55, -0.85, 0.85)
				torso.rotation = torso.rotation.lerp(Vector3(0.32, turn, -0.12), lean_in)
				head.rotation.y += (cast_yaw - turn) * 0.42 * point
				head.rotation.x -= 0.26 * lean_in
				_arm(arm_l, Vector3(-1.57 - 0.32 * lean_in, cast_yaw - turn * lean_in, 0.0), point)
				_arm(arm_r, Vector3(0.72, 0, -0.5), lean_in)
				for i in _drones.size():
					var side := float(i - 1)
					_formation(i, side * 0.48, 1.25 + 0.16 * follow,
							2.22 - 0.72 * absf(side), w, elapsed, cast_yaw - PI * 0.5)
				return lean_in
			return 0.0
		"E":
			# Palm first, then the shoulders recoil against the planted heel.
			var rock := ease01((t - 0.08) / 0.22) * w
			_arm(arm_r, Vector3(-1.57 + 0.35 * rock, 0, -0.05), w)
			_arm(arm_l, Vector3(0.57, 0, 0.94), w)
			torso.rotation.x -= 0.38 * rock
			head.rotation.x += 0.24 * rock
			hips.position.z -= 0.08 * rock
			leg_l.rotation.x -= 0.26 * rock
			leg_r.rotation.x += 0.42 * rock
			for i in _drones.size():
				var drone := _drones[i]
				var r := 2.05 - 0.37 * follow
				drone.scale = drone.scale.lerp(Vector3(r, 1, r), w)
				drone.position.y += (0.24 + 0.23 * sin(TAU * t + i * 2.1)) * w
			return 0.8 * w
		"R":
			# Raise the handle and sweep a high fan across the barrage zone.
			leg_l.rotation.z += 0.31 * w
			leg_r.rotation.z -= 0.31 * w
			torso.rotation += Vector3(-0.16, -0.31 * sin(TAU * t), 0.11) * w
			head.rotation.x -= 0.41 * w
			_arm(arm_l, Vector3(-2.74, 0, 0.38 + 0.42 * follow), w)
			_arm(arm_r, Vector3(-0.27, 0, -1.46), w)
			for i in _drones.size():
				var dip := sin(PI * clampf((t - 0.13 - i * 0.16) / 0.31, 0.0, 1.0))
				var sweep := (i - 1) * 0.72 + 0.33 * sin(TAU * t)
				_formation(i, sweep, 2.38 - 0.68 * dip, 1.5 + 0.64 * dip, w, elapsed)
			return 0.5 * w
	return 0.0


func _death_extra(d: float) -> void:
	# The rack falls with Kite. The drones coast independently, lose power
	# one by one and skip on the ground outside her landing path.
	var body := Transform3D(basis, Vector3(0, position.y, 0))
	var start := time - d * DEATH_TIME
	var still := ease01(d / 0.65)
	var release := ease01((d - 0.38) / 0.42)
	_arm(arm_l, Vector3(-1.1, 0, 0.16), release)
	_arm(arm_r, Vector3(0.74, 0, -0.12), release)
	hips.position.y = lerpf(hips.position.y, hip_height - 0.25, still)
	torso.rotation = torso.rotation.lerp(Vector3(0.12, 0, 0), still)
	_antenna.rotation = Vector3(-0.48 * sin(d * 19.0) * (1.0 - still), 0, 0.3 * still)
	_tail_l.rotation = Vector3(0.75 * still, 0, 0.26 * still)
	_tail_r.rotation = Vector3(0.63 * still, 0, -0.3 * still)
	for i in _drones.size():
		var p := clampf((d - 0.08 - 0.09 * i) / 0.52, 0.0, 1.0)
		var coast := 1.0 - (1.0 - p) * (1.0 - p)
		var lead := lerp_angle(start * 1.4, -PI * 0.5, coast) if p < 1.0 else -PI * 0.5
		var a := lead + TAU * i / 3.0 + 0.36 * sin(PI * coast)
		var radius := 0.75 + (0.63 + 0.14 * i) * coast
		var height := 1.3 + 0.1 * sin(start * 3.0 + i * 2.0)
		var drop := minf(p / 0.74, 1.0)
		var skip := sin(PI * clampf((p - 0.74) / 0.26, 0.0, 1.0))
		var y := lerpf(height, 0.105, drop * drop) + 0.12 * skip
		var spin := Basis(Vector3.UP, a)
		var tilt := 0.65 * sin(PI * p) - 0.22 * skip
		var orient := spin * Basis(Vector3.RIGHT, tilt)
		var center := spin * Vector3(radius, y, 0)
		_drones[i].transform = body.affine_inverse() * Transform3D(orient, center - orient.x * 0.75)
		_ribbons[i].rotation = Vector3(0, 0.45 * sin(PI * p), -1.1 * coast)
