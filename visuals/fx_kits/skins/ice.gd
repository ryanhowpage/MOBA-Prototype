extends RefCounted
## Snow, snowflakes, clear ice and what is carved out of it, for the ice skins'
## effects (Ice Palace, Ice Serpent, Frozen Knight, Snow Leopard, Winter
## Sniper). Presentation only. The kits switch the skin's tones off while they
## draw (SkinKit.painting), so these colors stay as they are.

const DEEP := Color("2468AC")
const BLUE := Color("58B4EE")
const PALE := Color("CDEEFF")
const SHADE := Color("86ABD8")
const SNOW := Color("F4FAFF")
## Lines of light: outer glow, body, heart.
const LINE := ["2563B4", "7CCBFF", "F6FCFF"]


# ------------------------------------------------------------------ snow

static func puffs(root: Node3D, list: Array, life: float, thick := 0.55, look := {}) -> void:
	PuffFx.burst(root, SHADE, SNOW, list, life, thick, look)


## Clear crystals standing up out of the deck.
static func grow(root: Node3D, pieces: Array, life: float, low := DEEP, high := PALE) -> void:
	RiseFx.up(root, RiseFx.crystal(), low, high, pieces, life, 0.35)


## A snowflake 1 m across, facing +Z. `kind` 1 is a plainer one for the small.
static func flake(kind := 0) -> ArrayMesh:
	return PropFx.made("ice_flake%d" % kind, func(st: SurfaceTool) -> void:
		var white := PropFx.paint("F8FDFF", 1.0)
		var blue := PropFx.paint("A8E0FF", 1.0)
		for i in 6:
			var turn := TAU * i / 6.0
			_bar(st, Vector2.ZERO, Vector2(0, 0.5), 0.045 if kind == 0 else 0.10, white, blue, turn)
			for twig: Array in ([[0.20, 0.13], [0.33, 0.11]] if kind == 0 else [[0.28, 0.14]]):
				for s in [-1.0, 1.0]:
					_bar(st, Vector2(0, twig[0]), Vector2(s * twig[1] * 0.87, twig[0] + twig[1] * 0.5), 0.034 if kind == 0 else 0.085, white, blue, turn)
			if kind == 0:
				PropFx.sheet(st, _spun(PackedVector2Array([Vector2(0, 0.06), Vector2(0.055, 0.11), Vector2(0, 0.17), Vector2(-0.055, 0.11)]), turn), 0.05, blue))


static func _bar(st: SurfaceTool, a: Vector2, b: Vector2, wide: float, col: Color, edge: Color, turn: float) -> void:
	var side := (b - a).normalized().orthogonal() * wide * 0.5
	PropFx.sheet(st, _spun(PackedVector2Array([a - side, b - side * 0.6, b + (b - a).normalized() * wide * 0.6, b + side * 0.6, a + side]), turn), 0.035, col, Vector3.ZERO, edge)


static func _spun(pts: PackedVector2Array, turn: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p.rotated(turn))
	return out


## Snow that falls slowly in a disc `r` wide from `high`, `count` flakes.
static func fall(root: Node3D, r: float, high: float, count: int, life: float, size := 0.13, delay := 0.0) -> void:
	PropFx.play(root, flake(1), count, life + delay, maxf(r, high) + 0.5, func(i: int, t: float) -> Transform3D:
		var u := (t - delay) / life + RiseFx.odd(i * 3) * 0.35
		if t < delay or u >= 1.0:
			return PropFx.GONE
		var a := i * 2.39996
		var far := r * sqrt((i + 0.5) / count)
		var at := Vector3(cos(a) * far + 0.12 * sin(t * 1.7 + i), high * (1.0 - u) * (0.75 + 0.25 * RiseFx.odd(i * 7)) + 0.05, sin(a) * far + 0.1 * cos(t * 1.4 + i * 2))
		var turn := Basis(Vector3(RiseFx.odd(i) - 0.5, 1, 0.4).normalized(), t * (1.2 + RiseFx.odd(i * 5)) + i) * Basis(Vector3.RIGHT, 0.5)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.7 + 0.6 * RiseFx.odd(i * 9)) * minf(minf((t - delay) * 6.0, 1.0), (1.0 - u) * 6.0)), at), {"glow": 1.0})


## Flakes thrown from `at` that slow down in the air and drift. `way` is a
## common push in m/s, `out` and `up` spread them.
static func burst(root: Node3D, at: Vector3, count: int, out: float, up: float, size: float, life: float, way := Vector3.ZERO, delay := 0.0) -> void:
	PropFx.play(root, flake(1), count, life + delay, 6.0 + way.length() * life, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count
		var v := Vector3(cos(a) * out, up * (0.4 + 0.9 * RiseFx.odd(i * 7 + 1)), sin(a) * out) * (0.45 + 0.7 * RiseFx.odd(i * 5)) + way
		# Air stops a snowflake almost at once.
		var p := at + v * (1.0 - exp(-3.2 * t)) / 3.2 - Vector3.UP * 0.35 * t
		p.y = maxf(p.y, 0.05 - root.global_position.y if root.is_inside_tree() else 0.05)
		var turn := Basis(Vector3(RiseFx.odd(i) - 0.5, 0.7, 0.3).normalized(), i + t * 4.0)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.6 + 0.8 * RiseFx.odd(i * 11)) * PropFx.pop(t, life, 0.08, 0.3)), p), {"glow": 1.0})


## One great snowflake lying on the deck, `r` in radius, that opens from its
## middle, turns a little and melts.
static func mark(root: Node3D, r: float, life: float, delay := 0.0, turn := 0.5) -> void:
	PropFx.play(root, flake(0), 1, life + delay, r + 0.5, func(_i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var open := 1.0 - pow(1.0 - clampf(t / 0.22, 0.0, 1.0), 3.0)
		var melt := clampf((life - t) / 0.3, 0.0, 1.0)
		return Transform3D(Basis(Vector3.UP, turn * t) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(r * 2.0 * open, r * 2.0 * open, maxf(melt, 0.02))), Vector3(0, 0.09 * melt - 0.03, 0)), {"glow": 0.8})


## Snowflakes standing in the air around someone, facing out, going round.
static func shields(root: Node3D, count: int, r: float, y: float, size: float, life: float, spin := 2.4, tilt := 0.0) -> PropFx.Props:
	return PropFx.play(root, flake(0), count, life, r + y + size, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + spin * t
		var way := Vector3(sin(a), 0, cos(a))
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, 0.8 * t) * Basis.from_scale(Vector3(1, 1, 1.4) * size * PropFx.pop(t, life, 0.18, 0.15)), way * r + Vector3.UP * y), {"glow": 0.8})


# ------------------------------------------------------------- clear ice

## A flat broken plate of ice, 1 m across.
static func plate() -> ArrayMesh:
	return PropFx.made("ice_plate", func(st: SurfaceTool) -> void:
		var line := PackedVector2Array([Vector2(-0.42, -0.34), Vector2(0.18, -0.48), Vector2(0.5, -0.05), Vector2(0.26, 0.42), Vector2(-0.22, 0.36), Vector2(-0.5, 0.08)])
		PropFx.sheet(st, line, 0.12, PropFx.paint("9FDCFA", 0.25), Vector3.ZERO, PropFx.paint("F6FCFF", 0.45))
		# A white crack across both faces.
		for s in [-1.0, 1.0]:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.3, 0.12), Vector2(-0.02, 0.0), Vector2(0.3, 0.16), Vector2(0.0, 0.05)]), 0.01, PropFx.paint("FFFFFF", 0.6), Vector3(0, 0, 0.062 * s)))


## `count` plates and splinters flying off `at`.
static func shatter(root: Node3D, at: Vector3, count: int, out: float, up: float, size: float, life := 0.8, delay := 0.0) -> void:
	PropFx.play(root, plate(), count, life + delay, out * life + 2.5, func(i: int, t: float) -> Transform3D:
		if t < delay:
			return PropFx.GONE
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life), {"glow": 0.7, "rough": 0.1})


## A tower of the ice palace, 1 m tall: a six-sided shaft, a lit window on
## every side, a cornice of snow and a spire.
static func tower() -> ArrayMesh:
	return PropFx.made("ice_tower", func(st: SurfaceTool) -> void:
		var low := PropFx.paint("5FB2EA", 0.15)
		var ice := PropFx.paint("BFE8FF", 0.2)
		var snow := PropFx.paint("F8FCFF", 0.25)
		PropFx.lathe(st, [[0.17, 0.0, low], [0.15, 0.10, low], [0.115, 0.14, ice], [0.10, 0.56, snow], [0.15, 0.60, snow], [0.15, 0.65, ice], [0.10, 0.67, ice], [0.0, 1.0, ice]], 6)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			PropFx.box(st, Vector3(cos(a), 0, sin(a)) * 0.092 + Vector3(0, 0.38, 0), Vector3(0.045, 0.20, 0.045), PropFx.paint("E8FBFF", 1.0), 0.4)
			var b := TAU * i / 6.0
			PropFx.box(st, Vector3(cos(b), 0, sin(b)) * 0.14 + Vector3(0, 0.71, 0), Vector3(0.035, 0.12, 0.035), snow, 0.1))


## A longsword of ice, 1 m from pommel to point, standing on its point.
static func sword() -> ArrayMesh:
	return PropFx.made("ice_sword", func(st: SurfaceTool) -> void:
		var ice := PropFx.paint("A8E2FF", 0.35)
		var edge := PropFx.paint("F8FDFF", 0.6)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0.10), Vector2(0.065, 0.70), Vector2(-0.065, 0.70), Vector2(-0.055, 0.10)]), 0.035, ice, Vector3.ZERO, edge)
		PropFx.box(st, Vector3(0, 0.36, 0), Vector3(0.022, 0.62, 0.05), edge)
		var steel := PropFx.paint("5F7FB0", 0.0)
		PropFx.box(st, Vector3(0, 0.72, 0), Vector3(0.34, 0.045, 0.06), steel)
		PropFx.box(st, Vector3(0, 0.83, 0), Vector3(0.045, 0.19, 0.045), PropFx.paint("1F3A78"))
		PropFx.box(st, Vector3(0, 0.955, 0), Vector3(0.09, 0.08, 0.07), PropFx.paint("C8A860")))


## `pieces` of swords as RiseFx takes them ([Transform3D, delay]): each drives
## up through the deck and sinks again.
static func swords(root: Node3D, pieces: Array, life: float, reach: float) -> void:
	PropFx.play(root, sword(), pieces.size(), life + 0.3, reach, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = pieces[i][0]
		var size := PropFx.pop(t - float(pieces[i][1]), life, 0.10, 0.2)
		return Transform3D(at.basis * Basis.from_scale(Vector3(minf(size, 1.0), size, minf(size, 1.0))), at.origin) if size > 0.0 else PropFx.GONE, {"glow": 0.7, "rough": 0.12})


## The frozen knight's heater shield, 1 m tall, around its middle, facing +Z.
static func heater() -> ArrayMesh:
	return PropFx.made("ice_heater", func(st: SurfaceTool) -> void:
		var line := PackedVector2Array([Vector2(-0.38, 0.5), Vector2(0.38, 0.5), Vector2(0.38, 0.05), Vector2(0.26, -0.25), Vector2(0, -0.5), Vector2(-0.26, -0.25), Vector2(-0.38, 0.05)])
		PropFx.sheet(st, line, 0.05, PropFx.paint("9FD8F8", 0.2), Vector3.ZERO, PropFx.paint("F6FCFF", 0.5))
		for bar: Array in [[Vector3(0, 0.02, 0), Vector3(0.12, 0.86, 0.07)], [Vector3(0, 0.18, 0), Vector3(0.70, 0.12, 0.07)]]:
			PropFx.box(st, bar[0], bar[1], PropFx.paint("2458B8", 0.15))
		for s in [-1.0, 1.0]:
			PropFx.sheet(st, PackedVector2Array([Vector2(0.10, 0.46), Vector2(0.18, 0.2), Vector2(0.06, 0.06), Vector2(0.14, -0.2), Vector2(0.10, 0.06), Vector2(0.23, 0.2)]), 0.01, PropFx.paint("E8FBFF", 1.0), Vector3(0, 0, 0.042 * s)))


# --------------------------------------------------------------- serpent

## Walls between rings of [z, half width, half height, middle height] along Z.
static func _hull(st: SurfaceTool, rows: Array, sides: int, back: Color, belly: Color) -> void:
	for k in rows.size() - 1:
		for i in sides:
			var v := []
			for c: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
				var row: Array = rows[c[0]]
				var a: float = TAU * c[1] / sides
				v.append(Vector3(cos(a) * row[1], sin(a) * row[2] + row[3], row[0]))
			PropFx.face(st, v, belly if sin(TAU * (i + 0.5) / sides) < -0.3 else back)


## The ice serpent's head, 1 m long, nose at +Z.
static func serpent_head() -> ArrayMesh:
	return PropFx.made("ice_serpent_head", func(st: SurfaceTool) -> void:
		var back := PropFx.paint("3E94DC", 0.15)
		var pale := PropFx.paint("CFEFFF", 0.25)
		_hull(st, [[-0.5, 0.18, 0.18, 0], [-0.22, 0.26, 0.21, 0.02], [0.08, 0.20, 0.16, 0.03], [0.36, 0.12, 0.09, 0.0], [0.5, 0.03, 0.03, -0.01]], 8, back, pale)
		_hull(st, [[-0.25, 0.14, 0.06, -0.20], [0.10, 0.12, 0.05, -0.21], [0.38, 0.03, 0.02, -0.15]], 6, pale, pale)
		for s in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.17 * s, 0.10, 0.06), Vector3(0.07, 0.05, 0.11), PropFx.paint("FFF2C0", 1.0))
			# Horns swept back, and a webbed frill.
			var horn := Transform3D(Basis(Vector3.RIGHT, -1.15) * Basis(Vector3.BACK, -0.25 * s), Vector3(0.12 * s, 0.17, -0.12))
			var tip := horn * Vector3(0, 0.62, 0)
			for c in 3:
				var a := TAU * c / 3.0
				var b := TAU * (c + 1) / 3.0
				PropFx.face(st, [horn * Vector3(cos(a) * 0.05, 0, sin(a) * 0.05), tip, horn * Vector3(cos(b) * 0.05, 0, sin(b) * 0.05)], PropFx.paint("F4FBFF", 0.3))
			var root_ := Vector3(0.22 * s, 0.0, -0.30)
			for c in 3:
				var p := root_ + Vector3(0.36 * s * cos(0.5 - 0.6 * c), 0.40 * sin(0.8 - 0.8 * c), -0.22)
				var q := root_ + Vector3(0.36 * s * cos(-0.1 - 0.6 * c), 0.40 * sin(0.0 - 0.8 * c), -0.22)
				PropFx.face(st, [root_, p, q], pale)
				PropFx.face(st, [root_, q, p], pale))


## One length of its body, 1 m along Z, with a fin on its back.
static func serpent_link() -> ArrayMesh:
	return PropFx.made("ice_serpent_link", func(st: SurfaceTool) -> void:
		var back := PropFx.paint("4AA2E4", 0.12)
		var pale := PropFx.paint("DDF4FF", 0.25)
		_hull(st, [[-0.62, 0.30, 0.30, 0], [-0.05, 0.42, 0.42, 0], [0.42, 0.36, 0.36, 0]], 8, back, pale)
		var fin := [Vector3(0, 0.36, 0.30), Vector3(0, 0.86, -0.42), Vector3(0, 0.34, -0.45)]
		PropFx.face(st, fin, pale)
		PropFx.face(st, [fin[2], fin[1], fin[0]], pale))


## A serpent of ice, `long` meters and `thick` wide, that swims `path`:
## path(s, t) is the point `s` meters behind its nose at `t` seconds.
static func serpent(root: Node3D, path: Callable, long: float, thick: float, life: float, reach: float, count := 16, rise := 0.18, sink := 0.25) -> void:
	var step := long / count
	var place := func(s: float, t: float, size: Vector3) -> Transform3D:
		var here: Vector3 = path.call(s, t)
		var way: Vector3 = (path.call(s - 0.06, t) as Vector3) - (path.call(s + 0.06, t) as Vector3)
		if way.length_squared() < 0.000001 or size.x <= 0.0:
			return PropFx.GONE
		var up := Vector3.UP if absf(way.normalized().y) < 0.97 else Vector3.BACK
		return Transform3D(Basis.looking_at(way.normalized(), up, true) * Basis.from_scale(size), here)
	PropFx.play(root, serpent_link(), count, life, reach, func(i: int, t: float) -> Transform3D:
		var u := (i + 0.5) / count
		var wide := thick * (0.75 + 0.35 * sin(PI * minf(u * 1.7, 1.0))) * (1.0 - 0.75 * u * u)
		# It comes in nose first and goes out tail last.
		var on := PropFx.pop(t - u * rise, life - (1.0 - u) * sink * 0.5 - u * rise, 0.1, sink * 0.5)
		return place.call(step * (i + 1.0), t, Vector3(wide * on, wide * on, step * 1.25 * minf(on, 1.0))), {"glow": 0.7, "rough": 0.2})
	PropFx.play(root, serpent_head(), 1, life, reach, func(_i: int, t: float) -> Transform3D:
		return place.call(0.0, t, Vector3.ONE * thick * 1.9 * PropFx.pop(t, life, 0.1, sink)), {"glow": 0.8, "rough": 0.2})


## Ribbons of frost winding up around someone.
static func ribbons(root: Node3D, r: float, tall: float, life: float, count := 2, wide := 0.3, look := {}) -> void:
	var list := []
	for i in count:
		list.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.06 * i, wide])
	StrandFx.up(root, StrandFx.helix(1.3, 0.85), LINE, list, life, {"wisp": 0.8, "spin": 3.0, "draw_time": minf(life * 0.4, 0.35)}.merged(look, true))


# ---------------------------------------------------------- snow leopard

## A curved claw of ice, 1 m tall, standing on its root, bent toward +Z.
static func claw() -> ArrayMesh:
	return PropFx.made("ice_claw", func(st: SurfaceTool) -> void:
		var rows := 6
		var ring := func(k: int) -> Array:
			var u := float(k) / rows
			var out := []
			for i in 5:
				var a := TAU * i / 5.0
				var r := 0.15 * (1.0 - u) * (1.0 + 0.5 * u)
				out.append(Vector3(cos(a) * r, u * (1.0 - 0.12 * u), sin(a) * r * 1.35 + 0.42 * u * u - 0.06))
			return out
		for k in rows:
			var a: Array = ring.call(k)
			var b: Array = ring.call(k + 1)
			var col := Color("3F9BE2").lerp(Color("F6FCFF"), float(k) / (rows - 1))
			for i in 5:
				var j := (i + 1) % 5
				if k < rows - 1:
					PropFx.face(st, [a[i], b[i], b[j], a[j]], Color(col, 0.35))
				else:
					PropFx.face(st, [a[i], b[i], a[j]], Color(col, 0.35)))


## Claws as RiseFx takes its pieces.
static func claws(root: Node3D, pieces: Array, life: float, reach: float) -> void:
	PropFx.play(root, claw(), pieces.size(), life + 0.4, reach, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = pieces[i][0]
		var size := PropFx.pop(t - float(pieces[i][1]), life, 0.09, 0.2)
		return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * size), at.origin) if size > 0.0 else PropFx.GONE, {"glow": 0.7, "rough": 0.12})


## `count` claws in a ring `r` wide that close over its middle (or, with
## `in_` below 0, reach out of it).
static func grip(count: int, r: float, tall: float, in_ := 1.0, delay := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count + turn
		var way := Vector3(sin(a), 0, cos(a))
		# Lower on the camera's side, so they don't hide who is inside.
		var high := tall * (0.85 + 0.3 * RiseFx.odd(i * 5)) * (0.62 if way.z > 0.5 else 1.0)
		out.append([Transform3D(Basis(Vector3.UP, a + (PI if in_ > 0.0 else 0.0)) * Basis(Vector3.RIGHT, -0.15 if in_ > 0.0 else 0.35) * Basis.from_scale(Vector3(high * 0.8, high, high * 0.8)), way * r), delay + 0.012 * i])
	return out


## A leopard's paw print pressed into the snow, 1 m across, lying flat.
static func paw() -> ArrayMesh:
	return PropFx.made("ice_paw", func(st: SurfaceTool) -> void:
		var snow := PropFx.paint("EAF5FF", 0.2)
		var deep := PropFx.paint("4A94D8", 0.35)
		PropFx.sheet(st, PropFx.round_(0.52, 14, Vector2(0, 0.02), 1.0), 0.05, snow)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.2, -0.24), Vector2(0, -0.17), Vector2(0.2, -0.24), Vector2(0.23, -0.08), Vector2(0.1, 0.09), Vector2(-0.1, 0.09), Vector2(-0.23, -0.08)]), 0.07, deep)
		for p: Vector2 in [Vector2(-0.3, 0.1), Vector2(-0.115, 0.27), Vector2(0.115, 0.27), Vector2(0.3, 0.1)]:
			PropFx.sheet(st, PropFx.round_(0.09, 9, p, 1.25), 0.07, deep))


## Paw prints at `spots` ([Vector3, turn, size, delay]).
static func prints(root: Node3D, spots: Array, life: float, reach := 4.0) -> void:
	PropFx.play(root, paw(), spots.size(), life + 0.6, reach, func(i: int, t: float) -> Transform3D:
		var s: Array = spots[i]
		var on := PropFx.pop(t - float(s[3]), life, 0.06, 0.3)
		return Transform3D(Basis(Vector3.UP, s[1]) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(s[2], s[2], 1.0) * on), (s[0] as Vector3) + Vector3(0, 0.05, 0)) if on > 0.0 else PropFx.GONE, {"glow": 0.4})


## A soft heap of snow, 1 m wide and 0.5 m high.
static func heap() -> ArrayMesh:
	return PropFx.made("ice_heap", func(st: SurfaceTool) -> void:
		var snow := PropFx.paint("F2F8FF", 0.12)
		var rows := []
		for k in 7:
			var a := PI * 0.5 * k / 6.0
			rows.append([0.5 * cos(a), 0.5 * sin(a), snow if k > 1 else PropFx.paint("BFD6F2", 0.05)])
		PropFx.lathe(st, rows, 14))


## Heaps as RiseFx takes its pieces.
static func heaps(root: Node3D, pieces: Array, life: float, reach: float) -> void:
	PropFx.play(root, heap(), pieces.size(), life + 0.4, reach, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = pieces[i][0]
		var on := PropFx.pop(t - float(pieces[i][1]), life, 0.14, 0.35)
		return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * on), at.origin) if on > 0.0 else PropFx.GONE, {"glow": 0.4, "rough": 0.9})


## The snow that covered the body stays where the model left it when the body
## goes, then sinks into the deck: no second heap grows over the first.
static func left_lying(root: Node3D, melt := 0.95) -> void:
	var who = null
	for n in root.get_children():
		if n is VoyagerMoments.BodyWatch:
			who = n.c
	if who == null:
		return
	MomentKit.later(root, ChampionModel.DEATH_TIME + 0.12, func() -> void:
		if not is_instance_valid(who) or who.alive or who.model == null:
			return
		var snow := who.model.props.get("snow") as Node3D
		if snow == null or not snow.is_visible_in_tree():
			return
		var left := snow.duplicate() as Node3D
		left.name = "SnowLeft"
		root.add_child(left)
		left.global_transform = snow.global_transform
		var tw := left.create_tween().set_parallel()
		tw.tween_property(left, "scale", left.scale * Vector3(1.12, 0.02, 1.12), melt).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		tw.tween_property(left, "position:y", left.position.y - 0.12, melt).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(left.queue_free))
