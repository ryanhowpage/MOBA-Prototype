extends "res://entities/models/meridian.gd"
## Star Atlas, a skin for Meridian: a wide hat over the sealed helmet, a long
## coat sewn with gold constellations, and a globe with its ring on the staff.
## Three small planets circle the waist on the old globe-grid (_grid). The
## pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The wide hat. Tips about X (plus is over the face).
var _globe: Node3D  ## The globe at the head of the staff. Turns about Y; it can roll off.
var _globe_ring: Node3D  ## The gold ring round the globe with its two small moons.
var _coat_l: Node3D  ## Left front tail of the coat. Swings about X and Z.
var _coat_r: Node3D  ## Right front tail.
var _coat_b: Node3D  ## The back of the coat, shoulders to shin. Swings about X.
var _lines: Array[Node3D] = []  ## The gold constellations: left tail, right tail, back high, back middle, back low. Scale to 0 and one goes out.
var _pages: Array[Node3D] = []  ## Two loose pages at the left hip. Flutter about X and Z.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.09, 0), head)
	_globe = pivot(Vector3(0, 1.44, 0), _staff)
	_globe_ring = pivot(Vector3(0, 1.44, 0), _staff)
	_coat_l = pivot(Vector3(0.12, 0.12, 0.1), hips)
	_coat_r = pivot(Vector3(-0.12, 0.12, 0.1), hips)
	_coat_b = pivot(Vector3(0, 0.7, -0.17), torso)
	_lines.append(pivot(Vector3(0.1, -0.35, 0.1), _coat_l))
	_lines.append(pivot(Vector3(-0.1, -0.35, 0.1), _coat_r))
	_lines.append(pivot(Vector3(0, -0.22, -0.06), _coat_b))
	_lines.append(pivot(Vector3(0, -0.62, -0.14), _coat_b))
	_lines.append(pivot(Vector3(0, -1.02, -0.24), _coat_b))
	for i in 2:
		_pages.append(pivot(Vector3(0.2, 0.08 - 0.03 * i, 0.06 - 0.12 * i), hips))
	acts_recall = true
	death_style = "crumple"
	stride = 0.53
	foot_lift = 0.13


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		_staff.position = Vector3(0, -0.04, 0)
		_globe.position = Vector3(0, 1.44, 0)
		_hat.position = Vector3(0, 0.09, 0)
		for line in _lines:
			line.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var relaxed := 1.0 - ease01(3.0 * maxf(spell, maxf(attack_kick, windup_blend)))
	var read := idle_weight() * relaxed
	var run := minf(stride_scale, 1.0)
	var sway := sin(time * 1.8)
	var lag := gait_wave(-0.7)
	var f := flourish_t()
	var reach := flourish() * (1.0 - smoothstep(0.63, 0.81, f))
	var spin := smoothstep(0.19, 0.49, f)
	var laugh := flourish() * smoothstep(0.62, 0.73, f)
	var chuckle := laugh * sin(f * 47.0)
	var glance := sin(time * 1.6)
	# Bring the globe down to the free glove, brake it, then rock back.
	hips.position.x -= 0.082 * read
	torso.rotation += Vector3(0.17 * read - 0.34 * laugh + 0.1 * chuckle, 0.26 * read - 0.42 * reach, 0.18 * read - 0.12 * reach)
	head.rotation += Vector3((0.19 + 0.12 * glance) * read - 0.51 * reach - 0.65 * laugh, 0.39 * read - 0.82 * reach, -0.19 * read + 0.11 * chuckle)
	_arm(arm_l, Vector3(-1.22 + 0.13 * sway, -0.23, -0.31), read)
	_arm(arm_l, Vector3(-2.11 + 0.22 * sin(f * 17.0), -0.03, -0.31), reach)
	_arm(arm_l, Vector3(0.63 * step, 0, 0.19), run * relaxed)
	_arm(arm_r, Vector3(-0.32 - 0.51 * lag, 0, -0.28 - 0.22 * run * cos(gait_phase)), relaxed)
	_arm(arm_r, Vector3(-0.14, 0, -0.5), reach)
	var pole := Vector3(0.04 + 0.29 * lag, 0, -0.08 + 0.17 * run * cos(gait_phase))
	_point(pole.lerp(Vector3(0.7, 0, -0.31), reach), relaxed)
	# Slide the palm on the shaft during the load-bearing half of the stride.
	var hand := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	var axis := (hand.basis * _staff.basis).y
	var height := 0.76 + 0.24 * run * maxf(0.0, -cos(gait_phase))
	_staff.position += _staff.basis.y * clampf(height - (hand * _staff.position).y / maxf(axis.y, 0.6), -0.51, 0.25) * relaxed
	_globe.rotation = Vector3(0, time * 0.7 + TAU * 2.0 * spin - 0.7 * reach * maxf(0.0, f - 0.49) * 3.0, 0)
	_globe_ring.rotation = Vector3(0.42 + 0.12 * sway, -time * 0.9 + TAU * spin, 0.3)
	_hat.rotation = Vector3(0.04 * sway - 0.12 * chuckle, 0, 0.07 * lag)
	_tails(time, run, lag, spell + attack_kick)


func _point(angle: Vector3, w: float) -> void:
	_aim_pole((hips.basis * torso.basis).inverse() * Basis.from_euler(angle), w)


func _tails(t: float, run: float, lag: float, gust: float) -> void:
	var air := sin(t * 1.6)
	_coat_l.rotation = Vector3(-0.32 * maxf(0.0, lag) + 0.05 * air, 0, 0.08 + 0.16 * run + 0.13 * gust)
	_coat_r.rotation = Vector3(0.32 * minf(0.0, lag) - 0.05 * air, 0, -0.08 - 0.16 * run - 0.13 * gust)
	_coat_b.rotation = Vector3(0.08 + 0.42 * run + 0.08 * air + 0.24 * gust, 0.16 * lag, 0.13 * lag)
	for i in 2:
		_pages[i].rotation = Vector3(0.47 * run + 0.18 * sin(t * 4.1 + i * 2.0) + 0.31 * gust, 0, 0.19 + 0.14 * cos(t * 2.6 + i))


func _recall_pose(w: float) -> void:
	if fx != null:
		fx.visible = true
	if not props.has("chart"):
		return
	var chart: Node3D = props["chart"]
	var star: Node3D = props["chart/star"]
	chart.visible = w > 0.0
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var draw := smoothstep(0.05, 1.45, t)
	var find := smoothstep(1.32, 2.31, t)
	var tap := smoothstep(2.37, 2.73, t)
	var light := sin(PI * smoothstep(2.71, 3.37, t))
	var tip := sin(PI * smoothstep(3.09, 3.98, t))
	var enter := 1.0 - smoothstep(1.22, 2.24, left)
	var thin := 1.0 - smoothstep(1.2, 1.81, left)
	var fold := 1.0 - smoothstep(0.62, 1.19, left)
	var lift := 1.0 - smoothstep(0.0, 0.84, left)
	var trace := sin(PI * draw)
	var search := sin(t * 4.1) * (1.0 - tap)
	chart.scale = Vector3(0.04 + 0.96 * draw - 0.93 * fold, 0.08 + 0.92 * smoothstep(0.0, 0.69, t) - 0.52 * lift, 1) * maxf(0.001, w)
	chart.position = Vector3(-0.52 * (1.0 - draw), 0.24 + 0.05 * sin(t * 2.1) + 1.41 * lift, -0.18 * lift)
	chart.rotation = Vector3(-0.16 + 0.16 * enter, 0.48 * lift, -0.11 * trace + 0.21 * lift)
	star.scale = Vector3.ONE * (0.12 + tap * (1.23 + 0.21 * sin(t * 5.0)) + 1.58 * light)
	star.rotation.z = PI * tap + 0.24 * sin(3.0 * t)
	hips.position.z += 0.61 * enter * w
	hips.position.y -= 0.07 * sin(enter * PI) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.09 + 0.18 * tip + 0.19 * enter, -0.39 + 0.63 * draw - 0.48 * find + 0.11 * search, 0.1 * trace), w)
	head.rotation = head.rotation.lerp(Vector3(0.17 + 0.19 * search + 0.28 * tip - 0.22 * light, 0.48 * search + 0.21 * trace, -0.14 * light), w)
	_arm(arm_r, Vector3(-0.48 - 0.35 * trace, 0, -0.34 - 0.14 * search), w)
	_point(Vector3(0.27 + 0.22 * sin(5.0 * PI * draw) * trace, 0, 0.11 - 0.79 * trace), w)
	var point := find * (1.0 - smoothstep(2.82, 3.21, t))
	_arm(arm_l, Vector3(-0.19 - 0.62 * point - 1.98 * tip - 0.48 * enter, 0.43 * point, 0.24 - 0.54 * point - 0.41 * tip), w)
	_hat.rotation.x = lerpf(_hat.rotation.x, 0.63 * tip, w)
	leg_l.rotation.x -= 0.51 * sin(PI * enter) * w
	leg_r.rotation.x += 0.36 * enter * w
	_tails(t, enter * w, trace * w, light * w)
	# Flatten into the chart plane first, then disappear inside its lines.
	var vanish := smoothstep(0.52, 1.0, thin) * w
	hips.scale = Vector3(1.0 - 0.999 * vanish, 1.0 - 0.999 * vanish, 1.0 - 0.999 * thin * w)
	if fx != null:
		fx.visible = vanish < 0.92


func _death_extra(d: float) -> void:
	var sit := smoothstep(0.04, 0.47, d)
	var slump := smoothstep(0.4, 0.77, d)
	var slide := smoothstep(0.48, 0.8, d)
	hips.position = Vector3(-0.09 * sit, 1.02 - 0.79 * sit, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(-0.23 * sit + 0.52 * slump, 0, 0.24 * sit)
	head.rotation = Vector3(0.43 * slump, 0, -0.13 * sit)
	leg_l.rotation = Vector3(-1.38 * sit, 0, 0.31 * sit)
	leg_r.rotation = Vector3(-1.31 * sit, 0, -0.19 * sit)
	arm_l.rotation = Vector3(-1.16 + 0.66 * sit, 0, 0.33)
	arm_r.rotation = Vector3(-0.27 - 0.96 * sit, 0, -0.14)
	_point(Vector3(-0.21 * sit, 0, -0.09 * sit), 1.0)
	var hand := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	_staff.position = _staff.basis.y * (0.76 - hand.origin.y / (hand.basis * _staff.basis).y.y)
	_hat.rotation = Vector3(0.86 * slide, 0, 0.21 * slide)
	_hat.position += Vector3(0, -0.13, 0.11) * slide
	_coat_l.rotation = Vector3(-1.28 * sit, 0, 0.28 * sit)
	_coat_r.rotation = Vector3(-1.24 * sit, 0, -0.27 * sit)
	_coat_b.rotation = Vector3(0.37 * sit, 0, -0.11 * sit)
	for i in 5:
		var start := 0.31 + 0.11 * i
		_lines[4 - i].scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(start, start + 0.09, d))
	for page in _pages:
		page.rotation = Vector3(0.41, 0, 0.53) * sit
	_grid.rotation = Vector3(0, 2.0 * sit, 0)
	_globe_ring.rotation = Vector3(0.42 + 0.49 * sit, -2.4 * sit, 0.3)
	# Slip out of the ring, bounce once and roll past the boots.
	var fall := clampf((d - 0.35) / 0.42, 0.0, 1.0)
	var roll := 1.0 - pow(1.0 - clampf((d - 0.77) / 0.22, 0.0, 1.0), 2.0)
	var pole := hand * _staff.transform
	var ball := pole * Vector3(0, 1.44, 0)
	ball.x -= 0.41 * fall
	ball.z += 0.26 * fall + 0.71 * roll
	ball.y = lerpf(ball.y, 0.2, fall * fall) + 0.12 * sin(PI * smoothstep(0.77, 0.88, d))
	_globe.position = pole.affine_inverse() * ball
	_globe.rotation = Vector3(2.9 * fall + 5.0 * roll, 2.0 * sit, 2.8 * fall)


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	for line in _lines:
		line.scale = Vector3.ONE
	if props.has("chart"):
		props["chart"].visible = false
