extends RefCounted
## Painted pieces and moves shared by the sea skins Sunken Temple, Captain's
## Table, Whale Fall, Angler's Light and Kraken Hook: stones, bones, coral,
## fish and tentacles in their own colors, and the ways they come and go.
## Presentation only. Everything is drawn by PropFx, one draw per set.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")


# ------------------------------------------------------------------ moves

## Pieces that come up through the deck, stand and go down again. `mesh` stands
## on y = 0 and is one unit tall; a piece is [Transform3D, delay in seconds].
static func stand(root: Node3D, mesh: Mesh, pieces: Array, life: float, rise := 0.16, sink := 0.22, look := {}) -> PropFx.Props:
	var over := life
	for p: Array in pieces:
		over = maxf(over, life + p[1])
	return PropFx.play(root, mesh, pieces.size(), over, _far(pieces), func(i: int, t: float) -> Transform3D:
		var at: Transform3D = pieces[i][0]
		var s: float = t - pieces[i][1]
		if s <= 0.0 or s >= life:
			return PropFx.GONE
		var k := clampf(s / rise, 0.0, 1.0)
		var up := (1.0 + 0.9 * (1.0 - k) * k) * k
		var down := clampf((life - s) / sink, 0.0, 1.0)
		at.origin -= at.basis.y * 1.05 * (1.0 - minf(up, down) if down < 1.0 else 1.0 - up)
		return at, look)


static func _far(pieces: Array) -> float:
	var far := 1.0
	for p: Array in pieces:
		var at: Transform3D = p[0]
		far = maxf(far, at.origin.length() + at.basis.get_scale().length())
	return far


## Pieces dragged in from a circle `r` wide to `y` over the middle.
static func gather(root: Node3D, mesh: Mesh, count: int, r: float, size: float, life: float, y: float, delay := 0.0, whirl := 1.8, look := {}) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life + delay, r + y + 1.0, func(i: int, t: float) -> Transform3D:
		var k := (t - delay) / life
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var far := r * (0.72 + 0.28 * RiseFx.odd(i * 3 + count)) * (1.0 - k * k)
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 7)) / count + whirl * k * k
		var p := Vector3(sin(a) * far, lerpf(0.12, y, k) + 0.45 * sin(PI * k), cos(a) * far)
		var spin := Basis(Vector3(0.4, 1.0, 0.3 - 0.6 * RiseFx.odd(i)).normalized(), a * 2.0 + k * 5.0)
		var s := size * (0.75 + 0.5 * RiseFx.odd(i * 5)) * clampf(k / 0.18, 0.0, 1.0) * clampf((1.0 - k) / 0.25, 0.3, 1.0)
		return Transform3D(spin * Basis.from_scale(Vector3.ONE * s), p), look)


## Pieces that circle at `r` and `y`, facing out. `opts`: laps (a second), from
## (how many times farther out they start), enter, leave, bob, lean, spread,
## turn, delay, and nose (true turns them the way they go).
static func circle(root: Node3D, mesh: Mesh, count: int, r: float, y: float, size: Vector3, life: float, opts := {}, look := {}) -> PropFx.Props:
	var laps: float = opts.get("laps", 0.12)
	var from: float = opts.get("from", 1.0)
	var enter: float = opts.get("enter", 0.2)
	var leave: float = opts.get("leave", 0.2)
	var bob: float = opts.get("bob", 0.03)
	var lean: float = opts.get("lean", 0.0)
	var spread: float = opts.get("spread", 0.0)
	var turn: float = opts.get("turn", 0.0)
	var delay: float = opts.get("delay", 0.0)
	var nose: bool = opts.get("nose", false)
	return PropFx.play(root, mesh, count, life, r * maxf(from, 1.0) + y + size.length(), func(i: int, t: float) -> Transform3D:
		var s := t - delay - 0.02 * i
		if s <= 0.0 or t >= life:
			return PropFx.GONE
		var k := clampf(s / enter, 0.0, 1.0)
		k = 1.0 - (1.0 - k) * (1.0 - k)
		var a := turn + TAU * (i + 0.25 * RiseFx.odd(i * 3)) / count + TAU * laps * t
		var far := r * lerpf(from, 1.0, k)
		var p := Vector3(sin(a) * far, y + spread * (RiseFx.odd(i * 11) - 0.5) + bob * sin(t * 3.0 + i * 2.0), cos(a) * far)
		var face := Basis(Vector3.UP, a + (signf(laps) * PI * 0.5 if nose else 0.0))
		if nose:
			face = face * Basis(Vector3.UP, 0.16 * sin(t * 11.0 + i * 2.1))
		face = face * Basis(Vector3.RIGHT, lean)
		return Transform3D(face * Basis.from_scale(size * (0.85 + 0.3 * RiseFx.odd(i * 5)) * minf(k * 1.6, 1.0) * clampf((life - t) / leave, 0.0, 1.0)), p), look)


## Pieces thrown from `at` that tumble down to the deck.
static func toss(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8, delay := 0.0, look := {}) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life + delay, 2.0 + (out + up) * life + at.length(), func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life) if t > delay else PropFx.GONE, look)


## Pieces that shoot straight out from the middle and dart away, nose first:
## startled fish.
static func scatter(root: Node3D, mesh: Mesh, count: int, at: Vector3, far: float, size: float, life := 0.7, delay := 0.0, look := {}) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life + delay, far + at.length() + 1.0, func(i: int, t: float) -> Transform3D:
		var k := (t - delay) / life
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count
		var out := 1.0 - (1.0 - k) * (1.0 - k)
		var way := Vector3(sin(a), 0.35 * (RiseFx.odd(i * 7) - 0.3), cos(a)).normalized()
		var face := Basis.looking_at(-way, Vector3.UP) * Basis(Vector3.UP, 0.35 * sin(t * 26.0 + i))
		return Transform3D(face * Basis.from_scale(Vector3.ONE * size * (0.75 + 0.5 * RiseFx.odd(i * 5)) * clampf(k / 0.12, 0.0, 1.0) * clampf((1.0 - k) / 0.3, 0.0, 1.0)), at + way * (0.15 + out * far)), look)


## A ring of `count` standing pieces `r` wide facing the middle. Those nearest
## the camera (+Z) are shorter, so they don't hide who is inside.
static func ring(count: int, r: float, size: Vector3, lean := 0.0, delay := 0.0, turn := 0.0, low := 0.45) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.15 * RiseFx.odd(i * 3)) / count + turn
		var near := maxf(cos(a), 0.0)
		var big := size * (0.88 + 0.24 * RiseFx.odd(i * 5 + count))
		big.y *= 1.0 - low * near
		out.append([Transform3D(Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(big), Vector3(sin(a) * r, 0, cos(a) * r)), delay + 0.05 * RiseFx.odd(i * 7)])
	return out


# ----------------------------------------------------------------- meshes

## `mesh` (whose COLOR.r runs from `low` to `high`) as a painted one. The high
## end glows by `lit`.
static func painted(key: String, mesh: ArrayMesh, low: Color, high: Color, lit := 0.0) -> ArrayMesh:
	var name := "deep:" + key + low.to_html() + high.to_html() + str(lit)
	if not PropFx._meshes.has(name):
		var a := mesh.surface_get_arrays(0)
		var cols := PackedColorArray()
		for c: Color in a[Mesh.ARRAY_COLOR]:
			cols.append(Color(low.lerp(high, clampf(c.r, 0.0, 1.0)), lit * clampf(c.r, 0.0, 1.0)))
		a[Mesh.ARRAY_COLOR] = cols
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		PropFx._meshes[name] = m
	return PropFx._meshes[name]


## A tentacle: dark at the foot, `tip` at its end, its suckers in `cup`.
static func arm(foot: Color, tip: Color, cup: Color) -> ArrayMesh:
	var name := "deep:arm" + foot.to_html() + tip.to_html() + cup.to_html()
	if not PropFx._meshes.has(name):
		var a := Sea.arm().surface_get_arrays(0)
		var cols := PackedColorArray()
		for c: Color in a[Mesh.ARRAY_COLOR]:
			cols.append(Color(cup, 0.1) if c.r > 0.6 else Color(foot.lerp(tip, smoothstep(0.02, 0.2, c.r)), 0.0))
		a[Mesh.ARRAY_COLOR] = cols
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		PropFx._meshes[name] = m
	return PropFx._meshes[name]


static func fish(body: Color, light: Color) -> ArrayMesh:
	return painted("fish", Sea.fish(), body, light, 0.8)


## A rib one unit tall that bows out and curls in over the middle (+Z).
static func rib(bone: Color, tip: Color, lit := 0.0) -> ArrayMesh:
	return painted("rib", RiseFx._made("deep:rib", func(st: SurfaceTool) -> void:
		GrowFx._tube(st, func(v: float) -> Vector3:
				return Vector3(0, sin(v * 2.0) / sin(1.571), -0.24 * sin(v * PI) + 0.62 * v * v), func(v: float) -> float:
				return 0.062 * (1.0 - 0.72 * v) + 0.012, 14, func(v: float) -> float: return v * v)), bone, tip, lit)


## A branch of coral one unit tall, its tips lit.
static func coral(body: Color, tip: Color, lit := 0.7) -> ArrayMesh:
	return painted("coral", RiseFx._made("deep:coral", func(st: SurfaceTool) -> void:
		var limbs := [[Vector3.ZERO, Vector3(0.02, 1.0, 0), 0.085], [Vector3(0, 0.22, 0), Vector3(0.36, 0.72, 0.06), 0.06], [Vector3(0.01, 0.40, 0), Vector3(-0.34, 0.86, -0.05), 0.06],
			[Vector3(0, 0.30, 0), Vector3(0.04, 0.66, 0.30), 0.05], [Vector3(0.22, 0.52, 0.03), Vector3(0.22, 0.90, 0.10), 0.04], [Vector3(-0.2, 0.68, -0.03), Vector3(-0.44, 0.62, 0.06), 0.035]]
		for l: Array in limbs:
			var a: Vector3 = l[0]
			var b: Vector3 = l[1]
			GrowFx._tube(st, func(v: float) -> Vector3: return a.lerp(b, v) + Vector3.UP * 0.10 * sin(v * PI), func(v: float) -> float:
				return float(l[2]) * (1.0 - 0.35 * v), 5, func(v: float) -> float: return clampf(lerpf(a.y, b.y, v) * 1.1 - 0.15, 0.0, 1.0))), body, tip, lit)


## A brass coin about 1 across.
static func coin(brass: Color) -> ArrayMesh:
	return PropFx.made("deep:coin" + brass.to_html(), func(st: SurfaceTool) -> void:
		var dark := Color(brass.darkened(0.3), 0.1)
		var lit := Color(brass, 0.25)
		PropFx.lathe(st, [[0.0, 0.07, dark], [0.36, 0.07, lit], [0.38, 0.1, lit], [0.5, 0.1, lit], [0.5, -0.1, lit], [0.38, -0.1, dark], [0.36, -0.07, dark], [0.0, -0.07, dark]], 16))
