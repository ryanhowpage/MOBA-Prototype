extends "res://entities/models/monolith.gd"
## City That Walks, a Flagship skin for Monolith: a house, a street, a skyline.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Each
## of his own loose pieces carries something else in every form:
##   _corner  the chimney / chimneys with a cat / the airship
##   _vine    a flower basket / a shop sign / a neon sign, hanging
##   _cables  nothing / the washing line behind him / nothing
##   _gimbal  nothing / nothing / the hands of the clock
##   _debris  bricks, mailbox, flower pot, dollhouse / mailbox, tree, bicycle,
##            tram / four small towers

## Three floors on the plinth (which stays on _slab): ground, middle, top with
## the roof. Each starts at the slab's own origin, so position.y -0.4 slides a
## floor down into the one below. The door, clock hands and trains ride on
## their floors, the chimney or airship (_corner) and the hanging sign (_vine) on the top one.
var _floors: Array[Node3D] = []
var _door: Node3D  ## The front door (forms 1 and 2), hinged on his right. rotation.y -1.6 is wide open.
var _trains: Node3D  ## Both trains on the elevated line (form 3). rotation.y drives them round.


func _build() -> void:
	super()
	for i in 3:
		_floors.append(pivot(Vector3.ZERO, _slab))
	_door = pivot(Vector3(-0.1, 0.5, 0.29), _floors[0])
	_trains = pivot(Vector3(0, 1.0, 0.01), _floors[1])
	_gimbal.reparent(_floors[1], false)
	_cables.reparent(_floors[1], false)
	_corner.reparent(_floors[2], false)
	_vine.reparent(_floors[2], false)
	acts_recall = true
	motion_style({
		"breath_rate": 1.1, "breath": 0.13, "sway": 0.0,
		"fidget": "dip", "fidget_every": 7.8, "fidget_len": 2.8, "bounce": 0.15,
		"hip_roll": 0.15, "swagger": 0.29, "tilt": 0.1, "atk_lean": 0.8, "atk_follow": 2.2,
		"cast_snap": 1.8, "cast_accent": "recoil", "cast_amp": 0.8,
	})


var _placement_time := -1.0


func _pose(delta: float) -> void:
	if recalling and _placement_time < 0.0:
		_placement_time = time - recall_t
	elif not recalling and recall_w <= 0.0:
		_placement_time = -1.0
	if time > 0.0:
		for piece in _debris:
			piece.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	_slab.scale = Vector3.ONE
	_trains.scale = Vector3.ONE
	_slab.position.x = 0.0
	for leg in _legs:
		leg.scale = Vector3.ONE
		leg.rotation.z = 0.0
	if props.has("mailbox"):
		props["mailbox"].visible = false
	if fx != null:
		fx.visible = true
	if dying:
		return
	var free := (1.0 - cast_env()) * (1.0 - windup_blend) * (1.0 - attack_kick)
	var idle := idle_weight() * free
	var walk := move_blend * free
	var t := flourish_t()
	var reach := smoothstep(0.03, 0.64, flourish())
	var pat := sin(PI * smoothstep(0.35, 0.54, t)) * reach
	var crooked := reach * (1.0 - smoothstep(0.41, 0.51, t))
	var jolt := sin(PI * smoothstep(0.5, 0.63, t)) * reach
	_trains.rotation.y = -time * 1.29
	if form == 3:
		_gimbal.rotation.z = -time * TAU / 60.0
	_door.rotation.y = -0.9 * cast_env() - 0.5 * windup_blend - 0.53 * jolt
	_slab.rotation.z *= 1.0 - 0.91 * walk
	_slab.rotation.x *= 1.0 - 0.75 * walk
	_slab.rotation.y += 0.11 * sin(time * 0.95) * idle
	for i in 3:
		var floor_node := _floors[i]
		var impact := maxf(0.0, cos(2.0 * gait_phase + 0.58 * i - 1.0))
		var jump := 0.036 * impact * impact * walk
		var settle := fposmod(time - i * 0.46, 4.6)
		var shuffle := sin(PI * smoothstep(0.0, 0.84, settle)) * idle if form == 2 else 0.0
		floor_node.position = Vector3((0.095 if i != 1 else -0.09) * shuffle, jump + 0.05 * shuffle + 0.022 * jolt, 0)
		floor_node.rotation = Vector3(0, -0.14 * shuffle, 0.04 * shuffle)
	_floors[1].position.x += 0.13 * crooked - 0.022 * jolt
	_floors[1].rotation.z -= 0.066 * crooked
	_vine.rotation.z += 0.41 * jolt
	if form == 1:
		for i in 4:
			var side := 1.0 if i % 2 == 0 else -1.0
			var x := 0.53 if i < 2 else 0.2
			_place(i, Vector3(side * x, 1.25 - 0.09 * side, 0.4 if i < 2 else 0.51), idle, 1.0)
	_place(2, Vector3(0.98 - 0.31 * pat, 1.48 + 0.13 * reach, 0.12), reach, 1.15)
	_place(0, Vector3(0.84 - 0.14 * pat, 1.39, 0.14), reach, 1.0)


# The four orbiters are modelled off center along local X.
func _place(i: int, at: Vector3, weight: float, size: float) -> void:
	var part_node := _debris[i]
	var radius := 0.9 + 0.15 * (i % 2)
	var here := part_node.position + part_node.basis.x * radius
	# Choose the turn at the start of this placement, not once per frame.
	var rate := 0.5 if i % 2 == 0 else -0.4
	var start := (_placement_time if _placement_time >= 0.0 else time) * rate + i * 1.6
	var turn := roundf(start / TAU) * TAU
	part_node.rotation.y = lerpf(part_node.rotation.y, turn, weight)
	part_node.scale = Vector3.ONE * lerpf(1.0, size, weight)
	part_node.position = here.lerp(at, weight) - part_node.basis.x * radius


# Each higher floor travels with the ones below it, with a brief recoil.
func _stack(p: float, w: float) -> float:
	var roof := smoothstep(0.19, 0.34, p)
	var middle := smoothstep(0.42, 0.57, p)
	var ground := smoothstep(0.65, 0.81, p)
	var knock := 0.0
	for i in 3:
		var start := 0.34 + 0.23 * i
		knock += sin(PI * smoothstep(start, start + 0.078, p))
	var levels := [0.22 * ground, 0.22 * ground + 0.405 * middle, 0.22 * ground + 0.405 * middle + 0.42 * roof]
	for i in 3:
		_floors[i].position = _floors[i].position.lerp(Vector3(0, -float(levels[i]) + 0.038 * knock, 0), w)
		_floors[i].rotation = _floors[i].rotation.lerp(Vector3.ZERO, w)
	return knock


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0:
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var square := smoothstep(0.0, 0.15, p)
	var fold := smoothstep(0.56, 0.92, p)
	var pack := smoothstep(0.78, 0.96, p)
	var knock := _stack(p, w)
	var hop := clampf((1.5 - recall_left) / 0.61, 0.0, 1.0)
	var lift := 1.0 - smoothstep(0.0, 0.83, recall_left)
	var up := 0.92 * hop * (1.0 - hop) + 1.09 * lift
	_slab.rotation = _slab.rotation.lerp(Vector3(0, 0.54 * lift, 0.1 * sin(TAU * hop)), w)
	_slab.position.y = lerpf(_slab.position.y, hip_height - 0.41 * fold + up, w)
	_slab.scale = Vector3.ONE.lerp(Vector3(1.0 - 0.38 * pack, 1.0 + 0.06 * square - 0.6 * fold - 0.047 * knock, 1.0 - 0.25 * pack), w)
	_door.rotation.y = lerpf(_door.rotation.y, -1.19 * sin(PI * square), w)
	for i in 2:
		_legs[i].scale = Vector3.ONE * (1.0 - 0.999 * fold * w)
		_legs[i].position.y = lerpf(_legs[i].position.y, _slab.position.y, w)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var at := Vector3(side * (0.74 + 0.19 * sin(PI * square)), 1.55 - 0.21 * i + 0.06 * knock, 0.04)
		_place(i, at.lerp(_slab.position + Vector3.UP * 0.21, fold), square * w, 1.0 - 0.999 * fold)
	_trains.rotation.y = lerp_angle(_trains.rotation.y, -2.6 * p, square * w)
	if fx != null:
		fx.visible = pack * w < 0.8


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var p := clampf(d * 1.87 + 0.15, 0.0, 1.0)
	var knock := _stack(p, 1.0)
	var buckle := smoothstep(0.32, 0.52, d)
	var fall := smoothstep(0.49, 0.73, d)
	var land := sin(PI * smoothstep(0.73, 0.81, d))
	_slab.position = Vector3(0, hip_height - 0.35 * buckle + 0.086 * fall + 0.05 * land, 0.18 * fall)
	_slab.rotation = Vector3(-1.56 * fall + 0.09 * land, 0, 0.18 * sin(PI * fall))
	_slab.scale = Vector3(1, 1.0 - 0.06 * knock - 0.26 * buckle, 1.0 - 0.608 * fall)
	_corner.position = Vector3(0.45, 1.86 + 0.055 * knock, 0.02)
	_corner.rotation = Vector3(0, 0, 0.1 * knock)
	_cables.rotation = Vector3(0.44 * knock, 0, 0)
	_vine.rotation = Vector3(0.36 * fall, 0, 0.5 * knock)
	_gimbal.rotation.z = -0.87 * buckle
	_door.rotation.y = -0.69 * knock
	_trains.rotation.y = -1.82 * buckle
	_trains.scale = Vector3.ONE * (1.0 - 0.999 * buckle)
	for leg in _legs:
		leg.position.y = hip_height * (1.0 - buckle) + 0.061 * buckle
		leg.rotation = Vector3.ZERO
		leg.scale = Vector3.ONE * (1.0 - 0.999 * buckle)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var drop := smoothstep(0.025 * i, 0.39 + i * 0.025, d)
		var target := Vector3(0.75 * side, 0.15, -0.49 + 0.21 * i)
		_place(i, target.lerp(_slab.position, fall), drop, 1.0 - 0.999 * fall)
	if fx != null:
		fx.visible = buckle < 0.8
	if props.has("mailbox"):
		var box_node: Node3D = props["mailbox"]
		var flag: Node3D = props["mailbox/flag"]
		var appear := smoothstep(0.42, 0.6, d)
		box_node.visible = appear > 0.0
		box_node.position = Vector3(0.32, 0, 0.81)
		box_node.rotation.y = -0.28
		box_node.scale = Vector3.ONE * maxf(0.001, 1.32 * appear)
		flag.rotation.x = 1.6 * smoothstep(0.82, 0.95, d) - 0.14 * sin(PI * smoothstep(0.95, 0.999, d))


func on_revive() -> void:
	super()
	if props.has("mailbox"):
		props["mailbox"].visible = false
		props["mailbox"].scale = Vector3.ONE
	if fx != null:
		fx.visible = true
