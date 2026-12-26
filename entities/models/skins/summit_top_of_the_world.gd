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


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_cloud.rotation.y = time * 0.35
	# The face breathes, looks where they look and leans in for a cast.
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	_face.position = Vector3(0, 1.22 + 0.025 * sin(time * 1.1), -0.36 + 0.06 * cast)
	_face.rotation = Vector3(-0.05 + 0.12 * cast, 0.10 * sin(time * 0.6), 0)
	_face.scale = Vector3.ONE * (1.0 + 0.05 * cast)


func _death_extra(d: float) -> void:
	super(d)
	for lying: Node3D in [_ground_axe, _ground_rope]:
		if lying != null:
			_blue_paint(lying)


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
