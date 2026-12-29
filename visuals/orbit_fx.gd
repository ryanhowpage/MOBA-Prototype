class_name OrbitFx
extends RefCounted
## Solid pieces that gravity or a magnet holds in the air: stone, iron and
## wreckage that lift, circle a body, get dragged into a point or are flung off
## (visuals/shaders/fx_orbit.gdshader). Lit and opaque like the models. A piece
## is [how far out, how high, where round the circle (radians, 0 is +Z), size,
## delay in seconds], and a set draws in one go. Under a root that is tilted
## (a rolling wheel of scrap) set near to 1 and bob to 0.

const SHADER := preload("res://visuals/shaders/fx_orbit.gdshader")

static var _meshes := {}


## Hangs `pieces` of `mesh` round `root` for `life` seconds, colored `low` with
## `high` where they light themselves. `look` sets any of the shader's settings:
## spin, enter, leave, from_r, from_y, to_r, to_y, whirl, lean, tumble, bob,
## glow, trim, rough, metal, near.
static func hang(root: Node3D, mesh: Mesh, low: Color, high: Color, pieces: Array, life: float, look := {}) -> RiseFx.Pieces:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = pieces.size()
	var wide := 0.0
	var tall := 0.0
	var ends := 0.0
	for i in pieces.size():
		var p: Array = pieces[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(p[3]), Vector3.ZERO))
		mm.set_instance_color(i, Color(p[0], p[1], RiseFx.odd(i * 3 + 5), 0))
		var when := Color(p[4], maxf(life, 0.05), RiseFx.odd(i * 7 + 2), p[2])
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		wide = maxf(wide, p[0] + p[3].length())
		tall = maxf(tall, p[1] + p[3].length() * 0.5)
	wide *= maxf(maxf(look.get("from_r", 1.0), look.get("to_r", 1.0)), 1.0)
	var out := RiseFx.Pieces.new()
	out.name = "Orbit"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = AABB(Vector3(-wide, -1.0, -wide), Vector3(wide * 2.0, tall + 3.0, wide * 2.0))
	out.tall = tall
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	out.mat.set_shader_parameter("low", SkinKit.toned(low))
	out.mat.set_shader_parameter("high", SkinKit.toned(high))
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## What a unit wears for as long as something lasts: hang pieces on it with a
## long life and it takes them away when the time is up, the unit falls or,
## with `shielded`, its shield is gone.
class Worn extends Node3D:
	var champ
	var life := 3.0
	var shielded := false
	var _had_shield := false
	## Called with where it stood (a root at its feet) when it breaks off in sight.
	var on_break := Callable()
	var _skin := SkinKit.painting
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		# A puppet's shield arrives a moment after the cast does.
		var active := shielded and float(champ.get("shield")) > 0.0
		_had_shield = _had_shield or active
		var gone := shielded and not active and (_had_shield or _t > 0.5)
		var up: bool = champ.get("alive") != false
		if up and _t < life and not gone:
			return
		if up and on_break.is_valid() and AbilityFx.viewer_sees(champ):
			var root := AbilityFx.spawn_root(Vector3(champ.global_position.x, 0, champ.global_position.z), 1.2)
			if root != null:
				SkinKit.draw_with(_skin, on_break, [root])
		queue_free()


## Puts a Worn called `key` on `u` for `life` seconds, in place of the last one.
static func wear(u, key: String, life: float, shielded := false) -> Worn:
	take_off(u, key)
	var out := Worn.new()
	out.name = key
	out.champ = u
	out.life = life
	out.shielded = shielded
	out._had_shield = shielded and float(u.get("shield")) > 0.0
	out.add_to_group("ability_fx")
	u.add_child(out)
	return out


## Takes `key` off `u` at once, without breaking it.
static func take_off(u, key: String) -> void:
	var old = u.get_node_or_null(key)
	if old != null:
		old.name = key + "Old"
		old.queue_free()


## `count` pieces round a circle `r` wide at height `y`, as uneven as `rough`
## (0 to 1). `spread` is how far up and down they scatter (m).
static func ring(count: int, r: float, y: float, size: Vector3, delay := 0.0, rough := 0.35, spread := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var big := 1.0 + rough * 1.4 * (RiseFx.odd(i * 3 + count) - 0.5)
		out.append([r * (1.0 + rough * 0.5 * (RiseFx.odd(i * 5 + 1) - 0.5)),
			y + spread * (RiseFx.odd(i * 7 + 4) - 0.5) * 2.0,
			turn + TAU * (i + rough * 0.7 * (RiseFx.odd(i + count) - 0.5)) / count,
			size * big, delay + 0.08 * rough * RiseFx.odd(i + 11)])
	return out


## A cut boulder about 1 m across, centered. `kind` picks one of three.
static func rock(kind := 0) -> ArrayMesh:
	return _made("rock%d" % kind, func(st: SurfaceTool) -> void:
		# A ball cut flat by a dozen planes, so it breaks like stone.
		var cuts := []
		for i in 13:
			var y := 1.0 - 2.0 * (i + 0.5) / 13.0
			var a := i * 2.39996 + kind * 1.7
			var n := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			cuts.append([n, 0.36 + 0.14 * RiseFx.odd(i * 3 + kind * 31)])
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 12
		ball.rings = 6
		var arr := ball.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var at := func(p: Vector3) -> Vector3:
			var far := 0.6
			for c: Array in cuts:
				var d: float = p.dot(c[0])
				if d > 0.05:
					far = minf(far, c[1] / d)
			return p * far
		for i in range(0, idx.size(), 3):
			var f := [at.call(v[idx[i]]), at.call(v[idx[i + 1]]), at.call(v[idx[i + 2]])]
			if (f[2] - f[0]).cross(f[1] - f[0]).length() > 0.0002:
				RiseFx._face(st, f))


## A spike of iron filings: broad at the foot, drawn out to a needle, one unit
## tall, like iron over a magnet.
static func spike() -> ArrayMesh:
	return _made("spike", func(st: SurfaceTool) -> void:
		var ys := [0.0, 0.12, 0.34, 0.64, 1.0]
		var rs := [0.5, 0.27, 0.15, 0.075, 0.0]
		for i in 7:
			var a := TAU * i / 7.0
			var b := TAU * (i + 1) / 7.0
			for k in 4:
				var f := [Vector3(cos(a) * rs[k], ys[k], sin(a) * rs[k]), Vector3(cos(a) * rs[k + 1], ys[k + 1], sin(a) * rs[k + 1]),
					Vector3(cos(b) * rs[k + 1], ys[k + 1], sin(b) * rs[k + 1]), Vector3(cos(b) * rs[k], ys[k], sin(b) * rs[k])]
				if k == 3:
					f.remove_at(2)
				RiseFx._face(st, f))


## A torn piece of ship's hull about 1 m across, facing +Z: a buckled panel with
## a rib down it and a bent-over corner.
static func scrap() -> ArrayMesh:
	return _made("scrap", func(st: SurfaceTool) -> void:
		var rim := [Vector3(-0.5, -0.34, -0.1), Vector3(-0.44, 0.2, -0.05), Vector3(-0.2, 0.46, 0.02), Vector3(0.12, 0.33, 0.0),
			Vector3(0.36, 0.44, 0.16), Vector3(0.52, 0.02, -0.04), Vector3(0.3, -0.4, -0.12), Vector3(-0.1, -0.3, 0.0)]
		var mid := Vector3(0, 0, 0.13)
		var back := Vector3(0, 0, -0.07)
		for i in rim.size():
			var a: Vector3 = rim[i]
			var b: Vector3 = rim[(i + 1) % rim.size()]
			RiseFx._face(st, [mid, a, b])
			RiseFx._face(st, [mid + back, b + back, a + back])
			RiseFx._face(st, [b, a, a + back, b + back])
		# Two ribs, face by face: append_from() would drop the loose faces above.
		for x in [-0.13, 0.1]:
			var box := func(i: int, j: int, k: int) -> Vector3:
				return Basis(Vector3.BACK, 0.12) * Vector3(0.035 * i, 0.36 * j, 0.045 * k) + Vector3(x, 0.0, 0.12)
			for side in [-1, 1]:
				RiseFx._face(st, [box.call(side, -1, -side), box.call(side, 1, -side), box.call(side, 1, side), box.call(side, -1, side)])
				RiseFx._face(st, [box.call(-side, side, 1), box.call(side, side, 1), box.call(side, side, -1), box.call(-side, side, -1)])
			RiseFx._face(st, [box.call(-1, 1, 1), box.call(-1, -1, 1), box.call(1, -1, 1), box.call(1, 1, 1)]))


## A length of girder about 1 m long, along Y: two flanges and a web.
static func girder() -> ArrayMesh:
	return _made("girder", func(st: SurfaceTool) -> void:
		for part: Array in [[Vector3(0.3, 1.0, 0.07), Vector3(0, 0, 0.13)], [Vector3(0.3, 0.86, 0.07), Vector3(0, -0.07, -0.13)], [Vector3(0.07, 0.95, 0.26), Vector3.ZERO]]:
			var bar := BoxMesh.new()
			bar.size = part[0]
			st.append_from(bar, 0, Transform3D(Basis.IDENTITY, part[1])))


static func _made(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_meshes[key] = st.commit()
	return _meshes[key]
