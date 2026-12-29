extends RefCounted
## Fish, water, glass, tentacles and wreckage for the ocean skins' effects
## (High Tide and Lucky Goldfish). Presentation only. Colors are given by the
## kits, which switch the skin's tones off while they draw (`own`).

const POOL := preload("res://visuals/fx_kits/skins/sea_pool.gdshader")
const GLASS := preload("res://visuals/fx_kits/skins/sea_glass.gdshader")
const CURL := preload("res://visuals/fx_kits/skins/sea_curl.gdshader")
const GHOST := preload("res://visuals/fx_kits/skins/sea_ghost.gdshader")

static var _made := {}


## One mesh whose shader is told its age.
class Timed extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		visible = age < life


static func _timed(root: Node3D, mesh: Mesh, shader: Shader, life: float, look: Dictionary) -> Timed:
	var t := Timed.new()
	t.mesh = mesh
	t.life = life
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.mat = ShaderMaterial.new()
	t.mat.shader = shader
	t.mat.set_shader_parameter("life", life)
	for k: String in look:
		t.mat.set_shader_parameter(k, look[k])
	t.material_override = t.mat
	root.add_child(t)
	return t


## A smooth round plate.
static func plate(r: float, tall: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = tall
	c.radial_segments = 28
	c.rings = 1
	return c


# ----------------------------------------------------------------- water

## Shallow water `r` wide on the deck. `water` is [deep, lit, foam].
static func pool(root: Node3D, water: Array, r: float, life: float, look := {}) -> Timed:
	if not _made.has("pool"):
		var q := PlaneMesh.new()
		q.size = Vector2(2, 2)
		_made["pool"] = q
	var all := {"deep": water[0], "mid": water[1], "foam": water[2], "ripples": maxf(r * 1.6, 2.5)}
	all.merge(look, true)
	var t := _timed(root, _made["pool"], POOL, life, all)
	t.scale = Vector3(r, 1, r)
	t.position.y = 0.05
	return t


## Drops thrown up from `at`, with a little mist.
static func splash(root: Node3D, water: Array, at: Vector3, size: float, count := 16, delay := 0.0) -> void:
	SprayFx.burst(root, MoltenFx.drop(), count, at, 0.18 * size, 2.0 * size, 4.2 * sqrt(size), 0.11 * size, 0.75,
			{"cold": water[1], "hot": water[2], "gravity": 11.0, "splat": 1.0, "glow": 0.35, "cool": 0.8, "tumble": 0.0}, Vector3.ZERO, delay)
	PuffFx.burst(root, (water[1] as Color).lerp(water[2], 0.5), water[2], PuffFx.ring(7, 0.35 * size, 0.42 * size, 1.1 * size, 1.0 * size, delay), 0.5, 0.35, {"dense": 0.2, "grow": 1.7})


## Bubbles that rise in a ring `r` wide.
static func bubbles(root: Node3D, col: Color, count: int, r: float, high: float, life: float, size := 0.15) -> CPUParticles3D:
	var p := AbilityFx.particles(root, {"tex": "ring", "col": Color(col, 0.9), "size": size, "amount": count, "life": life,
		"ring": [r * 0.35, r], "pos": Vector3(0, 0.15, 0), "dir": Vector3.UP, "spread": 12.0, "speed": high / life, "once": true})
	p.explosiveness = 0.35
	return p


## A wave `w` wide and `tall` high that curls over toward +Z, for a shot.
static func curl(node: Node3D, water: Array, w: float, tall: float) -> Timed:
	if not _made.has("curl"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Up the back, over the top, and down in front of the hollow.
		var side := PackedVector2Array([Vector2(-0.62, 0.0), Vector2(-0.44, 0.12), Vector2(-0.30, 0.32), Vector2(-0.20, 0.56), Vector2(-0.08, 0.78), Vector2(0.10, 0.94),
			Vector2(0.30, 1.0), Vector2(0.48, 0.95), Vector2(0.60, 0.82), Vector2(0.63, 0.67), Vector2(0.56, 0.55), Vector2(0.45, 0.50)])
		var cols := 14
		var at := func(i: int, j: int) -> Vector3:
			var u := float(i) / cols * 2.0 - 1.0
			# Lower and further back toward its ends.
			var low := 1.0 - 0.42 * pow(absf(u), 2.6)
			return Vector3(u * 0.5, side[j].y * low, side[j].x * low - 0.28 * u * u)
		for i in cols:
			for j in side.size() - 1:
				for c: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
					st.set_uv(Vector2(float(i + c[0]) / cols, float(j + c[1]) / (side.size() - 1)))
					st.add_vertex(at.call(i + c[0], j + c[1]))
		st.generate_normals()
		_made["curl"] = st.commit()
	var t := _timed(node, _made["curl"], CURL, 60.0, {"deep": water[0], "mid": water[1], "foam": water[2]})
	t.scale = Vector3(w, tall, tall * 0.95)
	return t


# ----------------------------------------------------------------- glass

## A round glass bowl `r` wide, open at the top, with water in it.
static func bowl(root: Node3D, r: float, life: float, level := 0.62) -> Timed:
	var t := _timed(root, _ball("bowl", 0.80), GLASS, life, {"level": level})
	t.scale = Vector3.ONE * r
	return t


## A soap bubble `r` wide around its own middle.
static func bubble(node: Node3D, r: float, life := 60.0) -> Timed:
	var t := _timed(node, _ball("bubble", 1.0), GLASS, life, {"film": 1.0})
	t.scale = Vector3.ONE * r
	return t


## A ball of radius 1 cut off at `cut` of its height. The bowl stands on y = 0,
## the bubble around the middle. UV.y is how far up it is.
static func _ball(key: String, cut: float) -> ArrayMesh:
	if _made.has(key):
		return _made[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 14
	var sides := 28
	var end := acos(clampf(1.0 - 2.0 * cut, -1.0, 1.0))
	for j in rows:
		for i in sides:
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var b: float = end * (j + c[1]) / rows
				var a: float = TAU * (i + c[0]) / sides
				var way := Vector3(sin(b) * cos(a), -cos(b), sin(b) * sin(a))
				st.set_normal(way)
				st.set_uv(Vector2(0, (1.0 - cos(b)) * 0.5 / cut))
				st.add_vertex(way + (Vector3.UP * 0.96 if cut < 1.0 else Vector3.ZERO))
	_made[key] = st.commit()
	return _made[key]


# ------------------------------------------------------------------ fish

## A round little fish, nose toward +Z, about 1 m long. COLOR.r marks the fins.
static func fish() -> ArrayMesh:
	return RiseFx._made("sea:fish", func(st: SurfaceTool) -> void:
		var rows := [Vector2(0.03, -0.30), Vector2(0.10, -0.20), Vector2(0.20, -0.02), Vector2(0.23, 0.14), Vector2(0.18, 0.31), Vector2(0.08, 0.42), Vector2(0.0, 0.46)]
		const SIDES := 8
		for k in rows.size() - 1:
			var lo: Vector2 = rows[k]
			var hi: Vector2 = rows[k + 1]
			for i in SIDES:
				for c: Array in [[i, lo], [i + 1, hi], [i, hi], [i, lo], [i + 1, lo], [i + 1, hi]]:
					var a: float = TAU * c[0] / SIDES
					var way := Vector3(cos(a) * 0.62, sin(a), 0)
					st.set_normal(Vector3(cos(a), sin(a) * 0.62, 0.25))
					st.set_color(Color(0.55 if sin(a) < -0.5 else 0.12, 0, 0))
					st.add_vertex(way * c[1].x + Vector3.BACK * c[1].y)
		# Two tail lobes, a sail and side fins, seen from both sides.
		for tri: Array in [
				[Vector3(0, 0, -0.24), Vector3(0.03, 0.30, -0.62), Vector3(0.05, 0.02, -0.50)], [Vector3(0, 0, -0.24), Vector3(0.05, 0.02, -0.50), Vector3(0.03, -0.24, -0.58)],
				[Vector3(0, 0.18, 0.20), Vector3(0, 0.42, -0.10), Vector3(0, 0.14, -0.14)],
				[Vector3(0.12, -0.04, 0.16), Vector3(0.38, -0.12, -0.10), Vector3(0.12, -0.10, 0.0)], [Vector3(-0.12, -0.04, 0.16), Vector3(-0.12, -0.10, 0.0), Vector3(-0.38, -0.12, -0.10)]]:
			var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
			for v: Vector3 in tri:
				st.set_normal(n)
				st.set_color(Color(1.0 if v != tri[0] else 0.5, 0, 0))
				st.add_vertex(v))


## `count` fish swimming laps around a body.
static func school(root: Node3D, body: Color, light: Color, count: int, r: float, size: float, life: float, look := {}) -> RiseFx.Pieces:
	var all := {"laps": 0.7, "high": 1.0, "deep": 1.3, "glow": 0.28}
	all.merge(look, true)
	return SwarmFx.circle(root, fish(), body, light, count, r, size, life, all)


# ------------------------------------------------------------- creatures

## A tentacle one unit tall that curls over at its tip, for GrowFx.up().
static func arm() -> ArrayMesh:
	return RiseFx._made("sea:arm", func(st: SurfaceTool) -> void:
		var path := func(v: float) -> Vector3:
			var w := clampf((v - 0.55) / 0.45, 0.0, 1.0)
			var a := w * 4.6
			var c := 0.17 * (1.0 - 0.45 * w)
			return Vector3(0.07 * sin(v * 6.0), 0.78 * minf(v / 0.55, 1.0) + c * sin(a), 0.10 * sin(v * 3.0) + 0.17 - c * cos(a) if w > 0.0 else 0.10 * sin(v * 3.0))
		var thick := func(v: float) -> float: return 0.155 * (1.0 - 0.84 * v) + 0.012
		GrowFx._tube(st, path, thick, 18, func(v: float) -> float: return 0.22 * v)
		for i in 9:
			var v := 0.10 + 0.085 * i
			_cup(st, path.call(v) + Vector3(0, 0, thick.call(v) * 0.9), Vector3(0, 0.1, 1).normalized(), thick.call(v) * 0.55))


## A sucker: a short pale cone at `at` that looks `way`.
static func _cup(st: SurfaceTool, at: Vector3, way: Vector3, r: float) -> void:
	var a := way.cross(Vector3.RIGHT).normalized()
	var b := way.cross(a)
	for i in 6:
		var p := (a * cos(TAU * i / 6.0) + b * sin(TAU * i / 6.0)) * r
		var q := (a * cos(TAU * (i + 1) / 6.0) + b * sin(TAU * (i + 1) / 6.0)) * r
		for v: Vector3 in [at + p, at + way * r * 0.55, at + q]:
			st.set_normal((way + (v - at)).normalized())
			st.set_color(Color(1.0, 0.5, 0))
			st.add_vertex(v)


## A ridged barnacle one unit tall with an open mouth.
static func barnacle() -> ArrayMesh:
	return RiseFx._made("sea:barnacle", func(st: SurfaceTool) -> void:
		# Ten plates that overlap, dark between them, round a dark mouth.
		var rows := [Vector2(0.80, 0.0), Vector2(0.64, 0.40), Vector2(0.40, 1.0), Vector2(0.27, 0.96), Vector2(0.14, 0.45), Vector2(0.0, 0.40)]
		var pale := [0.15, 0.55, 1.0, 0.8, 0.0, 0.0]
		const SIDES := 20
		for k in rows.size() - 1:
			for i in SIDES:
				for c: Array in [[i, k], [i + 1, k + 1], [i, k + 1], [i, k], [i + 1, k], [i + 1, k + 1]]:
					var a: float = TAU * c[0] / SIDES
					var out: bool = c[0] % 2 == 0
					var p: Vector2 = rows[c[1]]
					var r: float = p.x * (1.0 if out or c[1] > 2 else 0.80)
					st.set_normal(Vector3(cos(a), 0.5 if c[1] < 3 else -0.6, sin(a)).normalized())
					st.set_color(Color(pale[c[1]] * (1.0 if out else 0.15), 0, 0))
					st.add_vertex(Vector3(cos(a) * r, p.y * (1.0 if out else 0.92), sin(a) * r)))


## Half of a scallop shell, one unit tall, its ribs fanning up, bulging to +Z.
static func scallop() -> ArrayMesh:
	return RiseFx._made("sea:scallop", func(st: SurfaceTool) -> void:
		var at := func(u: float, v: float) -> Vector3:
			var a := u * 1.15
			var far := v * (1.0 - 0.10 * u * u) * (1.0 + 0.035 * cos(u * PI * 7.0) * v)
			var rib := 0.035 * cos(u * PI * 7.0) * v
			return Vector3(sin(a) * maxf(far, 0.10), cos(a) * far, 0.34 * sin(PI * minf(v * 0.72 + 0.04, 1.0)) * (1.0 - 0.5 * u * u) + rib)
		var paint := func(u: float, v: float) -> Color: return Color(clampf(0.25 + 0.55 * v + 0.30 * cos(u * PI * 7.0), 0.0, 1.0), absf(u), 0)
		GrowFx._patch(st, 28, 8, at, paint))


## A tricorn's brim, about 1.3 across: three corners out, three sides turned up.
## COLOR marks the braid along its edge.
static func brim() -> ArrayMesh:
	return RiseFx._made("sea:brim", func(st: SurfaceTool) -> void:
		var at := func(u: float, v: float) -> Vector3:
			var a := u * PI
			var side := 0.5 - 0.5 * cos(a * 3.0)
			var r := lerpf(0.24, 0.70 - 0.24 * side, v)
			return Vector3(sin(a) * r, 0.36 * side * v * v + 0.03 * v, cos(a) * r)
		var paint := func(_u: float, v: float) -> Color: return Color("20405E").srgb_to_linear() if v < 0.86 else Color("D2B050").srgb_to_linear()
		GrowFx._patch(st, 42, 7, at, paint))


## A tentacle from one unit to another. It shoots out, winds around the one it
## caught, and slides back. Never points at someone the viewer can't see.
class Reach extends MultiMeshInstance3D:
	const COUNT := 170
	const PITCH := 0.085
	var from: Node3D
	var to: Node3D
	var life := 0.9
	var size := 1.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > life or not AbilityFx._ok(from) or not AbilityFx._ok(to):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(from) and AbilityFx.viewer_sees(to)
		if visible:
			_lay()

	## Where the middle of the tentacle is `s` meters along it.
	func _at(s: float, a: Vector3, b: Vector3, span: float, side: Vector3) -> Vector3:
		if s < span:
			var u := s / span
			var sway := sin(u * 9.0 - _t * 11.0) * 0.16 * sin(PI * u)
			return a.lerp(b, u) + side * sway + Vector3.UP * (0.30 * sin(PI * u) + 0.10 * sin(u * 7.0 + _t * 8.0) * sin(PI * u))
		var w := s - span
		var r := 0.62 * size
		var turn := w / r
		var way := (a - b)
		var start := atan2(way.x, way.z)
		return to.global_position + Vector3(sin(start + turn) * r, b.y - to.global_position.y + 0.115 * turn, cos(start + turn) * r)

	func _lay() -> void:
		var a := from.global_position + Vector3(0, 1.15, 0)
		var b := to.global_position + Vector3(0, 0.55 * size, 0)
		var way := b - a
		way.y = 0.0
		if way.length() < 0.05:
			way = Vector3.BACK
		b -= way.normalized() * 0.62 * size
		var side := way.normalized().cross(Vector3.UP)
		var span := maxf(a.distance_to(b), 0.1)
		var full := span + 0.62 * size * TAU * 1.65
		var out := clampf(_t / 0.22, 0.0, 1.0)
		out = 1.0 - (1.0 - out) * (1.0 - out)
		var shown := full * out * clampf((life - _t) / 0.2, 0.0, 1.0)
		var n := mini(int(shown / PITCH), COUNT)
		# A long one spreads its pieces rather than stopping short.
		var gap := maxf(PITCH, shown / COUNT)
		multimesh.visible_instance_count = n
		var home := global_transform.affine_inverse()
		for i in n:
			var s := (i + 0.5) * gap
			var here := _at(s, a, b, span, side)
			var ahead := (_at(s + 0.05, a, b, span, side) - here).normalized()
			var up := Vector3.UP
			if absf(ahead.y) > 0.95:
				up = side
			var x := up.cross(ahead).normalized()
			var thick := lerpf(0.40, 0.13, s / full) * (0.55 + 0.45 * smoothstep(0.0, 0.3, shown - s))
			var face := Basis(x, ahead.cross(x), ahead)
			multimesh.set_instance_transform(i, home * Transform3D(face * Basis.from_scale(Vector3(thick, thick, maxf(gap * 2.2, thick * 0.7))), here))


## Sends a tentacle from `from` to `to`. `skin`, `belly` and `cup` are its colors.
static func reach(from, to, skin: Color, belly: Color, cup: Color, life: float, size := 1.0) -> Reach:
	if not AbilityFx._ok(from) or not AbilityFx._ok(to):
		return null
	var key := "joint" + skin.to_html()
	if not _made.has(key):
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 9
		ball.rings = 5
		var arr := ball.get_mesh_arrays()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in arr[Mesh.ARRAY_INDEX]:
			var v: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
			st.set_normal(arr[Mesh.ARRAY_NORMAL][i])
			st.set_color(skin.lerp(belly, smoothstep(0.24, 0.44, absf(v.x) * 0.8 - v.y * 0.3)))
			st.add_vertex(v)
		# A pair of suckers on the side the camera sees.
		for q in [-1.0, 1.0]:
			var out := Vector3(0.42 * q, 0.9, 0).normalized()
			for i in 6:
				var a := out.cross(Vector3.BACK)
				var p := (a * cos(TAU * i / 6.0) + Vector3.BACK * sin(TAU * i / 6.0)) * 0.17
				var r := (a * cos(TAU * (i + 1) / 6.0) + Vector3.BACK * sin(TAU * (i + 1) / 6.0)) * 0.17
				for v: Vector3 in [out * 0.44 + p, out * 0.58, out * 0.44 + r]:
					st.set_normal(out)
					st.set_color(cup)
					st.add_vertex(v)
		_made[key] = st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.32
		mat.emission_enabled = true
		mat.emission = skin
		mat.emission_energy_multiplier = 0.35
		mat.rim_enabled = true
		mat.rim = 0.5
		_made[key + "mat"] = mat
	var r := Reach.new()
	r.from = from
	r.to = to
	r.life = life
	r.size = size
	r.visible = false
	r.material_override = _made[key + "mat"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _made[key]
	mm.instance_count = Reach.COUNT
	mm.visible_instance_count = 0
	r.multimesh = mm
	return r if AbilityFx.spawn_into_world(r, from.global_position) else null


# ------------------------------------------------------------ ghost ship

## The deck of a sunken ship: planks, bulwarks, a bowsprit toward +Z and a mast
## with a torn sail at the back. About 6 m long, standing on y = 0.
static func ship(root: Node3D, body: Color, light: Color, life: float, size := 1.0) -> Timed:
	if not _made.has("ship"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := func(z: float) -> float:
			var u := (z + 2.6) / 5.4
			return 1.45 * pow(sin(PI * clampf(0.16 + 0.84 * (1.0 - u) * 0.62 + 0.0, 0.0, 1.0)), 0.8) if u > 0.45 else 1.45 - 0.55 * pow(1.0 - u / 0.45, 2.0)
		# Planks across, a few of them gone.
		for i in 18:
			if i in [4, 11]:
				continue
			var z := -2.5 + 0.30 * i
			var w: float = half.call(z)
			_timber(st, Transform3D(Basis(Vector3.UP, 0.05 * (RiseFx.odd(i) - 0.5)), Vector3(0.10 * (RiseFx.odd(i * 3) - 0.5), 0.10 + 0.05 * RiseFx.odd(i * 5), z)), Vector3(w * 2.0, 0.05, 0.24))
		# Bulwarks: ribs with two rails on each side.
		for s in [-1.0, 1.0]:
			for i in 9:
				var z := -2.4 + 0.60 * i
				var w: float = half.call(z)
				if not (s > 0.0 and i == 5):
					_timber(st, Transform3D(Basis(Vector3.BACK, -0.16 * s), Vector3(w * s, 0.34, z)), Vector3(0.09, 0.66, 0.11))
				if i < 8:
					var w2: float = half.call(z + 0.6)
					var a := Vector3(w * s * 1.05, 0.0, z)
					var b := Vector3(w2 * s * 1.05, 0.0, z + 0.6)
					var turn := Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z))
					for y in [0.36, 0.64]:
						if not (s < 0.0 and i == 3 and y > 0.5):
							_timber(st, Transform3D(turn, (a + b) * 0.5 + Vector3.UP * y), Vector3(0.05, 0.13, a.distance_to(b) + 0.03))
		_timber(st, Transform3D(Basis(Vector3.RIGHT, -0.38), Vector3(0, 0.85, 3.25)), Vector3(0.12, 0.12, 1.7))
		# The mast stands behind whoever is on deck.
		var foot := Vector3(0, 0, -1.7)
		_timber(st, Transform3D(Basis(Vector3.BACK, 0.05), foot + Vector3(0, 1.75, 0)), Vector3(0.17, 3.5, 0.17))
		_timber(st, Transform3D(Basis(Vector3.BACK, 0.12), foot + Vector3(-0.05, 3.05, 0.10)), Vector3(2.9, 0.10, 0.10))
		# The sail hangs in strips.
		for i in 6:
			var x := -1.2 + 0.47 * i
			var long := 1.15 + 0.75 * RiseFx.odd(i * 7 + 1)
			_cloth(st, foot + Vector3(x, 3.0 + 0.12 * x, 0.14), 0.42, long)
		_made["ship"] = st.commit()
	var t := _timed(root, _made["ship"], GHOST, life, {"body": body, "light": light})
	t.scale = Vector3.ONE * size
	return t


static func _timber(st: SurfaceTool, at: Transform3D, size: Vector3) -> void:
	for axis in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var a := Vector3.ZERO
			a[(axis + 1) % 3] = 0.5
			var b := Vector3.ZERO
			b[(axis + 2) % 3] = 0.5
			# From the lit rim to a dark middle.
			var ring := [a + b, b - a, -a - b, a - b]
			for i in 4:
				for v: Array in [[ring[i], 0.85], [ring[(i + 1) % 4], 0.85], [Vector3.ZERO, 0.0]]:
					st.set_normal((at.basis * n).normalized())
					st.set_color(Color(v[1], 0, 0))
					st.add_vertex(at * ((v[0] + n * 0.5) * size))


static func _cloth(st: SurfaceTool, top: Vector3, wide: float, long: float) -> void:
	for j in 5:
		for c: Array in [[-1, 0], [1, 1], [1, 0], [-1, 0], [-1, 1], [1, 1]]:
			var v := float(j + c[1]) / 5.0
			# Ends in a torn point.
			var w := wide * 0.5 * (1.0 - 0.55 * v * v)
			st.set_normal(Vector3(0, 0.3, 1).normalized())
			st.set_color(Color(0.25 + 0.6 * v, 0, 0))
			st.add_vertex(top + Vector3(c[0] * w, -long * v, 0.34 * sin(PI * v * 0.8)))
