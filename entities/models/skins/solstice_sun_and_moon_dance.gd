extends "res://entities/models/solstice.gd"
## Sun And Moon Dance, a skin for Solstice: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## fans take over what the sun and moon show on the default look: by Day the
## sun fan is open, by Night the moon fan, and in her dual stance both. A fan
## that isn't hers right now is folded to a third, never all the way.

## Five leaves each, all turning round the rivet in her hand. Turning a leaf by
## rotation.z spreads it: +-30 degrees between neighbors is wide open.
var _sun_fan: Array[Node3D] = []  ## Right hand, gold.
var _moon_fan: Array[Node3D] = []  ## Left hand, silver.
var _sun_grip: Node3D  ## Holds the whole sun fan: turn it to wave the fan.
var _moon_grip: Node3D  ## The same for the moon fan.
var _crown: Node3D  ## The half circle of blades and its bells.
## The blue ribbons at her left temple, three joints from the head to the
## bells: rotation.x lifts them behind her, rotation.z swings them sideways.
var _ribbon_l: Array[Node3D] = []
var _ribbon_r: Array[Node3D] = []  ## The same in red at her right temple.
## The skirt's three layers, waist to hem: rotation.y turns one, scale.x and .z
## open it, scale.y lifts its hem.
var _skirts: Array[Node3D] = []
var _bow: Node3D  ## The bow behind and its two long ends.


func _build() -> void:
	super()
	_sun_grip = pivot(Vector3(0.0, -0.05, 0.02), hand_r)
	_moon_grip = pivot(Vector3(0.0, -0.05, 0.02), hand_l)
	# Upright, turned to the front and a little outward, with her arms at rest.
	_sun_grip.basis = Basis.from_euler(Vector3(-0.6, 0, -0.35)).inverse() * Basis.from_euler(Vector3(-0.35, -0.2, 0.62))
	_moon_grip.basis = Basis.from_euler(Vector3(-0.6, 0, 0.35)).inverse() * Basis.from_euler(Vector3(-0.35, 0.2, -0.62))
	for i in 5:
		_sun_fan.append(pivot(Vector3.ZERO, _sun_grip))
		_moon_fan.append(pivot(Vector3.ZERO, _moon_grip))
	_crown = pivot(Vector3(0, 0.18, -0.02), head)
	for side: float in [1.0, -1.0]:
		var chain := _ribbon_l if side > 0.0 else _ribbon_r
		chain.append(pivot(Vector3(0.19 * side, 0.055, -0.06), head))
		for i in 2:
			chain.append(pivot(Vector3(0.043 * side, -0.287, -0.053), chain[-1]))
	for i in 3:
		_skirts.append(pivot(Vector3(0, [-0.01, -0.2, -0.45][i], 0), robe))
	_bow = pivot(Vector3(0, 0.15, -0.16), torso)
	acts_recall = true
	foot_lift = 0.045
	lean = 0.035


var _last_phase := 0.0
var _bell_phase := 0.0


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_sun_grip.position = Vector3(0, -0.05, 0.02)
	_moon_grip.position = _sun_grip.position
	_ribbon_l[0].position = Vector3(0.19, 0.055, -0.06)
	_ribbon_r[0].position = Vector3(-0.19, 0.055, -0.06)
	var run := minf(stride_scale, 1.0)
	var play := 1.0 - ease01(3.0 * maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0))
	# Count three footfalls across the two-step wrap of gait_phase.
	_bell_phase = fposmod(_bell_phase + wrapf(gait_phase - _last_phase, -PI, PI), 3.0 * PI)
	_last_phase = gait_phase
	var chime := pow(maxf(0.0, cos((_bell_phase - PI * 0.5) * 2.0 / 3.0)), 14.0) * run
	var wave := sin(time * 1.8)
	var change := smoothstep(-0.23, 0.23, -cos(time * 1.35))
	var flick := 4.0 * change * (1.0 - change)
	var peek := smoothstep(0.36, 0.64, flourish_t())
	var hide := flourish() * (1.0 - peek)
	var look := flourish() * peek
	var lead := lerpf(1.0 - 2.0 * change, gait_wave(), run)
	torso.rotation.y += (0.32 * lead - 0.21 * hide + 0.24 * look) * play
	torso.rotation.z += (0.13 * lead + 0.07 * wave) * play
	head.rotation += Vector3(-0.12 * look, -0.48 * lead, -0.23 * lead + 0.2 * look) * play
	hips.position.x -= 0.053 * lead * idle_weight() * play
	for side: float in [-1.0, 1.0]:
		var arm := arm_r if side < 0 else arm_l
		var grip := _sun_grip if side < 0 else _moon_grip
		var raise := hide if side < 0 else look
		var high := 0.5 - 0.5 * side * lead
		var stance := maxf(_dual, 1.0 - _night if side < 0 else _night)
		var spread := lerpf(0.34 + 0.66 * stance, 0.24 + 0.76 * high + 0.43 * flick, play)
		_open(_sun_fan if side < 0 else _moon_fan, lerpf(spread, 1.0, maxf(_dual, raise)))
		var reach := Vector3(-0.45 - 1.39 * high - 0.14 * wave, 0, side * (0.6 + 0.35 * high + 0.22 * run * cos(gait_phase)))
		_arm(arm, reach.lerp(Vector3(-1.97 + 0.46 * peek, 0, -side * 0.4), raise), play)
		var tilt := -0.53 - 0.18 * wave - 0.34 * flick
		_wrist(arm, grip, Vector3(tilt, side * 0.2, -side * (0.73 + 0.37 * lead + 0.47 * flick)).lerp(Vector3(-0.42, 0, 0), raise), play)
	_crown.rotation.z = 0.08 * wave + chime * 0.18
	_cloth(time * 2.0, run, gait_wave(-0.75) + flick * 0.53 + attack_kick, chime)


# Counter-rotate the wrist so a leaf can face the audience at any arm height.
func _wrist(arm: Node3D, grip: Node3D, angle: Vector3, w: float) -> void:
	var side := -1.0 if grip == _sun_grip else 1.0
	var rest := Basis.from_euler(Vector3(-0.6, 0, side * 0.35)).inverse() * Basis.from_euler(Vector3(-0.35, side * 0.2, -side * 0.62))
	grip.basis = rest.slerp((arm.basis.inverse() * Basis.from_euler(angle)).orthonormalized(), w)


func _cloth(t: float, air: float, sweep: float, bell: float) -> void:
	for i in 3:
		var trail := sin(t - 0.68 * i)
		var back := (0.16 + 0.48 * air if i == 0 else 0.09 * air) + 0.09 * trail
		var swing := 0.15 * trail + 0.22 * sweep + (0.53 * bell if i == 2 else 0.0)
		var spread := 0.23 if i == 0 else 0.0
		_ribbon_l[i].basis = Basis.from_euler(Vector3(back, 0, spread + swing))
		_ribbon_r[i].basis = Basis.from_euler(Vector3(back, 0, -spread + swing))
		_skirts[i].rotation = Vector3(0.03 * trail, 0.15 * sweep + 0.06 * trail, 0)
		var hem := 1.0 + (0.04 + 0.04 * i) * absf(sweep)
		_skirts[i].scale = Vector3(hem, 1, hem)
	_bow.rotation = Vector3(0.1 + 0.31 * air, 0, 0.24 * sweep)


# A released accessory stays on its own trajectory as its parent folds away.
func _release(node: Node3D, target: Vector3, angle: Vector3, w: float) -> void:
	var parent := node.get_parent_node_3d()
	var frame := Transform3D.IDENTITY
	while parent != self:
		frame = parent.transform * frame
		parent = parent.get_parent_node_3d()
	node.transform = frame.affine_inverse() * (frame * node.transform).interpolate_with(Transform3D(Basis.from_euler(angle), target), w)


func _recall_pose(w: float) -> void:
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var round_in := 1.0 - smoothstep(1.3, 3.8, left)
	var cross_fans := 1.0 - smoothstep(1.3, 1.89, left)
	var shut := 1.0 - smoothstep(1.04, 1.25, left)
	var rise := 1.0 - smoothstep(0.0, 0.79, left)
	var exchange := smoothstep(0.9, 2.14, t) - smoothstep(2.8, 4.06, t)
	var turn := PI * exchange + 0.28 * sin(2.4 * t) * (1.0 - cross_fans)
	hips.rotation.y = lerpf(hips.rotation.y, turn, w)
	hips.position.y -= w * (0.12 * round_in + 0.05 * sin(3.2 * t))
	torso.rotation = torso.rotation.lerp(Vector3(0.19 * round_in, 0, 0.21 * cos(t * 2.5) * (1.0 - cross_fans)), w)
	head.rotation = head.rotation.lerp(Vector3(-0.18, 0.39 * sin(2.4 * t), 0), w)
	_cloth(t * 3.0, w, sin(t * 2.5) * w, 0)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * shut * w)
	if fx != null:
		fx.visible = shut * w < 0.91
	for side: float in [-1.0, 1.0]:
		var arm := arm_r if side < 0 else arm_l
		var grip := _sun_grip if side < 0 else _moon_grip
		var fan := _sun_fan if side < 0 else _moon_fan
		var ribbon := _ribbon_r if side < 0 else _ribbon_l
		var sweep := side * (1.0 - 2.0 * exchange) * (1.0 - round_in * 0.72)
		var arc := Vector3(-1.4 + 1.12 * sweep, 0, side * (0.76 + 0.26 * sin(3.2 * t) - 0.4 * round_in))
		_arm(arm, arc.lerp(Vector3(-2.02, 0, -side * 0.56), cross_fans), w)
		var face := Vector3(-0.62, side * 0.17, -side * (0.82 + 0.55 * sweep))
		var target := arm.basis.inverse() * Basis.from_euler(face.lerp(Vector3(-0.61, 0, side * 0.66), cross_fans))
		grip.basis = grip.basis.slerp(target.orthonormalized(), w)
		_open(fan, lerpf(fan[0].rotation.z / deg_to_rad(60.0), 1.0 - shut, w))
		var a := rise * TAU
		var radius := 0.105 + 0.23 * sin(PI * rise)
		var center := Vector3(0, 1.68 + 0.91 * rise, 0.49 * (1.0 - rise))
		var offset := Vector3(cos(a) * radius, 0, -sin(a) * radius) * side
		_release(grip, center + offset + Vector3(0, 0, side * 0.038), Vector3(-0.61, a, side * (0.66 - rise)), cross_fans * w)
		_release(ribbon[0], center + offset, Vector3(0.38 + 0.6 * rise, a, side * 0.44), shut * w)


func _death_extra(d: float) -> void:
	super(d)
	var spin := smoothstep(0.0, 0.33, d)
	var trip := sin(PI * smoothstep(0.25, 0.45, d))
	var fold := smoothstep(0.56, 0.87, d)
	var land := smoothstep(0.72, 0.94, d)
	leg_l.rotation = Vector3(1.35 * fold, 0, 0.17 * fold)
	leg_r.rotation = Vector3(1.35 * fold, 0, -0.17 * fold)
	hips.rotation = Vector3(0, TAU * spin - 0.35 * trip, 0.28 * trip)
	hips.position = Vector3(-0.11 * trip, 0.98 - 0.22 * trip - 0.69 * fold, 0)
	torso.rotation = Vector3(0.38 * trip + 1.23 * fold, 0, -0.23 * (1.0 - fold))
	head.rotation = Vector3(-0.21 + 0.65 * fold, 0, 0)
	_crown.rotation.z = 0.13 * trip
	_cloth(d * 12.0, 1.0 - land, -sin(spin * PI) + 0.62 * trip, 0)
	for side: float in [-1.0, 1.0]:
		var arm := arm_r if side < 0 else arm_l
		var grip := _sun_grip if side < 0 else _moon_grip
		var ribbon := _ribbon_r if side < 0 else _ribbon_l
		var drop := smoothstep(0.56 + side * 0.04, 0.83 + side * 0.04, d)
		var reach := Vector3(-1.31 + side * 1.02 * spin, 0, side * (1.25 - 0.55 * spin))
		arm.rotation = reach.lerp(Vector3(-0.26, 0, side * 0.8), fold)
		_wrist(arm, grip, Vector3(-0.49, 0, -side * 0.82), 1.0)
		_open(_sun_fan if side < 0 else _moon_fan, 1.0 - 0.65 * trip)
		_release(grip, Vector3(side * 0.64, 0.107, 0.47), Vector3(-PI / 2, -side * 2.2, 0), drop)
		for i in 3:
			ribbon[i].rotation = ribbon[i].rotation.lerp(Vector3(-0.92 if i == 0 else 0.24, 0, side * (0.85 if i == 0 else -0.24)), land)
	if props.has("bell"):
		var bell: Node3D = props["bell"]
		var roll := 1.0 - pow(1.0 - smoothstep(0.61, 1.0, d), 1.4)
		bell.visible = d > 0.59
		bell.position = Vector3(0.39 - 0.21 * cos(TAU * roll), 0.095 + 1.04 * (1.0 - smoothstep(0.59, 0.73, d)), 0.99 + 0.21 * sin(TAU * roll))
		bell.rotation = Vector3(roll * 29.0, TAU * roll, 0.76)


func on_revive() -> void:
	super()
	_last_phase = 0.0
	_bell_phase = 0.0
	if props.has("bell"):
		props["bell"].visible = false



## Spreads a fan: 0 closed, 1 wide open.
func _open(fan: Array[Node3D], much: float) -> void:
	for i in fan.size():
		fan[i].rotation.z = (2 - i) * deg_to_rad(30.0) * clampf(much, 0.0, 1.08)
