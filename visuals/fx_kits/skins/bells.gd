extends RefCounted
## Shared pieces for Knell's skins: sheep and field flowers, bell flowers and
## their leaves, paper lanterns and the water they float on. Painted pieces are
## PropFx meshes; the ones that are meant as light glow in their own paint.

## Turns something that faces +Z up toward the game camera.
const UP := Basis(Vector3.RIGHT, -0.75)


## `count` of `mesh` thrown from `at`, tumbling (see PropFx.thrown).
static func throw(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life := 0.9, delay := 0.0) -> void:
	PropFx.play(root, mesh, count, life + delay, out * life + up + 1.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life) if t > delay else PropFx.GONE)


## `count` of `mesh` standing in a ring `r` wide, popping up one after another.
static func ring(root: Node3D, mesh: Mesh, count: int, r: float, y: float, size: float, life: float, gap := 0.02, turn := 0.0, delay := 0.0) -> PropFx.Props:
	return PropFx.play(root, mesh, count, delay + life + gap * count, r + y + size, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - delay - gap * i, life, 0.16, 0.2)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + turn * t
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * size * k), Vector3(sin(a) * r, y, cos(a) * r)))


# ---------------------------------------------------------------- the meadow

## Something that stands until its light is put out. `power` (0 to 1) is how
## well it still burns.
class Kept extends Node3D:
	var power := 1.0


## `count` of `mesh` that stand under a new node for as long as it lasts.
## move(i, t, power) gives each its place.
static func keep(root: Node3D, mesh: Mesh, count: int, reach: float, move: Callable) -> Kept:
	var out := Kept.new()
	root.add_child(out)
	PropFx.play(out, mesh, count, 3600.0, reach, func(i: int, t: float) -> Transform3D: return move.call(i, t, out.power))
	return out


## `count` of `mesh` that ride on the front of Toll as it spreads, `size` tall
## and `y` up, swinging as they go.
static func riding(z: KnellKit.Ring, mesh: Mesh, count: int, size: float, y: float, sway := 0.2, bob := 0.06) -> void:
	PropFx.play(z, mesh, count, z.total + 0.3, z.radius + 2.0, func(i: int, t: float) -> Transform3D:
		if not is_instance_valid(z):
			return PropFx.GONE
		var k := PropFx.pop(t, z.total + 0.1, 0.25, 0.3)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + 0.25
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, sway * sin(t * 11.0 + i)) * Basis.from_scale(Vector3.ONE * size * k), Vector3(sin(a), 0, cos(a)) * z.front() + Vector3.UP * (y + bob * sin(t * 7.0 + i * 1.7))))


static func _ball(st: SurfaceTool, at: Vector3, r: Vector3, col: Color, sides := 8, rows := 4) -> void:
	for j in rows:
		var a0 := PI * j / rows
		var a1 := PI * (j + 1) / rows
		for i in sides:
			var b0 := TAU * i / sides
			var b1 := TAU * (i + 1) / sides
			PropFx.face(st, [[a0, b0], [a1, b0], [a1, b1], [a0, b1]].map(func(q: Array) -> Vector3:
				return at + Vector3(sin(q[0]) * sin(q[1]), cos(q[0]), sin(q[0]) * cos(q[1])) * r), col)


## A sheep of light, 1 m long, looking along +Z, feet at the origin.
static func sheep() -> ArrayMesh:
	return PropFx.made("bells_sheep", func(st: SurfaceTool) -> void:
		var wool := PropFx.paint("FFF6E0", 0.45)
		var shade := PropFx.paint("F0DEB8", 0.3)
		var face := PropFx.paint("7A5C44", 0.15)
		_ball(st, Vector3(0, 0.44, -0.04), Vector3(0.25, 0.23, 0.34), wool)
		for i in 7:
			var a := TAU * i / 7.0
			_ball(st, Vector3(sin(a) * 0.17, 0.50 + 0.10 * cos(a * 2.0), cos(a) * 0.25 - 0.04), Vector3.ONE * 0.13, wool if i % 2 else shade, 6, 3)
		_ball(st, Vector3(0, 0.62, 0.32), Vector3(0.10, 0.13, 0.13), face, 7, 4)
		_ball(st, Vector3(0, 0.74, 0.27), Vector3(0.12, 0.08, 0.11), wool, 6, 3)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.14 * s, 0.64, 0.27), Vector3(0.13, 0.05, 0.07), face)
			for z: float in [-0.22, 0.16]:
				PropFx.box(st, Vector3(0.11 * s, 0.12, z), Vector3(0.07, 0.26, 0.07), face)
		_ball(st, Vector3(0, 0.46, -0.40), Vector3.ONE * 0.08, shade, 6, 3))


## A lamb asleep, curled up on the deck, 1 m across.
static func lamb() -> ArrayMesh:
	return PropFx.made("bells_lamb", func(st: SurfaceTool) -> void:
		var wool := PropFx.paint("FFF6E0", 0.25)
		var shade := PropFx.paint("E6D2A8", 0.18)
		var face := PropFx.paint("A47E60", 0.2)
		_ball(st, Vector3(0, 0.20, -0.05), Vector3(0.40, 0.24, 0.30), wool, 10, 5)
		for i in 9:
			var a := TAU * i / 9.0
			_ball(st, Vector3(sin(a) * 0.30, 0.22 + 0.10 * absf(cos(a * 1.5)), cos(a) * 0.20 - 0.05), Vector3.ONE * 0.14, wool if i % 2 else shade, 6, 3)
		# Its head lies on its front legs.
		_ball(st, Vector3(0.20, 0.15, 0.27), Vector3(0.17, 0.12, 0.13), face, 8, 4)
		_ball(st, Vector3(0.14, 0.26, 0.23), Vector3(0.14, 0.08, 0.12), wool, 6, 3)
		for x: float in [0.02, 0.36]:
			PropFx.box(st, Vector3(x, 0.20, 0.23), Vector3(0.15, 0.05, 0.08), face)
		PropFx.box(st, Vector3(-0.05, 0.05, 0.27), Vector3(0.42, 0.08, 0.08), face))


## A tuft of wool, half a meter across.
static func tuft() -> ArrayMesh:
	return PropFx.made("bells_tuft", func(st: SurfaceTool) -> void:
		for i in 4:
			var a := TAU * i / 4.0
			_ball(st, Vector3(sin(a) * 0.12, 0.05 * (i % 2), cos(a) * 0.12), Vector3.ONE * 0.16, PropFx.paint("FFF6E0" if i % 2 else "E6D2A8", 0.18), 6, 3))


## A field flower, 1 m tall on its stem.
static func flower(petals: String) -> ArrayMesh:
	return PropFx.made("bells_flower_" + petals, func(st: SurfaceTool) -> void:
		var stem := PropFx.paint("7C8A5C", 0.08)
		PropFx.box(st, Vector3(0, 0.38, 0), Vector3(0.05, 0.76, 0.05), stem)
		for s: float in [-1.0, 1.0]:
			PropFx.face(st, [Vector3(0, 0.1, 0), Vector3(0.16 * s, 0.34, 0.03), Vector3(0.26 * s, 0.52, 0.0), Vector3(0.08 * s, 0.34, -0.03)], stem)
		var lie := Basis(Vector3.RIGHT, 0.75)
		for i in 6:
			var a := TAU * i / 6.0
			var way := Vector3(sin(a), 0.12, cos(a))
			var side := Vector3(cos(a), 0, -sin(a)) * 0.10
			PropFx.face(st, [Vector3.ZERO, way * 0.16 + side, way * 0.30, way * 0.16 - side].map(func(p: Vector3) -> Vector3: return lie * p + Vector3(0, 0.8, 0)), PropFx.paint(petals, 0.4))
		_ball(st, Vector3(0, 0.82, 0.02), Vector3.ONE * 0.075, PropFx.paint("FFD25A", 0.6), 6, 3))


const FIELD := ["FFF6E4", "F6C95A", "C9A6E8", "F4B8CC"]


## A ring of field flowers that come up and go down again.
static func field(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	for n in FIELD.size():
		PropFx.play(root, flower(FIELD[n]), ceili(float(count - n) / FIELD.size()), delay + life + 0.4, r + 1.0, func(i: int, t: float) -> Transform3D:
			var k := i * FIELD.size() + n
			var up := PropFx.pop(t - delay - 0.3 * RiseFx.odd(k * 3), life, 0.2, 0.25)
			if up <= 0.0:
				return PropFx.GONE
			var a := TAU * (k + 0.5 * RiseFx.odd(k)) / count
			var far := r * (0.86 + 0.2 * RiseFx.odd(k * 5))
			var tall := size * (0.7 + 0.5 * RiseFx.odd(k * 7))
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.1 * sin(3.0 * t + k)) * Basis.from_scale(Vector3(tall, tall * up, tall)), Vector3(sin(a) * far, 0, cos(a) * far)))


## Sheep that hop outward from `from` to `to` meters over `secs`, evenly round.
static func flock(root: Node3D, count: int, from: float, to: float, size: float, secs: float, hops := 3.0, delay := 0.0) -> void:
	PropFx.play(root, sheep(), count, delay + secs + 0.25, to + 2.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		var k := PropFx.pop(t, secs + 0.2, 0.15, 0.25)
		if k <= 0.0:
			return PropFx.GONE
		var go := clampf(t / secs, 0.0, 1.0)
		var beat := go * hops + 0.13 * i
		var high := absf(sin(PI * beat))
		var a := TAU * (i + 0.3) / count
		var tip := -0.45 * cos(PI * fposmod(beat, 1.0))
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tip) * Basis.from_scale(Vector3.ONE * size * k), Vector3(sin(a), 0, cos(a)) * lerpf(from, to, go) + Vector3.UP * high * size * 0.9))


# ---------------------------------------------------------------- the lily

## A white bell flower 1 m tall that hangs from the origin, mouth down, its
## six points turned out. `open` 0 is a bud, 1 is in full bloom.
static func bell(open := 1.0) -> ArrayMesh:
	return PropFx.made("bells_bell_%.2f" % open, func(st: SurfaceTool) -> void: _bell(st, Transform3D.IDENTITY, open))


static func _bell(st: SurfaceTool, at: Transform3D, open: float) -> void:
	var rows := [[0.05, 0.0], [0.20, -0.08], [0.33, -0.26], [0.37, -0.50], [0.36, -0.72], [0.36 + 0.10 * open, -0.88]]
	const N := 18
	for j in rows.size() - 1:
		var col := PropFx.paint(["C9D6B4", "EEF2E0", "FAFBF2", "FFFFFA", "FFFBEA"][j], [0.08, 0.14, 0.2, 0.28, 0.4][j])
		for i in N:
			var q := []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var a := TAU * c.x / N
				var r: float = rows[c.y][0]
				var y: float = rows[c.y][1]
				# Six petals: soft ribs, and points that curl out at the mouth.
				var rib := 0.5 + 0.5 * cos(6.0 * a)
				r *= 1.0 + 0.05 * rib
				if c.y == rows.size() - 1:
					r += 0.13 * open * rib
					y += 0.12 * (1.0 - rib)
				q.append(at * Vector3(sin(a) * r, y, cos(a) * r))
			PropFx.face(st, q, col)
	_ball(st, at * Vector3(0, -0.60, 0), Vector3.ONE * 0.16 * at.basis.x.length(), PropFx.paint("FFE08A", 1.0), 8, 4)
	_ball(st, at * Vector3(0, 0.03, 0), Vector3.ONE * 0.06 * at.basis.x.length(), PropFx.paint("8FA07E", 0.1), 6, 3)


## A small bent plant 1 m tall with one white bell and two leaves.
static func sprout() -> ArrayMesh:
	return PropFx.made("bells_sprout", func(st: SurfaceTool) -> void:
		var stem := PropFx.paint("8C9E7A", 0.1)
		var was := Vector3.ZERO
		for i in 10:
			var k := (i + 1) / 10.0
			var p := Vector3(0.42 * maxf(k - 0.45, 0.0) * maxf(k - 0.45, 0.0) * 3.2, 0.95 * sin(PI * 0.62 * k), 0)
			for s: float in [0.0, 1.0]:
				var w := Vector3(0, 0, 0.025) if s == 0.0 else Vector3(0.025, 0.012, 0)
				PropFx.face(st, [was - w, was + w, p + w, p - w], stem)
			was = p
		_bell(st, Transform3D(Basis.from_scale(Vector3.ONE * 0.52), was), 1.0)
		for s: float in [-1.0, 1.0]:
			var out := Vector3(0.30 * s, 0, 0.10)
			PropFx.face(st, [Vector3(0, 0, 0.02), out * 0.6 + Vector3(0, 0.30, 0.10), out * 1.25 + Vector3(0, 0.62, 0), out * 0.5 + Vector3(0, 0.36, -0.10)], PropFx.paint("8C9E86" if s > 0.0 else "76897A", 0.12)))


## A long pointed leaf 1 m tall, its foot at the origin, bowed toward +Z.
static func leaf() -> ArrayMesh:
	return PropFx.made("bells_leaf", func(st: SurfaceTool) -> void:
		const N := 7
		for s: float in [-1.0, 1.0]:
			for j in N:
				var q := []
				for c: Vector2 in [Vector2(0, j), Vector2(0, j + 1), Vector2(1, j + 1), Vector2(1, j)]:
					var k := c.y / N
					var wide := 0.20 * sin(PI * minf(0.05 + 0.95 * k, 1.0)) * (1.0 - 0.25 * k)
					q.append(Vector3(c.x * s * wide, k, 0.24 * sin(PI * k * 0.9) - 0.10 * c.x * wide / 0.2))
				if s > 0.0:
					q.reverse()
				PropFx.face(st, q, PropFx.paint("9EAC96" if s > 0.0 else "87977F", 0.14))
		PropFx.box(st, Vector3(0, 0.34, 0.14), Vector3(0.02, 0.6, 0.02), PropFx.paint("E8F0DC", 0.4)))


## Leaves that rise in a ring round `root` and lean over whoever is inside.
static func leaves(root: Node3D, count: int, r: float, tall: float, life: float, lean := 0.25, delay := 0.0, turn := 0.0) -> void:
	PropFx.play(root, leaf(), count, delay + life + 0.3, r + tall, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.03 * i
		var k := PropFx.pop(t, life, 0.22, 0.28)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + turn
		var near := 0.72 if cos(a) > 0.5 else 1.0
		var bow := lerpf(-0.7, lean, smoothstep(0.0, 0.3, t)) + 0.04 * sin(t * 4.0 + i)
		return Transform3D(Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, bow) * Basis.from_scale(Vector3(tall, tall * near, tall) * k), Vector3(sin(a) * r, 0, cos(a) * r)))


## Bell flowers that open at `spots` ([place, size]) one after another and
## swing as they ring.
static func chime(root: Node3D, spots: Array, life: float, gap := 0.08, delay := 0.0) -> void:
	PropFx.play(root, bell(), spots.size(), delay + life + gap * spots.size(), 8.0, func(i: int, t: float) -> Transform3D:
		t -= delay + gap * i
		var k := PropFx.pop(t, life, 0.18, 0.25)
		if k <= 0.0:
			return PropFx.GONE
		var swing := 0.55 * sin(t * 13.0) * exp(-2.6 * t)
		var size: float = spots[i][1]
		return Transform3D(Basis(Vector3(cos(i * 2.0), 0, sin(i * 2.0)), swing) * Basis.from_scale(Vector3(size * k, size * k, size * k)), spots[i][0]))


## A drop of dew.
static func dew() -> ArrayMesh:
	return PropFx.made("bells_dew", func(st: SurfaceTool) -> void:
		_ball(st, Vector3.ZERO, Vector3(0.2, 0.24, 0.2), PropFx.paint("F2FBF6", 0.6), 8, 5)
		_ball(st, Vector3(-0.07, 0.08, 0.13), Vector3.ONE * 0.06, PropFx.paint("FFFFFF", 1.4), 5, 3))


# ---------------------------------------------------------------- the lanterns

## A paper lantern 1 m tall around its middle: six panels between two frames,
## lit from inside. `round_` makes it a globe with ribs.
static func lantern(round_ := false) -> ArrayMesh:
	return PropFx.made("bells_lantern_%s" % round_, func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("6A4426", 0.05)
		var gilt := PropFx.paint("E2B45A", 0.35)
		if round_:
			var rows := []
			for i in 9:
				var a := lerpf(0.42, PI - 0.42, i / 8.0)
				rows.append([sin(a) * 0.42 * (1.0 if i % 2 == 0 else 0.94), -cos(a) * 0.44, PropFx.paint(["DE8C3A", "F5AC58", "FFCF8A", "FFE2AE", "FFE2AE", "FFCF8A", "F5AC58", "DE8C3A", "DE8C3A"][i], [0.35, 0.45, 0.55, 0.65, 0.65, 0.55, 0.45, 0.35, 0.35][i])])
			PropFx.lathe(st, rows, 14)
		else:
			PropFx.lathe(st, [[0.27, -0.36, PropFx.paint("F5A048", 0.5)], [0.34, -0.12, PropFx.paint("FFD694", 0.65)], [0.36, 0.12, PropFx.paint("FFB860", 0.5)], [0.30, 0.36, wood]], 6)
			for i in 6:
				var a := TAU * i / 6.0
				PropFx.face(st, [Vector3(sin(a - 0.05) * 0.28, -0.36, cos(a - 0.05) * 0.28), Vector3(sin(a + 0.05) * 0.28, -0.36, cos(a + 0.05) * 0.28), Vector3(sin(a + 0.05) * 0.375, 0.12, cos(a + 0.05) * 0.375), Vector3(sin(a - 0.05) * 0.375, 0.12, cos(a - 0.05) * 0.375)], wood)
		for y: float in [-0.42, 0.40]:
			PropFx.lathe(st, [[0.0, y - 0.04, wood], [0.24, y - 0.04, gilt], [0.24, y + 0.04, wood], [0.0, y + 0.05, wood]], 10)
		PropFx.box(st, Vector3(0, 0.50, 0), Vector3(0.05, 0.12, 0.05), gilt)
		PropFx.box(st, Vector3(0, -0.56, 0), Vector3(0.06, 0.20, 0.06), PropFx.paint("C98436", 0.3)))


## Lanterns set free around `at`: they rise `up` m/s, drift out and sway, each
## smaller as it goes. `out` is how far from the middle they start.
static func flight(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life: float, spread := 0.35, delay := 0.0, round_ := false) -> void:
	PropFx.play(root, lantern(round_), count, delay + life * 1.3, out + up * life + 1.5, func(i: int, t: float) -> Transform3D:
		t -= delay + life * 0.3 * RiseFx.odd(i * 5 + count)
		var k := PropFx.pop(t, life, 0.2, life * 0.4)
		if k <= 0.0:
			return PropFx.GONE
		var a := 2.4 * i + 0.8 * RiseFx.odd(i * 3)
		var way := Vector3(sin(a), 0, cos(a))
		var p := at + way * (out * (0.45 + 0.6 * RiseFx.odd(i * 7)) + spread * t) + Vector3.UP * up * t * (0.75 + 0.5 * RiseFx.odd(i * 11))
		p.x += 0.10 * sin(t * 2.6 + i)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.14 * sin(t * 3.0 + i)) * Basis.from_scale(Vector3.ONE * size * (0.75 + 0.45 * RiseFx.odd(i * 13)) * k), p))
