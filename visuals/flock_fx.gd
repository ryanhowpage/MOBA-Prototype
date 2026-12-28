class_name FlockFx
extends RefCounted
## Drones and robot birds in flight for ability effects: attack runs from one
## spot to another, or laps around one, each trailing light
## (visuals/shaders/fx_flock.gdshader and fx_flock_trail.gdshader). A flock of
## any size is two draws. A run is [start, the point it bends toward, end,
## delay, seconds]. For a drone that a Voyager owns and keeps, use a model;
## for insects, SwarmFx.

const SHADER := preload("res://visuals/shaders/fx_flock.gdshader")
const TRAIL := preload("res://visuals/shaders/fx_flock_trail.gdshader")

static var _ribbon: ArrayMesh


class Flock extends Node3D:
	var mats: Array[ShaderMaterial] = []
	var age := 0.0
	var life := 1.0
	## How high it flies off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		for m in mats:
			m.set_shader_parameter("age", age)
		if age > life:  # all of them have flown off
			for n: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", false, false):
				RiseFx.stop_drawing(n)
			set_process(false)


## Flies `runs` of `mesh` under `root`, each about `size` m wide. `paint` is
## [body, second paint, light]. `look`: "life" (seconds until all are gone),
## "tail", "thick" and "strength" of the trails, and the shaders' every, hold,
## bob, flap, glow.
static func fly(root: Node3D, mesh: Mesh, paint: Array, runs: Array, size: float, look := {}) -> Flock:
	var ways := []
	var done := 0.0
	for r: Array in runs:
		ways.append([Transform3D(Basis(r[0], r[1], r[2]), Vector3.ZERO), r[3], r[4]])
		done = maxf(done, r[3] + r[4])
	var out := _make(mesh, paint, ways, size, look, look.get("life", done + 0.05))
	root.add_child(out)
	return out


## `count` of `mesh` flying laps `r` m around `root` for `life` seconds, `high`
## off the deck and `deep` from the lowest to the highest. `lap` is seconds per
## lap, and `look.wide` the share of `r` they start and end at.
static func circle(root: Node3D, mesh: Mesh, paint: Array, count: int, r: float, high: float, deep: float, size: float, lap: float, life: float, look := {}) -> Flock:
	var ways := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i + count)) / count
		var out_ := r * (0.72 + 0.4 * RiseFx.odd(i * 5 + 1))
		var turn := 1.0 if RiseFx.odd(i * 7 + 2) > 0.3 else -1.0
		var arm := Vector3(cos(a), 0, sin(a)) * out_
		ways.append([Transform3D(Basis(arm, Vector3.UP * (high + deep * (RiseFx.odd(i * 3) - 0.5)), arm.cross(Vector3.UP) * turn), Vector3.ZERO),
			look.get("delay", 0.0) + 0.12 * RiseFx.odd(i * 11), lap * (0.8 + 0.45 * RiseFx.odd(i * 13))])
	look = look.duplicate()
	look["circling"] = 1.0
	var out := _make(mesh, paint, ways, size, look, life)
	root.add_child(out)
	return out


static func _make(mesh: Mesh, paint: Array, ways: Array, size: float, look: Dictionary, life: float) -> Flock:
	paint = SkinKit.toned_all(paint)
	var out := Flock.new()
	out.name = "Flock"
	out.life = look.get("life", life)
	var reach := AABB(ways[0][0].basis.x if not ways.is_empty() else Vector3.ZERO, Vector3.ZERO)
	for w: Array in ways:
		var b: Basis = w[0].basis
		if look.has("circling"):
			var most := maxf(look.get("wide", Vector2.ONE).x, look.get("wide", Vector2.ONE).y)
			for p in [b.x, -b.x, b.z, -b.z]:
				reach = reach.expand(p * most + b.y)
		else:
			for p in [b.x, b.y, b.z]:
				reach = reach.expand(p)
	out.tall = reach.end.y
	for kind in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh if kind == 0 else _strip()
		mm.instance_count = ways.size()
		for i in ways.size():
			mm.set_instance_transform(i, ways[i][0])
			mm.set_instance_custom_data(i, Color(ways[i][1], maxf(ways[i][2], 0.05), RiseFx.odd(i * 3 + 2), size * (0.85 + 0.3 * RiseFx.odd(i * 5))))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.custom_aabb = reach.grow(size + 0.6)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER if kind == 0 else TRAIL
		if kind == 0:
			for i in 3:
				mat.set_shader_parameter(["body", "trim", "light"][i], Color(paint[i]))
		else:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var glow := StrandFx.tint(Color(paint[2]))
			for i in 3:
				mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(glow[i]))
		mat.set_shader_parameter("life", life)
		for k: String in look:
			mat.set_shader_parameter(k, look[k])
		n.material_override = mat
		out.mats.append(mat)
		out.add_child(n)
	return out


# ----------------------------------------------------------------- meshes

## Kite's survey drone, 1 m long, nose at +Z: a long faceted hull with a lit
## eye, four stub wings and a tail light.
static func drone() -> ArrayMesh:
	return RiseFx._made("flock_drone", func(st: SurfaceTool) -> void:
		var rows := [Vector2(0.05, -0.5), Vector2(0.15, -0.3), Vector2(0.21, 0.0), Vector2(0.19, 0.25), Vector2(0.13, 0.4), Vector2(0.0, 0.5)]
		_hull(st, rows, [Color(0.7, 0, 0), Color(0, 0, 0), Color(0, 1, 0), Color(0, 0, 0), Color(1, 0, 0)], 1.0, 0.72)
		for s in [-1.0, 1.0]:
			_wing(st, [Vector3(0.14 * s, 0.05, 0.16), Vector3(0.62 * s, 0.10, -0.12), Vector3(0.58 * s, 0.10, -0.26), Vector3(0.12 * s, 0.05, -0.18)], Color(0, 1, 0))
			_wing(st, [Vector3(0.62 * s, 0.10, -0.12), Vector3(0.68 * s, 0.11, -0.15), Vector3(0.64 * s, 0.11, -0.30), Vector3(0.58 * s, 0.10, -0.26)], Color(1, 0, 0))
			_wing(st, [Vector3(0.05 * s, 0.06, -0.26), Vector3(0.24 * s, 0.24, -0.50), Vector3(0.22 * s, 0.24, -0.60), Vector3(0.05 * s, 0.05, -0.44)], Color(0, 0, 0)))


## Corvid's scout: a robot crow 1 m across the wings, beak at +Z, with a lit
## eye and lit wing edges.
static func crow() -> ArrayMesh:
	return RiseFx._made("flock_crow", func(st: SurfaceTool) -> void:
		var rows := [Vector2(0.03, -0.30), Vector2(0.10, -0.12), Vector2(0.12, 0.06), Vector2(0.085, 0.20), Vector2(0.075, 0.28), Vector2(0.0, 0.44)]
		_hull(st, rows, [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0), Color(1, 0, 0), Color(0, 1, 0)], 1.0, 0.85)
		for s in [-1.0, 1.0]:
			var root := Vector3(0.06 * s, 0.05, 0.14)
			var back := Vector3(0.06 * s, 0.05, -0.10)
			var bend := Vector3(0.32 * s, 0.05, 0.20)
			_wing(st, [root, bend, Vector3(0.30 * s, 0.05, -0.14), back], Color(0, 0, 1))
			# Three long feathers, with a gap between each.
			_wing(st, [bend, Vector3(0.64 * s, 0.05, 0.04), Vector3(0.60 * s, 0.05, -0.02), Vector3(0.31 * s, 0.05, 0.08)], Color(0, 0, 1))
			_wing(st, [Vector3(0.31 * s, 0.05, 0.08), Vector3(0.58 * s, 0.05, -0.10), Vector3(0.52 * s, 0.05, -0.17), Vector3(0.30 * s, 0.05, -0.02)], Color(0, 0, 1))
			_wing(st, [Vector3(0.30 * s, 0.05, -0.02), Vector3(0.48 * s, 0.05, -0.22), Vector3(0.40 * s, 0.05, -0.27), Vector3(0.30 * s, 0.05, -0.14)], Color(0, 0, 1))
			_wing(st, [root, Vector3(0.32 * s, 0.055, 0.23), bend, Vector3(0.06 * s, 0.055, 0.10)], Color(1, 0, 1))
			_wing(st, [Vector3(0.0, 0.03, -0.24), Vector3(0.13 * s, 0.03, -0.50), Vector3(0.05 * s, 0.03, -0.54), Vector3(0.0, 0.03, -0.46)], Color(0, 0, 0)))


## A body turned around Z: `rows` are (radius, z) from tail to nose, `paint`
## the color flags of each ring between them, `wide` and `tall` its shape.
static func _hull(st: SurfaceTool, rows: Array, paint: Array, wide: float, tall: float) -> void:
	const SIDES := 8
	for k in rows.size() - 1:
		for i in SIDES:
			var a := TAU * i / SIDES
			var b := TAU * (i + 1) / SIDES
			var ring := func(row: Vector2, x: float) -> Vector3: return Vector3(cos(x) * row.x * wide, sin(x) * row.x * tall, row.y)
			var quad := [ring.call(rows[k], a), ring.call(rows[k + 1], a), ring.call(rows[k + 1], b), ring.call(rows[k], b)]
			var n: Vector3 = (quad[2] - quad[0]).cross(quad[1] - quad[3]).normalized()
			if n.dot(quad[0] + quad[2] - Vector3(0, 0, quad[0].z + quad[2].z)) < 0.0:
				n = -n
			for v in [0, 1, 2, 0, 2, 3]:
				st.set_color(paint[k])
				st.set_normal(n)
				st.add_vertex(quad[v])


## A flat blade from its four corners.
static func _wing(st: SurfaceTool, v: Array, paint: Color) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(paint)
		st.set_normal(Vector3.UP)
		st.add_vertex(v[i])


## A strip that the trail shader lays along the path.
static func _strip() -> ArrayMesh:
	if _ribbon == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 10:
			for c in [[0, 0], [0, 1], [1, 0], [0, 1], [1, 1], [1, 0]]:
				st.set_uv(Vector2((i + c[0]) / 10.0, c[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3((i + c[0]) / 10.0, c[1], 0))
		_ribbon = st.commit()
	return _ribbon
