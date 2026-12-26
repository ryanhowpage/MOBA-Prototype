extends RefCounted
## Painted pieces shared by the Flagship skins Old Faithful, Tides Of Time,
## Davy's Locker, Deep King and Solar Clipper: fountain stone, moon rock, ghost
## lights, coins, barnacled planks, reef sharks, wrecks, banners and sails. Each
## is about one unit tall, stands on y = 0 and faces +Z unless it says so.
## Presentation only: every set is one PropFx draw in its own colors.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
const Finds := preload("res://visuals/fx_kits/skins/finds.gd")


## Which of a kit's three looks recipe `rec` is drawn in: 0, 1 or 2.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Draws in the colors it is given and puts the skin's paint back after.
static func own(draw: Callable) -> void:
	Finds.own(draw)


static func flat(r: float, up := 0.1) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, up, 0))


## Rings on the floor or in the air: each [radius, height, delay, width].
static func hoops(root: Node3D, colors: Array, rings: Array, life: float, swell := Vector2(0.5, 1.15), look := {}) -> void:
	var out := []
	for r: Array in rings:
		out.append([flat(r[0], r[1]), r[2], r[3]])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0}.merged(look, true))


# ------------------------------------------------------------------ water

## A small painted rainbow, `r` wide, standing behind `at` as the camera sees
## it. It leaves out red and green, which are team colors.
static func rainbow(root: Node3D, at: Vector3, r: float, life: float, delay := 0.0) -> void:
	var bow := PropFx.made("water:rainbow", func(st: SurfaceTool) -> void:
		var bands := ["FFB84E", "FFF08A", "8CE4FF", "5AA0F4", "B090F8"]
		const N := 22
		for b in bands.size():
			for i in N:
				var quad := []
				for c: Array in [[i, b], [i, b + 1], [i + 1, b + 1], [i + 1, b]]:
					var a := PI * lerpf(0.02, 0.98, float(c[0]) / N)
					# Thinner where it comes down.
					var far: float = 1.0 - 0.075 * c[1] * (0.35 + 0.65 * sin(a))
					quad.append(Vector3(cos(a) * far, sin(a) * far, 0))
				PropFx.face(st, quad, PropFx.paint(bands[b], 0.75))
				quad.reverse()
				PropFx.face(st, quad, PropFx.paint(bands[b], 0.75)))
	# The effect may lie along a line: the bow always faces the camera.
	var out := PropFx.play(root, bow, 1, life + delay, r * 2.5 + at.length(), func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - delay, life, 0.22, 0.3)
		if k <= 0.0:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(r, r * k, r)), Vector3(0, 0, -0.45 * r)))
	out.position = at
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if root.is_inside_tree():
		out.global_basis = Basis.IDENTITY


## Waves that stand up in a ring and curl over outward (or inward).
static func breakers(root: Node3D, water: Array, count: int, r: float, wide: float, tall: float, life: float, delay := 0.0, inward := false, turn := 0.0) -> void:
	for i in count:
		var a := TAU * i / count + turn
		var way := Vector3(sin(a), 0, cos(a))
		var w := Sea.curl(root, water, 0.01, 0.01)
		w.life = life + delay
		w.position = way * r
		w.rotation.y = a + (PI if inward else 0.0)
		# Those in front of whoever stands inside stay low.
		var high := tall * (1.0 - 0.4 * maxf(way.z, 0.0))
		var big := Vector3(wide, high, high * 0.95)
		var tw := w.create_tween()
		tw.tween_interval(maxf(delay, 0.001))
		tw.tween_property(w, "scale", big, life * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(w, "position", way * r * (0.55 if inward else 1.25), life * 0.95).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(w, "scale", Vector3(wide * 1.1, 0.02, high * 0.7), life * 0.35).set_delay(life * 0.6).set_ease(Tween.EASE_IN)


# ------------------------------------------------------------------ stone

## A broken block of a fountain: a molded edge on top, `gold` on it if given.
static func block(stone: String, light: String, band := "") -> ArrayMesh:
	return PropFx.made("water:block" + stone + light + band, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.36, 0), Vector3(0.62, 0.72, 0.34), PropFx.paint(stone), 0.94)
		PropFx.box(st, Vector3(0, 0.79, 0), Vector3(0.74, 0.14, 0.44), PropFx.paint(band if band != "" else light, 0.15 if band != "" else 0.0))
		PropFx.box(st, Vector3(-0.09, 0.92, 0), Vector3(0.48, 0.14, 0.34), PropFx.paint(light), 0.8)
		PropFx.box(st, Vector3(0.0, 0.40, 0.18), Vector3(0.34, 0.36, 0.04), PropFx.paint(light)))


## A small mosaic tile, or a chip of moss.
static func tile(col: String, lit := 0.1) -> ArrayMesh:
	return PropFx.made("water:tile" + col, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.1, 0), Vector3(0.8, 0.22, 0.8), PropFx.paint(col, lit), 0.86))


## A splinter of the moon with a lit crack.
static func moonstone(crack := "BDEBFF") -> ArrayMesh:
	return PropFx.made("water:moon" + crack, func(st: SurfaceTool) -> void:
		var rows := [[0.0, 0.0, PropFx.paint("8C98A8")], [0.34, 0.12, PropFx.paint("AEB9C6")], [0.42, 0.44, PropFx.paint("D8DFE8")], [0.40, 0.52, PropFx.paint(crack, 1.6)], [0.36, 0.56, PropFx.paint("E8EDF4")], [0.18, 0.90, PropFx.paint("F6F8FC")], [0.0, 1.0, PropFx.paint("F6F8FC")]]
		PropFx.lathe(st, rows, 6))


## A piece of the broken ring round the moon: a curved bar one unit long.
static func ring_piece() -> ArrayMesh:
	return PropFx.made("water:ring", func(st: SurfaceTool) -> void:
		var pts := []
		for i in 7:
			var a := lerpf(-0.55, 0.55, i / 6.0)
			pts.append(Vector3(sin(a) * 0.95, 0.5, cos(a) * 0.95 - 0.86))
		Finds.tube(st, pts, [0.03, 0.10, 0.12, 0.12, 0.12, 0.10, 0.02], func(v: float, _a := 0.0) -> Color: return Color(Color("9AA6B8").lerp(Color("FFFFFF"), 0.5 + 0.5 * sin(v * 9.0)), 0.12), 6))


# ------------------------------------------------------------- the wreck

## A ghost light: a bright drop with a tail and two dark eyes.
static func wisp() -> ArrayMesh:
	return PropFx.made("water:wisp", func(st: SurfaceTool) -> void:
		var pale := PropFx.paint("D8FFFC", 2.0)
		var mid := PropFx.paint("5CEAE4", 1.5)
		var deep := PropFx.paint("1E9CA8", 1.0)
		PropFx.lathe(st, [[0.0, 0.0, pale], [0.24, 0.08, pale], [0.33, 0.28, pale], [0.27, 0.50, mid], [0.12, 0.74, mid], [0.04, 0.95, deep], [0.0, 1.0, deep]], 10)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.12 * s, 0.32, 0.30), Vector3(0.08, 0.15, 0.05), PropFx.paint("06282C")))


## Ghost lights that drift up out of a ring and lean about.
static func wisps(root: Node3D, count: int, r: float, size: float, life: float, rise := 0.8, y := 0.3, delay := 0.0) -> void:
	PropFx.play(root, wisp(), count, life + delay, r + 2.0 + rise, func(i: int, t: float) -> Transform3D:
		var s := t - delay - 0.05 * i
		var k := PropFx.pop(s, life - 0.05 * i, 0.2, 0.3)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 3)) / count + 0.7 * s
		var at := Vector3(sin(a) * r, y + rise * s / life + 0.08 * sin(s * 5.0 + i), cos(a) * r)
		return Transform3D(Basis(Vector3.BACK, 0.25 * sin(s * 4.0 + i * 2.0)) * Basis.from_scale(Vector3.ONE * size * k * (0.8 + 0.4 * RiseFx.odd(i * 5))), at), {"rough": 0.6})


static func coin() -> ArrayMesh:
	return Deep.coin(Color("F0BC44"))


## Old coins thrown from `at`.
static func coins(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.2, life := 0.9, delay := 0.0) -> void:
	Deep.toss(root, coin(), count, at, out, up, size, life, delay, {"metal": 0.6, "rough": 0.3})


## A ship's plank standing up, with an iron band and barnacles. Ghostly ones
## have light in the cracks.
static func plank(ghost := false) -> ArrayMesh:
	return PropFx.made("water:plank" + str(ghost), func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("3E5A5C" if ghost else "7A5A38")
		var light := PropFx.paint("6E8C84" if ghost else "B8905C")
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0.18, 0.80), Vector2(0.09, 1.0), Vector2(0.02, 0.86), Vector2(-0.08, 0.95), Vector2(-0.17, 0.74)]), 0.09, light, Vector3.ZERO, wood)
		PropFx.box(st, Vector3(0, 0.30, 0), Vector3(0.38, 0.09, 0.13), PropFx.paint("3E4E50"))
		if ghost:
			PropFx.box(st, Vector3(0.05, 0.60, 0.045), Vector3(0.022, 0.34, 0.02), PropFx.paint("6CF4EC", 1.8))
		for p: Array in [[-0.08, 0.48, 0.06], [0.0, 0.42, 0.045], [0.09, 0.14, 0.055]]:
			PropFx.lathe(st, [[p[2], 0.0, PropFx.paint("C8D0BC")], [p[2] * 0.5, 0.0 + p[2], PropFx.paint("EEF0DE")], [0.0, p[2] * 0.8, PropFx.paint("28342F")]], 7, 0.0, TAU, Vector3(p[0], p[1], 0.05)))


## A sea chest, lid open, light and coins in it.
static func chest() -> ArrayMesh:
	return PropFx.made("water:chest", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("7A5A38")
		PropFx.box(st, Vector3(0, 0.24, 0), Vector3(1.0, 0.48, 0.62), wood)
		for x: float in [-0.34, 0.34]:
			PropFx.box(st, Vector3(x, 0.24, 0), Vector3(0.09, 0.50, 0.66), PropFx.paint("C89A44"))
		PropFx.box(st, Vector3(0, 0.49, 0), Vector3(0.9, 0.04, 0.52), PropFx.paint("9CFFF8", 1.6))
		PropFx.box(st, Vector3(0, 0.72, -0.36), Vector3(1.0, 0.44, 0.10), PropFx.paint("8E6A42"))
		PropFx.box(st, Vector3(0, 0.90, -0.30), Vector3(1.0, 0.10, 0.18), wood)
		PropFx.box(st, Vector3(0, 0.40, 0.33), Vector3(0.16, 0.18, 0.05), PropFx.paint("F0BC44", 0.2)))


# ------------------------------------------------------------- the king

## A reef shark, nose along +Z, one unit long around its own middle. `suit` 0 is
## plain, 1 wears bronze, 2 is old and pale.
static func shark(suit: int) -> ArrayMesh:
	return PropFx.made("water:shark%d" % suit, func(st: SurfaceTool) -> void:
		var back := PropFx.paint(["2F78AE", "2C4C74", "4E8488"][suit])
		var side := PropFx.paint(["78BCE0", "5A80A8", "9CC4BA"][suit])
		var belly := PropFx.paint(["F6FCFC", "DCE8EC", "F8EED4"][suit])
		var tip := PropFx.paint(["122230", "101826", "24464C"][suit])
		var rows := [[0.50, 0.0], [0.42, 0.075], [0.26, 0.125], [0.06, 0.145], [-0.14, 0.11], [-0.32, 0.05], [-0.42, 0.028]]
		const SIDES := 8
		for k in rows.size() - 1:
			for i in SIDES:
				var quad := []
				for c: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					var a: float = TAU * (c[0] + 0.5) / SIDES
					var row: Array = rows[c[1]]
					quad.append(Vector3(cos(a) * row[1] * 0.85, sin(a) * row[1], row[0]))
				var mid := sin(TAU * (i + 1.0) / SIDES)
				var col := back if mid > 0.5 else (side if mid > -0.3 else belly)
				if suit == 1 and k in [1, 3] and mid > -0.3:
					col = PropFx.paint("E0A048", 0.1)
				PropFx.face(st, quad, col)
		var fin := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
			for flip: bool in [false, true]:
				var root_ := [a, b, b.lerp(c, 0.6), a.lerp(d, 0.6)]
				var end := [a.lerp(d, 0.6), b.lerp(c, 0.6), c, d]
				if flip:
					root_.reverse()
					end.reverse()
				PropFx.face(st, root_, back)
				PropFx.face(st, end, tip)
		fin.call(Vector3(0, 0.12, 0.16), Vector3(0, 0.12, -0.06), Vector3(0, 0.33, -0.16), Vector3(0, 0.34, -0.11))
		fin.call(Vector3(0, 0.02, -0.38), Vector3(0, -0.02, -0.42), Vector3(0, 0.27, -0.64), Vector3(0, 0.29, -0.58))
		fin.call(Vector3(0, 0.02, -0.40), Vector3(0, -0.02, -0.38), Vector3(0, -0.17, -0.54), Vector3(0, -0.15, -0.59))
		for s: float in [-1.0, 1.0]:
			fin.call(Vector3(0.10 * s, -0.04, 0.20), Vector3(0.10 * s, -0.05, 0.05), Vector3(0.34 * s, -0.12, -0.10), Vector3(0.35 * s, -0.12, -0.03))
			PropFx.box(st, Vector3(0.080 * s, 0.045, 0.34), Vector3(0.03, 0.035, 0.035), PropFx.paint(["FFD85A", "FFB03A", "9CFFF4"][suit], 2.0)))


## Sharks swimming laps `r` out, nose first.
static func pack(root: Node3D, suit: int, count: int, r: float, y: float, size: float, life: float, laps := 0.7, enter := 0.15, delay := 0.0) -> void:
	PropFx.play(root, shark(suit), count, life + delay, r + size * 2.0, func(i: int, t: float) -> Transform3D:
		var s := t - delay
		var k := PropFx.pop(s, life, enter, 0.2)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + TAU * laps * s
		var at := Vector3(sin(a) * r, y + 0.12 * sin(s * 4.0 + i * 2.0) - 0.8 * (1.0 - minf(k, 1.0)), cos(a) * r)
		return Transform3D(Basis(Vector3.UP, a + signf(laps) * PI * 0.5 + 0.18 * sin(s * 12.0 + i)) * Basis(Vector3.BACK, -0.35 * signf(laps)) * Basis.from_scale(Vector3.ONE * size * k), at))


## A shark that leaps out of the deck along `way` and dives back in.
static func leap(root: Node3D, suit: int, at: Vector3, way: Vector3, far: float, high: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, shark(suit), 1, life + delay, far + high + size + at.length(), func(_i: int, t: float) -> Transform3D:
		var k := (t - delay) / life
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var here := at + way * far * k + Vector3.UP * (high * sin(PI * k) - size * 0.35)
		var going := (way * far + Vector3.UP * high * PI * cos(PI * k)).normalized()
		return Transform3D(Basis.looking_at(-going, Vector3.UP) * Basis.from_scale(Vector3.ONE * size * clampf(minf(k, 1.0 - k) / 0.1, 0.0, 1.0)), here))


## A war banner on its pole: violet cloth, gold border, a jaw on it.
static func banner() -> ArrayMesh:
	return PropFx.made("water:banner", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("F2C050", 0.15)
		PropFx.box(st, Vector3(0, 0.5, 0), Vector3(0.05, 1.0, 0.05), PropFx.paint("8A5A2C"))
		PropFx.box(st, Vector3(0, 0.96, 0.03), Vector3(0.62, 0.04, 0.04), gold)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.28, 0.28), Vector2(0.0, 0.42), Vector2(0.28, 0.28), Vector2(0.28, 0.94), Vector2(-0.28, 0.94)]), 0.02, gold, Vector3(0, 0, 0.035))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.24, 0.36), Vector2(0.0, 0.48), Vector2(0.24, 0.36), Vector2(0.24, 0.90), Vector2(-0.24, 0.90)]), 0.03, PropFx.paint("5A48C0", 0.1), Vector3(0, 0, 0.035))
		for up: float in [-1.0, 1.0]:
			for i in 5:
				var x := (i - 2) * 0.075
				var y := 0.68 + up * (0.13 - 0.9 * x * x)
				PropFx.sheet(st, PackedVector2Array([Vector2(x - 0.035, y), Vector2(x, y - up * 0.10), Vector2(x + 0.035, y)]) if up > 0.0 else PackedVector2Array([Vector2(x + 0.035, y), Vector2(x, y + 0.10), Vector2(x - 0.035, y)]), 0.045, PropFx.paint("FFF4D8", 0.1), Vector3(0, 0, 0.035)))


## A broken mast with a yard and a rag of sail, or (1) the ribs of a hull.
static func wreck(kind: int) -> ArrayMesh:
	return PropFx.made("water:wreck%d" % kind, func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("8A7048")
		var light := PropFx.paint("D0B47C")
		if kind == 0:
			Finds.tube(st, [Vector3.ZERO, Vector3(0.02, 0.5, 0), Vector3(0.07, 1.0, 0)], [0.07, 0.055, 0.02], func(_v: float, _a := 0.0) -> Color: return wood, 6)
			PropFx.box(st, Vector3(0.05, 0.80, 0.03), Vector3(0.72, 0.045, 0.045), light)
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.28, 0.34), Vector2(-0.14, 0.46), Vector2(0.02, 0.26), Vector2(0.18, 0.44), Vector2(0.34, 0.36), Vector2(0.36, 0.80), Vector2(-0.28, 0.80)]), 0.02, PropFx.paint("E8DDB8"), Vector3(0, 0, 0.05))
		else:
			for s: float in [-1.0, 1.0]:
				Finds.tube(st, [Vector3(0, 0, 0), Vector3(0.32 * s, 0.14, 0), Vector3(0.44 * s, 0.52, 0), Vector3(0.36 * s, 1.0 if s > 0.0 else 0.8, 0)], [0.07, 0.065, 0.05, 0.02], func(_v: float, _a := 0.0) -> Color: return light if s > 0.0 else wood, 6)
			PropFx.box(st, Vector3(0, 0.05, 0), Vector3(0.16, 0.14, 0.4), wood)
			PropFx.box(st, Vector3(0.40, 0.42, 0), Vector3(0.05, 0.12, 0.42), wood))


# ------------------------------------------------------------- the clipper

## A square sail full of wind on its yard, pushed toward +Z. `look` 0 is a
## patched canvas, 1 is gold, 2 is the sunrise.
static func sail(look: int) -> ArrayMesh:
	return PropFx.made("water:sail%d" % look, func(st: SurfaceTool) -> void:
		const N := 8
		var at := func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * lerpf(0.98, 0.78, v), 0.08 + 0.86 * v, 0.22 * sin(PI * v) * (1.0 - pow(absf(2.0 * u - 1.0), 2.2)))
		for y in N:
			for x in N:
				var u := (x + 0.5) / N
				var v := (y + 0.5) / N
				var col := PropFx.paint("F2E4C0", 0.1)
				if look == 0:
					col = PropFx.paint("5C9CC8", 0.1) if x in [1, 2] and y in [4, 5] else (PropFx.paint("E0A048", 0.1) if x in [5, 6] and y in [2, 3] else (PropFx.paint("E0CC9C", 0.05) if x % 3 == 2 else col))
				elif look == 1:
					col = Color(Color("C8861E").lerp(Color("FFE08A"), clampf(0.35 + 0.65 * sin(PI * v), 0.0, 1.0)), 0.35)
					if Vector2(u - 0.5, v - 0.5).length() < 0.17:
						col = PropFx.paint("FFF8DC", 1.0)
				else:
					var sky := [Color("FFF0B8"), Color("FFC060"), Color("F884A0"), Color("A860D0")]
					var f := v * 3.0
					col = Color((sky[int(f)] as Color).lerp(sky[mini(int(f) + 1, 3)], f - int(f)), 0.9 - 0.4 * v)
				var quad := [at.call(float(x) / N, float(y) / N), at.call(float(x + 1) / N, float(y) / N), at.call(float(x + 1) / N, float(y + 1) / N), at.call(float(x) / N, float(y + 1) / N)]
				PropFx.face(st, quad, col)
				quad.reverse()
				PropFx.face(st, quad, col.darkened(0.12))
		var spar := PropFx.paint("9A6A38" if look == 0 else "FFD060", 0.0 if look == 0 else 0.4)
		PropFx.box(st, Vector3(0, 0.94, 0), Vector3(0.90, 0.035, 0.035), spar)
		PropFx.box(st, Vector3(0, 0.08, 0), Vector3(1.08, 0.035, 0.035), spar))


## Sails `size` big that fill and are gone, at `places` ([Vector3, turn, delay]).
static func hoist(root: Node3D, look: int, places: Array, size: float, life: float) -> void:
	PropFx.play(root, sail(look), places.size(), life + 0.3, 3.0 + size * 2.0, func(i: int, t: float) -> Transform3D:
		var p: Array = places[i]
		var s: float = t - p[2]
		var k := PropFx.pop(s, life, 0.16, 0.22)
		if k <= 0.0:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, p[1] + 0.06 * sin(t * 6.0 + i)) * Basis.from_scale(Vector3(size, size * k, size * (0.4 + 0.8 * minf(s / 0.3, 1.0)))), p[0]))


## A long pennant streaming along -Z from a point, for whatever flies or runs.
static func pennant(col: String, end: String) -> ArrayMesh:
	return PropFx.made("water:pennant" + col + end, func(st: SurfaceTool) -> void:
		const N := 9
		for i in N:
			var quad := []
			for c: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var v: float = float(c[0]) / N
				quad.append(Vector3(0.10 * sin(v * 9.0) * v, c[1] * 0.11 * (1.0 - 0.8 * v) + 0.05 * sin(v * 7.0), -v))
			var col_ := Color(Color(col).lerp(Color(end), (i + 0.5) / N), 0.5)
			PropFx.face(st, quad, col_)
			quad.reverse()
			PropFx.face(st, quad, col_))
