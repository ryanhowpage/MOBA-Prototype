class_name LightBeasts
extends RefCounted
## Animals made of light for skins (visuals/light_beast.gdshader): the two
## hounds that run laps round Vesper's Moon Hunter, and the stag that comes for
## Vesper on a recall. Both stand on y = 0 and face +Z, true to size. Nobody
## can hit them: they are light.

const SHADER := preload("res://visuals/light_beast.gdshader")
## [shade, body, rim].
const SILVER := ["5F86E8", "A8C0FF", "F6FAFF"]
## Seconds for one bound of a hound, and how far it carries (m).
const BOUND := 0.42
const STEP := 1.9
## Where the hound's front and hind legs bend (y, z).
const KNEES := [Vector2(0.27, 0.25), Vector2(0.33, -0.27)]
const SIDES := 8


static func material(colors := SILVER) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for i in 3:
		mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	return mat


# ---------------------------------------------------------------- the hounds

## `count` hounds that run laps `r` m round `root` for `life` seconds.
static func pack(root: Node3D, count: int, r: float, life: float, size := 1.0) -> Pack:
	var out := Pack.new()
	out.name = "Hounds"
	out.life = maxf(life, 0.6)
	out.r = r
	out.size = size
	for i in count:
		var h := MeshInstance3D.new()
		h.mesh = hound()
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.custom_aabb = AABB(Vector3(-0.5, -0.3, -1.4), Vector3(1.0, 1.9, 2.6))
		h.material_override = material()
		h.material_override.set_shader_parameter("gait", 1.0)
		h.material_override.set_shader_parameter("knee_front", KNEES[0])
		h.material_override.set_shader_parameter("knee_hind", KNEES[1])
		out.add_child(h)
		out.hounds.append(h)
	root.add_child(out)
	out.place()
	return out


## Runs them round: they come out of nothing on the run, and go the same way.
class Pack extends Node3D:
	var hounds: Array[MeshInstance3D] = []
	var life := 1.0
	var r := 1.3
	var size := 1.0
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > life + 0.4:
			hide()
			set_process(false)
			return
		place()

	func place() -> void:
		var show := smoothstep(0.0, 0.35, age) * (1.0 - smoothstep(life - 0.1, life + 0.35, age))
		for i in hounds.size():
			# The second runs half a lap behind, a little lower and wider.
			var a := TAU * i / hounds.size() + age * STEP / BOUND / r
			var out_ := r * (1.0 + 0.05 * sin(age * 2.3 + i * 2.0))
			var h := hounds[i]
			h.position = Vector3(sin(a) * out_, 0.0, cos(a) * out_)
			# Leaning into the turn.
			h.basis = Basis(Vector3.UP, a + PI / 2.0) * Basis(Vector3.BACK, -0.22) * Basis.from_scale(Vector3.ONE * size)
			h.material_override.set_shader_parameter("stride", age / BOUND + 0.37 * i)
			h.material_override.set_shader_parameter("show", show)


## A lean sighthound, 0.9 m at the ears, as one mesh that gallops in its shader.
static func hound() -> ArrayMesh:
	return _made("hound", func(st: SurfaceTool) -> void:
		var still := Color(0, 0, 0, 0)
		_tube(st, [Vector3(0, 0.60, -0.47), Vector3(0, 0.625, -0.42), Vector3(0, 0.63, -0.28), Vector3(0, 0.655, -0.10), Vector3(0, 0.60, 0.12), Vector3(0, 0.585, 0.27), Vector3(0, 0.66, 0.38), Vector3(0, 0.78, 0.47), Vector3(0, 0.875, 0.54), Vector3(0, 0.895, 0.61), Vector3(0, 0.86, 0.70), Vector3(0, 0.825, 0.84), Vector3(0, 0.815, 0.87)],
			[Vector2(0.02, 0.03), Vector2(0.07, 0.085), Vector2(0.085, 0.105), Vector2(0.062, 0.068), Vector2(0.092, 0.135), Vector2(0.088, 0.145), Vector2(0.060, 0.092), Vector2(0.042, 0.058), Vector2(0.046, 0.055), Vector2(0.046, 0.050), Vector2(0.031, 0.034), Vector2(0.018, 0.020), Vector2(0.006, 0.008)], still)
		for s: float in [-1.0, 1.0]:
			# Ears laid back, and eyes.
			_tube(st, [Vector3(0.026 * s, 0.925, 0.58), Vector3(0.050 * s, 0.955, 0.52), Vector3(0.060 * s, 0.930, 0.43)], [Vector2(0.018, 0.012), Vector2(0.020, 0.010), Vector2(0.003, 0.003)], still, 5)
			_tube(st, [Vector3(0.036 * s, 0.900, 0.625), Vector3(0.036 * s, 0.892, 0.662)], [Vector2(0.012, 0.010), Vector2(0.004, 0.004)], Color(0, 0, 1, 0), 5)
			var lag: float = 0.07 * (s * 0.5 + 0.5)
			_leg(st, [Vector3(0.060 * s, 0.56, 0.26), Vector3(0.066 * s, 0.42, 0.22), Vector3(0.062 * s, 0.27, 0.25), Vector3(0.060 * s, 0.08, 0.245), Vector3(0.060 * s, 0.02, 0.26), Vector3(0.060 * s, 0.012, 0.315)],
				[Vector2(0.012, 0.022), Vector2(0.032, 0.046), Vector2(0.020, 0.024), Vector2(0.014, 0.016), Vector2(0.018, 0.018), Vector2(0.010, 0.010)], Color(0, lag, 0, 0), Vector2(0.56, 0.27))
			_leg(st, [Vector3(0.066 * s, 0.61, -0.33), Vector3(0.076 * s, 0.46, -0.27), Vector3(0.070 * s, 0.34, -0.29), Vector3(0.064 * s, 0.22, -0.42), Vector3(0.062 * s, 0.05, -0.38), Vector3(0.062 * s, 0.012, -0.32)],
				[Vector2(0.014, 0.030), Vector2(0.044, 0.072), Vector2(0.026, 0.038), Vector2(0.016, 0.020), Vector2(0.015, 0.016), Vector2(0.010, 0.010)], Color(0, 0.45 + lag, 0, 1), Vector2(0.60, -0.33))
		_tail(st, [Vector3(0, 0.63, -0.45), Vector3(0, 0.60, -0.60), Vector3(0, 0.62, -0.78), Vector3(0, 0.70, -0.96), Vector3(0, 0.80, -1.08)], [0.026, 0.020, 0.015, 0.010, 0.002]))


# ---------------------------------------------------------------- the stag

## A stag of light with its back at 1.15 m, standing. Its pivots are the
## children "neck" (head and antlers), "leg_fl", "leg_fr", "leg_bl" and
## "leg_br"; every part shares one material, and `show` in it fades the animal.
static func stag(mat: ShaderMaterial = null) -> Node3D:
	if mat == null:
		mat = material()
	var out := Node3D.new()
	out.name = "Stag"
	var still := Color(0, 0, 0, 0)
	_part(out, "body", Vector3.ZERO, mat, _made("stag_body", func(st: SurfaceTool) -> void:
		_tube(st, [Vector3(0, 1.00, -0.66), Vector3(0, 1.02, -0.60), Vector3(0, 1.00, -0.42), Vector3(0, 0.985, -0.12), Vector3(0, 0.955, 0.20), Vector3(0, 0.98, 0.42), Vector3(0, 1.06, 0.55), Vector3(0, 1.14, 0.60)],
			[Vector2(0.03, 0.05), Vector2(0.12, 0.13), Vector2(0.165, 0.175), Vector2(0.150, 0.165), Vector2(0.165, 0.215), Vector2(0.145, 0.205), Vector2(0.095, 0.150), Vector2(0.050, 0.080)], still, 10)
		_tube(st, [Vector3(0, 1.08, -0.64), Vector3(0, 1.06, -0.74), Vector3(0, 0.97, -0.79)], [Vector2(0.035, 0.03), Vector2(0.045, 0.03), Vector2(0.006, 0.006)], still, 6)))
	_part(out, "neck", Vector3(0, 1.04, 0.46), mat, _made("stag_neck", func(st: SurfaceTool) -> void:
		_tube(st, [Vector3(0, -0.06, -0.02), Vector3(0, 0.10, 0.10), Vector3(0, 0.30, 0.20), Vector3(0, 0.50, 0.26), Vector3(0, 0.60, 0.31), Vector3(0, 0.60, 0.40), Vector3(0, 0.54, 0.52), Vector3(0, 0.49, 0.62), Vector3(0, 0.475, 0.655)],
			[Vector2(0.10, 0.16), Vector2(0.095, 0.145), Vector2(0.072, 0.105), Vector2(0.062, 0.080), Vector2(0.068, 0.078), Vector2(0.070, 0.074), Vector2(0.046, 0.050), Vector2(0.036, 0.036), Vector2(0.012, 0.014)], still, 9)
		for s: float in [-1.0, 1.0]:
			_tube(st, [Vector3(0.05 * s, 0.63, 0.30), Vector3(0.13 * s, 0.67, 0.27), Vector3(0.20 * s, 0.66, 0.24)], [Vector2(0.018, 0.016), Vector2(0.012, 0.034), Vector2(0.003, 0.004)], still, 6)
			_tube(st, [Vector3(0.056 * s, 0.605, 0.41), Vector3(0.054 * s, 0.592, 0.445)], [Vector2(0.015, 0.014), Vector2(0.005, 0.005)], Color(0, 0, 1, 0), 6)
			# A full crown: one beam that sweeps out and up, and five tines.
			var beam := [Vector3(0.035 * s, 0.66, 0.33), Vector3(0.10 * s, 0.78, 0.24), Vector3(0.23 * s, 0.92, 0.15), Vector3(0.32 * s, 1.09, 0.14), Vector3(0.33 * s, 1.27, 0.21), Vector3(0.27 * s, 1.42, 0.30)]
			_tube(st, beam, [0.026, 0.023, 0.020, 0.017, 0.013, 0.003].map(func(w: float) -> Vector2: return Vector2(w, w)), Color(0, 0, 0.45, 0), 6)
			for t in [[0, Vector3(0.03, 0.10, 0.22)], [1, Vector3(0.05, 0.13, 0.17)], [2, Vector3(0.09, 0.20, 0.13)], [3, Vector3(0.15, 0.16, 0.02)], [4, Vector3(0.10, 0.17, -0.04)]]:
				var from: Vector3 = beam[t[0]].lerp(beam[t[0] + 1], 0.55)
				var way := Vector3(t[1].x * s, t[1].y, t[1].z)
				_tube(st, [from, from + way * 0.55 - Vector3(0, 0.012, 0), from + way], [Vector2(0.014, 0.014), Vector2(0.011, 0.011), Vector2(0.002, 0.002)], Color(0, 0, 0.45, 0), 5)))
	for leg in [["leg_fl", 1.0, true], ["leg_fr", -1.0, true], ["leg_bl", 1.0, false], ["leg_br", -1.0, false]]:
		var front: bool = leg[2]
		# From the shoulder or hip down to the hoof.
		var pts := [Vector3(0, 0.06, 0), Vector3(0, -0.14, 0.0), Vector3(0, -0.40, 0.03), Vector3(0, -0.46, 0.03), Vector3(0, -0.78, 0.0), Vector3(0, -0.85, 0.02), Vector3(0, -0.92, 0.05)] if front \
			else [Vector3(0, 0.06, 0), Vector3(0, -0.12, 0.06), Vector3(0, -0.30, 0.02), Vector3(0, -0.46, -0.13), Vector3(0, -0.80, -0.06), Vector3(0, -0.88, -0.04), Vector3(0, -0.95, -0.01)]
		var fat := [Vector2(0.016, 0.030), Vector2(0.056, 0.080), Vector2(0.030, 0.036), Vector2(0.032, 0.036), Vector2(0.019, 0.022), Vector2(0.024, 0.026), Vector2(0.030, 0.034)] if front \
			else [Vector2(0.020, 0.040), Vector2(0.075, 0.130), Vector2(0.044, 0.070), Vector2(0.028, 0.034), Vector2(0.021, 0.024), Vector2(0.025, 0.027), Vector2(0.030, 0.034)]
		_part(out, leg[0], Vector3(0.095 * leg[1], 0.93 if front else 0.96, 0.36 if front else -0.46), mat,
			_made("stag_leg_front" if front else "stag_leg_hind", func(st: SurfaceTool) -> void: _tube(st, pts, fat, still, 7)))
	return out


static func _part(on: Node3D, called: String, at: Vector3, mat: ShaderMaterial, mesh: ArrayMesh) -> void:
	var p := MeshInstance3D.new()
	p.name = called
	p.position = at
	p.mesh = mesh
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(p)


# ------------------------------------------------------------------ meshes

static var _meshes := {}


static func _made(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_meshes[key] = st.commit()
	return _meshes[key]


## A round body along `pts`, `fat` (half width, half height) at each, smoothly
## lit and closed at both ends. `down`, when given, writes how far along it a
## point is into COLOR.r, and `hip` what it turns about into UV2.
static func _tube(st: SurfaceTool, pts: Array, fat: Array, paint: Color, sides := SIDES, down := false, hip := Vector2.ZERO) -> void:
	var rings := []
	if pts.size() > 3:
		pts = _smooth(pts)
		fat = _smooth(fat)
	for i in pts.size():
		var way: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var right := Vector3.UP.cross(way) if absf(way.y) < 0.95 else Vector3.RIGHT
		right = (right - way * right.dot(way)).normalized()
		var top := way.cross(right)
		var col := paint
		if down:
			col.r = i / float(pts.size() - 1)
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			var n := (right * cos(a) / maxf(fat[i].x, 0.001) + top * sin(a) / maxf(fat[i].y, 0.001)).normalized()
			ring.append([pts[i] + right * cos(a) * fat[i].x + top * sin(a) * fat[i].y, n, col])
		rings.append(ring)
	var put := func(v: Array, n: Vector3) -> void:
		st.set_color(v[2])
		st.set_uv2(hip)
		st.set_normal(n)
		st.add_vertex(v[0])
	for i in rings.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			for v in [rings[i][k], rings[i + 1][k], rings[i][j], rings[i][j], rings[i + 1][k], rings[i + 1][j]]:
				put.call(v, v[1])
	for end in [0, rings.size() - 1]:
		var way: Vector3 = (pts[0] - pts[1] if end == 0 else pts[end] - pts[end - 1]).normalized()
		for k in range(1, sides - 1):
			var tri := [rings[end][0], rings[end][k], rings[end][k + 1]]
			if end > 0:
				tri.reverse()
			for v in tri:
				put.call(v, way)


## `row` of vectors with two more laid between each pair, on a curve.
static func _smooth(row: Array) -> Array:
	var out := []
	for i in row.size() - 1:
		for k in 3:
			out.append(row[i].cubic_interpolate(row[i + 1], row[maxi(i - 1, 0)], row[mini(i + 2, row.size() - 1)], k / 3.0))
	out.append(row[-1])
	return out


static func _leg(st: SurfaceTool, pts: Array, fat: Array, paint: Color, hip: Vector2) -> void:
	_tube(st, pts, fat, paint, 6, true, hip)


static func _tail(st: SurfaceTool, pts: Array, fat: Array) -> void:
	_tube(st, pts, fat.map(func(w: float) -> Vector2: return Vector2(w, w)), Color(0, 0, 0, 0.5), 5, true)
