class_name PaneFx
extends RefCounted
## Panes for ability effects: walls and domes of hard light, polished mirror
## plates and the splinters they break into (visuals/shaders/fx_pane.gdshader).
## Every pane faces its own +Z. A piece is [Transform3D, delay in seconds].
## Colors are always [shade, body, edge].

const SHADER := preload("res://visuals/shaders/fx_pane.gdshader")

static var _meshes := {}


## A set of panes drawn at once.
class Panes extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## How high it stands off the deck.
	var tall := 0.0
	## Turns the whole set about its up axis (radians a second).
	var spin := 0.0
	var strength := 1.0:
		set(v):
			strength = v
			mat.set_shader_parameter("strength", v)

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)
		if spin != 0.0:
			rotate_object_local(Vector3.UP, spin * delta)


## Draws `pieces` of `mesh` under `root` for `life` seconds each. `look` sets
## any of the shader's settings (unfold, gather, fly, glass, edge, tiles,
## mirror, snap, leave) and "spin".
static func up(root: Node3D, mesh: Mesh, colors: Array, pieces: Array, life: float, look := {}) -> Panes:
	colors = SkinKit.toned_all(colors)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = pieces.size()
	var reach := AABB()
	var ends := 0.0
	for i in pieces.size():
		mm.set_instance_transform(i, pieces[i][0])
		var when := Color(pieces[i][1], RiseFx.piece_life(life, i), RiseFx.odd(i * 3 + 5), 0)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.merge(pieces[i][0] * mesh.get_aabb())
	var out := Panes.new()
	out.name = "Panes"
	out.multimesh = mm
	out.ends = ends
	var spin: float = look.get("spin", 0.0)
	var wide := reach.size.length() * 0.5 if spin != 0.0 else 0.4
	out.custom_aabb = reach.grow(wide + float(look.get("gather", 0.0)) + float(look.get("fly", 0.0)) * 0.6)
	out.tall = reach.end.y
	out.spin = spin
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	for i in 3:
		out.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	for k: String in look:
		if k != "spin":
			out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## Panes standing in a ring `r` wide, facing out, evenly spaced. The ones
## nearest the camera (+Z) are lower, so they don't hide who is inside.
static func ring(count: int, r: float, size: Vector2, lean := 0.0, delay := 0.0, step := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * i / count
		var low := 1.0 - 0.45 * maxf(cos(a), 0.0)
		var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean)
		out.append([Transform3D(way * Basis.from_scale(Vector3(size.x, size.y * low, 1.0)), Vector3(sin(a), 0, cos(a)) * r), delay + step * i])
	return out


## Six-sided tiles over a half ball `r` wide around `at`, closing row by row
## from the deck to the crown over `secs`.
static func dome(r: float, size: float, at := Vector3.ZERO, secs := 0.2, delay := 0.0, squash := 1.0) -> Array:
	var out := []
	var rows := [[10, 0.16], [9, 0.62], [5, 1.06], [1, PI / 2.0]]
	for k in rows.size():
		var n: int = rows[k][0]
		var lift: float = rows[k][1]
		for i in n:
			var a := TAU * (i + 0.5 * (k % 2)) / n
			var way := Vector3(sin(a) * cos(lift), sin(lift), cos(a) * cos(lift))
			out.append([Transform3D(facing(way) * Basis.from_scale(Vector3(size, size, 1.0)), at + way * r * Vector3(1, squash, 1)),
				delay + secs * k / 3.0 + 0.03 * RiseFx.odd(i + k)])
	return out


## `count` splinters around `at`, each facing the way it will fly.
static func splinters(count: int, at: Vector3, size: float, delay := 0.0, rise := 0.35) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + RiseFx.odd(i)) / count
		var way := Vector3(sin(a), rise + 0.5 * (RiseFx.odd(i * 3) - 0.4), cos(a)).normalized()
		var big := size * (0.5 + 0.9 * RiseFx.odd(i * 5 + 1))
		out.append([Transform3D(facing(way) * Basis(Vector3.BACK, i * 1.7) * Basis.from_scale(Vector3(big, big, 1.0)), at + way * 0.12), delay])
	return out


## The turn that points a pane's face along `way`.
static func facing(way: Vector3) -> Basis:
	var z := way.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	return Basis(x, z.cross(x), z)


## Light on the deck that swells and dies: `r` is as far as it reaches.
static func pool(root: Node3D, col: Color, r: float, life: float, power := 0.4) -> MeshInstance3D:
	var glow := AbilityFx.sprite(col, r * 2.0, "smoke", Vector3(0, 0.06, 0))
	glow.rotation.x = -PI / 2.0
	root.add_child(glow)
	var m: StandardMaterial3D = glow.material_override
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.albedo_color.a = 0.0
	var tw := glow.create_tween()
	tw.tween_property(m, "albedo_color:a", power, minf(0.1, life * 0.3))
	tw.tween_property(m, "albedo_color:a", 0.0, maxf(life - 0.1, 0.05)).set_ease(Tween.EASE_IN)
	return glow


# ---------------------------------------------------------------- shapes

## A six-sided tile one unit across, around its middle.
static func hex() -> ArrayMesh:
	return _made("hex", _around(6, 0.5, PI / 6.0), 0.07)


## A round plate one unit across, around its middle.
static func disc() -> ArrayMesh:
	return _made("disc", _around(28, 0.5, 0.0), 0.05)


## A panel one unit wide and tall with cut corners, standing on y = 0.
static func panel() -> ArrayMesh:
	return _made("panel", [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 0.84), Vector2(0.34, 1), Vector2(-0.34, 1), Vector2(-0.5, 0.84)], 0.06)


## A sail one unit tall: wide at its foot, a point at the top.
static func sail() -> ArrayMesh:
	return _made("sail", [Vector2(-0.30, 0), Vector2(0.30, 0), Vector2(0.44, 0.40), Vector2(0.0, 1.0), Vector2(-0.44, 0.40)], 0.05)


## A sharp splinter, around its middle.
static func shard() -> ArrayMesh:
	return _made("shard", [Vector2(-0.22, -0.42), Vector2(0.20, -0.20), Vector2(0.06, 0.5)], 0.05)


static func _around(n: int, r: float, turn: float) -> Array:
	var out := []
	for i in n:
		var a := turn + TAU * i / n
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


## A flat pane from its corners (counterclockwise): a rim `inset` wide, where
## UV2.x runs from 0 to 1, round a face where it stays 1.
static func _made(key: String, corners: Array, inset: float) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var n := corners.size()
	var inner := []
	for i in n:
		var here: Vector2 = corners[i]
		var a: Vector2 = (here - corners[(i + n - 1) % n]).normalized()
		var b: Vector2 = (corners[(i + 1) % n] - here).normalized()
		var na := Vector2(-a.y, a.x)
		var nb := Vector2(-b.y, b.x)
		inner.append(here + (na + nb) * inset / (1.0 + na.dot(nb)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(p: Vector2, deep: float) -> void:
		st.set_normal(Vector3.BACK)
		st.set_uv(p)
		st.set_uv2(Vector2(deep, 0))
		st.add_vertex(Vector3(p.x, p.y, 0))
	for i in n:
		var j := (i + 1) % n
		for q: Array in [[corners[i], 0.0], [inner[i], 1.0], [corners[j], 0.0], [corners[j], 0.0], [inner[i], 1.0], [inner[j], 1.0]]:
			put.call(q[0], q[1])
	for i in range(1, n - 1):
		for p: Vector2 in [inner[0], inner[i + 1], inner[i]]:
			put.call(p, 1.0)
	_meshes[key] = st.commit()
	return _meshes[key]
