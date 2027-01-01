extends "res://entities/models/sapper.gd"
## Issue Number One, a skin for Sapper (Flagship): pivots of its own. They hold
## parts of the skin's meshes (tools/voyager_meshes/skins/sapper_issue_number_one.py).
## Every form has the same pivots; the first has no cape and no panels yet.

var _cape: Node3D  ## The cape from the shoulders (short in form 2, long in form 3).
var _cape_b: Node3D  ## Its lower half.
var _panel_a: Node3D  ## Three comic panels that hang behind his back (form 3): left,
var _panel_b: Node3D  ## middle,
var _panel_c: Node3D  ## and right.
var _sash: Node3D  ## The bandolier of charges.


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.7, -0.17), torso)
	_cape_b = pivot(Vector3(0, -0.62, -0.1), _cape)
	_panel_a = pivot(Vector3(0.4, 0.62, -0.46), torso)
	_panel_b = pivot(Vector3(0, 1.0, -0.52), torso)
	_panel_c = pivot(Vector3(-0.4, 0.62, -0.46), torso)
	_sash = pivot(Vector3(0, 0.48, 0), torso)
	acts_recall = true


var _start_body: Transform3D
var _start_chest: Vector3
var _start_left: Vector3
var _start_right: Vector3
var _start_grip: float
var _paper_body: MeshInstance3D
var _colors: Dictionary = {}


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_start_body = hips.transform
		_start_chest = torso.rotation
		_start_left = arm_l.rotation
		_start_right = arm_r.rotation
		_start_grip = _hammer.rotation.x
	if time > 0.0:
		arm_l.scale = Vector3.ONE
		if not dying:
			hips.scale = Vector3.ONE
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var calm := 0.0 if stunned or _w_t < 0.85 or _e_t < 1.75 else 1.0 - maxf(cast_env(), maxf(ease01(windup_blend), ease01(attack_kick / 0.54)))
	var swing := gait_wave()
	var lag := gait_wave(-0.78)
	var wind := sin(time * 3.3)
	var f := flourish_t()
	var tap := flourish() * calm
	var knock := tap * (0.5 - 0.5 * cos(4.0 * PI * smoothstep(0.28, 0.78, f)))
	var toss_t := fmod(time, 2.6)
	var tossing := (1.0 - smoothstep(0.84, 1.13, toss_t)) * smoothstep(0.0, 0.13, toss_t) * idle_weight() * (1.0 - tap)
	# Hold the drawing, then redraw it on twos during the lope.
	var frame := floorf(time * 1.28)
	var jitter := sin(4.3 * frame)
	var angle := -0.16
	var carry := -0.94
	var chest := Vector3.ZERO
	var chin := Vector3.ZERO
	var fist := Vector3.ZERO
	match form:
		1:
			var sketch := sin(roundf(gait_phase * 5.0) / 5.0) * run
			chest = Vector3(0.11 + 0.075 * jitter + 0.17 * run, 0.19 * cos(frame * 2.3), 0.11 * jitter + 0.16 * sketch)
			chin = Vector3(0.06 * jitter, -0.32 * sin(frame * 2.8), -0.11 * jitter)
			fist = Vector3(-0.42 - 0.29 * jitter - 0.65 * sketch, 0.12, 0.22)
			angle = -0.25 + 0.19 * jitter + 0.21 * sketch
			carry = -1.13 - 0.25 * jitter
			leg_l.position.y *= 1.0 + 0.32 * calm
		2:
			chest = Vector3(-0.05 + 0.23 * run, -0.25 - 0.18 * swing, -0.07 + 0.07 * lag)
			chin = Vector3(-0.19, 0.25 + 0.13 * wind, 0.09)
			fist = Vector3(-0.26 - 0.69 * swing, -0.26, -0.19 + 0.52 * run)
			angle = -0.41 + 0.34 * swing
			carry = -1.32 - 0.15 * lag
		_:
			chest = Vector3(-0.12 + 0.36 * run, 0.26 - 0.37 * swing, 0.09 + 0.11 * lag)
			chin = Vector3(-0.13 - 0.12 * run, -0.25 + 0.22 * swing, -0.08)
			fist = Vector3(-0.17 - 0.42 * run - 0.98 * swing, -0.11, 0.39 + 0.16 * lag)
			angle = -0.84 + 0.43 * swing
			carry = -1.82 + 0.39 * run
			leg_l.position.y *= 1.0 + 0.38 * calm
			leg_r.position.y *= 1.0 + 0.38 * calm
	torso.rotation = torso.rotation.lerp(chest, calm)
	head.rotation = head.rotation.lerp(chin, calm * (1.0 - tossing))
	_arm(arm_r, Vector3(angle, -0.21, -0.27 - 0.13 * run), calm)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, carry, calm)
	_arm(arm_l, fist, calm * (1.0 - tossing))
	# Look out of the page and tap the helmet twice.
	torso.rotation.y += 0.39 * tap
	head.rotation.y += 0.57 * tap
	head.rotation.z += 0.19 * knock
	_arm(arm_l, Vector3(-2.84, -0.14, 0.14 - 0.42 * knock), tap)
	arm_l.scale.y = 1.0 - 0.46 * tap
	_toss.position = _toss.position.lerp(Vector3(0, -0.06, 0.04), tap)
	_toss.rotation.x *= 1.0 - tap
	var billow := 0.19 if form == 2 else 0.32
	_cape.rotation = Vector3(billow + 0.79 * run + 0.16 * wind - torso.rotation.x, 0, 0.12 * lag)
	_cape_b.rotation = Vector3(0.23 * sin(time * 3.3 - 1.18) + 0.17 * run, 0, 0.15 * gait_wave(-1.2))
	_sash.rotation.z = 0.06 * lag + 0.04 * wind + 0.13 * attack_kick
	_panel(_panel_a, 1.0, run)
	_panel(_panel_b, 0.0, run)
	_panel(_panel_c, -1.0, run)


func _panel(p: Node3D, side: float, run: float) -> void:
	var bob := sin(time * 1.9 + side * 1.7)
	var follow := gait_wave(-1.2 + side * 0.42)
	p.position = Vector3(side * (0.46 + 0.07 * bob) + 0.12 * follow, 1.04 - 0.37 * absf(side) + 0.07 * bob,
		-0.52 - 0.24 * run + 0.09 * follow - 0.14 * cast_env())
	p.rotation = Vector3(-0.17 * run, 0.16 * side, 0.14 * bob - 0.17 * follow)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("page"):
		return
	var page: Node3D = props["page"]
	var turn: Node3D = props["page/turn"]
	var t := recall_t
	var open := smoothstep(0.0, 0.64, t) * w
	var back := smoothstep(0.56, 2.82, t)
	var print_pose := smoothstep(1.6, 3.22, t)
	var flat := smoothstep(2.76, 3.61, t)
	var flip := (1.0 - smoothstep(0.54, 1.49, recall_left)) * w
	var vanish := (1.0 - smoothstep(0.04, 0.57, recall_left)) * w
	page.visible = open > 0.001 and vanish < 0.999
	page.position = Vector3(0, 0.61 * vanish, -0.56 * w)
	page.rotation = Vector3(-1.42 * (1.0 - open) * w, -0.23 * vanish, 0.1 * vanish)
	page.scale = Vector3.ONE * (open * (1.0 - vanish) if page.visible else 1.0)
	turn.visible = flip > 0.001
	turn.scale.x = smoothstep(0.0, 0.39, flip) if turn.visible else 1.0
	turn.rotation.y = 3.13 * flip
	hips.visible = flip < 0.91
	if fx != null:
		fx.visible = print_pose * w < 0.95
	hips.scale = Vector3.ONE
	if w <= 0.0:
		_panel_a.visible = true
		_panel_b.visible = true
		_panel_c.visible = true
		return
	# Two backward steps. Pull the hammer up so it fits the last panel.
	var step_back := sin(t * 6.6) * sin(PI * back)
	var pose := smoothstep(0.8, 2.46, t)
	var flutter := 0.045 * sin(t * 4.3) * flat
	hips.position = hips.position.lerp(Vector3(0.27 * back + 0.05 * step_back,
		hip_height - 0.60 * print_pose + 0.045 * absf(step_back), -0.42 * back - 0.075 * flat), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.39 * step_back, 0, 0.27 * pose), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.39 * step_back, 0, -0.27 * pose), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.11, 0.22, 0.11), w)
	head.rotation = head.rotation.lerp(Vector3(-0.21, -0.27 + flutter, -0.1), w)
	_arm(arm_r, Vector3(-0.32 - 0.69 * pose, -0.11, -0.12), w)
	_arm(arm_l, Vector3(-0.51 - 1.96 * pose, 0.06, 0.32 + 0.08 * pose), w)
	_hammer.rotation.x = lerpf(_hammer.rotation.x, -1.86, w)
	_toss.position = _toss.position.lerp(Vector3(0, -0.06, 0.04), w)
	_toss.rotation.x *= 1.0 - w
	_cape.rotation.x = lerpf(_cape.rotation.x, 0.18 + flutter, w)
	_panel_a.visible = flat * w < 0.62
	_panel_b.visible = _panel_a.visible
	_panel_c.visible = _panel_a.visible
	var small := 1.0 - 0.735 * print_pose * w
	hips.scale = Vector3(small, small, small * (1.0 - 0.89 * flat * w))


# The painted surfaces belong to this sculpt. Keep the team light and the
# animated charge materials on their normal death fade.
func _ink(amount: float) -> void:
	if sculpted == null:
		return
	if _paper_body != sculpted.body:
		_paper_body = sculpted.body
		_colors.clear()
		for i in _paper_body.mesh.get_surface_count():
			var paint := _paper_body.get_surface_override_material(i) as StandardMaterial3D
			if paint != null and paint.vertex_color_use_as_albedo and not paint.emission_enabled:
				_colors[paint] = paint.albedo_color
	for paint: StandardMaterial3D in _colors:
		var original: Color = _colors[paint]
		var pencil := Color("211c29") if original.get_luminance() < 0.19 else Color("fff9e9")
		paint.albedo_color = original.lerp(pencil, amount)
		# The suit colors are baked into the vertices. Drop that layer like a print plate.
		paint.vertex_color_use_as_albedo = form == 1 or amount < 0.54


func _death_extra(d: float) -> void:
	super(d)
	var lock := smoothstep(0.0, 0.24, d)
	var fall := smoothstep(0.18, 0.65, d)
	var land := sin(PI * clampf((d - 0.65) / 0.11, 0.0, 1.0))
	var erase := clampf((d - 0.70) / 0.28, 0.0, 1.0)
	_ink(smoothstep(0.0, 0.34, d))
	rotation = Vector3(-PI * 0.5 * fall + 0.045 * land, 0, 0)
	position = Vector3(0, 0.1 * fall + 0.055 * land, 0.85 * fall)
	hips.transform = _start_body.interpolate_with(Transform3D(Basis.IDENTITY, Vector3.UP * hip_height), lock)
	hips.scale.z *= 1.0 - 0.76 * fall
	torso.rotation = _start_chest.lerp(Vector3.ZERO, lock)
	head.rotation = Vector3(0, -0.23 * lock, 0)
	leg_l.rotation = Vector3(0, 0, 0.18 * lock)
	leg_r.rotation = Vector3(0, 0, -0.14 * lock)
	arm_r.rotation = _start_right.lerp(Vector3(0.0, -PI * 0.5, -0.22), lock)
	arm_l.rotation = _start_left.lerp(Vector3(0.0, 0, 0.76), lock)
	_hammer.rotation = Vector3(lerpf(_start_grip, -1.44, lock), 0, 0)
	_cape.rotation = Vector3.ZERO
	_cape_b.rotation = Vector3.ZERO
	_sash.rotation = Vector3.ZERO
	var tuck := 1.0 - smoothstep(0.0, 0.41, d)
	_panel_a.scale = Vector3.ONE * maxf(0.001, tuck)
	_panel_b.scale = _panel_a.scale
	_panel_c.scale = _panel_a.scale
	_panel_a.position = Vector3(0.46, 0.67, -0.52) * tuck
	_panel_b.position = Vector3(0, 1.04, -0.52) * tuck
	_panel_c.position = Vector3(-0.46, 0.67, -0.52) * tuck
	_panel_a.rotation = Vector3.ZERO
	_panel_b.rotation = Vector3.ZERO
	_panel_c.rotation = Vector3.ZERO
	# After the fall, local +Y runs along the floor towards the helmet.
	# Sweep at constant speed so the last stroke reaches the soles at 1.57 s.
	var edge := lerpf(2.27, -0.045, erase)
	if props.has("page"):
		var line: Node3D = props["page"]
		line.visible = erase > 0.0 and erase < 1.0
		line.rotation = Vector3.ZERO
		line.position = Vector3(-0.23, edge - 0.044, 0.14)
		line.scale = Vector3(2.12, 0.055, 0.35)
	if erase > 0.0:
		var helmet := maxf(0.001, smoothstep(1.79, 2.18, edge))
		var chest := maxf(0.001, smoothstep(1.06, 1.73, edge))
		var sleeve := maxf(0.001, smoothstep(1.01, 1.58, edge))
		var mallet := maxf(0.001, smoothstep(0.78, 1.15, edge))
		var belt := maxf(0.001, smoothstep(0.77, 1.11, edge))
		var boot := clampf(edge / hip_height, 0.001, 1.0)
		# Pull each sleeve down to its wrist, without pulling the hammer up
		# with the disappearing shoulder. Cancel the parent's shrink locally.
		head.scale = Vector3.ONE * helmet
		_cape.scale = Vector3.ONE * maxf(0.001, smoothstep(1.04, 1.62, edge))
		_sash.scale = Vector3.ONE * chest
		torso.scale = Vector3.ONE * (chest / belt)
		arm_l.scale = Vector3.ONE * (sleeve / chest)
		arm_r.scale = arm_l.scale
		arm_l.position = (Vector3(0.265, 0.69, 0) + arm_l.basis.orthonormalized() * hand_l.position * (1.0 - sleeve)) / chest
		arm_r.position = (Vector3(-0.265, 0.69, 0) + arm_r.basis.orthonormalized() * hand_r.position * (1.0 - sleeve)) / chest
		_hammer.scale = Vector3.ONE * (mallet / sleeve)
		hips.scale *= belt
		# Shorten the legs from the top, anchoring each boot at its own sole.
		leg_l.scale = Vector3.ONE * (boot / belt)
		leg_r.scale = leg_l.scale
		leg_l.position = (Vector3(0.12, 0, 0) - leg_l.basis.y.normalized() * hip_height * (1.0 - boot)) / belt
		leg_r.position = (Vector3(-0.12, 0, 0) - leg_r.basis.y.normalized() * hip_height * (1.0 - boot)) / belt
	hips.visible = erase < 1.0
	if fx != null:
		fx.visible = hips.visible


func on_revive() -> void:
	head.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	_cape.scale = Vector3.ONE
	_sash.scale = Vector3.ONE
	_hammer.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	arm_l.position = Vector3(0.265, 0.69, 0)
	arm_r.position = Vector3(-0.265, 0.69, 0)
	leg_l.position = Vector3(0.12, 0, 0)
	leg_r.position = Vector3(-0.12, 0, 0)
	for paint: StandardMaterial3D in _colors:
		paint.albedo_color = _colors[paint]
		paint.vertex_color_use_as_albedo = true
	_colors.clear()
	_paper_body = null
	_panel_a.scale = Vector3.ONE
	_panel_b.scale = Vector3.ONE
	_panel_c.scale = Vector3.ONE
	super()
	_recall_pose(0.0)
