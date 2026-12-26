extends "res://entities/models/truss.gd"
## Toy Blocks, a skin for Truss: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _blocks: Array[Node3D] = []  ## The four big bricks of the tower, from the bottom.


func _build() -> void:
	super()
	for y in [0.08, 0.27, 0.46, 0.65]:
		_blocks.append(pivot(Vector3(0, y, -0.1), _frame))
	acts_recall = true
	step_scale = 1.24
	motion_style({
		"breath_rate": 2.6, "breath": 0.45, "sway": 0.0,
		"fidget": "wobble", "fidget_every": 6.2, "fidget_len": 1.65,
		"bounce": 0.28, "hip_roll": 0.0, "swagger": 1.0, "nod": 0.0, "crouch": 0.0, "tilt": 0.0,
		"atk_lean": 0.2, "atk_twist": 0.3, "atk_recoil": 0.6, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_frame.scale = Vector3.ONE
	_driver.scale = Vector3.ONE
	_claw.scale = Vector3.ONE
	_tags.scale = Vector3.ONE
	var free_pose := 1.0 - maxf(cast_env(), maxf(attack_kick, windup_blend))
	var walk := move_blend
	var rock := cos(gait_phase) * walk
	var swing := sin(gait_phase) * walk
	var tick := sin(time * 2.6) * (1.0 - walk)
	var look := smoothstep(-0.16, 0.16, sin(time * 1.55)) * 2.0 - 1.0
	var f := flourish()
	var u := clampf((flourish_t() - 0.24) / 0.43, 0.0, 1.0)
	var pop := 4.0 * u * (1.0 - u) * f
	var snap := sin(PI * clampf((flourish_t() - 0.67) / 0.13, 0.0, 1.0)) * f
	_body.position = _body.position.lerp(Vector3(0.13 * rock + 0.035 * tick,
			HOVER + 0.036 * tick + 0.06 * rock * rock - 0.07 * snap, 0), free_pose)
	_hull.rotation = _hull.rotation.lerp(Vector3(0.14 * walk - 0.13 * pop,
			0.18 * look * (1.0 - walk) + 0.16 * swing, -0.22 * rock - 0.075 * tick), free_pose)
	_lens.rotation = _lens.rotation.lerp(Vector3(-0.48 * pop, 0.43 * look * (1.0 - walk), 0), free_pose)
	_claw.rotation = _claw.rotation.lerp(Vector3(-0.31 + 0.23 * tick - 0.71 * swing - 0.66 * pop, 0, -0.32 - 0.3 * pop), free_pose)
	_driver.rotation = _driver.rotation.lerp(Vector3(0.04 - 0.23 * tick + 0.71 * swing, 0, 0.24 + 0.3 * pop), free_pose)
	_frame.rotation = _frame.rotation.lerp(Vector3(-0.1 * walk, 0, 0.12 * rock + 0.16 * pop), free_pose)
	# The drone's split skirt works as two rigid, bowed runners.
	for i in 4:
		var side := 1.0 if i < 2 else -1.0
		_plates[i].position += Vector3(side * 0.085 * walk, -0.09 * walk + 0.13 * maxf(0.0, -side * rock),
				side * 0.16 * swing) * free_pose
		var b := _blocks[i]
		var late := maxf(0.0, -cos(2.0 * gait_phase - 1.2 - 0.18 * i)) * walk * free_pose
		var hop := late * (0.032 + 0.028 * i) + (0.37 * pop if i == 3 else 0.0)
		b.position = Vector3(-0.11 * pop if i == 3 else 0.0, 0.08 + 0.19 * i + hop, -0.1)
		b.rotation = Vector3(0.035 * i * (cast_env() + attack_kick), 0.72 * pop if i == 3 else 0.0, -0.46 * hop)
		b.scale = Vector3.ONE


func _fold(part_node: Node3D, amount: float) -> void:
	part_node.scale *= maxf(0.001, 1.0 - amount)


func _recall_pose(w: float) -> void:
	var pile: Node3D = props.get("bricks")
	if pile == null:
		return
	pile.visible = w > 0.0
	if fx != null:
		fx.visible = w < 0.98
	if w <= 0.0:
		return
	# Peel the tower, then the hands. Keep the lit face as the pile's cap.
	var progress := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var beat := sin(progress * TAU * 10.0)
	var cap := smoothstep(0.59, 0.99, progress)
	var lift := smoothstep(0.0, 1.34, 1.34 - recall_left)
	_body.position = _body.position.lerp(Vector3(0, HOVER + 0.06 * beat * (1.0 - cap) - 0.19 * cap + lift * 0.82, 0), w)
	_hull.rotation = _hull.rotation.lerp(Vector3(-0.21, 0.35 * beat * (1.0 - cap), 0.13 * beat * (1.0 - cap)), w)
	_hull.scale *= 1.0 - 0.57 * cap * w
	_claw.rotation.z -= (0.82 + 0.38 * beat) * w
	_driver.rotation.z += (0.82 - 0.38 * beat) * w
	for i in 4:
		var start := 0.085 * (3 - i)
		_blocks[i].position.y += w * 0.26 * smoothstep(start, start + 0.08, progress)
		_fold(_blocks[i], w * smoothstep(start + 0.025, start + 0.105, progress))
		_fold(_plates[i], w * smoothstep(0.55 + 0.06 * i, 0.68 + 0.06 * i, progress))
	_fold(_frame, w * smoothstep(0.34, 0.43, progress))
	_fold(_claw, w * smoothstep(0.38, 0.5, progress))
	_fold(_tags, w * smoothstep(0.38, 0.5, progress))
	_fold(_driver, w * smoothstep(0.49, 0.61, progress))
	for i in SkinProps.BRICKS:
		var b := pile.get_child(i) as Node3D
		var t := clampf((progress - 0.9 * i / 39.0) / 0.1, 0.0, 1.0)
		var dest := SkinProps.brick_place(i)
		var start := Vector3(0, 1.58 - 0.056 * i, -0.45)
		if i >= 16:
			start = Vector3(-0.53 if i < 21 else 0.53, 0.73, 0.22) if i < 26 else Vector3(0, 0.62, 0)
		var arc := 4.0 * t * (1.0 - t)
		b.position = start.lerp(dest, t)
		b.position.y += arc * 0.39 + 0.82 * smoothstep(0.0, 1.34, 1.5 - recall_left - dest.y * 0.5)
		b.position.x += arc * (0.37 if i % 2 else -0.37)
		b.rotation = Vector3(PI * (1.0 - t), atan2(dest.x, dest.z), arc * 0.5)
		b.scale = Vector3.ONE * maxf(0.001, w * smoothstep(0.0, 0.23, t))
		b.visible = t > 0.0


func _death_extra(d: float) -> void:
	super(d)
	var pile: Node3D = props.get("bricks")
	if pile == null:
		return
	var sec := d * DEATH_TIME
	var fall := clampf(sec / 0.5, 0.0, 1.0)
	var burst := smoothstep(0.5, 0.6, sec)
	var air := clampf((sec - 0.5) / 0.45, 0.0, 1.0)
	var rebound := clampf((sec - 0.95) / 0.23, 0.0, 1.0)
	# The round head hits on the second clack and rocks back on its base.
	_body.position = Vector3(0, HOVER - 0.31 * fall * fall + 1.65 * air * (1.0 - air)
			- 0.18 * air + 0.38 * rebound * (1.0 - rebound), 0)
	_hull.rotation = Vector3(-0.48 * air, 0.42 * air, -0.31 * fall + 0.62 * air + 0.18 * sin(PI * rebound))
	_hull.scale = Vector3.ONE * (1.0 - 0.44 * burst)
	_fold(_frame, burst)
	_fold(_claw, burst)
	_fold(_driver, burst)
	_fold(_tags, burst)
	for p in _plates:
		_fold(p, burst)
	pile.visible = sec >= 0.5
	if fx != null:
		fx.visible = not pile.visible
	if not pile.visible:
		return
	for i in SkinProps.BRICKS:
		var b := pile.get_child(i) as Node3D
		var angle := i * 2.399963
		var ray := Vector3(cos(angle), 0, sin(angle))
		var radius := sqrt(0.045 + 0.65 * i / 39.0)
		var travel := 0.65 if i == 39 else 0.27 + 0.025 * (i % 10)
		var t := clampf((sec - 0.5) / travel, 0.0, 1.0)
		var bounce := clampf((sec - 0.5 - travel) / 0.2, 0.0, 1.0)
		var start := Vector3(0, 0.83 + 0.09 * (i % 5), -0.42) if i >= 30 else ray * 0.32 + Vector3.UP * (0.19 + 0.09 * (i % 6))
		b.visible = true
		b.scale = Vector3.ONE * maxf(0.001, burst)
		b.position = start.lerp(ray * radius * 0.87, t) + ray * radius * 0.13 * bounce
		b.position.y += 4.9 * travel * travel * t * (1.0 - t) + 0.32 * bounce * (1.0 - bounce)
		b.rotation = Vector3(TAU * (t - 1.0), angle + 1.5 * (1.0 - t), 0.48 * sin(PI * bounce))


func on_revive() -> void:
	super()
	if props.has("bricks"):
		props["bricks"].visible = false
	if fx != null:
		fx.visible = true
