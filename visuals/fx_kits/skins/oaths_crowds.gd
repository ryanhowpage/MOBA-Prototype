extends RefCounted
## What the oath keepers and crowd callers bring with them, for the props and
## effects of Unbroken Line, Oathkeeper, Murder Of Crows, Wild Hunt and Double
## Trouble: shields and shield bearers, written light, wings, crows, wolves,
## leaves and playing cards. Presentation only. Painted pieces are for PropFx;
## the ones made with see() take the see-through light of spirit().

const SPIRIT := preload("res://visuals/skins/spirit_light.gdshader")
## [shade, body, rim] of the wolves.
const PALE := ["2C7F92", "9FE9E2", "F2FFFB"]


## See-through light (visuals/skins/spirit_light.gdshader).
static func spirit(body: String, edge := "E6F7FF", inside := 0.3, power := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SPIRIT
	m.set_shader_parameter("body", Color(body))
	m.set_shader_parameter("edge", Color(edge))
	m.set_shader_parameter("inside", inside)
	m.set_shader_parameter("power", power)
	return m


## How solid and how brightly lit a point of a see-through body is.
static func see(solid: float, lit := 0.0) -> Color:
	return Color(solid, lit, 1.0)


## A node drawing `mesh` with `mat` and no shadow.
static func show(at: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var p := SkinProps._part(at, mesh, mat, pos, deg, scl)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Like PropFx.play, for a see-through mesh.
static func ghosts(root: Node3D, mesh: Mesh, mat: ShaderMaterial, count: int, life: float, reach: float, move: Callable) -> PropFx.Props:
	var p := PropFx.play(root, mesh, count, life, reach, move)
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# ------------------------------------------------------------------ shields

## A knight's shield 1 m tall round its middle, facing +Z, `wide` across.
static func _heater(wide := 0.76, size := 1.0) -> PackedVector2Array:
	var w := wide * 0.5
	var out := PackedVector2Array()
	for p: Vector2 in [Vector2(-w, 0.44), Vector2(0, 0.5), Vector2(w, 0.44), Vector2(w, 0.02), Vector2(w * 0.72, -0.27), Vector2(0, -0.5), Vector2(-w * 0.72, -0.27), Vector2(-w, 0.02)]:
		out.append(p * size)
	return out


## The outline of a shape as a flat frame of light, `wide` thick.
static func _frame(st: SurfaceTool, line: PackedVector2Array, wide: float, col: Color, z: float) -> void:
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var quad := [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, z) * Vector3(1.0 - wide, 1.0 - wide, 1), Vector3(a.x, a.y, z) * Vector3(1.0 - wide, 1.0 - wide, 1)]
		PropFx.face(st, quad, col)
		quad.reverse()
		PropFx.face(st, quad, col)


## A shield of light: a clear field, a bright rim and a chevron.
static func shield() -> ArrayMesh:
	return PropFx.made("oc_shield", func(st: SurfaceTool) -> void:
		var line := _heater()
		PropFx.sheet(st, line, 0.03, see(0.75, 0.05), Vector3.ZERO, see(1, 1))
		_frame(st, line, 0.13, see(1, 1), 0.024)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.27, -0.10), Vector2(0, 0.14), Vector2(0.27, -0.10), Vector2(0.27, 0.03), Vector2(0, 0.27), Vector2(-0.27, 0.03)]), 0.05, see(1, 0.9)))


## A soldier of the line, 1.5 m tall, standing on y = 0 behind a shield. The
## feet fade out.
static func bearer() -> ArrayMesh:
	return PropFx.made("oc_bearer", func(st: SurfaceTool) -> void:
		var rows := [[0.19, 0.0, see(0.0)], [0.185, 0.22, see(0.35)], [0.175, 0.48, see(0.65)], [0.15, 0.72, see(0.85, 0.1)], [0.185, 0.98, see(0.95, 0.15)], [0.20, 1.12, see(1, 0.35)], [0.075, 1.20, see(1, 0.3)], [0.0, 1.21, see(1)]]
		PropFx.lathe(st, rows, 12)
		# A round helmet with a brim, a dark slit and a ridge.
		PropFx.lathe(st, [[0.0, 1.17, see(1)], [0.105, 1.18, see(1, 0.2)], [0.115, 1.31, see(1, 0.4)], [0.150, 1.335, see(1, 0.9)], [0.110, 1.36, see(1, 0.3)], [0.085, 1.44, see(1, 0.5)], [0.0, 1.49, see(1)]], 12)
		PropFx.box(st, Vector3(0, 1.275, 0.112), Vector3(0.15, 0.022, 0.02), see(1, 1))
		PropFx.box(st, Vector3(0, 1.45, 0), Vector3(0.02, 0.09, 0.2), see(1, 0.9), 0.5)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.215 * s, 1.06, 0.0), Vector3(0.10, 0.12, 0.15), see(1, 0.5), 0.6)
			PropFx.box(st, Vector3(0.215 * s, 0.86, 0.09), Vector3(0.075, 0.30, 0.10), see(0.8, 0.1)))


## Shields of light that slide in and lock. `places` are [Transform3D, delay]:
## each faces its own +Z and comes in from `slide` m in front of there.
static func wall(root: Node3D, places: Array, life: float, mat: ShaderMaterial, slide := 0.5, mesh: ArrayMesh = null) -> void:
	var reach := 1.0
	for p: Array in places:
		reach = maxf(reach, p[0].origin.length() + 1.5)
	ghosts(root, mesh if mesh != null else shield(), mat, places.size(), life + 0.2, reach, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = places[i][0]
		t -= float(places[i][1])
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var u := 1.0 - pow(1.0 - clampf(t / 0.16, 0.0, 1.0), 3.0)
		var size := (0.6 + 0.4 * u) * clampf((life - t) / 0.18, 0.001, 1.0)
		return Transform3D(at.basis * Basis.from_scale(Vector3(size, size, 1.0)), at.origin + at.basis.z.normalized() * slide * (1.0 - u)))


## `count` shields in a ring `r` wide with their middles at `y`, facing out,
## wide enough to touch edge to edge. `tall` is their height, `lean` tips their
## tops in, `step` is the time between one and the next.
static func rank(count: int, r: float, y: float, tall: float, delay := 0.0, lean := 0.0, step := 0.012, turn := 0.0) -> Array:
	var out := []
	var wide := TAU * r / count / 0.76
	for i in count:
		var a := TAU * (i + turn) / count
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -lean) * Basis.from_scale(Vector3(wide, tall, 1.0)), Vector3(sin(a) * r, y, cos(a) * r)), delay + step * i])
	return out


# ------------------------------------------------------------------ writing

## The oath, in plain English capitals.
const OATH := "I WILL STAND HERE UNTIL THE LAST OF THEM IS HOME "
## Their strokes, in a box 1 tall and 0.6 wide.
const LETTERS := {
	"A": [[0.1, 0, 0.3, 1], [0.3, 1, 0.5, 0], [0.19, 0.38, 0.41, 0.38]],
	"D": [[0.12, 0, 0.12, 1], [0.12, 1, 0.5, 0.68], [0.5, 0.68, 0.5, 0.32], [0.5, 0.32, 0.12, 0]],
	"E": [[0.12, 0, 0.12, 1], [0.12, 1, 0.5, 1], [0.12, 0.5, 0.42, 0.5], [0.12, 0, 0.5, 0]],
	"F": [[0.12, 0, 0.12, 1], [0.12, 1, 0.5, 1], [0.12, 0.5, 0.42, 0.5]],
	"H": [[0.1, 0, 0.1, 1], [0.5, 0, 0.5, 1], [0.1, 0.5, 0.5, 0.5]],
	"I": [[0.3, 0, 0.3, 1]],
	"K": [[0.12, 0, 0.12, 1], [0.12, 0.45, 0.5, 1], [0.24, 0.62, 0.5, 0]],
	"L": [[0.12, 0, 0.12, 1], [0.12, 0, 0.5, 0]],
	"M": [[0.07, 0, 0.07, 1], [0.07, 1, 0.3, 0.5], [0.3, 0.5, 0.53, 1], [0.53, 1, 0.53, 0]],
	"N": [[0.1, 0, 0.1, 1], [0.1, 1, 0.5, 0], [0.5, 0, 0.5, 1]],
	"O": [[0.1, 0, 0.1, 1], [0.1, 1, 0.5, 1], [0.5, 1, 0.5, 0], [0.5, 0, 0.1, 0]],
	"P": [[0.12, 0, 0.12, 1], [0.12, 1, 0.5, 1], [0.5, 1, 0.5, 0.52], [0.5, 0.52, 0.12, 0.52]],
	"R": [[0.12, 0, 0.12, 1], [0.12, 1, 0.5, 1], [0.5, 1, 0.5, 0.52], [0.5, 0.52, 0.12, 0.52], [0.26, 0.52, 0.5, 0]],
	"S": [[0.1, 0, 0.5, 0], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.1, 0.5], [0.1, 0.5, 0.1, 1], [0.1, 1, 0.5, 1]],
	"T": [[0.3, 0, 0.3, 1], [0.07, 1, 0.53, 1]],
	"U": [[0.1, 1, 0.1, 0], [0.1, 0, 0.5, 0], [0.5, 0, 0.5, 1]],
	"V": [[0.08, 1, 0.3, 0], [0.3, 0, 0.52, 1]],
	"W": [[0.05, 1, 0.17, 0], [0.17, 0, 0.3, 0.7], [0.3, 0.7, 0.43, 0], [0.43, 0, 0.55, 1]],
}


## As many whole words of the oath as fit in `count` letters, from its word
## number `word` on, set by place(u, v) (u along the line 0..1, v up 0..1), as
## flat strokes.
static func _written(st: SurfaceTool, count: int, word: int, place: Callable, col: Color, thick := 0.13) -> void:
	var said := OATH.strip_edges().split(" ")
	var text := ""
	for i in count:
		var next := said[(word + i) % said.size()] + " "
		if text.length() + next.length() > count and text != "":
			break
		text += next
	count = text.length()
	for i in count:
		for s: Array in LETTERS.get(text[i], []):
			var a := Vector2(s[0], s[1])
			var b := Vector2(s[2], s[3])
			var side := (b - a).normalized().orthogonal() * thick * 0.5
			var way := (b - a).normalized() * thick * 0.35
			var quad := [a - side - way, b - side + way, b + side + way, a + side - way].map(func(p: Vector2) -> Vector3: return place.call((i + 0.2 + p.x) / float(count), p.y))
			PropFx.face(st, quad, col)
			quad.reverse()
			PropFx.face(st, quad, col)


## A standing ring of writing 1 m in radius, `high` tall, `count` letters.
static func ring(count := 40, high := 0.16, word := 0) -> ArrayMesh:
	return PropFx.made("oc_ring%d_%d_%d" % [count, int(high * 1000), word], func(st: SurfaceTool) -> void:
		_written(st, count, word, func(u: float, v: float) -> Vector3: return Vector3(sin(u * TAU), v * high, cos(u * TAU)), PropFx.paint("FFD06E", 1.0)))


## Writing round a disc lying on the deck: its feet at radius 1 - `high`.
static func wheel(count := 40, high := 0.16, word := 0) -> ArrayMesh:
	return PropFx.made("oc_wheel%d_%d_%d" % [count, int(high * 1000), word], func(st: SurfaceTool) -> void:
		_written(st, count, word, func(u: float, v: float) -> Vector3: return Vector3(sin(u * TAU), 0, cos(u * TAU)) * (1.0 - high * (1.0 - v)), PropFx.paint("FFD06E", 1.0)))


## A line of writing 1 m long along +X, `high` tall, facing +Z.
static func words(count := 11, high := 0.15, word := 0) -> ArrayMesh:
	return PropFx.made("oc_words%d_%d_%d" % [count, int(high * 1000), word], func(st: SurfaceTool) -> void:
		_written(st, count, word, func(u: float, v: float) -> Vector3: return Vector3(u - 0.5, (v - 0.5) * high, 0), PropFx.paint("FFD06E", 1.0)))


## Rings of the oath that rise round someone, one over the other, and turn
## opposite ways. `rows` are [height, radius, letter height, delay, first word].
static func rings(root: Node3D, rows: Array, life: float, spin := 0.7, look := {}) -> void:
	for i in rows.size():
		var row: Array = rows[i]
		var r: float = row[1]
		PropFx.play(root, ring(clampi(int(TAU * r / (row[2] * 0.8)), 10, 60), row[2] / maxf(r, 0.1), row[4]), 1, life + row[3], r + row[0] + 0.5, func(_i: int, t: float) -> Transform3D:
			t -= float(row[3])
			var size := PropFx.pop(t, life, 0.16, 0.22)
			if size <= 0.0:
				return PropFx.GONE
			return Transform3D(Basis(Vector3.UP, spin * t * (1.0 if i % 2 == 0 else -1.0)) * Basis.from_scale(Vector3(size * r, r, size * r)), Vector3(0, row[0] * (0.5 + 0.5 * minf(t / 0.22, 1.0)), 0)), {"glow": 0.55}.merged(look, true)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A line of the oath written flat on the deck in a circle `r` wide.
static func page(root: Node3D, r: float, high: float, life: float, delay := 0.0, word := 0, spin := 0.25, look := {}) -> void:
	PropFx.play(root, wheel(clampi(int(TAU * r / (high * 0.8)), 10, 70), high / maxf(r, 0.1), word), 1, life + delay, r + 0.5, func(_i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var open := 1.0 - pow(1.0 - clampf(t / 0.2, 0.0, 1.0), 3.0)
		return Transform3D(Basis(Vector3.UP, spin * t) * Basis.from_scale(Vector3(r * open, 1, r * open)), Vector3(0, 0.1 * clampf((life - t) / 0.2, 0.0, 1.0) - 0.03, 0)), {"glow": 0.5}.merged(look, true)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Her sword, 1 m from pommel to point, standing on its point: a blade of light
## with STAND written down it.
static func sword() -> ArrayMesh:
	return PropFx.made("oc_sword", func(st: SurfaceTool) -> void:
		var light := PropFx.paint("FFE9B0", 0.75)
		var gold := PropFx.paint("D9A13A", 0.12)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0.1), Vector2(0.062, 0.72), Vector2(-0.062, 0.72), Vector2(-0.055, 0.1)]), 0.03, light, Vector3.ZERO, PropFx.paint("FFFFFF", 1.0))
		PropFx.box(st, Vector3(0, 0.735, 0), Vector3(0.32, 0.045, 0.06), gold)
		PropFx.box(st, Vector3(0, 0.835, 0), Vector3(0.042, 0.17, 0.042), PropFx.paint("4A2F1E"))
		PropFx.box(st, Vector3(0, 0.945, 0), Vector3(0.085, 0.075, 0.07), gold)
		for z: float in [1.0, -1.0]:
			for i in 5:
				for s: Array in LETTERS["STAND"[i]]:
					var a := Vector2(s[0] - 0.3, s[1] - 0.5) * 0.085
					var b := Vector2(s[2] - 0.3, s[3] - 0.5) * 0.085
					var side := (b - a).normalized().orthogonal() * 0.007
					var quad := [a - side, b - side, b + side, a + side].map(func(p: Vector2) -> Vector3: return Vector3(p.x * z, p.y + 0.63 - 0.115 * i, 0.018 * z))
					PropFx.face(st, quad, PropFx.paint("8A5A10"))
					quad.reverse()
					PropFx.face(st, quad, PropFx.paint("8A5A10")))


## Swords of `places` ([Transform3D, delay]) that drop on their points and stay.
static func swords(root: Node3D, places: Array, life: float, reach: float, drop := 1.6) -> void:
	PropFx.play(root, sword(), places.size(), life + 0.3, reach + drop, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = places[i][0]
		t -= float(places[i][1])
		var size := PropFx.pop(t, life, 0.08, 0.2)
		if size <= 0.0:
			return PropFx.GONE
		var u := clampf(t / 0.12, 0.0, 1.0)
		return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * minf(size, 1.0)), at.origin + at.basis.y.normalized() * drop * (1.0 - u * u)), {"glow": 1.0, "rough": 0.3})


## Two wings of light that open behind someone (-Z) and fold away: `size` is
## their length in 1.5 m, `y` the shoulder.
static func wings(root: Node3D, y: float, size: float, life: float, mat: ShaderMaterial, delay := 0.0) -> void:
	for side: float in [1.0, -1.0]:
		ghosts(root, wing(side), mat, 1, life + delay, y + size * 2.0, func(_i: int, t: float) -> Transform3D:
			t -= delay
			if t <= 0.0 or t >= life:
				return PropFx.GONE
			var open := (1.0 - pow(1.0 - clampf(t / 0.28, 0.0, 1.0), 3.0)) * clampf((life - t) / 0.25, 0.0, 1.0)
			var beat := 0.10 * sin(t * 5.0) * open
			return Transform3D(Basis(Vector3.UP, side * (1.35 * (1.0 - open) + 0.25)) * Basis(Vector3.BACK, side * (beat - 0.5 * (1.0 - open))) * Basis.from_scale(Vector3.ONE * size * maxf(open, 0.05)), Vector3(0.1 * side, y, -0.25)))


# ------------------------------------------------------------------ feathers

## A feather 1 m long along +Y from its root, flat, facing +Z.
static func _feather(wide: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-0.02, 0), Vector2(-wide * 0.8, 0.18), Vector2(-wide, 0.62), Vector2(-wide * 0.55, 0.92), Vector2(0.02, 1.0), Vector2(wide * 0.6, 0.86), Vector2(wide * 0.8, 0.5), Vector2(wide * 0.5, 0.15), Vector2(0.02, 0)])


## A black feather with a cold white edge, 1 m long, round its middle.
static func feather() -> ArrayMesh:
	return PropFx.made("oc_feather", func(st: SurfaceTool) -> void:
		var line := _feather(0.15)
		PropFx.sheet(st, line, 0.03, PropFx.paint("23263C", 0.05), Vector3(0, -0.5, 0), PropFx.paint("EAF2FF", 0.9))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.012, -0.15), Vector2(0.012, -0.15), Vector2(0.006, 0.9), Vector2(-0.006, 0.9)]), 0.045, PropFx.paint("DCE8FF", 0.8), Vector3(0, -0.5, 0)))


## A wing of light 1.5 m from its root to the longest feather, for the left
## side (`side` 1: out along +X) or the right (-1), flat, facing +Z.
static func wing(side := 1.0) -> ArrayMesh:
	return PropFx.made("oc_wing%d" % int(side), func(st: SurfaceTool) -> void:
		var rows := [[11, 0.55, 1.02, 0.095, 0.0, 0.75], [9, 0.34, 0.62, 0.08, 0.02, 0.9], [7, 0.18, 0.34, 0.065, 0.04, 1.0]]
		for row: Array in rows:
			for i: int in row[0]:
				var u := i / float(row[0] - 1)
				var at := _bone(u)
				var long: float = lerpf(row[1], row[2], sin(u * PI * 0.62) / sin(PI * 0.62))
				var turn := lerpf(-3.0, -0.72, pow(u, 1.35))
				var line := PackedVector2Array()
				for p in _feather(row[3] / long):
					var q := (p * long).rotated(turn) + at
					line.append(Vector2(q.x * side, q.y))
				PropFx.sheet(st, line, 0.012, see(row[5], 0.12 + 0.25 * u), Vector3(0, 0, row[4] + 0.002 * i), see(1, 1)))


## Where the wing's leading bone runs, 0 at the shoulder to 1 at the tip.
static func _bone(u: float) -> Vector2:
	return Vector2(0, 0).bezier_interpolate(Vector2(0.18, 0.38), Vector2(0.38, 0.62), Vector2(0.72, 0.52), u)


## The rod of light along that bone.
static func wing_edge(side := 1.0) -> ArrayMesh:
	return PropFx.made("oc_wing_edge%d" % int(side), func(st: SurfaceTool) -> void:
		var pts := []
		for i in 7:
			var p := _bone(i / 6.0)
			pts.append(Vector3(p.x * side, p.y, 0.05))
		LightBeasts._tube(st, pts, [0.022, 0.026, 0.026, 0.024, 0.022, 0.018, 0.008].map(func(r: float) -> Vector2: return Vector2(r, r)), Color.WHITE, 6))


# ------------------------------------------------------------------ crows

## A crow's body, 1 m from bill to tail, flying toward +Z, without its wings.
static func crow_body() -> ArrayMesh:
	return PropFx.made("oc_crow_body", func(st: SurfaceTool) -> void:
		var ink := PropFx.paint("262A42", 0.04)
		LightBeasts._tube(st, [Vector3(0, 0, -0.24), Vector3(0, -0.02, -0.1), Vector3(0, -0.02, 0.08), Vector3(0, 0.03, 0.22), Vector3(0, 0.06, 0.3), Vector3(0, 0.05, 0.36)],
			[Vector2(0.05, 0.03), Vector2(0.10, 0.08), Vector2(0.115, 0.105), Vector2(0.08, 0.08), Vector2(0.075, 0.075), Vector2(0.03, 0.03)], ink, 7)
		LightBeasts._tube(st, [Vector3(0, 0.05, 0.34), Vector3(0, 0.045, 0.42), Vector3(0, 0.01, 0.5)], [Vector2(0.03, 0.035), Vector2(0.018, 0.022), Vector2(0.004, 0.004)], PropFx.paint("8C93AC", 0.15), 6)
		for i in 5:
			var turn := (i - 2) * 0.17
			var pts := [Vector3(-0.035, 0, 0), Vector3(-0.045, 0, -0.27), Vector3(0, 0, -0.31), Vector3(0.045, 0, -0.27), Vector3(0.035, 0, 0)].map(func(p: Vector3) -> Vector3: return p.rotated(Vector3.UP, turn) + Vector3(0, 0.004 * i, -0.2))
			PropFx.face(st, pts, ink)
			pts.reverse()
			PropFx.face(st, pts, ink)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.062 * s, 0.085, 0.31), Vector3(0.028, 0.03, 0.035), PropFx.paint("F6FAFF", 1.0)))


## One wing of it, 0.7 m long, out along +X (`side` 1) or -X from its root.
static func crow_wing(side := 1.0) -> ArrayMesh:
	return PropFx.made("oc_crow_wing%d" % int(side), func(st: SurfaceTool) -> void:
		var ink := PropFx.paint("2B3050", 0.05)
		var cold := PropFx.paint("EAF2FF", 0.85)
		var both := func(v: Array, col: Color) -> void:
			var pts := v.map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z))
			PropFx.face(st, pts, col)
			pts.reverse()
			PropFx.face(st, pts, col)
		both.call([Vector3(0, 0, 0.12), Vector3(0.26, 0.02, 0.20), Vector3(0.46, 0.01, 0.10), Vector3(0.40, 0, -0.06), Vector3(0, 0, -0.14)], ink)
		for i in 8:
			var u := i / 7.0
			var from := Vector3(lerpf(0.05, 0.44, u), 0.004 * i, lerpf(-0.08, 0.06, u))
			var a := lerpf(-0.15, 1.15, u * u)
			var way := Vector3(sin(a), 0, -cos(a)) * lerpf(0.24, 0.42, sin(u * PI * 0.7))
			var off := way.normalized().cross(Vector3.UP) * 0.034
			both.call([from - off, from + way * 0.8 - off, from + way, from + way * 0.8 + off, from + off], ink)
			both.call([from + way * 0.45 - off * 1.25 + Vector3.UP * 0.003, from + way * 0.8 - off * 1.25 + Vector3.UP * 0.003, from + way * 1.03 + Vector3.UP * 0.003, from + way * 0.8 - off * 0.55 + Vector3.UP * 0.003], cold)
		both.call([Vector3(0, 0.006, 0.12), Vector3(0.26, 0.026, 0.20), Vector3(0.46, 0.016, 0.10), Vector3(0.26, 0.026, 0.165)], cold))


## `count` crows on the wing. path(i, t) is where crow i is at t seconds and
## how big (a point and a size in w); it faces the way it flies.
static func crows(root: Node3D, count: int, life: float, reach: float, path: Callable, beat := 6.0) -> void:
	var place := func(i: int, t: float) -> Transform3D:
		var here: Vector4 = path.call(i, t)
		if here.w <= 0.001:
			return PropFx.GONE
		var next: Vector4 = path.call(i, t + 0.03)
		var way := Vector3(next.x - here.x, (next.y - here.y) * 0.7, next.z - here.z)
		if way.length_squared() < 0.000001:
			way = Vector3.BACK
		var up := Vector3.UP if absf(way.normalized().y) < 0.97 else Vector3.BACK
		return Transform3D(Basis.looking_at(way, up, true).scaled(Vector3.ONE * here.w), Vector3(here.x, here.y, here.z))
	PropFx.play(root, crow_body(), count, life, reach, place, {"rough": 0.6})
	for side: float in [1.0, -1.0]:
		PropFx.play(root, crow_wing(side), count, life, reach, func(i: int, t: float) -> Transform3D:
			var at: Transform3D = place.call(i, t)
			if at == PropFx.GONE:
				return at
			var flap := 0.2 + 0.75 * sin(TAU * (beat * t * (0.9 + 0.2 * RiseFx.odd(i * 3)) + RiseFx.odd(i * 7)))
			return at * Transform3D(Basis(Vector3.BACK, flap * side), Vector3(0.06 * side, 0.03, 0.02)), {"rough": 0.6})


## Crows that come down out of the air, fold up, sit looking at `eye`, and fly
## off again. `seats` are [place, size, delay].
static func perch(root: Node3D, seats: Array, life: float, eye := Vector3(0, 0, 40)) -> void:
	var reach := 4.0
	for s: Array in seats:
		reach = maxf(reach, s[0].length() + 4.0)
	var place := func(i: int, t: float) -> Transform3D:
		var s: Array = seats[i]
		t -= float(s[2])
		var stay := life - 0.35 - 0.12 * RiseFx.odd(i * 3)
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var way := Basis(Vector3.UP, TAU * RiseFx.odd(i * 7 + 2)) * Vector3(1.5, 1.7, 0)
		var off := way * (1.0 - smoothstep(0.0, 0.26, t)) + (Vector3(-way.x, way.y, -way.z) * smoothstep(stay, life + 0.1, t))
		var look := (eye - (s[0] as Vector3)) * Vector3(1, 0, 1)
		var nod := 0.25 * sin(t * 5.0 + i * 2.0) * smoothstep(0.26, 0.4, t)
		var size := float(s[1]) * clampf(t / 0.08, 0.01, 1.0) * clampf((life - t) / 0.12, 0.01, 1.0)
		return Transform3D(Basis.looking_at(look, Vector3.UP, true) * Basis(Vector3.UP, nod) * Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3.ONE * size), (s[0] as Vector3) + off + Vector3(0, 0.2 * float(s[1]), 0))
	PropFx.play(root, crow_body(), seats.size(), life + 0.4, reach, place, {"rough": 0.6})
	for side: float in [1.0, -1.0]:
		PropFx.play(root, crow_wing(side), seats.size(), life + 0.4, reach, func(i: int, t: float) -> Transform3D:
			var at: Transform3D = place.call(i, t)
			if at == PropFx.GONE:
				return at
			var now := t - float(seats[i][2])
			var shut := smoothstep(0.2, 0.34, now) * (1.0 - smoothstep(life - 0.5, life - 0.35, now))
			var flap := lerpf(0.3 + 0.8 * sin(now * 38.0 + i), -0.35, shut)
			return at * Transform3D(Basis(Vector3.UP, side * 1.25 * shut) * Basis(Vector3.BACK, flap * side) * Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.72, shut)), Vector3(0.06 * side, 0.03, 0.02)), {"rough": 0.6})


# ------------------------------------------------------------------ wolves

## A wolf of light, 0.9 m at the ears, running toward +Z (LightBeasts' shader).
static func wolf() -> ArrayMesh:
	return LightBeasts._made("oc_wolf", func(st: SurfaceTool) -> void:
		var still := Color(0, 0, 0, 0)
		LightBeasts._tube(st, [Vector3(0, 0.60, -0.47), Vector3(0, 0.62, -0.40), Vector3(0, 0.63, -0.26), Vector3(0, 0.64, -0.08), Vector3(0, 0.62, 0.12), Vector3(0, 0.62, 0.28), Vector3(0, 0.70, 0.40), Vector3(0, 0.78, 0.50), Vector3(0, 0.80, 0.58), Vector3(0, 0.76, 0.68), Vector3(0, 0.73, 0.80), Vector3(0, 0.72, 0.84)],
			[Vector2(0.03, 0.04), Vector2(0.09, 0.10), Vector2(0.10, 0.125), Vector2(0.09, 0.11), Vector2(0.115, 0.15), Vector2(0.125, 0.175), Vector2(0.12, 0.155), Vector2(0.095, 0.115), Vector2(0.078, 0.080), Vector2(0.045, 0.048), Vector2(0.030, 0.032), Vector2(0.008, 0.010)], still)
		for s: float in [-1.0, 1.0]:
			LightBeasts._tube(st, [Vector3(0.045 * s, 0.84, 0.54), Vector3(0.060 * s, 0.92, 0.52), Vector3(0.066 * s, 0.985, 0.50)], [Vector2(0.032, 0.016), Vector2(0.022, 0.012), Vector2(0.003, 0.003)], still, 5)
			LightBeasts._tube(st, [Vector3(0.048 * s, 0.815, 0.615), Vector3(0.042 * s, 0.802, 0.655)], [Vector2(0.015, 0.012), Vector2(0.004, 0.004)], Color(0, 0, 1, 0), 5)
			# The ruff on its neck, and hair hanging from the belly.
			for k in 3:
				LightBeasts._tube(st, [Vector3(0.07 * s, 0.72 - 0.08 * k, 0.40 - 0.05 * k), Vector3(0.14 * s, 0.68 - 0.10 * k, 0.28 - 0.06 * k), Vector3(0.13 * s, 0.62 - 0.11 * k, 0.16 - 0.06 * k)], [Vector2(0.05, 0.05), Vector2(0.035, 0.05), Vector2(0.004, 0.004)], still, 5)
			var lag: float = 0.07 * (s * 0.5 + 0.5)
			LightBeasts._leg(st, [Vector3(0.075 * s, 0.56, 0.26), Vector3(0.080 * s, 0.42, 0.22), Vector3(0.074 * s, 0.27, 0.25), Vector3(0.070 * s, 0.08, 0.245), Vector3(0.070 * s, 0.03, 0.26), Vector3(0.070 * s, 0.018, 0.32)],
				[Vector2(0.020, 0.030), Vector2(0.045, 0.062), Vector2(0.030, 0.034), Vector2(0.022, 0.024), Vector2(0.030, 0.026), Vector2(0.018, 0.014)], Color(0, lag, 0, 0), Vector2(0.56, 0.27))
			LightBeasts._leg(st, [Vector3(0.080 * s, 0.61, -0.33), Vector3(0.090 * s, 0.46, -0.27), Vector3(0.082 * s, 0.34, -0.29), Vector3(0.074 * s, 0.22, -0.42), Vector3(0.072 * s, 0.05, -0.38), Vector3(0.072 * s, 0.018, -0.31)],
				[Vector2(0.020, 0.040), Vector2(0.060, 0.090), Vector2(0.036, 0.048), Vector2(0.024, 0.028), Vector2(0.026, 0.024), Vector2(0.018, 0.014)], Color(0, 0.45 + lag, 0, 1), Vector2(0.60, -0.33))
		LightBeasts._tail(st, [Vector3(0, 0.63, -0.45), Vector3(0, 0.60, -0.56), Vector3(0, 0.57, -0.72), Vector3(0, 0.56, -0.90), Vector3(0, 0.60, -1.06)], [0.030, 0.055, 0.075, 0.055, 0.004]))


## The material of one wolf: its legs run with `stride` (bounds so far).
static func wolf_mat(colors := PALE) -> ShaderMaterial:
	var m := LightBeasts.material(colors)
	m.set_shader_parameter("gait", 1.0)
	m.set_shader_parameter("knee_front", LightBeasts.KNEES[0])
	m.set_shader_parameter("knee_hind", LightBeasts.KNEES[1])
	return m


## Wolves on the run for `life` seconds. path(i, t) is where wolf i is and how
## big (a point and a size in w); it faces the way it runs, legs keeping time.
class Hunt extends Node3D:
	var wolves: Array[MeshInstance3D] = []
	var gone: Array[float] = []
	var path: Callable
	var life := 1.0
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age >= life:
			hide()
			set_process(false)
			return
		place(delta)

	func place(delta: float) -> void:
		for i in wolves.size():
			var here: Vector4 = path.call(i, age)
			wolves[i].visible = here.w > 0.01
			if not wolves[i].visible:
				continue
			var next: Vector4 = path.call(i, age + 0.03)
			var way := Vector3(next.x - here.x, (next.y - here.y) * 0.6, next.z - here.z)
			if way.length_squared() > 0.000001:
				wolves[i].basis = Basis.looking_at(way, Vector3.UP, true).scaled(Vector3.ONE * here.w)
			wolves[i].position = Vector3(here.x, here.y, here.z)
			gone[i] += clampf(way.length() / 0.03, 2.0, 9.0) * delta / (LightBeasts.STEP * here.w)
			wolves[i].material_override.set_shader_parameter("stride", gone[i])
			wolves[i].material_override.set_shader_parameter("show", smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(life - 0.25, life, age)))


static func hunt(root: Node3D, count: int, life: float, path: Callable, colors := PALE) -> Hunt:
	var out := Hunt.new()
	out.name = "Hunt"
	out.life = life
	out.path = path
	for i in count:
		var w := show(out, wolf(), wolf_mat(colors))
		w.custom_aabb = AABB(Vector3(-0.5, -0.3, -1.4), Vector3(1.0, 1.9, 2.6))
		out.wolves.append(w)
		out.gone.append(0.37 * i)
	root.add_child(out)
	out.place(0.0)
	return out


## A wolf that belongs to a pivot (visuals/skin_props): its legs run as fast as
## the pivot turns, and stand when it stops.
class Lap extends MeshInstance3D:
	var r := 0.8
	var size := 0.56
	var _was := 0.0
	var _gait := 0.0
	var _stride := 0.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or delta <= 0.0:
			return
		var now := (get_parent() as Node3D).rotation.y
		var far := absf(angle_difference(_was, now)) * r
		_was = now
		_stride += far / (LightBeasts.STEP * size)
		_gait = move_toward(_gait, 1.0 if far / delta > 0.3 else 0.0, delta * 5.0)
		material_override.set_shader_parameter("stride", _stride)
		material_override.set_shader_parameter("gait", _gait)


## A wolf that runs on the spot under `node`, toward +Z, `size` times 0.9 m
## high round its middle, for a node that does the moving. `pace` is in m/s.
class Runner extends MeshInstance3D:
	var pace := 9.0
	var size := 0.4
	var _stride := 0.0

	func _process(delta: float) -> void:
		_stride += pace * delta / (LightBeasts.STEP * size) * 0.4
		material_override.set_shader_parameter("stride", _stride)


static func runner(node: Node3D, size: float, colors := PALE, at := Vector3.ZERO) -> Runner:
	var w := Runner.new()
	w.mesh = wolf()
	w.material_override = wolf_mat(colors)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.custom_aabb = AABB(Vector3(-0.5, -0.3, -1.4), Vector3(1.0, 1.9, 2.6))
	w.size = size
	w.scale = Vector3.ONE * size
	w.position = at - Vector3(0, 0.55 * size, 0)
	node.add_child(w)
	return w


## Wolves on their way from a place to a unit, on the deck. Like SwarmFx.Flight
## they hide when the viewer can't see their prey or the ground they are on.
class Chase extends Node3D:
	var to: Node3D
	var team := 0
	var secs := 0.45
	var life := 1.0
	var _from := Vector3.ZERO
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > life or not AbilityFx._ok(to):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(to) and Game.viewer_sees_landing(team, global_position)
		var u := clampf(_t / secs, 0.0, 1.0)
		var end := Vector3(to.global_position.x, 0, to.global_position.z)
		var way := end - _from
		# They run on a little way past, and fade.
		var past := way.normalized() * 1.6 * clampf((_t - secs) / maxf(life - secs, 0.01), 0.0, 1.0)
		if way.length() > 0.1:
			rotation.y = atan2(way.x, way.z)
		global_position = _from.lerp(end, u) + past
		for w in get_children():
			if w is Runner:
				w.material_override.set_shader_parameter("show", smoothstep(0.0, 0.1, _t) * smoothstep(life, life - 0.3, _t))


## Sends `pack` ([offset, size] of each wolf) after `to`, there in `secs`.
static func chase(from: Vector3, to: Node3D, team: int, pack: Array, colors: Array, secs := 0.45, life := 0.85) -> Chase:
	var f := Chase.new()
	f.to = to
	f.team = team
	f.secs = maxf(secs, 0.05)
	f.life = life
	if not AbilityFx.spawn_into_world(f, Vector3(from.x, 0, from.z)):
		return null
	f._from = f.global_position
	for p: Array in pack:
		var w := runner(f, p[1], colors, p[0] + Vector3(0, 0.55 * float(p[1]), 0))
		w.pace = clampf(from.distance_to(to.global_position) / f.secs, 4.0, 14.0)
	f._process(0.0)
	return f


## A leaf 1 m long, its stalk down, round its middle, facing +Z. `kind` 0 to 2.
static func leaf(kind := 0) -> ArrayMesh:
	return PropFx.made("oc_leaf%d" % kind, func(st: SurfaceTool) -> void:
		var line := PackedVector2Array()
		for p: Vector2 in [Vector2(0, -0.32), Vector2(0.17, -0.22), Vector2(0.15, -0.10), Vector2(0.27, 0.02), Vector2(0.18, 0.10), Vector2(0.20, 0.26), Vector2(0.09, 0.30), Vector2(0, 0.5)]:
			line.append(p)
		for i in range(6, 0, -1):
			line.append(line[i] * Vector2(-1, 1))
		PropFx.sheet(st, line, 0.02, PropFx.paint(["C98B3C", "9C6B34", "E6C98A"][kind], 0.15), Vector3.ZERO, PropFx.paint("FFF0C8", 0.6))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.02, -0.5), Vector2(0.02, -0.5), Vector2(0.008, 0.4), Vector2(-0.008, 0.4)]), 0.035, PropFx.paint("5E4024")))


## Leaves blown from `at`: `way` is a push in m/s, `out` and `up` spread them.
static func leaves(root: Node3D, at: Vector3, count: int, out: float, up: float, size: float, life: float, way := Vector3.ZERO) -> void:
	for kind in 3:
		PropFx.play(root, leaf(kind), maxi(count / 3, 1), life, 6.0 + way.length() * life, func(i: int, t: float) -> Transform3D:
			var n := i * 3 + kind
			var a := TAU * (n + 0.6 * RiseFx.odd(n * 3)) / count
			var v := Vector3(cos(a) * out, up * (0.4 + 0.9 * RiseFx.odd(n * 7 + 1)), sin(a) * out) * (0.45 + 0.7 * RiseFx.odd(n * 5)) + way
			var p := at + v * (1.0 - exp(-2.6 * t)) / 2.6 + Vector3(0.16 * sin(t * 5.0 + n), -0.55 * t, 0.12 * cos(t * 4.0 + n * 2))
			var turn := Basis(Vector3(RiseFx.odd(n) - 0.5, 0.7, 0.4).normalized(), n + t * 5.0)
			return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.6 + 0.8 * RiseFx.odd(n * 11)) * PropFx.pop(t, life, 0.08, 0.3)), p), {"rough": 0.7})


# ------------------------------------------------------------------ cards

const GOLD := "F2BE48"
const INK := "20222E"


## Corners of a suit's mark, `r` tall each way: 0 diamond, 1 heart, 2 spade, 3 club.
static func suit(kind: int, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if kind == 0:
		for p: Vector2 in [Vector2(0, -1), Vector2(0.72, 0), Vector2(0, 1), Vector2(-0.72, 0)]:
			out.append(p * r)
		return out
	if kind == 3:
		for i in 24:
			var a := TAU * i / 24.0
			out.append(Vector2(sin(a), cos(a)) * (0.55 + 0.35 * cos(3.0 * a)) * r)
		return out
	for p: Vector2 in [Vector2(0, -1), Vector2(0.85, 0.15), Vector2(0.72, 0.7), Vector2(0.3, 0.78), Vector2(0, 0.42), Vector2(-0.3, 0.78), Vector2(-0.72, 0.7), Vector2(-0.85, 0.15)]:
		out.append(p * r * (Vector2.ONE if kind == 1 else Vector2(1, -1)))
	return out


## A playing card 1 m tall and 0.7 wide, its face to +Z: an ace of `kind` with
## a gold rim and a dark, gold-starred back.
static func card(kind := 2) -> ArrayMesh:
	return PropFx.made("oc_card%d" % kind, func(st: SurfaceTool) -> void:
		_card(st, kind)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.3, -0.44), Vector2(0.3, -0.44), Vector2(0.3, 0.44), Vector2(-0.3, 0.44)]), 0.012, PropFx.paint("232A52", 0.1), Vector3(0, 0, -0.02), PropFx.paint(GOLD, 0.5))
		PropFx.sheet(st, suit(0, 0.26), 0.014, PropFx.paint(GOLD, 0.6), Vector3(0, 0, -0.028)))


## The same without a back, for one that shows a team's light.
static func card_face(kind := 2) -> ArrayMesh:
	return PropFx.made("oc_card_face%d" % kind, func(st: SurfaceTool) -> void: _card(st, kind))


static func _card(st: SurfaceTool, kind: int) -> void:
	var line := PackedVector2Array([Vector2(-0.31, -0.5), Vector2(0.31, -0.5), Vector2(0.35, -0.46), Vector2(0.35, 0.46), Vector2(0.31, 0.5), Vector2(-0.31, 0.5), Vector2(-0.35, 0.46), Vector2(-0.35, -0.46)])
	var ink := PropFx.paint("C98A1E", 0.15) if kind < 2 else PropFx.paint(INK)
	PropFx.sheet(st, line, 0.028, PropFx.paint("FFF8E8", 0.3), Vector3.ZERO, PropFx.paint(GOLD, 0.9))
	PropFx.sheet(st, suit(kind, 0.2), 0.012, ink, Vector3(0, 0, 0.012))
	for s: float in [-1.0, 1.0]:
		PropFx.sheet(st, suit(kind, 0.06 * s), 0.012, ink, Vector3(-0.24 * s, 0.38 * s, 0.012))


## `count` cards thrown out from `at`, spinning flat, that slow down and flutter
## to the deck. `way` is a push in m/s.
static func deal(root: Node3D, at: Vector3, count: int, out: float, up: float, size: float, life: float, way := Vector3.ZERO, delay := 0.0) -> void:
	for kind in 4:
		var n := (count + 3 - kind) / 4
		if n <= 0:
			continue
		PropFx.play(root, card(kind), n, life + delay, 3.0 + (out + way.length()) * life, func(i: int, t: float) -> Transform3D:
			t -= delay
			if t <= 0.0 or t >= life:
				return PropFx.GONE
			var k := i * 4 + kind
			var a := TAU * (k + 0.5 * RiseFx.odd(k * 3)) / count
			var v := Vector3(cos(a) * out, up * (0.5 + 0.8 * RiseFx.odd(k * 7 + 1)), sin(a) * out) * (0.55 + 0.6 * RiseFx.odd(k * 5)) + way
			var gone := (1.0 - exp(-3.4 * t)) / 3.4
			var p := at + v * gone - Vector3.UP * 1.1 * maxf(t - 0.15, 0.0)
			var floor_ := 0.05 - (root.global_position.y if root.is_inside_tree() else 0.0)
			var down := p.y < floor_
			p.y = maxf(p.y, floor_)
			var turn := Basis(Vector3.UP, a + gone * 26.0) * Basis(Vector3.RIGHT, -PI / 2.0 + (0.0 if down else 0.8 * sin(t * 7.0 + k)))
			return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.06, 0.2)), p), {"glow": 0.8})


## Cards that circle someone standing up, faces out, like a hand held all round.
static func table(root: Node3D, count: int, r: float, y: float, size: float, life: float, spin := 2.0, delay := 0.0) -> void:
	for kind in 4:
		var n := (count + 3 - kind) / 4
		if n <= 0:
			continue
		PropFx.play(root, card(kind), n, life + delay, r + y + size, func(i: int, t: float) -> Transform3D:
			t -= delay
			var size_ := PropFx.pop(t, life, 0.16, 0.2) * size
			if size_ <= 0.0:
				return PropFx.GONE
			var a := TAU * (i * 4 + kind) / count + spin * t
			var way := Vector3(sin(a), 0, cos(a))
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.15) * Basis(Vector3.BACK, 0.2) * Basis.from_scale(Vector3.ONE * size_), way * r * minf(0.4 + t * 4.0, 1.0) + Vector3.UP * (y + 0.06 * sin(3.0 * a + t * 3.0))), {"glow": 0.8})


## A brass shell, 1 m long along Y.
static func shell() -> ArrayMesh:
	return PropFx.made("oc_shell", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(GOLD, 0.25)
		PropFx.lathe(st, [[0.0, -0.5, gold], [0.24, -0.5, gold], [0.24, -0.42, PropFx.paint("B07C22")], [0.19, -0.40, gold], [0.19, 0.5, PropFx.paint("5A3A14")], [0.0, 0.42, gold]], 8))


## Her flat black hat, 1 m across the brim, standing on it. The band is a mesh
## of its own (hat_band), for the team's light.
static func hat(cloth := "8C877F") -> ArrayMesh:
	return PropFx.made("oc_hat_" + cloth, func(st: SurfaceTool) -> void:
		var felt := PropFx.paint(cloth)
		var gold := PropFx.paint(GOLD, 0.35)
		PropFx.lathe(st, [[0.24, 0.005, felt], [0.36, 0.0, felt], [0.49, 0.03, gold], [0.50, 0.045, gold], [0.48, 0.055, felt], [0.36, 0.028, felt], [0.27, 0.035, felt], [0.25, 0.23, felt], [0.18, 0.255, felt], [0.09, 0.23, felt], [0.0, 0.225, felt]], 24))


static func hat_band() -> ArrayMesh:
	return PropFx.made("oc_hat_band", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.262, 0.065, Color.WHITE], [0.279, 0.068, Color.WHITE], [0.276, 0.105, Color.WHITE], [0.258, 0.108, Color.WHITE]], 24))
