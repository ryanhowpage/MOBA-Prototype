extends RefCounted
## Things the Winter Flagships throw about (Night Express Mail, Guardian Angel,
## Long Winter, Last Winter, Four Seasons): letters, paper cranes, feathers,
## comets, wings of ice, leaves and fruit, and the ways they move. Presentation
## only.


## Which form the skin is in: 0, 1 or 2.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


# ------------------------------------------------------------------ motions

## Props thrown from `at` that slow down in the air and flutter down. `way` is
## a common push in m/s.
static func toss(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life: float, delay := 0.0, way := Vector3.ZERO, glow := 0.8) -> void:
	PropFx.play(root, mesh, count, life + delay, out * life + way.length() + up + 2.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count
		var v := Vector3(cos(a) * out, up * (0.4 + 0.9 * RiseFx.odd(i * 7 + 1)), sin(a) * out) * (0.5 + 0.7 * RiseFx.odd(i * 5)) + way
		var p := at + v * (1.0 - exp(-2.6 * t)) / 2.6 - Vector3.UP * 0.5 * t * t
		p += Vector3(sin(t * 5.0 + i), 0, cos(t * 4.0 + i * 2)) * 0.07
		var turn := Basis(Vector3(RiseFx.odd(i) - 0.5, 0.8, 0.5).normalized(), i + t * (3.0 + 3.0 * RiseFx.odd(i * 9)))
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.75 + 0.5 * RiseFx.odd(i * 11)) * PropFx.pop(t, life, 0.08, 0.25)), p), {"glow": glow})


## Props circling at height `y`, their faces turned out, `laps` a second.
static func orbit(root: Node3D, mesh: Mesh, count: int, r: float, y: float, size: float, life: float, laps := 0.4, delay := 0.0, tilt := 0.0, glow := 0.8) -> void:
	PropFx.play(root, mesh, count, life + delay, r + absf(y) + size + 1.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (float(i) / count + laps * t)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tilt + 0.12 * sin(t * 3.0 + i)) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.16, 0.2)), Vector3(sin(a) * r, y + 0.07 * sin(t * 2.6 + i * 2.0), cos(a) * r)), {"glow": glow})


## Props winding up round someone from the deck to `high`.
static func wind(root: Node3D, mesh: Mesh, count: int, r: float, high: float, size: float, life: float, laps := 0.8, delay := 0.0, glow := 0.8) -> void:
	PropFx.play(root, mesh, count, life + delay, r + high + 1.0, func(i: int, t: float) -> Transform3D:
		var u := (t - delay) / life - 0.35 * i / count
		if u <= 0.0 or u >= 0.65:
			return PropFx.GONE
		u /= 0.65
		var a := TAU * (float(i) * 0.382 + laps * u)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.5 * sin(t * 6.0 + i)) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(u, 1.0, 0.15, 0.25)), Vector3(sin(a) * r * (1.0 - 0.3 * u), 0.15 + high * u, cos(a) * r * (1.0 - 0.3 * u))), {"glow": glow})


## Birds: they set out from round `at` along `way`, climb a little and spread.
static func flock(root: Node3D, mesh: Mesh, count: int, at: Vector3, way: Vector3, far: float, size: float, life: float, spread := 0.5, climb := 0.6, delay := 0.0) -> void:
	way.y = 0.0
	way = way.normalized() if way.length() > 0.01 else Vector3(0, 0, 1)
	var side := way.cross(Vector3.UP)
	PropFx.play(root, mesh, count, life + delay, far + climb + at.length() + 2.0, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.04 * i
		var last := life - 0.04 * i
		if t <= 0.0 or t >= last:
			return PropFx.GONE
		var u := t / last
		var lane := float(i) - (count - 1) * 0.5
		var p := at + way * (far * u * (0.85 + 0.15 * RiseFx.odd(i)) - 0.28 * absf(lane)) + side * lane * spread * (0.5 + 0.7 * u) + Vector3.UP * (climb * u * u + 0.05 * sin(t * 9.0 + i))
		return Transform3D(Basis.looking_at(-(way + side * lane * spread * 0.12 + Vector3.UP * climb * u * 0.3), Vector3.UP) * beat(size * PropFx.pop(t, last, 0.12, 0.2), t * 16.0 + i * 1.3), p), {"glow": 0.7})


## Birds that circle someone, nose first.
static func circle(root: Node3D, mesh: Mesh, count: int, r: float, y: float, size: float, life: float, laps := 0.5, climb := 0.0, delay := 0.0) -> void:
	PropFx.play(root, mesh, count, life + delay, r + y + climb + 1.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (float(i) / count + laps * t)
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.BACK, -0.3) * beat(size * PropFx.pop(t, life, 0.15, 0.2), t * 15.0 + i * 1.7), Vector3(sin(a) * r, y + climb * t / life + 0.06 * sin(t * 4.0 + i), cos(a) * r)), {"glow": 0.7})


## Wings beating: the bird's height goes up and down with them.
static func beat(size: float, phase: float) -> Basis:
	return Basis.from_scale(Vector3(size * (0.92 + 0.12 * cos(phase)), size * (0.55 + 0.55 * sin(phase)), size))


## One prop drawn by move(t) for `life` seconds.
static func one(root: Node3D, mesh: Mesh, life: float, reach: float, move: Callable, glow := 0.8) -> void:
	PropFx.play(root, mesh, 1, life, reach, func(_i: int, t: float) -> Transform3D: return move.call(t), {"glow": glow})


## Hoops of light: each row is [height, radius, width, delay].
static func hoops(root: Node3D, colors: Array, rows: Array, life: float, look := {}) -> void:
	StrandFx.up(root, StrandFx.hoop(), colors, rows.map(func(h: Array) -> Array:
		return [Transform3D(Basis.from_scale(Vector3(h[1], 1, h[1])), Vector3(0, h[0], 0)), h[3], h[2]]), life, {"swell": Vector2(0.3, 1.0), "taper": 0.0}.merged(look, true))


## Fine sparks of light that go up and out once.
static func sparks(root: Node3D, col: Color, at: Vector3, count: int, speed := 2.4, size := 0.09, tex := "dot", life := 0.7) -> void:
	AbilityFx.particles(root, {"tex": tex, "col": Color(col.r * 1.4, col.g * 1.4, col.b * 1.4), "pos": at, "sphere": 0.18, "amount": count, "life": life, "speed": speed, "dir": Vector3.UP, "spread": 85.0,
		"damping": 1.6, "gravity": Vector3(0, -1.0, 0), "size": size, "once": true})


# --------------------------------------------------------------------- mail

const PAPER := "F0D096"


## A sealed letter 1 m wide, facing +Z. `lit` ones are made of light (Comet Mail).
static func letter(lit := false) -> ArrayMesh:
	return PropFx.made("winter_letter%d" % int(lit), func(st: SurfaceTool) -> void:
		var paper := PropFx.paint("BBA4FF" if lit else PAPER, 0.7 if lit else 0.25)
		var fold := PropFx.paint("FFFFFF" if lit else "A87838", 1.0 if lit else 0.1)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.34), Vector2(0.5, -0.34), Vector2(0.5, 0.34), Vector2(-0.5, 0.34)]), 0.05, paper, Vector3.ZERO, fold)
		for z: float in [0.03, -0.03]:
			for s: float in [1.0, -1.0]:
				PropFx.sheet(st, PackedVector2Array([Vector2(0.5 * s, 0.34), Vector2(0.5 * s, 0.27), Vector2(0, -0.06), Vector2(0, 0.02)]), 0.012, fold, Vector3(0, 0, z))
			PropFx.sheet(st, PropFx.round_(0.115, 9), 0.05, PropFx.paint("FFB43C", 0.8), Vector3(0, -0.02, z)))


## A folded paper crane, 1 m from beak to tail, flying along +Z with raised wings.
static func crane(lit := false) -> ArrayMesh:
	return PropFx.made("winter_crane%d" % int(lit), func(st: SurfaceTool) -> void:
		var a := PropFx.paint("D8CCFF" if lit else "FFF6E4", 0.8 if lit else 0.3)
		var b := PropFx.paint("A48CF0" if lit else "E8C993", 0.7 if lit else 0.15)
		for s: float in [1.0, -1.0]:
			PropFx.face(st, [Vector3(0, 0, 0.2), Vector3(0.62 * s, 0.42, 0.02), Vector3(0, 0.02, -0.2)], a)
			PropFx.face(st, [Vector3(0, 0.1, 0.16), Vector3(0.1 * s, -0.1, 0), Vector3(0, 0.08, -0.16)], b)
			PropFx.face(st, [Vector3(0.03 * s, -0.04, 0.1), Vector3(0, -0.08, 0.04), Vector3(0, 0.3, 0.42)], a)
			PropFx.face(st, [Vector3(0.03 * s, -0.04, -0.1), Vector3(0, -0.08, -0.04), Vector3(0, 0.26, -0.46)], b)
		PropFx.face(st, [Vector3(0, 0.3, 0.42), Vector3(0, 0.22, 0.37), Vector3(0, 0.2, 0.56)], a))


## A rubber stamp: a turned handle over a round foot, 1 m tall, standing on y 0.
static func stamp() -> ArrayMesh:
	return PropFx.made("winter_stamp", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("A8652E", 0.1)
		var brass := PropFx.paint("F0C060", 0.35)
		PropFx.lathe(st, [[0.0, 0.0, brass], [0.42, 0.0, brass], [0.42, 0.14, wood], [0.36, 0.2, wood], [0.12, 0.3, wood], [0.10, 0.6, wood], [0.21, 0.74, wood], [0.2, 0.92, wood], [0.0, 1.0, wood]], 14))


## A round postmark lying on the deck, drawn in light: two rings and the wavy
## lines of the canceling stamp.
static func postmark(root: Node3D, colors: Array, r: float, life: float, delay := 0.0, y := 0.09) -> void:
	hoops(root, colors, [[y, r, r * 0.10, delay], [y, r * 0.66, r * 0.06, delay]], life, {"swell": Vector2(1.15, 1.0)})
	var lines := []
	for i in 3:
		var pts := []
		for k in 4:
			pts.append(Vector3((-0.55 + 0.37 * k) * r, y, (-0.26 + 0.26 * i + (0.07 if k % 2 == 0 else -0.07)) * r))
		for k in 3:
			lines.append(PilotFx.span(pts[k], pts[k + 1], delay, r * 0.07))
	StrandFx.up(root, StrandFx.line(), colors, lines, life, {"taper": 0.0, "wriggle": 0.0})


# ----------------------------------------------------------------- feathers

## A feather 1 m long standing on its quill, facing +Z. `look` is 0 paper, 1
## porcelain, 2 light.
static func feather(look := 0) -> ArrayMesh:
	return PropFx.made("winter_feather%d" % look, func(st: SurfaceTool) -> void:
		var body: Color = [PropFx.paint("F6E6C4", 0.25), PropFx.paint("F2F0FA", 0.3), PropFx.paint("FFEDB8", 0.55)][look]
		var edge: Color = [PropFx.paint("C08A40", 0.15), PropFx.paint("8E78DC", 0.35), PropFx.paint("E09A30", 0.6)][look]
		var rows := [[0.0, 0.015], [0.16, 0.03], [0.3, 0.12], [0.55, 0.155], [0.8, 0.12], [0.94, 0.05]]
		var line := PackedVector2Array()
		for r: Array in rows:
			line.append(Vector2(r[1], r[0]))
		line.append(Vector2(0.02, 1.0))
		for k in range(rows.size() - 1, -1, -1):
			line.append(Vector2(-rows[k][1], rows[k][0]))
		PropFx.sheet(st, line, 0.03, body, Vector3.ZERO, edge)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.012, 0.0), Vector2(0.012, 0.0), Vector2(0.004, 0.92), Vector2(-0.004, 0.92)]), 0.05, edge))


## Wings of feathers behind someone: `pairs` of them, opening as they come and
## closing as they go. `size` is a wing's length, `at` where they grow from.
static func wings(root: Node3D, look: int, pairs: int, size: float, life: float, at: Vector3, delay := 0.0, shut := 0.25) -> void:
	var per := 7
	var spans := [[-12.0, 58.0], [48.0, 88.0], [-58.0, -22.0]]
	PropFx.play(root, feather(look), per * 2 * pairs, life + delay, size * 1.6 + at.length(), func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var s := 1.0 if i % 2 == 0 else -1.0
		var k := (i / 2) % per
		var pair := i / (per * 2)
		var open := smoothstep(0.0, 0.3, t) * (1.0 - shut * smoothstep(life - 0.35, life, t))
		var span: Array = spans[pair]
		var deg: float = lerpf(-60.0, lerpf(span[0], span[1], float(k) / (per - 1)), open) + 3.0 * sin(t * 5.0 + k * 0.4)
		var way := Vector3(cos(deg_to_rad(deg)) * s, sin(deg_to_rad(deg)), -0.18)
		var long: float = size * (1.0 - 0.055 * absf(k - 4.0)) * [1.0, 0.82, 0.72][pair] * PropFx.pop(t, life, 0.2, 0.25)
		var turn := Basis(Vector3.BACK, deg_to_rad(deg - 90.0) if s > 0 else deg_to_rad(90.0 - deg)) * Basis.from_scale(Vector3.ONE * long)
		return Transform3D(turn, at + way * size * 0.14 + Vector3(0, 0, -0.012 * k)), {"glow": 0.9})


# ------------------------------------------------------------- ice and snow

## A long icicle hanging from its root at y 0, 1 m long.
static func icicle() -> ArrayMesh:
	return PropFx.made("winter_icicle", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.0, -1.0, PropFx.paint("5AB0F0", 0.6)], [0.05, -0.6, PropFx.paint("9AD8FF", 0.45)], [0.09, -0.25, PropFx.paint("D8F2FF", 0.4)], [0.13, 0.0, PropFx.paint("FFFFFF", 0.4)], [0.0, 0.04, PropFx.paint("FFFFFF", 0.4)]], 6))


## A frozen comet: a lump of blue ice with a bright tail along -Z, 1 m long.
static func comet() -> ArrayMesh:
	return PropFx.made("winter_comet", func(st: SurfaceTool) -> void:
		var ring := func(z: float, r: float, turn: float) -> Array:
			return range(6).map(func(i: int) -> Vector3: return Vector3(cos(TAU * i / 6.0 + turn) * r, sin(TAU * i / 6.0 + turn) * r, z))
		var rows := [[0.2, 0.0, "FFFFFF", 0.6], [0.15, 0.12, "E6F6FF", 0.5], [0.02, 0.17, "8CC8FF", 0.4], [-0.12, 0.12, "C8ECFF", 0.9], [-0.4, 0.06, "A8E0FF", 1.0], [-0.8, 0.0, "FFFFFF", 1.0]]
		for k in rows.size() - 1:
			var a: Array = ring.call(rows[k][0], rows[k][1], 0.3 * k)
			var b: Array = ring.call(rows[k + 1][0], rows[k + 1][1], 0.3 * (k + 1))
			for i in 6:
				PropFx.face(st, [a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]], PropFx.paint(rows[k + 1][2], rows[k + 1][3])))


## The print of a snowshoe pressed into the snow, 1 m long, lying flat.
static func shoeprint() -> ArrayMesh:
	return PropFx.made("winter_shoeprint", func(st: SurfaceTool) -> void:
		var snow := PropFx.paint("E6F3FF", 0.35)
		var line := func(s: float) -> PackedVector2Array:
			var out := PackedVector2Array()
			for i in 14:
				var a := TAU * i / 14.0
				out.append(Vector2(sin(a) * 0.2 * (0.75 + 0.3 * cos(a)), cos(a) * 0.46) * s)
			return out
		var rim: PackedVector2Array = line.call(1.0)
		var inn: PackedVector2Array = line.call(0.8)
		for i in 14:
			var j := (i + 1) % 14
			PropFx.face(st, [Vector3(rim[i].x, 0.02, rim[i].y), Vector3(rim[j].x, 0.02, rim[j].y), Vector3(inn[j].x, 0.05, inn[j].y), Vector3(inn[i].x, 0.05, inn[i].y)], snow)
		for z: float in [-0.2, 0.0, 0.2]:
			PropFx.box(st, Vector3(0, 0.03, z), Vector3(0.3, 0.03, 0.035), snow))


## Prints walking away round a point: `spots` are [place, turn, delay].
static func prints(root: Node3D, spots: Array, size: float, life: float) -> void:
	PropFx.play(root, shoeprint(), spots.size(), life, 8.0, func(i: int, t: float) -> Transform3D:
		t -= float(spots[i][2])
		if t <= 0.0:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, spots[i][1]) * Basis.from_scale(Vector3(1, maxf(0.05, PropFx.pop(t, life - float(spots[i][2]), 0.05, 0.3)), 1) * size), spots[i][0]), {"glow": 0.5})


## A dragon's wing of ice, 1 m along +X from its root, standing in X and Y.
static func ice_wing() -> ArrayMesh:
	return PropFx.made("winter_ice_wing", func(st: SurfaceTool) -> void:
		var bone := PropFx.paint("F0FAFF", 0.8)
		var skin := PropFx.paint("5CAEF2", 0.45)
		var pale := PropFx.paint("A8DCFF", 0.6)
		var wrist := Vector2(0.36, 0.5)
		var tips := [Vector2(1.0, 0.72), Vector2(0.98, 0.16), Vector2(0.72, -0.2), Vector2(0.4, -0.34)]
		var root := Vector2(0, 0)
		for i in tips.size():
			var a: Vector2 = tips[i]
			var b: Vector2 = tips[i + 1] if i < 3 else Vector2(0.02, -0.26)
			var dip := (a + b) * 0.5 + (wrist - (a + b) * 0.5) * 0.24
			PropFx.sheet(st, PackedVector2Array([wrist, a, dip, b] if i < 3 else [wrist, a, dip, b, root]), 0.012, skin if i % 2 == 0 else pale, Vector3.ZERO, bone)
		for seg: Array in [[root, wrist, 0.05]] + tips.map(func(p: Vector2) -> Array: return [wrist, p, 0.028]):
			var side: Vector2 = ((seg[1] - seg[0]) as Vector2).normalized().orthogonal() * float(seg[2]) * 0.5
			PropFx.sheet(st, PackedVector2Array([seg[0] - side, seg[1] - side * 0.2, seg[1] + side * 0.2, seg[0] + side]), 0.045, bone)
		PropFx.sheet(st, PackedVector2Array([wrist + Vector2(-0.03, 0), wrist + Vector2(0.03, 0), wrist + Vector2(-0.05, 0.16)]), 0.04, bone))


## Two wings of ice that spring up on both sides, sweep forward and melt.
## `fold` 1 closes them round whoever stands there, 0 leaves them spread.
static func dragon_wings(root: Node3D, size: float, life: float, y: float, fold := 0.0, back := 0.25, delay := 0.0) -> void:
	PropFx.play(root, ice_wing(), 2, life + delay, size * 2.0 + y, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var s := 1.0 if i == 0 else -1.0
		var turn := lerpf(0.5, -0.25 - 1.0 * fold, smoothstep(0.0, 0.32, t)) + 0.05 * sin(t * 4.0)
		var lift := lerpf(-0.9, 0.0, smoothstep(0.0, 0.25, t))
		var on := PropFx.pop(t, life, 0.18, 0.25) * size
		return Transform3D(Basis(Vector3.UP, turn * s) * Basis(Vector3.BACK, lift * s) * Basis.from_scale(Vector3(on * s, on, on)), Vector3(0.18 * s * size, y, -back)), {"glow": 0.7, "rough": 0.2})


## A dragon scale of blue ice 1 m tall, point up, facing +Z.
static func ice_scale() -> ArrayMesh:
	return PropFx.made("winter_ice_scale", func(st: SurfaceTool) -> void:
		var ridge := [Vector3(0, -0.4, 0.1), Vector3(0, 0.05, 0.17), Vector3(0, 0.5, 0.0)]
		for s: float in [1.0, -1.0]:
			var rim := [Vector3(0.2 * s, -0.42, 0), Vector3(0.4 * s, -0.05, 0), Vector3(0.28 * s, 0.26, 0), Vector3(0, 0.5, 0)]
			PropFx.face(st, [ridge[0], rim[0], rim[1], ridge[1]], PropFx.paint("3C8CE0" if s > 0 else "5AAEF4", 0.4))
			PropFx.face(st, [ridge[1], rim[1], rim[2], ridge[2]], PropFx.paint("9AD6FF" if s > 0 else "C8ECFF", 0.5))
			PropFx.face(st, [Vector3(0, -0.05, -0.04), rim[0], rim[1], rim[2], rim[3]], PropFx.paint("3272C4", 0.3)))


## Scales standing in a ring round someone, lapped over each other.
static func scale_ring(root: Node3D, count: int, r: float, y: float, size: float, life: float, laps := 0.0, delay := 0.0, lean := 0.12) -> void:
	PropFx.play(root, ice_scale(), count, life + delay, r + y + size, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.012 * i
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (float(i) / count + laps * t)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -lean) * Basis.from_scale(Vector3(1.15, 1, 1) * size * PropFx.pop(t, life - 0.012 * i, 0.14, 0.22)), Vector3(sin(a) * r, y, cos(a) * r)), {"glow": 0.8, "rough": 0.18})


# ------------------------------------------------------------------ seasons

## A maple leaf, 1 m tall, facing +Z. `kind` picks one of three turned colors.
static func maple(kind := 0) -> ArrayMesh:
	return PropFx.made("winter_maple%d" % kind, func(st: SurfaceTool) -> void:
		var col: String = ["E8871A", "FFC23C", "C8741A"][kind]
		var line := PackedVector2Array()
		var half := [[-90, 0.12], [-62, 0.36], [-40, 0.62], [-22, 0.4], [-8, 0.52], [10, 0.95], [26, 0.46], [44, 0.58], [58, 0.86], [70, 0.44], [90, 1.05]]
		for p: Array in half:
			line.append(Vector2(cos(deg_to_rad(p[0])), sin(deg_to_rad(p[0]))) * float(p[1]) * 0.55)
		for k in range(half.size() - 2, 0, -1):
			line.append(Vector2(-line[k].x, line[k].y))
		PropFx.sheet(st, line, 0.03, PropFx.paint(col, 0.4), Vector3.ZERO, PropFx.paint("FFE08A", 0.5))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.015, -0.4), Vector2(0.015, -0.4), Vector2(0.005, 0.45), Vector2(-0.005, 0.45)]), 0.05, PropFx.paint("8A4E14", 0.1)))


## A ripe fruit about 1 m across with a leaf on top: 0 orange, 1 plum, 2 lemon.
static func fruit(kind := 0) -> ArrayMesh:
	return PropFx.made("winter_fruit%d" % kind, func(st: SurfaceTool) -> void:
		var low: Color = PropFx.paint(["F28A1A", "6E3AA8", "E8C01C"][kind], 0.2)
		var high: Color = PropFx.paint(["FFC056", "B07AE0", "FFF07A"][kind], 0.3)
		var tall: float = [1.0, 1.0, 1.25][kind]
		var rows := []
		for k in 8:
			var a := PI * (k / 7.0 - 0.5)
			rows.append([0.42 * cos(a), 0.42 * sin(a) * tall, low if k < 4 else high])
		PropFx.lathe(st, rows, 12)
		var leaf := PropFx.paint("9AC83C", 0.3)
		PropFx.face(st, [Vector3(0, 0.42 * tall, 0), Vector3(0.2, 0.52 * tall, 0.1), Vector3(0.46, 0.5 * tall, 0), Vector3(0.2, 0.52 * tall, -0.1)], leaf)
		PropFx.box(st, Vector3(0, 0.46 * tall, 0), Vector3(0.05, 0.14, 0.05), PropFx.paint("7A5A26", 0.1)))
