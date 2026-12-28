class_name BeltFx
extends RefCounted
## Solid lit pieces that circle a spot or a unit: wreckage, moon rock, scrap in
## a magnet's grip (visuals/shaders/fx_belt.gdshader). They swing in, circle
## and drop away, all in one draw. For pieces thrown once use TossFx, for ones
## that stand on the deck RiseFx.

const SHADER := preload("res://visuals/shaders/fx_belt.gdshader")

static var _meshes := {}


class Ring extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0
	## How high it stands off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		if age > life:  # all of them have dropped away
			RiseFx.stop_drawing(self)
			set_process(false)

	## Lets go now: the pieces fall away over the usual closing time.
	func let_go() -> void:
		var left := float(mat.get_shader_parameter("shut"))
		if life - age > left:
			life = age + left
			mat.set_shader_parameter("life", life)


## Sends `count` of `mesh` around `root` at about `r` meters for `life`
## seconds, painted `low` with `high` light along the edges. `opts`:
##   size, high_at   piece size and height off the deck (m)
##   rough_r, rough_y  how uneven the distance and height are (m)
##   turn            where the first piece starts (radians)
##   and the shader's speed, from, to, open, shut, tilt, bob, spin, glow, metal
static func ring(root: Node3D, mesh: Mesh, low: Color, high: Color, count: int, r: float, life: float, opts := {}) -> Ring:
	low = SkinKit.toned(low)
	high = SkinKit.toned(high)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var size: float = opts.get("size", 0.25)
	var up: float = opts.get("high_at", 0.9)
	var rough_r: float = opts.get("rough_r", r * 0.12)
	var rough_y: float = opts.get("rough_y", 0.3)
	for i in count:
		var a: float = opts.get("turn", 0.0) + TAU * (i + 0.6 * (RiseFx.odd(i * 3 + count) - 0.5)) / count
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size * (0.6 + 0.8 * RiseFx.odd(i * 11 + 4))), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(a, r + rough_r * 2.0 * (RiseFx.odd(i * 5 + 2) - 0.5),
			maxf(up + rough_y * 2.0 * (RiseFx.odd(i * 7 + 1) - 0.5), size * 0.5), RiseFx.odd(i + 9)))
	var out := Ring.new()
	out.name = "Orbit"
	out.multimesh = mm
	var wide: float = (r + rough_r) * maxf(1.0, float(opts.get("from", 1.6))) + size
	out.custom_aabb = AABB(Vector3(-wide, -0.5, -wide), Vector3(wide, 0, wide) * 2.0 + Vector3(0, up + rough_y + size + 1.0 + absf(sin(opts.get("tilt", 0.0))) * wide, 0))
	out.tall = up + rough_y + size
	out.life = life
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	out.mat.set_shader_parameter("low", low)
	out.mat.set_shader_parameter("high", high)
	out.mat.set_shader_parameter("life", life)
	out.mat.set_shader_parameter("reach", r)
	out.mat.set_shader_parameter("shut", 0.25)
	for k in ["speed", "from", "to", "open", "shut", "tilt", "bob", "spin", "glow", "rough", "metal"]:
		if opts.has(k):
			out.mat.set_shader_parameter(k, opts[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## A lump of rock about 1 m across, in flat broken faces.
static func rock() -> ArrayMesh:
	if not _meshes.has("rock"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Rings of corners from pole to pole, each pushed in or out.
		var rows := []
		for y in 5:
			var row := []
			for i in 7:
				var a := TAU * (i + 0.5 * (y % 2)) / 7.0
				var lat := PI * y / 4.0
				var out := 0.5 * (0.72 + 0.4 * RiseFx.odd(y * 13 + (i if y in [1, 2, 3] else 0) * 5 + 3))
				row.append(Vector3(cos(a) * sin(lat) * 1.1, cos(lat) * 0.85, sin(a) * sin(lat)) * out)
			rows.append(row)
		for y in 4:
			for i in 7:
				var j := (i + 1) % 7
				_tri(st, rows[y][i], rows[y][j], rows[y + 1][i])
				_tri(st, rows[y][j], rows[y + 1][j], rows[y + 1][i])
		_meshes["rock"] = st.commit()
	return _meshes["rock"]


## A flat face turned away from the middle.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-8:
		return
	if n.dot(a + b + c) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		st.set_normal(n.normalized())
		st.add_vertex(p)
