extends RefCounted
## The stage gear the five Loud skins' effects share (Last Aria, Cathedral, Last
## Trumpet, Heavyweight, Before The Bell): ribbons of sheet music and finish
## tape, pictures laid on the deck in light, notes, roses, horns, organ pipes,
## gloves and flags. Presentation only. Colors are always the kits' own.

const RIBBON := preload("res://visuals/fx_kits/skins/loud_ribbon.gdshader")
const FLOOR := preload("res://visuals/fx_kits/skins/loud_floor.gdshader")
const SHINE := {"glow": 1.5, "rough": 0.35, "metal": 0.4}
## For things that stay until their parent goes.
const HELD := 60.0
## Seconds after a death that the body has come to rest (_death_extra runs 1.6),
## just before it is gone: what is left of the show goes up then.
const AT_REST := 1.6

## Pictures for floor_at().
enum {WINDOW, GLOVE, DUST, LAP, STAVE, CANVAS}
## Cloths for ribbon().
enum {MUSIC, CHECKS, GLASS, SILK}

static var _bands := {}
static var _plane: PlaneMesh


## Which form the skin shows, from 0.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## One mesh whose shader is told its age. It waits `wait` seconds first.
class Timed extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", maxf(age, 0.0))
		visible = age >= 0.0 and age < life
		if age >= life:
			set_process(false)


static func _timed(root: Node3D, mesh: Mesh, shader: Shader, life: float, wait: float, look: Dictionary) -> Timed:
	var t := Timed.new()
	t.mesh = mesh
	t.life = life
	t.age = -wait
	t.visible = wait <= 0.0
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.mat = ShaderMaterial.new()
	t.mat.shader = shader
	t.mat.set_shader_parameter("life", life)
	for k: String in look:
		t.mat.set_shader_parameter(k, Color(look[k]) if look[k] is String else look[k])
	t.material_override = t.mat
	root.add_child(t)
	return t


## Lays picture `kind` on the deck, `r` from its middle to its edge.
static func floor_at(root: Node3D, kind: int, r: float, life: float, look := {}, at := Vector3.ZERO, wait := 0.0) -> Timed:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2, 2)
	var all := {"kind": kind}
	all.merge(look)
	var t := _timed(root, _plane, FLOOR, life, wait, all)
	t.scale = Vector3(r, 1, r)
	t.position = at + Vector3(0, 0.05, 0)
	return t


# --------------------------------------------------------------- ribbons

## Runs a ribbon of `kind` out along band `mesh` under `root`. `cloth` is
## [main, ink, trim]; `look` sets any of the shader's settings.
static func ribbon(root: Node3D, mesh: ArrayMesh, kind: int, cloth: Array, place: Transform3D, life: float, look := {}, wait := 0.0) -> Timed:
	var all := {"kind": kind, "main": cloth[0], "ink": cloth[1], "trim": cloth[2], "long": mesh.get_meta("long", 8.0)}
	all.merge(look, true)
	var t := _timed(root, mesh, RIBBON, life, wait, all)
	t.transform = place
	t.custom_aabb = AABB(-Vector3.ONE * 1.6, Vector3.ONE * 3.2)
	return t


## A band `wide` across along `at(u)` (0 to 1), `across(u)` its other way.
static func band(key: String, wide: float, steps: int, at: Callable, across: Callable) -> ArrayMesh:
	if _bands.has(key):
		return _bands[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var long := 0.0
	var last: Vector3 = at.call(0.0)
	for i in steps + 1:
		var u := float(i) / steps
		var p: Vector3 = at.call(u)
		var ahead: Vector3 = at.call(minf(u + 0.01, 1.0)) - at.call(maxf(u - 0.01, 0.0))
		var side: Vector3 = (across.call(u) as Vector3).normalized()
		long += p.distance_to(last)
		last = p
		var out := ahead.cross(side)
		for v in [0.0, 1.0]:
			st.set_uv(Vector2(u, 1.0 - v))
			st.set_normal(out.normalized() if out.length() > 1e-6 else Vector3.UP)
			st.add_vertex(p + side * (v - 0.5) * wide)
	var mesh := st.commit()
	mesh.set_meta("long", long / wide)
	_bands[key] = mesh
	return mesh


## Winds `turns` times up a body one unit wide and one tall. `top` is how wide
## it is up there.
static func coil(turns: float, wide := 0.22, top := 0.8) -> ArrayMesh:
	return band("coil%.2f/%.2f/%.2f" % [turns, wide, top], wide, 64, func(u: float) -> Vector3:
		var a := TAU * turns * u
		return Vector3(cos(a), 0, sin(a)) * lerpf(1.0, top, u) + Vector3.UP * lerpf(wide * 0.5, 1.0, u), func(_u: float) -> Vector3: return Vector3.UP)


## A band standing in a ring one unit in radius, `wide` tall.
static func hoop(wide := 0.25) -> ArrayMesh:
	return band("hoop%.2f" % wide, wide, 64, func(u: float) -> Vector3: return Vector3(cos(TAU * u), 0, sin(TAU * u)),
		func(_u: float) -> Vector3: return Vector3.UP)


## A streamer one unit long, out along +Z in a wave.
static func tail(wide := 0.16, wave := 0.12) -> ArrayMesh:
	return band("tail%.2f/%.2f" % [wide, wave], wide, 32, func(u: float) -> Vector3: return Vector3(0, wave * u * sin(u * 8.0), u),
		func(u: float) -> Vector3: return Vector3(1, 0.5 * sin(u * 5.0), 0))


## A bowed wall one unit wide and one tall, its middle toward +Z.
static func wall() -> ArrayMesh:
	return band("wall", 1.0, 24, func(u: float) -> Vector3:
		var t := u * 2.0 - 1.0
		return Vector3(-t * 0.5, 0.5, (1.0 - t * t) * 0.3), func(_u: float) -> Vector3: return Vector3.UP)


## A tape one unit wide, straight across.
static func tape(wide := 0.2) -> ArrayMesh:
	return band("tape%.2f" % wide, wide, 16, func(u: float) -> Vector3: return Vector3(u - 0.5, 0, 0), func(_u: float) -> Vector3: return Vector3.UP)


## Streamers that burst from `at`, up and out, and run off their own ends.
static func streamers(root: Node3D, kind: int, cloths: Array, count: int, at: Vector3, far: float, life: float, wide := 0.16) -> void:
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count
		var way := Vector3(cos(a), 0.45 + 0.6 * RiseFx.odd(i * 7 + 1), sin(a)).normalized()
		var long := far * (0.75 + 0.4 * RiseFx.odd(i * 5))
		var place := Transform3D(Basis.looking_at(-way, Vector3.UP) * Basis.from_scale(Vector3(long, long, long)), at)
		ribbon(root, tail(wide / far, 0.22), kind, cloths[i % cloths.size()], place, life, {"draw": life * 0.4, "leave": life * 0.5, "flutter": 0.04}, 0.03 * (i % 3))


# ---------------------------------------------------------------- light

## A stage light from above onto a spot `r` wide, with its pool on the deck.
static func spotlight(root: Node3D, glow: Array, r: float, life: float, high := 4.6, at := Vector3.ZERO, power := 0.6, wait := 0.0) -> RayFx.Rays:
	var rays := RayFx.light(root, glow, [[at + Vector3(0, 0.05, 0), Vector3(0.25, high, -0.7), r * 2.0, wait]], life, {"taper": 0.86, "foot": 0.02, "tip": 0.35, "flow": 0.4, "boil": 0.1, "floor": r * 1.15})
	rays.power = power
	return rays


# ---------------------------------------------------------------- props

## Props at `places` ([Transform3D, delay]) that pop up, bob and go.
static func stand(root: Node3D, mesh: Mesh, places: Array, life: float, move := {}, look := SHINE) -> PropFx.Props:
	var reach := 1.0
	var last := 0.0
	for p: Array in places:
		reach = maxf(reach, p[0].origin.length() + p[0].basis.get_scale().length())
		last = maxf(last, p[1])
	var climb: float = move.get("climb", 0.0)
	var turn: float = move.get("turn", 0.0)
	var circle: float = move.get("circle", 0.0)
	var sway: float = move.get("sway", 0.0)
	return PropFx.play(root, mesh, places.size(), life + last, reach + absf(climb) * life, func(i: int, t: float) -> Transform3D:
		var on: float = t - places[i][1]
		var s := PropFx.pop(on, life, 0.14, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var at: Transform3D = places[i][0]
		var spin := Basis(Vector3.UP, turn * on) * Basis(Vector3.BACK, sway * sin(on * 6.0 + i * 2.1))
		var here := Transform3D(at.basis * spin * Basis.from_scale(Vector3.ONE * s), at.origin + Vector3.UP * climb * on)
		return Transform3D(Basis(Vector3.UP, circle * on), Vector3.ZERO) * here if circle != 0.0 else here, look)


## Props thrown from `at`.
static func throw(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life := 0.95, look := SHINE) -> void:
	PropFx.play(root, mesh, count, life, out * life + 3.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, life), look)


## Places for notes: `count` round a ring, facing the camera.
static func around(count: int, r: float, low: float, high: float, size: float, gap := 0.05, turn := 0.4) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count + turn
		var y := lerpf(low, high, RiseFx.odd(i * 3 + 1)) * (1.0 - 0.35 * maxf(sin(a), 0.0))
		out.append([Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3.ONE * size * (0.8 + 0.4 * RiseFx.odd(i * 5))), Vector3(cos(a) * r, y, sin(a) * r)), gap * i])
	return out


## An eighth note, or two joined, about one unit tall.
static func note(hex: String, lit := 0.5, pair := false) -> ArrayMesh:
	return PropFx.made("loud_note" + hex + str(lit) + str(pair), func(st: SurfaceTool) -> void:
		var col := PropFx.paint(hex, lit)
		var edge := PropFx.paint(hex, lit * 0.4)
		var heads := [-0.30, 0.26] if pair else [-0.06]
		for x: float in heads:
			PropFx.sheet(st, _tilted(Vector2(x, -0.36), 0.20, 0.14), 0.12, col, Vector3.ZERO, edge)
			PropFx.sheet(st, PackedVector2Array([Vector2(x + 0.13, -0.34), Vector2(x + 0.20, -0.32), Vector2(x + 0.20, 0.5), Vector2(x + 0.13, 0.5)]), 0.10, col, Vector3.ZERO, edge)
		if pair:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.17, 0.32), Vector2(0.46, 0.42), Vector2(0.46, 0.58), Vector2(-0.17, 0.48)]), 0.11, col, Vector3.ZERO, edge)
		else:
			PropFx.sheet(st, PackedVector2Array([Vector2(0.10, 0.5), Vector2(0.14, 0.24), Vector2(0.34, 0.06), Vector2(0.36, -0.10), Vector2(0.44, 0.08), Vector2(0.32, 0.28)]), 0.10, col, Vector3.ZERO, edge))


static func _tilted(at: Vector2, wide: float, tall: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		out.append(at + Vector2(cos(a) * wide, sin(a) * tall).rotated(0.35))
	return out


## A rose about one unit across: a bud in three open rows of petals.
static func rose(hex: String, deep: String) -> ArrayMesh:
	return PropFx.made("loud_rose" + hex, func(st: SurfaceTool) -> void:
		for row: Array in [[0.50, 0.10, 7, 0.0], [0.38, 0.26, 6, 0.4], [0.24, 0.38, 5, 0.9], [0.12, 0.44, 4, 0.2]]:
			for i in int(row[2]):
				var a := TAU * i / float(row[2]) + float(row[3])
				var w := PI / float(row[2]) * 1.35
				var r: float = row[0]
				var h: float = row[1]
				var tip := func(b: float, k: float, y: float) -> Vector3: return Vector3(cos(b) * r * k, y, sin(b) * r * k)
				PropFx.face(st, [tip.call(a, 0.15, 0.02), tip.call(a - w, 0.80, h * 0.8), tip.call(a - w * 0.4, 1.0, h + 0.06), tip.call(a + w * 0.4, 1.0, h + 0.06), tip.call(a + w, 0.80, h * 0.8)],
					PropFx.paint(hex if i % 2 == 0 else deep, 0.12)))


## A horn one unit long, its mouthpiece at the origin and its bell at +Y.
static func horn(hex: String, dark: String, lit := 0.15) -> ArrayMesh:
	return PropFx.made("loud_horn" + hex + str(lit), func(st: SurfaceTool) -> void:
		var brass := PropFx.paint(hex, lit)
		var shade := PropFx.paint(dark, 0.0)
		PropFx.lathe(st, [[0.045, 0.0, brass], [0.030, 0.06, brass], [0.034, 0.50, shade], [0.050, 0.54, brass], [0.045, 0.60, brass], [0.075, 0.78, brass], [0.13, 0.90, brass],
			[0.25, 1.0, brass], [0.27, 1.0, brass], [0.24, 0.985, shade], [0.10, 0.86, shade], [0.02, 0.70, shade]], 18))


## An organ pipe one unit tall with its mouth toward +Z.
static func pipe(hex: String, dark: String, lit := 0.1) -> ArrayMesh:
	return PropFx.made("loud_pipe" + hex, func(st: SurfaceTool) -> void:
		var tin := PropFx.paint(hex, lit)
		var shade := PropFx.paint(dark, 0.0)
		PropFx.lathe(st, [[0.02, 0.0, tin], [0.085, 0.16, shade], [0.09, 0.19, tin], [0.085, 0.21, tin], [0.085, 0.95, tin], [0.10, 0.96, tin], [0.10, 1.0, tin], [0.07, 1.0, shade], [0.05, 0.9, shade]], 14)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.05, 0.22), Vector2(0.05, 0.22), Vector2(0.0, 0.36)]), 0.02, shade, Vector3(0, 0, 0.084)))


## Pipes in an arc behind the middle, tallest in the middle.
static func organ(root: Node3D, mesh: Mesh, count: int, r: float, tall: float, life: float, wait := 0.0, wide := PI * 1.1) -> void:
	var places := []
	for i in count:
		var u := (i + 0.5) / count * 2.0 - 1.0
		var a := -PI / 2.0 + u * wide * 0.5
		var h := tall * (1.0 - 0.5 * absf(u)) * (0.94 + 0.12 * (i % 2))
		places.append([Transform3D(Basis(Vector3.UP, -a - PI / 2.0 + PI) * Basis.from_scale(Vector3(tall * 0.62, h, tall * 0.62)), Vector3(cos(a), 0, sin(a)) * r), wait + 0.03 * absf(i - count * 0.5)])
	stand(root, mesh, places, life, {}, {"glow": 1.2, "rough": 0.3, "metal": 0.5})


## A boxing glove about one unit long that punches toward +Y.
static func glove(hex: String, cuff: String, lit := 0.1) -> ArrayMesh:
	return PropFx.made("loud_glove" + hex + cuff, func(st: SurfaceTool) -> void:
		var skin := PropFx.paint(hex, lit)
		var band_ := PropFx.paint(cuff, 0.1)
		PropFx.lathe(st, [[0.0, -0.5, band_], [0.22, -0.5, band_], [0.24, -0.24, band_], [0.20, -0.20, skin], [0.29, -0.06, skin], [0.36, 0.12, skin], [0.36, 0.28, skin], [0.28, 0.42, skin], [0.14, 0.49, skin], [0.0, 0.5, skin]], 16)
		PropFx.lathe(st, [[0.0, -0.10, skin], [0.10, -0.06, skin], [0.13, 0.06, skin], [0.11, 0.20, skin], [0.0, 0.26, skin]], 10, 0.0, TAU, Vector3(-0.34, 0.0, 0.06)))


## A checkered flag on a short pole, one unit tall, flying toward +X.
static func flag(light := "F4F6FA", dark := "14161C") -> ArrayMesh:
	return PropFx.made("loud_flag" + light + dark, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0, 0), Vector3(0.045, 1.0, 0.045), PropFx.paint("C8CCD6"))
		for x in 6:
			for y in 4:
				var a := func(i: int, j: int) -> Vector3: return Vector3(0.02 + i * 0.12, 0.02 + j * 0.12, 0.05 * sin(i * 1.4))
				PropFx.face(st, [a.call(x, y), a.call(x, y + 1), a.call(x + 1, y + 1), a.call(x + 1, y)], PropFx.paint(light if (x + y) % 2 == 0 else dark, 0.18)))


## A square of paper, for confetti and torn pages.
static func paper(hex: String, lit := 0.25) -> ArrayMesh:
	return PropFx.made("loud_paper" + hex, func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.32), Vector2(0.5, -0.38), Vector2(0.46, 0.34), Vector2(-0.44, 0.38)]), 0.03, PropFx.paint(hex, lit)))


## The ropes of a boxing ring: `rows` squares `r` from the middle to a corner,
## with their corner posts.
static func ropes(root: Node3D, glow: Array, post: String, r: float, low: float, gap: float, rows: int, life: float, look := {}, wide := 0.12, posts := true) -> void:
	var square := StrandFx.sign_of("loud_ring", [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
	var side := r * sqrt(2.0)
	var pieces := []
	for i in rows:
		pieces.append([Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * side), Vector3(0, low + gap * i, 0)), 0.03 * i, wide])
	var all := {"taper": 0.0, "beads": 4.0, "bead_speed": 2.0}
	all.merge(look, true)
	StrandFx.up(root, square, glow, pieces, life, all)
	if posts:
		var tall := low + gap * rows
		var mesh := PropFx.made("loud_post" + post, func(st: SurfaceTool) -> void:
			PropFx.box(st, Vector3(0, 0.5, 0), Vector3(0.10, 1.0, 0.10), PropFx.paint(post, 0.05))
			PropFx.box(st, Vector3(0, 0.72, 0), Vector3(0.17, 0.42, 0.17), PropFx.paint("F2F4F8", 0.2)))
		var places := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			places.append([Transform3D(Basis.from_scale(Vector3(1.1, tall, 1.1)), Vector3(c.x, 0, c.y) * side * 0.5), 0.0])
		stand(root, mesh, places, life)
