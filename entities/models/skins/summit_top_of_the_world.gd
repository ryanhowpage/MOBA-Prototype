extends "res://entities/models/summit.gd"
## Top Of The World, a Flagship skin for Summit: a climber with a small flag, a
## spirit's face in the snow behind them, the peak itself. Pivots of its own,
## the same in all three forms:
##   _slabs[0], [1]  the snow or crags on the left and right shoulder (forms 2, 3)
##   _slabs[2]       the snow on top of the pack (form 2)
##   _face           the spirit's face of frost behind the head (form 2). It
##                   faces +Z; scale and position bring it up or let it sink.
##   _cloud          holds the ring of cloud round the waist and its birds
##                   (form 3). rotation.y turns it, scale opens and closes it.
## The small flag hangs on _pennant, the blue rope on _coil and _rope_end (forms
## 1 and 2), the great peak on _shell and what is under it on _pack (form 3).

const BLUE := Color(0.25, 0.55, 1.0)

static var _blue_meshes := {}

var _slabs: Array[Node3D] = []
var _face: Node3D
var _cloud: Node3D


func _build() -> void:
	super()
	_slabs = [pivot(Vector3(0.22, 0.66, 0), torso), pivot(Vector3(-0.22, 0.66, 0), torso), pivot(Vector3(0, 0.86, -0.3), torso)]
	_face = pivot(Vector3(0, 1.22, -0.36), torso)
	_cloud = pivot(Vector3(0, 0.1, 0), torso)
	acts_recall = true
	foot_lift = 0.17
	stride = 0.54
	lean = 0.21


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var effort: float = [1.0, 0.55, 0.08][clampi(form - 1, 0, 2)]
	var breath := sin(time * 1.72)
	var scan := flourish()
	var look := scan * sin(4.4 * flourish_t() - 2.2)
	var plant := sin(2.0 * gait_phase - 0.4) * move_blend
	var free := 0.0 if _act != "" or _r_phase != 0 or _sw_t < PASSIVE_LAYER else 1.0 - ease01(3.0 * maxf(attack_kick, windup_blend))
	var still := idle_weight() * free
	hips.position.x -= 0.035 * still
	torso.rotation = torso.rotation.lerp(Vector3(-0.04 + effort * (0.32 + 0.09 * breath), 0.33 * look, -0.08 * effort), still)
	torso.rotation += Vector3(0.14 * plant, 0.17 * gait_wave(), -0.12 * step) * free
	head.rotation = head.rotation.lerp(Vector3(-0.16 - 0.52 * effort - 0.14 * scan, 0.22 * effort * sin(time) + 0.62 * look, 0.09 * scan), still)
	# The upper glove leaves the shaft to shade the visor.
	reach_for(arm_r, Vector3(-0.04, 0.23, 0.39), still)
	reach_for(arm_l, Vector3(0.04, 0.31, 0.45), still)
	reach_for(arm_l, Vector3(0.11, 1.06, 0.32), scan * free)
	_arm(arm_r, Vector3(-0.75 - 0.59 * step, 0, -0.36), move_blend * free)
	_arm(arm_l, Vector3(-0.39 + 0.79 * step, 0, 0.48), move_blend * free)
	_pick(Vector3(0.38 + 0.37 * move_blend, 0, 0.34 - 0.26 * step), free)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	_cloud.rotation.y = time * 0.53
	_cloud.scale = Vector3.ONE * (1.0 + 0.065 * breath + 0.14 * cast)
	_face.position = Vector3(0, 1.22 + 0.09 * breath, -0.36 + 0.06 * cast)
	_face.rotation = Vector3(-0.13 + 0.12 * cast, 0.21 * sin(time * 0.8) + 0.39 * look, 0)
	_face.scale = Vector3.ONE * (1.0 + 0.07 * breath + 0.06 * cast)
	_rope_end.rotation.x += 0.57 * gait_wave(-1.21)
	for i in _slabs.size():
		var lag := sin(2.0 * gait_phase - 1.1 - 0.51 * i) * move_blend
		var slab := _slabs[i]
		slab.position = Vector3(0, 0.86, -0.3) if i == 2 else Vector3(0.22 - 0.44 * i, 0.66, 0)
		slab.position.y += 0.048 * lag + 0.039 * breath * effort
		slab.rotation = Vector3(-0.18 * lag, 0, 0.15 * gait_wave(-0.62 * i))
		slab.scale = Vector3.ONE


# Keep the pick plumb while the hand changes angle.
func _pick(angles: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	var grip := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var local := grip.orthonormalized().transposed() * Basis.from_euler(angles)
	_axe.quaternion = _axe.quaternion.slerp(local.get_rotation_quaternion(), weight)


func _recall_pose(w: float) -> void:
	hips.scale = Vector3.ONE
	_pennant.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if not props.has("flag"):
		return
	var flag: Node3D = props["flag"]
	var cloth: Node3D = props["flag/cloth"]
	flag.visible = w > 0.0
	# Only the two snow mounds touch the pole's foot. Leave them off in flight.
	for part_node in flag.get_children():
		if part_node is MeshInstance3D and part_node.position.y < 0.06:
			part_node.visible = w <= 0.0 or (recall_t >= 0.96 and recall_left >= 0.46)
	if w <= 0.0:
		return
	var t := recall_t
	var strike := smoothstep(0.43, 0.98, t)
	var retreat := smoothstep(1.14, 2.04, t)
	var kneel := strike * (1.0 - retreat)
	var salute := smoothstep(1.6, 2.32, t) * (1.0 - smoothstep(3.03, 3.75, t))
	var ridge := smoothstep(3.02, 4.4, t)
	var rise := 1.0 - smoothstep(0.14, 1.5, recall_left)
	var vanish := 1.0 - smoothstep(0.17, 0.66, recall_left)
	var pluck := 1.0 - smoothstep(0.0, 0.48, recall_left)
	var pace := sin(TAU * retreat)
	hips.position = hips.position.lerp(Vector3(0.07 * pace, 0.92 - 0.32 * kneel + 0.11 * ridge + rise, -0.41 * retreat), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.71 * kneel - 0.09 * salute, -0.21 * kneel, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.21 * kneel - 0.37 * ridge, 0.22 * salute, 0), w)
	_arm(leg_l, Vector3(-0.79 * kneel + 0.42 * pace, 0, 0.03), w)
	_arm(leg_r, Vector3(0.82 * kneel - 0.42 * pace, 0, -0.03), w)
	_arm(arm_l, Vector3(-1.86 + 1.34 * strike + 0.49 * retreat, 0, 0.25 - 0.2 * ridge), w)
	reach_for(arm_l, Vector3(0.09, 0.97, 0.34), salute * w)
	_arm(arm_r, Vector3(0.19 - 0.27 * ridge, 0, -0.54 + 0.48 * ridge), w)
	_pick(Vector3(-0.36 * kneel, 0, 0.19), w)
	for slab in _slabs:
		slab.position.y += w * ridge * (0.23 + 0.025 * sin(time * 2.7))
	var hand := (hips.transform * torso.transform * arm_l.transform * hand_l.transform).origin
	flag.rotation = Vector3(0, 0.31, -0.46 * (1.0 - strike) + 0.17 * pluck)
	flag.scale = Vector3.ONE * maxf(0.001, 1.85 * w * (1.0 - pluck))
	var socket := hand - flag.basis * Vector3(0, 0.36, 0)
	flag.position = socket.lerp(Vector3(0.36, 0.015, 0.72), smoothstep(0.79, 0.99, t)) + Vector3.UP * 1.15 * pluck
	cloth.rotation = Vector3(0, 0.51 * sin(5.1 * t), -0.13 + 0.15 * sin(3.7 * t))
	_pennant.scale = Vector3.ONE * (1.0 - 0.999 * w)
	var narrow := 1.0 - 0.32 * ridge - 0.31 * rise
	hips.scale = Vector3.ONE.lerp(Vector3(narrow, 1.0 + 0.13 * ridge, narrow) * (1.0 - 0.999 * vanish), w)
	if fx != null:
		fx.visible = vanish * w < 0.88


func _death_extra(d: float) -> void:
	# Undo Summit's sideways roll. The gloves stay on the pick until the knee hits.
	rotation.x = 0.0
	rotation.z = 0.0
	position.y = 0.0
	var brace := smoothstep(0.0, 0.23, d)
	var knee := smoothstep(0.16, 0.45, d)
	var fall := smoothstep(0.44, 0.78, d)
	hips.position = Vector3(0.0, 0.92 - 0.43 * knee - 0.25 * fall, -0.27 * fall)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.21 + 0.29 * brace + 1.05 * fall, 0, -0.14 * knee * (1.0 - fall))
	head.rotation = Vector3(0.34 * knee - 0.41 * fall, 0.79 * fall, 0)
	leg_l.rotation = Vector3(-0.93 * knee + 2.43 * fall, 0, 0.18 * knee)
	leg_r.rotation = Vector3(1.16 * knee + 0.29 * fall, 0, -0.12 * fall)
	reach_for(arm_r, Vector3(-0.27, 0.24, 0.5))
	reach_for(arm_l, Vector3(-0.21, 0.32, 0.44))
	_arm(arm_l, Vector3(-3.04, 0, -0.21), fall)
	_arm(arm_r, Vector3(-0.38, 0, -1.31), fall)
	_pick(Vector3(0.0, 0, PI - 1.57 * fall), 1.0)
	_face.scale = Vector3.ONE * (1.0 - 0.999 * knee)
	_cloud.scale = _face.scale
	_pennant.scale = _face.scale
	_rope_end.rotation = Vector3(-1.26 * fall, 0, 0)
	for i in _slabs.size():
		var slide := smoothstep(0.05 * i, 0.38 + 0.05 * i, d)
		_slabs[i].position += Vector3([0.59, -0.67, 0.18][i], -1.14, -0.37) * slide
		_slabs[i].rotation.x = 2.1 * slide
		_slabs[i].scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.64, 1.0, slide))
	if props.has("flag"):
		var flag: Node3D = props["flag"]
		var cloth: Node3D = props["flag/cloth"]
		var wave := smoothstep(0.7, 0.99, d)
		flag.visible = d > 0.65
		flag.position = Vector3(0.52, 0.02, 0.91)
		flag.scale = Vector3.ONE * maxf(0.001, 1.76 * smoothstep(0.65, 0.79, d))
		cloth.rotation = Vector3(0, 0.93 * sin(TAU * wave), -1.39 * smoothstep(0.48, 1.0, wave))


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	_pennant.scale = Vector3.ONE
	_cloud.scale = Vector3.ONE
	_face.scale = Vector3.ONE
	for slab in _slabs:
		slab.scale = Vector3.ONE
	if props.has("flag"):
		props["flag"].visible = false


## The axe and rope that fall when they die are the usual red ones, painted in
## their mesh: gives them a copy in this skin's blue, once.
func _blue_paint(lying: Node3D) -> void:
	var gear := lying.get_node_or_null("Gear") as Node3D
	if gear == null or gear.has_meta("blue"):
		return
	gear.set_meta("blue", true)
	for mi: MeshInstance3D in gear.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh:
			mi.mesh = _blued(mi.mesh)


static func _blued(mesh: ArrayMesh) -> ArrayMesh:
	if _blue_meshes.has(mesh):
		return _blue_meshes[mesh]
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		if arrays[Mesh.ARRAY_COLOR] != null:
			var paint: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for v in paint.size():
				var c := paint[v]
				if c.r > c.b * 1.5:
					paint[v] = Color(BLUE.r * c.r, BLUE.g * c.r, BLUE.b * c.r, c.a)
			arrays[Mesh.ARRAY_COLOR] = paint
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_blue_meshes[mesh] = out
	return out
