class_name RiseFx
extends RefCounted
## Solid things for ability effects that burst up out of the deck, stand a
## while and sink away (visuals/shaders/fx_solid.gdshader). Meshes stand on
## y = 0 and are one unit tall; each piece is [Transform3D, delay in seconds].

const SHADER := preload("res://visuals/shaders/fx_solid.gdshader")

static var _meshes := {}


## A set of pieces drawn at once.
class Pieces extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## How high it stands off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)


## The later of `so_far` and the end of a piece whose shader reads `when` as
## red its delay and green its life, with a frame to spare.
static func over_by(so_far: float, when: Color) -> float:
	return maxf(so_far, when.r + maxf(when.g, 0.05) + 0.05)


## Takes a burnt-out effect out of the picture, but not its children: embers
## and smoke may still be flying. Never do that with `layers = 0`: Godot then
## loses track of the lights that shone on it, and reports it when they go.
static func stop_drawing(fx: GeometryInstance3D) -> void:
	RenderingServer.instance_set_visible(fx.get_instance(), false)


## Raises `pieces` of `mesh` under `root` for `life` seconds each, colored
## from `low` at the foot to `high` at the tip. With `trim` only the top above
## that height is `high`.
static func up(root: Node3D, mesh: Mesh, low: Color, high: Color, pieces: Array, life: float, glow := 0.6, trim := 0.0) -> Pieces:
	low = SkinKit.toned(low)
	high = SkinKit.toned(high)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = pieces.size()
	var reach := AABB()
	var ends := 0.0
	for i in pieces.size():
		mm.set_instance_transform(i, pieces[i][0])
		reach = reach.merge(pieces[i][0] * mesh.get_aabb())
		var when := Color(pieces[i][1], piece_life(life, i), 0, 0)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
	var out := Pieces.new()
	out.name = "Rise"
	out.multimesh = mm
	out.ends = ends
	# A little room for the overshoot as it bursts up.
	out.custom_aabb = reach.grow(0.3)
	out.tall = reach.end.y
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	out.mat.set_shader_parameter("low", low)
	out.mat.set_shader_parameter("high", high)
	out.mat.set_shader_parameter("glow", glow)
	out.mat.set_shader_parameter("trim", trim)
	out.material_override = out.mat
	root.add_child(out)
	return out


## How long piece `i` stands: no two sink at once, and never zero, which the
## shader divides by.
static func piece_life(life: float, i: int) -> float:
	return maxf(life - 0.12 * odd(i), 0.05)


## `count` pieces in a ring `r` wide. `lean` tips them outward (radians; a
## negative one inward) and `rough` is how uneven they are, 0 to 1.
static func ring(count: int, r: float, size: Vector3, lean := 0.0, delay := 0.0, rough := 0.35, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * (i + rough * (odd(i + count) - 0.5)) / count
		var here := Vector3(sin(a), 0, cos(a)) * r * (1.0 + rough * 0.5 * (odd(i * 5 + 2) - 0.5))
		var big := 1.0 + rough * (odd(i * 3 + 1) - 0.5) * 1.6
		# The camera looks down from +Z: a piece leaning at it would show only
		# its tip, so the near ones stand up straighter, and shorter so they
		# don't hide who stands behind them.
		var near := clampf(cos(a) * 1.4, 0.0, 1.0)
		var tip := lean * (1.0 + rough * (odd(i * 7) - 0.5)) * (1.0 - 0.9 * near)
		big *= 1.0 - 0.25 * near
		var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tip)
		out.append([Transform3D(way * Basis.from_scale(size * Vector3(sqrt(big), big, sqrt(big))), here), delay + 0.05 * rough * odd(i)])
	return out


## A six-sided crystal with a slanted point.
static func crystal() -> ArrayMesh:
	return _made("crystal", func(st: SurfaceTool) -> void:
		var tip := Vector3(0.1, 1.0, 0.06)
		for i in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			var foot := [Vector3(cos(a), 0, sin(a)) * 0.34, Vector3(cos(b), 0, sin(b)) * 0.34]
			var neck := [Vector3(cos(a) * 0.5, 0.60 + 0.07 * cos(a), sin(a) * 0.5), Vector3(cos(b) * 0.5, 0.60 + 0.07 * cos(b), sin(b) * 0.5)]
			_face(st, [foot[0], neck[0], neck[1], foot[1]])
			_face(st, [neck[0], tip, neck[1]]))


## A curved bulkhead plate with a raised rib and cut corners, facing +Z.
static func plate() -> ArrayMesh:
	return _made("plate", func(st: SurfaceTool) -> void:
		var cols := [-0.5, -0.36, -0.12, 0.12, 0.36, 0.5]
		var tops := [0.72, 1.0, 1.0, 1.0, 1.0, 0.72]
		for i in 5:
			var x0: float = cols[i]
			var x1: float = cols[i + 1]
			var rib := 0.09 if i == 2 else 0.0
			var z0: float = -0.75 * x0 * x0 + rib
			var z1: float = -0.75 * x1 * x1 + rib
			var h0: float = tops[i]
			var h1: float = tops[i + 1]
			var thick := Vector3(0, 0, -0.13 - rib)
			var front := [Vector3(x0, 0, z0), Vector3(x0, h0, z0), Vector3(x1, h1, z1), Vector3(x1, 0, z1)]
			var back := front.map(func(v: Vector3) -> Vector3: return v + thick)
			_face(st, front)
			_face(st, [back[3], back[2], back[1], back[0]])
			_face(st, [front[1], back[1], back[2], front[2]])
			_face(st, [front[0], back[0], back[1], front[1]])
			_face(st, [front[2], back[2], back[3], front[3]]))


## A slab of torn deck plating.
static func slab() -> ArrayMesh:
	return _made("slab", func(st: SurfaceTool) -> void:
		var rim := [Vector2(-0.5, 0.0), Vector2(-0.42, 0.7), Vector2(-0.1, 1.0), Vector2(0.18, 0.78), Vector2(0.5, 0.9), Vector2(0.44, 0.0)]
		var front := rim.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, 0.1))
		var back := rim.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, -0.1))
		_face(st, front)
		var turned := back.duplicate()
		turned.reverse()
		_face(st, turned)
		for i in rim.size():
			var j := (i + 1) % rim.size()
			_face(st, [front[j], front[i], back[i], back[j]]))


## A squat boulder, one unit tall and about as wide.
static func boulder() -> ArrayMesh:
	return _rock("boulder", [[0.0, 0.44], [0.38, 0.56], [0.76, 0.40]])


## A jagged crag that comes to a point.
static func crag() -> ArrayMesh:
	return _rock("crag", [[0.0, 0.50], [0.34, 0.40], [0.70, 0.19]])


## Rough rock from rows of [height, how wide], closed at the top.
static func _rock(key: String, shape: Array) -> ArrayMesh:
	return _made(key, func(st: SurfaceTool) -> void:
		var rows := []
		for row: Array in shape:
			var at := []
			for i in 7:
				var k := i + rows.size() * 7
				var a := TAU * (i + 0.45 * rows.size() + 0.35 * (odd(k) - 0.5)) / 7.0
				var r: float = row[1] * (0.78 + 0.44 * odd(k * 3 + 1))
				at.append(Vector3(cos(a) * r, row[0] + (0.2 * (odd(k * 5) - 0.5) if row[0] > 0.0 else 0.0), sin(a) * r))
			rows.append(at)
		for i in 7:
			var j := (i + 1) % 7
			for k in rows.size() - 1:
				_face(st, [rows[k][i], rows[k][j], rows[k + 1][i]])
				_face(st, [rows[k][j], rows[k + 1][j], rows[k + 1][i]])
			_face(st, [rows[-1][i], rows[-1][j], Vector3(0.05, 1.0, -0.04)]))


## One flat face from its corners in order (clockwise seen from outside).
static func _face(st: SurfaceTool, v: Array) -> void:
	var n: Vector3 = (v[2] - v[0]).cross(v[1] - v[0]).normalized()
	for i in range(1, v.size() - 1):
		for p: Vector3 in [v[0], v[i], v[i + 1]]:
			st.set_normal(n)
			st.add_vertex(p)


static func _made(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_meshes[key] = st.commit()
	return _meshes[key]


## A steady made-up number from 0 to 1.
static func odd(i: int) -> float:
	return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)


## A piece cut out of plate steel: `outline` is its corners in order, standing
## in X and Y, and `thick` its depth, narrowing to `tip` of that at the top.
## `key` names it, so it is only built once.
static func cut(key: String, outline: PackedVector2Array, thick: float, tip := 1.0) -> ArrayMesh:
	return _made("cut:" + key, func(st: SurfaceTool) -> void:
		var rim := outline.duplicate()
		if not Geometry2D.is_polygon_clockwise(rim):
			rim.reverse()
		var at := func(v: Vector2, side: float) -> Vector3:
			return Vector3(v.x, v.y, side * thick * 0.5 * lerpf(1.0, tip, clampf(v.y, 0.0, 1.0)))
		var tris := Geometry2D.triangulate_polygon(rim)
		for i in range(0, tris.size(), 3):
			var t := [rim[tris[i]], rim[tris[i + 1]], rim[tris[i + 2]]]
			if (t[2] - t[0]).cross(t[1] - t[0]) < 0.0:
				t.reverse()
			_face(st, t.map(func(v: Vector2) -> Vector3: return at.call(v, 1.0)))
			t.reverse()
			_face(st, t.map(func(v: Vector2) -> Vector3: return at.call(v, -1.0)))
		for i in rim.size():
			var a := rim[i]
			var b := rim[(i + 1) % rim.size()]
			_face(st, [at.call(a, 1.0), at.call(a, -1.0), at.call(b, -1.0), at.call(b, 1.0)]))


## A lump of broken rock, one unit tall.
static func rock() -> ArrayMesh:
	return _made("rock", func(st: SurfaceTool) -> void:
		var rows := [[0.0, 0.34], [0.3, 0.52], [0.72, 0.42], [1.0, 0.16]]
		var at := func(y: int, i: int) -> Vector3:
			var k := posmod(i, 7)
			var a := TAU * (k + 0.5 * (y % 2)) / 7.0
			var w: float = rows[y][1] * (0.78 + 0.44 * odd(y * 7 + k + 3))
			return Vector3(cos(a) * w, rows[y][0] + 0.09 * (odd(y * 5 + k) - 0.5), sin(a) * w * 0.85)
		var top := []
		for i in 7:
			top.append(at.call(3, 6 - i))
			for y in 3:
				_face(st, [at.call(y, i), at.call(y, i + 1), at.call(y + 1, i)])
				_face(st, [at.call(y, i + 1), at.call(y + 1, i + 1), at.call(y + 1, i)])
		top.reverse()
		_face(st, top))
