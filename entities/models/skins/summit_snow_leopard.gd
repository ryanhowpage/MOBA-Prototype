extends "res://entities/models/summit.gd"
## Snow Leopard, a skin for Summit: a leopard hood, ice claws and a tail to
## balance with. Pivots of its own, for the animators:
##   _hood            the leopard's head over her helmet, from the nape
##   _ear_l, _ear_r   its ears (on _hood): rotation.y turns them, x lays them back
##   _tail[0..5]      the tail from the root to the tip, each on the one before;
##                    rotation.y swings it sideways, rotation.x lifts it

const TAIL := [Vector3(0, 0.0, -0.17), Vector3(0, -0.13, -0.14), Vector3(0, -0.11, -0.18), Vector3(0, 0.0, -0.22), Vector3(0, 0.12, -0.18), Vector3(0, 0.19, -0.08)]

static var _iced_meshes := {}

var _hood: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _tail: Array[Node3D] = []


func _build() -> void:
	super()
	_hood = pivot(Vector3(0, -0.02, -0.08), head)
	_ear_l = pivot(Vector3(0.122, 0.225, 0.05), _hood)
	_ear_r = pivot(Vector3(-0.122, 0.225, 0.05), _hood)
	var on: Node3D = hips
	for at: Vector3 in TAIL:
		on = pivot(at, on)
		_tail.append(on)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# The tail balances every step and lashes with a strike.
	var hit := sin(PI * attack_kick)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	for i in _tail.size():
		var late := 0.75 * i
		var rest := 0.10 * sin(time * 1.5 - late) * (0.5 + 0.18 * i)
		var walk := 0.20 * gait_wave(-0.4 - late * 0.6) * move_blend
		_tail[i].rotation = Vector3(0.05 * sin(time * 1.1 - late) + 0.10 * move_blend * (1.0 if i < 2 else -0.4) + 0.09 * cast, rest + walk + 0.22 * hit * (1.0 if i % 2 == 0 else 0.6), 0)
	var twitch := maxf(0.0, sin(time * 2.3) - 0.93) * 6.0
	_ear_l.rotation = Vector3(-0.35 * maxf(hit, cast), -0.25 * twitch, 0)
	_ear_r.rotation = Vector3(-0.35 * maxf(hit, cast), 0.0, 0.10 * maxf(0.0, sin(time * 1.7) - 0.93) * 6.0)


func _death_extra(d: float) -> void:
	super(d)
	for lying: Node3D in [_ground_axe, _ground_rope]:
		if lying != null:
			_ice_paint(lying)


## The axe and rope that fall when you die are the usual red ones, painted in
## their mesh: gives them a copy in this skin's ice blue, once.
func _ice_paint(lying: Node3D) -> void:
	var gear := lying.get_node_or_null("Gear") as Node3D
	if gear == null or gear.has_meta("iced"):
		return
	gear.set_meta("iced", true)
	for mi: MeshInstance3D in gear.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh:
			mi.mesh = _iced(mi.mesh)


static func _iced(mesh: ArrayMesh) -> ArrayMesh:
	if _iced_meshes.has(mesh):
		return _iced_meshes[mesh]
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		if arrays[Mesh.ARRAY_COLOR] != null:
			var paint: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for v in paint.size():
				var c := paint[v]
				if c.r > c.b * 1.5:
					paint[v] = Color(c.r * 0.36, c.r * 0.76, c.r * 1.1, c.a)
			arrays[Mesh.ARRAY_COLOR] = paint
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_iced_meshes[mesh] = out
	return out
