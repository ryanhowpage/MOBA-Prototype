extends "res://entities/models/kite.gd"
## Sky Whale (Flagship), a skin for Kite: paper kites, silk birds, then a small
## whale that holds everyone's strings. The three drones fly as they always do
## (a kite or a bird rides on each). Pivots of its own, for the animators:
##   _kite                   the big paper kite on her back (form 1), in the torso's space
##   _bird_l[i], _bird_r[i]  the wings of bird i (forms 2 and 3): rotation.x beats them
##   _wing_l, _wing_r        the feather cape, half on each shoulder (form 2): rotation.z spreads it
##   _whale                  the whale (form 3), in the torso's space: swims, nods and rolls
##   _fin_l, _fin_r          its side fins: rotation.z flaps them
##   _fluke                  its tail: rotation.x beats it
## The strings of light (form 3) are drawn by _string_up() from the whale to
## her hand and to the birds, wherever those are.

const WHALE := Vector3(0, 0.94, -0.47)
const HOLD := Vector3(0, -0.13, 0.045)

var _bird_l: Array[Node3D] = []
var _bird_r: Array[Node3D] = []
var _kite: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _whale: Node3D
var _fin_l: Node3D
var _fin_r: Node3D
var _fluke: Node3D
var _strings: Array[MeshInstance3D] = []


func _build() -> void:
	super()
	for d in _drones:
		var bird := d.get_child(0) as Node3D
		_bird_l.append(pivot(Vector3(0, 0.032, 0.03), bird))
		_bird_r.append(pivot(Vector3(0, 0.032, -0.03), bird))
	_kite = pivot(Vector3(0, 0.62, -0.2), torso)
	_wing_l = pivot(Vector3(0.05, 0.68, -0.2), torso)
	_wing_r = pivot(Vector3(-0.05, 0.68, -0.2), torso)
	_whale = pivot(WHALE, torso)
	_fin_l = pivot(Vector3(0.14, -0.055, 0.1), _whale)
	_fin_r = pivot(Vector3(-0.14, -0.055, 0.1), _whale)
	_fluke = pivot(Vector3(0, 0.02, -0.42), _whale)
	var light := DarkRelay.glow_mat(Color("CFEFFF"), 1.6)
	for i in 4:
		var line := part(cyl(0.006, 0.006, 1.0, 5), light)
		line.visible = false
		_strings.append(line)
	acts_recall = true
	death_style = "crumple"
	foot_lift = 0.18
	stride = 0.51


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free_hand := 1.0 - ease01(3.0 * maxf(cast, maxf(windup_blend, attack_kick)))
	var run := minf(stride_scale, 1.0)
	var flock := 1.0 if form == 2 else 0.0
	var float_w := 1.0 if form == 3 else 0.0
	var swim := sin(time * 1.57)
	var pull := sin(time * 2.93) * flock
	var release := flourish()
	var reach := sin(PI * smoothstep(0.05, 0.61, flourish_t())) * idle_weight()
	var skip := pow(maxf(0.0, sin(gait_phase * 2.0 - 0.67)), 2.0) * run
	var buoy := 0.09 + 0.082 * sin(time * 1.57 - 1.2)
	hips.position.y += ((0.056 + float_w * buoy) * idle_weight() + 0.15 * skip + 0.07 * release) * free_hand
	hips.position.x += (0.12 * pull + 0.07 * gait_wave()) * free_hand
	torso.rotation += Vector3(-0.29 + 0.21 * float_w - 0.14 * release, 0.23 * pull, -0.29 * pull + 0.17 * gait_wave()) * free_hand
	head.rotation += Vector3(-0.29 - 0.33 * release, 0.46 * pull + 0.22 * swim, -0.15 * swim) * free_hand
	_arm(arm_l, Vector3(-2.02 - 0.52 * reach - 0.18 * skip, 0.28 * pull, 0.35 + 0.26 * pull), free_hand)
	_arm(arm_r, Vector3(-0.26 - 1.41 * reach + 0.54 * step, 0, -0.74 + 0.81 * reach - 0.26 * skip), free_hand)
	leg_l.rotation.x += 0.34 * skip * free_hand
	leg_r.rotation.x += 0.61 * skip * free_hand
	for i in _bird_l.size():
		var beat := 0.14 + 0.64 * sin(time * 6.2 + i * 2.1 + 1.4 * cast)
		_bird_l[i].rotation.x = -beat
		_bird_r[i].rotation.x = beat
		var delay := sin(2.0 * gait_phase - 1.19 - 0.45 * i)
		var tug := sin(time * 2.93 - 0.64 * i)
		var d := _drones[i]
		d.position += Vector3(0.21 * flock * tug, 0.18 + 0.27 * release + 0.16 * run * delay + 0.09 * tug, 0.49 * run) * free_hand
	_kite.scale = Vector3.ONE
	_kite.rotation = Vector3(0.17 * swim + 0.28 * run, 0, 0.21 * sin(time * 1.31))
	_kite.position = Vector3(0, 0.62 + 0.41 * release, -0.2 - 0.17 * release)
	var spread := 0.13 + 0.16 * pull + 0.39 * run + 0.45 * cast
	_wing_l.rotation = Vector3(0.15 * run, 0, spread)
	_wing_r.rotation = Vector3(0.15 * run, 0, -spread)
	_whale.scale = Vector3.ONE
	_whale.position = WHALE + Vector3(0.17 * sin(time * 0.92), 0.19 + 0.12 * swim + 0.38 * release, 0.36 * run + 0.04 * cast)
	_whale.rotation = Vector3(-0.18 * cos(time * 1.57 - 0.78) - torso.rotation.x * 0.7, 0.22 * sin(time * 0.84), 0.15 * swim)
	_fluke.rotation.x = 0.59 * sin(time * 1.57 - 0.63)
	_fin_l.rotation.z = 0.42 * sin(time * 1.57 + 0.8) - 0.3 * cast
	_fin_r.rotation.z = -_fin_l.rotation.z
	_string_up()


func _recall_pose(w: float) -> void:
	if not props.has("tail"):
		return
	var tail: Node3D = props["tail"]
	var fluke: Node3D = props["tail/fluke"]
	tail.visible = false
	props["kite"].visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var whistle := sin(PI * smoothstep(0.0, 0.89, t))
	var dip := smoothstep(0.48, 1.71, t)
	var pat := sin(PI * smoothstep(1.52, 2.12, t)) + sin(PI * smoothstep(2.11, 2.65, t))
	var hold := smoothstep(2.51, 3.19, t)
	var tuck := smoothstep(3.0, 4.06, t)
	var lift := 1.0 - smoothstep(0.0, 1.45, left)
	var stroke := sin(PI * lift)
	var drift := 0.045 * sin(t * 2.24)
	var swing := 0.22 * stroke + drift * tuck
	var up := 0.23 * tuck + 0.84 * lift - 0.11 * stroke
	hips.position = hips.position.lerp(Vector3(swing, 0.82 + up, 0.07 * dip - 0.17 * stroke), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.31 * stroke, 0.21 * stroke), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.19 + 0.15 * dip - 0.18 * tuck, 0.29 * dip * (1.0 - hold), -0.1 * pat), w)
	head.rotation = head.rotation.lerp(Vector3(-0.31 - 0.28 * whistle - 0.19 * tuck, 0.47 * dip * (1.0 - hold), 0.16 * pat), w)
	_arm(leg_l, Vector3(-0.92 * tuck, 0, 0.17 * tuck), w)
	_arm(leg_r, Vector3(0.83 * tuck + 0.28 * stroke, 0, -0.25 * tuck), w)
	_arm(arm_r, Vector3(-0.48 - 1.54 * whistle, 0, -0.42 + 0.78 * whistle), w)
	_arm(arm_l, Vector3(-2.76, 0, 0.34), w)
	tail.visible = t > 0.47
	tail.scale = Vector3.ONE * maxf(0.001, 0.79 * w * smoothstep(0.47, 0.94, t))
	tail.rotation = Vector3(-0.18 + 0.19 * stroke, 0.19 * sin(t * 1.3), -0.19 * stroke)
	fluke.rotation.x = 0.14 * sin(t * 2.24) + 0.56 * stroke - 0.19 * pat
	# Keep the handle between the palms, including during the fluke stroke.
	var grip := Vector3(0.49 * (1.0 - hold) + 0.07 * stroke + drift, 1.78 + up + 1.08 * (1.0 - dip) + drift, 0.32 - 0.08 * stroke)
	tail.position = grip - tail.basis * (fluke.transform * Vector3(0, -0.41, 0.04))
	var local := (hips.transform * torso.transform).affine_inverse() * grip
	reach_for(arm_l, local + Vector3(0.075, 0.16 * pat, -0.08 * pat), w * smoothstep(0.91, 1.55, t))
	reach_for(arm_r, local - Vector3(0.075, 0, 0), w * hold)
	var palms := (_place(hand_l).origin + _place(hand_r).origin) * 0.5
	tail.position += (palms - grip) * hold * w
	_whale.scale = Vector3.ONE * (1.0 - 0.999 * dip * w)
	_kite.scale = _whale.scale
	for drone in _drones:
		drone.scale *= 1.0 - 0.999 * dip * w
	_string_up()
	if dip * w > 0.72:
		for line in _strings:
			line.visible = false


func on_death() -> void:
	if not dying:
		set_meta(&"_fall_from", hips.position)
	super()


func _death_extra(d: float) -> void:
	var drop := smoothstep(0.14, 0.43, d)
	var back := smoothstep(0.4, 0.69, d)
	var settle := smoothstep(0.62, 0.78, d)
	hips.position = Vector3(0, 0.95 - 0.71 * drop, 0.09 * back)
	if form == 2 and d * DEATH_TIME < 0.15:
		var start: Vector3 = get_meta(&"_fall_from", hips.position)
		hips.position = start.lerp(hips.position, ease01(d * DEATH_TIME / 0.15))
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(-0.26 + 0.41 * drop - 1.71 * back, 0, 0)
	head.rotation = Vector3(-0.53 + 0.71 * drop - 0.19 * settle, 0, 0)
	leg_l.rotation = Vector3(-1.33 * drop, 0, 0.21 * drop)
	leg_r.rotation = Vector3(-1.42 * drop, 0, -0.13 * drop)
	arm_l.rotation = Vector3(-2.37 + 2.31 * drop, 0, 0.32 + 1.09 * back)
	arm_r.rotation = Vector3(-0.51 + 0.52 * drop, 0, -0.64 - 0.79 * back)
	_kite.scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.07, 0.31, d))
	_whale.scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.17, 0.38, d))
	_wing_l.rotation.z = 0.41 * back
	_wing_r.rotation.z = -0.41 * back
	_antenna.rotation = Vector3(-0.47 * drop, 0, 0.19 * back)
	_tail_l.rotation = Vector3(0.67 * back, 0, 0.19)
	_tail_r.rotation = Vector3(0.61 * back, 0, -0.19)
	for i in _drones.size():
		var loose := smoothstep(0.055 * i, 0.31 + 0.055 * i, d)
		_drones[i].position.y -= 0.61 * loose
		_drones[i].scale = Vector3.ONE * (1.0 - 0.999 * loose)
		_bird_l[i].rotation.x = -0.71 * loose
		_bird_r[i].rotation.x = 0.71 * loose
		_ribbons[i].rotation = Vector3(0, 0, -0.81 * loose)
	_string_up()
	if props.has("kite"):
		var paper: Node3D = props["kite"]
		var glide := smoothstep(0.12, 0.99, d)
		var sweep := sin(TAU * glide) * (1.0 - smoothstep(0.72, 1.0, glide))
		paper.visible = d > 0.09
		paper.scale = Vector3.ONE * maxf(0.001, 1.19 * smoothstep(0.09, 0.27, d))
		paper.position = Vector3(0.66 * sweep, 1.99 - 1.49 * glide + 0.09 * sin(PI * glide), -0.29 + 0.22 * sweep)
		paper.rotation = Vector3(-0.28 - 1.29 * glide, 0.34 * sweep, 0.46 * sweep + 0.11 * glide)


func on_revive() -> void:
	super()
	_whale.scale = Vector3.ONE
	_kite.scale = Vector3.ONE
	if props.has("tail"):
		props["tail"].visible = false
		props["kite"].visible = false



## Ties the whale's strings: to her steering hand, and to the three birds.
func _string_up() -> void:
	var from := _place(_whale) * HOLD
	var ends := [_place(hand_l) * Vector3(0, -0.06, 0)]
	for d in _drones:
		ends.append(_place(d.get_child(0) as Node3D) * Vector3(0.05, 0.07, 0))
	for i in _strings.size():
		var line := _strings[i]
		line.visible = form == 3 and (not dying or death_t < 0.075 + 0.047 * i)
		var to: Vector3 = ends[i] - from
		var along := to.length()
		if not line.visible or along < 0.02:
			line.visible = false
			continue
		var up := to / along
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		line.transform = Transform3D(Basis(side, up * along, side.cross(up)), from + to * 0.5)


## Where `n` is drawn, in the model's space.
func _place(n: Node3D) -> Transform3D:
	return sculpted.drawn_xform(n) if sculpted != null else BlendedBody.model_xform(self, n)
