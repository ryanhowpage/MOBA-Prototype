extends "res://entities/models/drydock.gd"
## Whale Fall, a skin for Drydock: a whale's skull is the cockpit roof, its ribs
## are the gantry, coral grew where the spools were, and a few glowing fish
## still live there.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const FISH := 4

var _skull: Node3D  ## The skull, at the back of its neck. rotation.x nods it (negative looks up).
var _jaw: Node3D  ## The two long jawbones, at their hinge. rotation.x opens the mouth (positive).
## The rib cages, hinged along the spine. rotation.y opens one (left: negative,
## right: positive).
var _ribs_l: Node3D
var _ribs_r: Node3D
## Glowing fish, in the model's own space, each facing +Z. fish_place() is
## where one swims on its lap round him.
var _fish: Array[Node3D] = []


func _build() -> void:
	super()
	_skull = pivot(Vector3(0, 0.98, -0.30), torso)
	_jaw = pivot(Vector3(0, 0.92, -0.12), torso)
	_ribs_l = pivot(Vector3(0.10, 0.40, -0.40), torso)
	_ribs_r = pivot(Vector3(-0.10, 0.40, -0.40), torso)
	for i in FISH:
		var f := pivot(Vector3.ZERO)
		f.transform = fish_place(i, 0.0)
		_fish.append(f)
	acts_recall = true
	death_style = "power_down"
	stride = 0.48
	foot_lift = 0.105
	motion_style({
		"breath_rate": 0.84, "breath": 0.55, "sway_rate": 0.61, "sway": 0.4,
		"fidget": "rock", "fidget_every": 12.0, "fidget_len": 2.0, "bounce": 0.42,
		"swagger": 0.35, "nod": -0.4, "tilt": 0.18, "atk_lean": 0.2, "atk_twist": 0.2,
		"atk_recoil": 0.6, "atk_follow": 3.0, "cast_snap": 1.8, "cast_accent": "hop",
		"cast_amp": 0.6,
	})


## Fish `i` at `clock` seconds: a slow lap at its own height.
static func fish_place(i: int, clock: float) -> Transform3D:
	var a := TAU * i / FISH + clock * (0.42 + 0.05 * i)
	var far := 0.84 + 0.06 * sin(clock * 0.7 + i * 2.0)
	var at := Vector3(sin(a) * far, [1.95, 1.15, 2.2, 0.85][i] + 0.07 * sin(clock * 1.3 + i), cos(a) * far)
	return Transform3D(Basis(Vector3.UP, a + PI * 0.5), at)


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		_skull.scale = Vector3.ONE
		_jaw.scale = Vector3.ONE
		_ribs_l.scale = Vector3.ONE
		_ribs_r.scale = Vector3.ONE
		_skull.position = Vector3(0, 0.98, -0.30)
		_jaw.position = Vector3(0, 0.92, -0.12)
		_ribs_l.position = Vector3(0.10, 0.40, -0.40)
		_ribs_r.position = Vector3(-0.10, 0.40, -0.40)
	super(delta)
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var still := idle_weight()
	var current := sin(time * 0.81) * still
	var breath := 0.5 + 0.5 * sin(time * 0.84 - 0.7)
	var call := ease01(flourish())
	var echo := call * ease01((flourish_t() - 0.18) / 0.38)
	var active := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(active * 5.0)
	var weight := cos(gait_phase) * walk
	var sink := sin(gait_phase) * sin(gait_phase) * walk
	torso.rotation = torso.rotation.lerp(Vector3(0.04 + 0.095 * sink - 0.19 * echo,
			0.115 * current - 0.09 * gait_wave(), -0.085 * current - 0.13 * weight), calm)
	_arm(arm_l, Vector3(-0.19 - 0.24 * gait_wave(-0.48), 0, 0.24 + 0.11 * breath + 0.52 * echo), calm)
	_arm(arm_r, Vector3(-0.24 + 0.23 * gait_wave(-0.48), 0, -0.31 - 0.09 * breath - 0.46 * echo), calm)
	var drift := 0.23 * sin(time * 0.81 - 1.08) * still + 0.19 * gait_wave(-0.65)
	_skull.rotation = Vector3(0.6 * head.rotation.x - 0.095 * breath - 0.29 * call - 0.14 * sink,
			lerpf(0.7 * head.rotation.y, drift, calm), 0.09 * current + 0.18 * weight)
	_jaw.rotation = _skull.rotation + Vector3(0.045 + 0.067 * breath + 0.58 * call + 0.13 * active, 0, 0)
	var spread := 0.045 + 0.23 * breath + 0.28 * echo + 0.11 * active
	var lag := 0.135 * gait_wave(-1.1)
	_ribs_l.rotation = Vector3(0.08 * sink, spread + lag, 0.12 * echo)
	_ribs_r.rotation = Vector3(0.08 * sink, -spread + lag, -0.12 * echo)
	for i in FISH:
		var f := _fish[i]
		var swim := time * (0.42 + 0.05 * i) + TAU * i / FISH
		var wave := sin(time * 1.23 + i * 1.72)
		var radius := 0.73 + 0.22 * wave + 0.14 * call
		var level := 0.75 + 0.39 * i + 0.24 * sin(1.1 * time + i) + 0.14 * echo
		f.position = Vector3(radius * sin(swim), level, radius * cos(swim))
		f.rotation = Vector3(-0.32 * cos(1.1 * time + i), swim + PI * 0.5 + 0.22 * sin(time * 7.0 + i), 0.16 * wave)
		f.scale = Vector3.ONE * (1.0 + 0.28 * call)


func _recall_pose(w: float) -> void:
	var school: Node3D = props.get("fish")
	if w <= 0.0:
		if school != null:
			school.visible = false
		if props.has("coral"):
			props["coral"].visible = false
		return
	var t := recall_t
	var gather := ease01(t / 0.94)
	var low := ease01((t - 0.52) / maxf(1.0, t + recall_left - 2.26))
	var lift := ease01((1.5 - recall_left) / 1.5)
	var sweep := 1.05 * t + 0.8 * gather + 3.9 * lift
	var kneel := low * (1.0 - 0.68 * lift)
	var depth := 0.58 * low - 1.12 * lift
	hips.position = hips.position.lerp(Vector3(0.14 * sin(sweep) * lift, hip_height - depth, 0.11 * cos(sweep) * lift), w)
	hips.rotation = hips.rotation.lerp(Vector3(-0.17 * lift, 1.65 * lift, 0.21 * lift), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(1.37 * kneel + 0.14 * lift, 0, 0.24 * low), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.42 * kneel - 0.43 * lift, 0, -0.24 * low), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.29 * low - 0.49 * lift, 0.12 * sin(t), 0.07 * sin(t * 1.4)), w)
	_arm(arm_l, Vector3(-0.34 + 0.73 * lift, 0, 0.42 + 0.64 * gather - 0.51 * low), w)
	_arm(arm_r, Vector3(-0.45 + 0.66 * lift, 0, -0.42 - 0.64 * gather + 0.51 * low), w)
	var bow := 0.32 * low - 0.23 * gather * (1.0 - low) - 0.55 * lift
	_skull.rotation = _skull.rotation.lerp(Vector3(bow, 0.18 * sin(t * 1.3), -0.11 * lift), w)
	_jaw.rotation = _jaw.rotation.lerp(Vector3(bow + 0.07 + 0.22 * lift, 0.15 * sin(t * 1.3), 0), w)
	_ribs_l.rotation.y = lerpf(_ribs_l.rotation.y, 0.34 - 0.28 * low + 0.44 * lift, w)
	_ribs_r.rotation.y = lerpf(_ribs_r.rotation.y, -0.34 + 0.28 * low - 0.44 * lift, w)
	_cockpit_mat.emission_energy_multiplier *= 1.0 - 0.9 * low * w
	school.visible = true
	for i in 3:
		var shoal: Node3D = school.get_child(i)
		var a := sweep + TAU * i / 3.0
		var radius := 1.31 - 0.27 * gather - 0.26 * low + 0.15 * lift
		shoal.position.y = 0.64 + 0.49 * i + 0.21 * sin(a) - 0.35 * low + 1.28 * lift
		shoal.rotation = Vector3(0.16 * sin(a), a, 0.26 * cos(a) + 0.31 * lift)
		shoal.scale = Vector3.ONE * radius
		for j in shoal.get_child_count():
			var size := (1.0 - 0.13 * j) * w * (0.46 + 0.81 * gather + 0.3 * lift)
			shoal.get_child(j).scale = Vector3.ONE * maxf(0.001, size / radius)
	for i in FISH:
		var a := sweep + TAU * i / FISH + 0.54
		var ring := 0.96 - 0.32 * low + 0.28 * lift
		var level := 0.75 + 0.35 * i - 0.53 * low + 1.31 * lift + 0.16 * sin(a * 2.0)
		var target := Transform3D(Basis.from_euler(Vector3(-0.4 * lift, a + PI * 0.5, 0)), Vector3(ring * sin(a), level, ring * cos(a)))
		_fish[i].transform = _fish[i].transform.interpolate_with(target, w * gather)


# Settle the two cages separately in model space while the frame folds under them.
func _settle(part_node: Node3D, frame: Transform3D, rest: Transform3D, target: Transform3D, amount: float) -> void:
	part_node.transform = frame * rest.interpolate_with(target, amount)


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var buckle := ease01(d / 0.46)
	var left := ease01((d - 0.1) / 0.39)
	var right := ease01((d - 0.21) / 0.38)
	var drop := ease01((d - 0.36) / 0.35)
	var knock := sin(PI * ease01((d - 0.71) / 0.11))
	var reef := ease01((d - 0.66) / 0.34)
	hips.position = Vector3(0, hip_height - 0.72 * buckle, -0.11 * buckle)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * (1.0 - 0.78 * buckle)
	leg_l.rotation = Vector3(1.28 * buckle, 0, 0.38 * buckle)
	leg_r.rotation = Vector3(1.31 * buckle, 0, -0.38 * buckle)
	arm_l.rotation = Vector3(-0.37, 0, 0.36 + 0.86 * buckle)
	arm_r.rotation = Vector3(-0.32, 0, -0.4 - 0.91 * buckle)
	torso.rotation = Vector3(0.18 * buckle, 0, 0)
	var frame := (hips.transform * torso.transform).affine_inverse()
	var top := Transform3D(Basis.IDENTITY, Vector3(0, hip_height, 0))
	_settle(_ribs_l, frame, top * _ribs_l.transform, Transform3D(Basis.from_euler(Vector3(0, 0.38, 1.46)), Vector3(0.36, 0.095, -0.48)), left)
	_settle(_ribs_r, frame, top * _ribs_r.transform, Transform3D(Basis.from_euler(Vector3(0, -0.38, -1.46)), Vector3(-0.36, 0.095, -0.48)), right)
	top.origin.y -= 0.39 * buckle
	_settle(_skull, frame, top * _skull.transform, Transform3D(Basis(Vector3.RIGHT, 0.14 - 0.105 * knock), Vector3(0, 0.36 + 0.047 * knock, -0.12)), drop)
	_settle(_jaw, frame, top * _jaw.transform, Transform3D(Basis(Vector3.RIGHT, 0.115), Vector3(0, 0.293, 0.06)), drop)
	var fade := ease01(d / 0.42)
	for i in FISH:
		var f := _fish[i]
		f.position = f.position.lerp(Vector3(0, 0.25, 0), fade)
		f.scale = Vector3.ONE * maxf(0.001, 1.0 - fade)
		if fade >= 1.0:
			f.rotation = Vector3.ZERO
	var coral: Node3D = props["coral"]
	coral.visible = reef > 0.0
	coral.scale = Vector3(1.0, 0.001 + 1.43 * reef, 1.0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
	props["coral"].scale = Vector3.ONE
