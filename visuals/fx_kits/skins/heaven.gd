extends RefCounted
## What the sky skins share: curtains of northern light, solid little suns,
## moons, stars, bowls, masks and globes (PropFx), light that leaps in an arc,
## and constellations drawn star by star. Colors are given as they should look:
## a skin's tones don't change them.

const VEIL := preload("res://visuals/fx_kits/skins/heaven_veil.gdshader")
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## Leaning back to face the camera.
const FACING := Basis(Vector3(1, 0, 0), Vector3(0, 0.77, -0.64), Vector3(0, 0.64, 0.77))


# --------------------------------------------------------- northern light

class Veil extends MeshInstance3D:
	var mat: ShaderMaterial
	var life := 1.0
	var age := 0.0
	## Meters a second it drifts, and how fast it turns about Y.
	var drift := Vector3.ZERO
	var turn := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age >= life:
			queue_free()
			return
		position += drift * delta
		rotation.y += turn * delta
		mat.set_shader_parameter("age", age)


## Hangs a curtain `tall` high whose foot runs through `foot`. `colors` are its
## lower edge, middle and top.
static func veil(root: Node3D, foot: Array, tall: float, colors: Array, life: float, look := {}) -> Veil:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := 0.0
	for i in range(1, foot.size()):
		far += (foot[i] as Vector3).distance_to(foot[i - 1])
	var gone := 0.0
	for i in foot.size():
		if i > 0:
			gone += (foot[i] as Vector3).distance_to(foot[i - 1])
		var way: Vector3 = foot[mini(i + 1, foot.size() - 1)] - foot[maxi(i - 1, 0)]
		var side := way.cross(Vector3.UP).normalized() if way.length() > 0.001 else Vector3.FORWARD
		for j in 5:
			st.set_uv(Vector2(gone / maxf(far, 0.01), j / 4.0))
			st.set_normal(side)
			st.add_vertex(foot[i] + Vector3(0, tall * j / 4.0, 0))
	for i in foot.size() - 1:
		for j in 4:
			var a := i * 5 + j
			for k in [a, a + 5, a + 1, a + 1, a + 5, a + 6]:
				st.add_index(k)
	var v := Veil.new()
	v.mesh = st.commit()
	v.mat = ShaderMaterial.new()
	v.mat.shader = VEIL
	for i in 3:
		v.mat.set_shader_parameter(["low", "mid", "high"][i], Color(colors[i]))
	v.mat.set_shader_parameter("life", life)
	v.mat.set_shader_parameter("far", maxf(far, 0.1))
	for k: String in look:
		if k in ["drift", "turn"]:
			v.set(k, look[k])
		else:
			v.mat.set_shader_parameter(k, look[k])
	v.life = life
	v.material_override = v.mat
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.custom_aabb = AABB(Vector3.ONE * -(far + 1.0), Vector3.ONE * (far * 2.0 + tall + 2.0))
	root.add_child(v)
	return v


## Points of an arc of radius `r` round `at`, for veil(): from angle `from`
## through `wide` radians, in and out by `wave`.
static func round_(at: Vector3, r: float, from := 0.0, wide := TAU, wave := 0.0, folds := 5.0) -> Array:
	var out := []
	var n := maxi(6, int(wide * 6.0))
	for i in n + 1:
		var a := from + wide * i / n
		var d := r + wave * sin(folds * wide * i / n)
		out.append(at + Vector3(sin(a), 0, cos(a)) * d)
	return out


# ------------------------------------------------------- leaping light

## Light that jumps from `a` to `b`, `high` over the middle.
static func leap(root: Node3D, a: Vector3, b: Vector3, high: float, colors: Array, life: float, wide := 0.16, delay := 0.0) -> void:
	var pts := []
	for i in 21:
		var u := i / 20.0
		pts.append(a.lerp(b, u) + Vector3(0, high * 4.0 * u * (1.0 - u), 0))
	StrandFx.up(root, StrandFx.strip(pts), colors, [[Transform3D.IDENTITY, delay, wide]], life, {"draw_time": 0.14, "taper": 0.0, "beads": 2.0, "bead_speed": 3.0, "bead_power": 1.6})


## Leaps back and forth between two units for as long as it lives.
class Skip extends Node3D:
	var from
	var to
	var life := 1.0
	var every := 0.3
	var glows: Array = []
	var held := Callable()
	var _t := 0.0
	var _next := 0.0
	var _n := 0

	func _process(delta: float) -> void:
		_t += delta
		if _t > life or not AbilityFx._ok(from) or not AbilityFx._ok(to) or held.is_valid() and not held.call():
			queue_free()
			return
		if _t < _next or not AbilityFx.viewer_sees(from) or not AbilityFx.viewer_sees(to):
			return
		_next = _t + every
		_n += 1
		var a: Vector3 = from.global_position + Vector3(0, 1.3 * AbilityFx._scale(from), 0)
		var b: Vector3 = to.global_position + Vector3(0, 1.3 * AbilityFx._scale(to), 0)
		var root := AbilityFx.spawn_root(a if _n % 2 else b, 0.8)
		if root == null:
			return
		var was := SkinKit.painting
		SkinKit.painting = null
		var way := (b - a) if _n % 2 else (a - b)
		_leap(root, way, glows[_n % glows.size()])
		SkinKit.painting = was

	func _leap(root: Node3D, way: Vector3, glow: Array) -> void:
		load("res://visuals/fx_kits/skins/heaven.gd").leap(root, Vector3.ZERO, way, clampf(way.length() * 0.22, 0.5, 1.8), glow, 0.5, 0.2)


static func skip(from, to, life: float, glows: Array, every := 0.3, held := Callable()) -> void:
	if not AbilityFx._ok(from) or not AbilityFx._ok(to) or from == to:
		return
	var s := Skip.new()
	s.from = from
	s.to = to
	s.life = life
	s.every = every
	s.glows = glows
	s.held = held
	AbilityFx.spawn_into_world(s, from.global_position)


# ---------------------------------------------------- constellations

## Stars at `points`, joined up by `links` one after the other. The lines are
## drawn from star to star over `over` seconds.
static func stars(root: Node3D, points: Array, links: Array, colors: Array, life: float, size := 0.16, over := 0.3, wide := 0.07, facing := FACING) -> void:
	var lines := []
	for i in links.size():
		var a: Vector3 = points[links[i][0]]
		var b: Vector3 = points[links[i][1]]
		lines.append([line(a, b), over * i / maxf(links.size(), 1.0), wide])
	if not lines.is_empty():
		StrandFx.up(root, StrandFx.line(), colors, lines, life, {"taper": 0.0, "draw_time": 0.08})
	play(root, star(Color(colors[1]).to_html(false), 1.4), points.size(), life, 12.0, func(i: int, t: float) -> Transform3D:
		var up := PropFx.pop(t - over * i / points.size(), life - over * i / points.size(), 0.1, 0.2)
		var beat := 1.0 + 0.18 * sin(t * 7.0 + i * 2.1)
		return Transform3D(facing * Basis.from_scale(Vector3.ONE * size * up * beat * (1.5 if i % 3 == 1 else 1.0)), points[i]))


static func line(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var far := maxf(way.length(), 0.01)
	return Transform3D(Basis(Quaternion(Vector3.UP, way / far)) * Basis.from_scale(Vector3(1, far, 1)), a)


## `count` of `mesh` circling at radius `r`, `high` up. It opens from nothing.
static func circle(root: Node3D, mesh: Mesh, count: int, r: float, high: float, size: float, life: float, rate := 3.0, look := {}) -> PropFx.Props:
	return play(root, mesh, count, life, r + high + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + t * rate
		var up := PropFx.pop(t, life, 0.16, 0.2)
		return Transform3D(FACING * Basis.from_scale(Vector3.ONE * size * up), Vector3(sin(a) * r * minf(0.3 + t * 5.0, 1.0), high + 0.10 * sin(t * 3.0 + i * 2.0), cos(a) * r * minf(0.3 + t * 5.0, 1.0))), look)


## `count` of `mesh` thrown off `at`, tumbling down to the deck `floor_` below.
static func throw(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life: float, floor_ := 0.0) -> void:
	play(root, mesh, count, life, 6.0, func(i: int, t: float) -> Transform3D:
		var it := PropFx.thrown(i, count, t, at - Vector3(0, floor_, 0), out, up, size, life)
		it.origin.y += floor_
		return it)


# ------------------------------------------------------------- props

## PropFx.play() without shadows: these hang in the air and shine.
static func play(root: Node3D, mesh: Mesh, count: int, life: float, reach: float, move: Callable, look := {}) -> PropFx.Props:
	var out := PropFx.play(root, mesh, count, life, reach, move, look)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## A four-pointed star, one unit tall, standing in X and Y.
static func star(hex := "FFF3C8", lit := 1.0, points := 4, waist := 0.13) -> ArrayMesh:
	return PropFx.made("heaven_star_%s_%d_%.2f_%.2f" % [hex, points, waist, lit], func(s: SurfaceTool) -> void:
		var n := points * 2
		var rim := []
		for i in n:
			var a := TAU * i / n
			var r := (0.5 if i % 4 == 0 or points != 4 else 0.36) if i % 2 == 0 else waist
			rim.append(Vector3(sin(a) * r, cos(a) * r, 0))
		for side in [1.0, -1.0]:
			var top := Vector3(0, 0, 0.09 * side)
			for i in n:
				var a: Vector3 = rim[i]
				var b: Vector3 = rim[(i + 1) % n]
				PropFx.face(s, [top, a, b] if side > 0.0 else [top, b, a], PropFx.paint(hex, lit * (1.0 if i % 2 else 0.7))))


## A small gold sun with a face's worth of rays, one unit wide.
static func sun() -> ArrayMesh:
	return PropFx.made("heaven_sun", func(s: SurfaceTool) -> void:
		for i in 12:
			var a := TAU * i / 12.0
			var out := Vector2(sin(a), cos(a))
			var side := Vector2(out.y, -out.x)
			var far := 0.5 if i % 2 == 0 else 0.41
			PropFx.sheet(s, PackedVector2Array([out * 0.24 + side * 0.075, out * far + side * 0.02, out * 0.24 - side * 0.075]), 0.05, PropFx.paint("FFC93C" if i % 2 == 0 else "F09A24", 0.7))
		PropFx.sheet(s, PropFx.round_(0.27, 20), 0.10, PropFx.paint("FFD25A", 0.8), Vector3.ZERO, PropFx.paint("E08A1E", 0.3))
		PropFx.sheet(s, PropFx.round_(0.19, 18), 0.13, PropFx.paint("FFF0B4", 1.1)))


## A crescent, one unit tall, open to its right.
static func crescent(hex := "E2EAFF", lit := 0.8) -> ArrayMesh:
	return PropFx.made("heaven_crescent_%s_%.2f" % [hex, lit], func(s: SurfaceTool) -> void:
		var rim := PackedVector2Array()
		for i in 19:
			var a := lerpf(0.42, TAU - 0.42, i / 18.0)
			rim.append(Vector2(cos(a), sin(a)) * 0.5)
		for i in range(17, 0, -1):
			var a := lerpf(0.62, TAU - 0.62, i / 18.0)
			rim.append(Vector2(0.17, 0) + Vector2(cos(a), sin(a)) * 0.37)
		PropFx.sheet(s, rim, 0.12, PropFx.paint(hex, lit), Vector3.ZERO, PropFx.paint("9FB0E8", 0.3)))


## A round moon with shallow craters, one unit wide.
static func moon(pale := "F0F3FF", dark := "AEB9DE") -> ArrayMesh:
	return PropFx.made("heaven_moon_" + pale, func(s: SurfaceTool) -> void:
		var spots := [[Vector3(0.5, 0.3, 0.8), 0.42], [Vector3(-0.5, 0.1, 0.85), 0.32], [Vector3(0, -0.6, 0.8), 0.36], [Vector3(-0.2, 0.8, 0.5), 0.3], [Vector3(0.8, -0.2, -0.5), 0.45], [Vector3(-0.7, -0.3, -0.6), 0.4], [Vector3(0.1, 0.4, -0.9), 0.46], [Vector3(0.5, 0.85, -0.1), 0.26]]
		var at := func(i: int, j: int) -> Vector3:
			var a := TAU * i / 40.0
			var b := PI * j / 24.0
			return Vector3(sin(a) * sin(b), cos(b), cos(a) * sin(b))
		for j in 24:
			for i in 40:
				var v := [at.call(i, j), at.call(i, j + 1), at.call(i + 1, j + 1), at.call(i + 1, j)]
				for t in [[0, 1, 2], [0, 2, 3]]:
					for k: int in t:
						# A dark floor with a pale rim round it.
						var deep := 0.0
						for q: Array in spots:
							var u: float = (v[k] as Vector3).angle_to((q[0] as Vector3).normalized()) / q[1]
							deep = maxf(deep, 1.0 - smoothstep(0.72, 1.0, u))
						var col := Color(pale).lerp(Color(dark), deep)
						col.a = 0.16
						s.set_color(col)
						s.set_normal(v[k])
						s.add_vertex(v[k] * 0.5))


## A wide bronze bowl with light standing in it, one unit wide, its rim at 0.
static func bowl() -> ArrayMesh:
	return PropFx.made("heaven_bowl", func(s: SurfaceTool) -> void:
		var bronze := PropFx.paint("B8743A")
		var gold := PropFx.paint("F0C35A", 0.25)
		PropFx.lathe(s, [[0.0, -0.50, bronze], [0.20, -0.50, gold], [0.21, -0.46, bronze], [0.10, -0.38, bronze], [0.20, -0.30, bronze], [0.42, -0.12, gold], [0.45, -0.07, bronze], [0.49, 0.0, gold], [0.50, 0.03, gold], [0.46, 0.03, gold]], 20)
		PropFx.lathe(s, [[0.45, 0.0, PropFx.paint("2FB4D8", 0.7)], [0.22, 0.04, PropFx.paint("8AF0FF", 0.8)], [0.001, 0.07, PropFx.paint("E4FDFF", 0.9)]], 20))


## An oracle's mask in porcelain and gold leaf, one unit tall, facing +Z:
## `awake` looks, the other one speaks.
static func mask(awake: bool) -> ArrayMesh:
	return PropFx.made("heaven_mask_%s" % awake, func(s: SurfaceTool) -> void:
		for i in 11:
			var a := lerpf(-1.9, 1.9, i / 10.0)
			var out := Vector2(sin(a), cos(a))
			var side := Vector2(out.y, -out.x)
			var root_ := Vector2(out.x * 0.33, out.y * 0.42)
			PropFx.sheet(s, PackedVector2Array([root_ + side * 0.02, root_ + out * 0.08 + side * 0.055, root_ + out * 0.20, root_ + out * 0.08 - side * 0.055, root_ - side * 0.02]), 0.03, PropFx.paint("F0C35A", 0.25), Vector3(0, 0, -0.03))
		var at := func(u: float, v: float, lift := 0.0) -> Vector3:
			var w := 0.35 * (1.0 - 0.24 * smoothstep(-0.05, -0.46, v))
			var d := clampf(1.0 - pow(u, 2.0) - pow(v / 0.46, 2.0), 0.0, 1.0)
			return Vector3(u * w, v, 0.17 * sqrt(d) + 0.05 * exp(-pow(u / 0.12, 2.0)) * smoothstep(0.14, -0.02, v) * smoothstep(-0.15, -0.09, v) + lift)
		for i in 14:
			for j in 12:
				var u := func(k: int, y: float) -> float: return sin(lerpf(-1.0, 1.0, k / 14.0) * PI * 0.5) * sqrt(maxf(1.0 - pow(y / 0.46, 2.0), 0.0))
				var y0 := -cos(PI * j / 12.0) * 0.46
				var y1 := -cos(PI * (j + 1) / 12.0) * 0.46
				PropFx.face(s, [at.call(u.call(i, y1), y1), at.call(u.call(i + 1, y1), y1), at.call(u.call(i + 1, y0), y0), at.call(u.call(i, y0), y0)], PropFx.paint("EADCC8"))
		for e in [-1.0, 1.0]:
			var eye := []
			for k in 10:
				var a := TAU * k / 10.0
				eye.append(at.call(e * 0.44 - cos(a) * 0.30, 0.04 + sin(a) * (0.055 if awake else 0.014), 0.008))
			PropFx.face(s, eye, PropFx.paint("1FA8D0", 0.8) if awake else PropFx.paint("2A1E2A"))
			PropFx.face(s, [at.call(e * 0.14, 0.15, 0.006), at.call(e * 0.44, 0.20, 0.006), at.call(e * 0.44, 0.175, 0.006), at.call(e * 0.14, 0.125, 0.006)] if e > 0.0 else [at.call(-0.44, 0.20, 0.006), at.call(-0.14, 0.15, 0.006), at.call(-0.14, 0.125, 0.006), at.call(-0.44, 0.175, 0.006)], PropFx.paint("E3B04B", 0.2))
		# Gold leaf: down the nose, a jewel on the brow and a tear on each cheek.
		PropFx.face(s, [at.call(-0.05, 0.13, 0.008), at.call(0.05, 0.13, 0.008), at.call(0.09, -0.10, 0.008), at.call(-0.09, -0.10, 0.008)], PropFx.paint("E3B04B", 0.15))
		PropFx.face(s, [at.call(0.0, 0.34, 0.012), at.call(0.12, 0.27, 0.012), at.call(0.0, 0.19, 0.012), at.call(-0.12, 0.27, 0.012)], PropFx.paint("2FB4D8", 0.6) if awake else PropFx.paint("E89A2A", 0.6))
		for e in [-1.0, 1.0]:
			PropFx.face(s, [at.call(e * 0.5 - 0.06, -0.06, 0.008), at.call(e * 0.5 + 0.06, -0.06, 0.008), at.call(e * 0.5, -0.24, 0.008)], PropFx.paint("E3B04B", 0.15))
		var lips := []
		for k in 10:
			var a := TAU * k / 10.0
			lips.append(at.call(-cos(a) * (0.26 if awake else 0.24), -0.25 + sin(a) * (0.024 if awake else 0.095), 0.010))
		PropFx.face(s, lips, PropFx.paint("B8453A") if awake else PropFx.paint("F0A030", 0.6)))


## A globe with gold land and a gold ring, one unit wide.
static func globe(sea := "2C62D0", ringed := true) -> ArrayMesh:
	return PropFx.made("heaven_globe_%s_%s" % [sea, ringed], func(s: SurfaceTool) -> void:
		var at := func(i: int, j: int) -> Vector3:
			var a := TAU * i / 24.0
			var b := PI * j / 14.0
			return Vector3(sin(a) * sin(b), cos(b), cos(a) * sin(b))
		for j in 14:
			for i in 24:
				var v := [at.call(i, j), at.call(i, j + 1), at.call(i + 1, j + 1), at.call(i + 1, j)]
				var d: Vector3 = (v[0] + v[1] + v[2] + v[3]).normalized()
				var h := sin(d.x * 3.1 + 1.2) * cos(d.y * 4.3 - 0.4) + 0.8 * sin(d.z * 4.1 + d.x * 2.3) + 0.5 * cos(d.y * 7.0 + d.z * 5.0)
				var col := PropFx.paint("FFD877", 0.7) if h > 0.42 else PropFx.paint(sea, 0.4)
				for t in [[0, 1, 2], [0, 2, 3]]:
					for k: int in t:
						s.set_color(col)
						s.set_normal(v[k])
						s.add_vertex(v[k] * 0.36)
		if ringed:
			var gold := PropFx.paint("FFDF8A", 0.9)
			for q in 2:
				for i in 32:
					var a := TAU * i / 32.0
					var b := TAU * (i + 1) / 32.0
					var tip := Basis(Vector3.BACK, 0.42)
					var p := [tip * (Vector3(sin(a), 0, cos(a)) * 0.44), tip * (Vector3(sin(b), 0, cos(b)) * 0.44), tip * (Vector3(sin(b), 0, cos(b)) * 0.5), tip * (Vector3(sin(a), 0, cos(a)) * 0.5)]
					if q == 1:
						p.reverse()
					PropFx.face(s, p, gold))


## A page of the star atlas, one unit tall, facing +Z.
static func page() -> ArrayMesh:
	return PropFx.made("heaven_page", func(s: SurfaceTool) -> void:
		PropFx.sheet(s, PackedVector2Array([Vector2(-0.37, -0.5), Vector2(0.37, -0.48), Vector2(0.36, 0.5), Vector2(-0.36, 0.49)]), 0.02, PropFx.paint("F5E6BE", 0.25), Vector3.ZERO, PropFx.paint("C99A3A"))
		var p := [Vector2(-0.22, 0.30), Vector2(-0.02, 0.36), Vector2(0.18, 0.22), Vector2(0.05, 0.02), Vector2(-0.18, -0.10), Vector2(0.14, -0.28)]
		for side in [1.0, -1.0]:
			for i in p.size() - 1:
				var way: Vector2 = (p[i + 1] - p[i]).normalized()
				var w := Vector2(way.y, -way.x) * 0.012
				PropFx.sheet(s, PackedVector2Array([p[i] + w, p[i + 1] + w, p[i + 1] - w, p[i] - w]), 0.006, PropFx.paint("3A4A9C"), Vector3(0, 0, 0.012 * side))
			for q: Vector2 in p:
				PropFx.sheet(s, PackedVector2Array([q + Vector2(0, 0.07), q + Vector2(0.018, 0.018), q + Vector2(0.06, 0), q + Vector2(0.018, -0.018), q - Vector2(0, 0.07), q + Vector2(-0.018, -0.018), q - Vector2(0.06, 0), q + Vector2(-0.018, 0.018)]), 0.010, PropFx.paint("D98A1E", 0.4), Vector3(0, 0, 0.014 * side)))


## A node under `root` that stands square to the camera, however `root` is turned.
static func level(root: Node3D) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	if n.is_inside_tree():
		n.global_rotation = Vector3.ZERO
	return n
