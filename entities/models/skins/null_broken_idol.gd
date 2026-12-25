extends "res://entities/models/null.gd"
## Broken Idol, a skin for Null: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## stone mantle is in two halves, on Null's own _tail_l and _tail_r.

const STARS := 14
static var _star_mesh: ArrayMesh

var _halo: Node3D  ## Facing +Z: the gold sunburst, then what is left of it, then a ring of light.
var _shards_l: Node3D  ## The loose slabs behind the left shoulder, later that wing.
var _shards_r: Node3D  ## The right ones.
var _mask: Node3D  ## The marble face: whole, half, then a chip of the left cheek.

var _low_stars: MultiMeshInstance3D  ## Rank 3 of the ultimate: small stars that drift around the feet.


func _build() -> void:
	super()
	_halo = pivot(Vector3(0, 0.05, -0.16), head)
	_shards_l = pivot(Vector3(0.12, 0.5, -0.17), torso)
	_shards_r = pivot(Vector3(-0.12, 0.5, -0.17), torso)
	_mask = pivot(Vector3(0, 0, 0.12), head)


func _pose(delta: float) -> void:
	super(delta)
	_drift_stars()
	if time <= 0.0 or form == 1:
		return
	# Nothing holds the pieces up: they drift, and lag behind what the body does.
	var lag := 0.10 * sin(time * 1.7) + 0.14 * move_blend
	var out := -0.20 * attack_kick + 0.12 * windup_blend
	_shards_l.rotation = Vector3(0.05 * sin(time * 1.3), lag, 0.05 * sin(time * 1.1) + out)
	_shards_r.rotation = Vector3(0.05 * sin(time * 1.3 + 0.8), -lag, -0.05 * sin(time * 1.1 + 0.8) - out)
	_halo.rotation.z = 0.06 * sin(time * 0.8) if form == 2 else fmod(time * 0.35, TAU)


func _death_extra(d: float) -> void:
	super(d)
	if _low_stars != null:
		_low_stars.hide()
	# The pieces let go and hang down.
	var k := ease01(d / 0.8)
	_shards_l.rotation = Vector3(0.3, 0.2, -0.9) * k
	_shards_r.rotation = Vector3(0.3, -0.2, 0.9) * k


## Open Sky at the level the ultimate's third rank opens (18): a ring of small
## stars around the feet. Made when it is first needed, so it is never part of
## the body the mesh stands in for.
func _drift_stars() -> void:
	var owner_ := get_parent()
	var on: bool = form == 3 and owner_ != null and "level" in owner_ and int(owner_.level) >= 18
	if _low_stars == null:
		if not on:
			return
		_low_stars = MultiMeshInstance3D.new()
		_low_stars.multimesh = MultiMesh.new()
		_low_stars.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_low_stars.multimesh.mesh = _star()
		_low_stars.multimesh.instance_count = STARS
		_low_stars.material_override = DarkRelay.glow_mat(Color("DCE6FF"), 1.8)
		_low_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_low_stars)
	_low_stars.visible = on
	if not on:
		return
	for i in STARS:
		var odd := RiseFx.odd(i * 3 + 2)
		var a := TAU * i / STARS + time * (0.35 + 0.25 * odd)
		var r := 0.42 + 0.34 * RiseFx.odd(i * 5 + 1)
		var at := Vector3(cos(a) * r, 0.10 + 0.22 * odd + 0.05 * sin(time * 1.4 + i), sin(a) * r)
		var size := (0.035 + 0.045 * RiseFx.odd(i * 7)) * (0.75 + 0.25 * sin(time * 2.6 + i * 1.9))
		_low_stars.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a + time) * Basis.from_scale(Vector3.ONE * size), at))


## A little four-pointed star with some depth, one unit from the middle to a tip.
static func _star() -> ArrayMesh:
	if _star_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			var p := []
			for k in 2:
				var a := TAU * (i + k) / 8.0
				p.append(Vector3(sin(a), cos(a), 0) * (1.0 if (i + k) % 2 == 0 else 0.26))
			for z in [0.2, -0.2]:
				for v: Vector3 in ([Vector3(0, 0, z), p[0], p[1]] if z > 0.0 else [Vector3(0, 0, z), p[1], p[0]]):
					st.add_vertex(v)
		st.generate_normals()
		_star_mesh = st.commit()
	return _star_mesh
