extends RefCounted
## A stage and what is thrown at it, for Comedy And Tragedy: paper roses, card
## diamonds, the two masks, velvet folds and stage lights. On top of PropFx.
## Flat things stand in X and Y and face +Z, about one unit tall.

const GOLD := ["B06A08", "FFCB48", "FFF6D8"]
const SILVER := ["7E7896", "D9D4EA", "FFFFFF"]
const PAPER := {"rough": 0.85, "glow": 1.5}
const VELVET := {"rough": 0.95, "glow": 1.2}


static func rose() -> ArrayMesh:
	return PropFx.made("theater_rose", func(st: SurfaceTool) -> void:
		# Paper leaves wound round each other, open at the top.
		for ring: Array in [[5, 0.34, 0.62, 0.50, "D9508E"], [4, 0.22, 0.70, 0.35, "E873A8"], [3, 0.11, 0.76, 0.15, "FFA9CD"]]:
			for i in int(ring[0]):
				var a: float = TAU * i / ring[0] + ring[1] * 3.0
				var b: float = a + TAU / ring[0] * 1.25
				var foot := Vector3(0, 0.38, 0)
				var p := func(t: float, r: float, y: float) -> Vector3:
					return Vector3(cos(t) * r, y, sin(t) * r)
				PropFx.face(st, [foot, p.call(a, ring[1], 0.52), p.call(b, ring[1], 0.52)], PropFx.paint(ring[4], 0.10).darkened(0.15))
				PropFx.face(st, [p.call(a, ring[1], 0.52), p.call(a, ring[1] + ring[3] * 0.12, ring[2]), p.call(b, ring[1] + ring[3] * 0.12, ring[2]), p.call(b, ring[1], 0.52)], PropFx.paint(ring[4], 0.22))
		PropFx.box(st, Vector3(0, 0.02, 0), Vector3(0.05, 0.76, 0.05), PropFx.paint("5E7A4A"))
		PropFx.face(st, [Vector3(0, 0.05, 0), Vector3(0.24, 0.16, 0.05), Vector3(0.03, 0.22, 0)], PropFx.paint("7E9A5E", 0.05)))


## A diamond off a playing card, in Near's gold or Far's silver.
static func diamond(far := false) -> ArrayMesh:
	return PropFx.made("theater_diamond_%s" % far, func(st: SurfaceTool) -> void:
		var body := PropFx.paint("E9E5F6" if far else "FFC63E", 0.45)
		var rim := PropFx.paint("8E86A8" if far else "FFF3CF", 0.7 if not far else 0.3)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.5), Vector2(0.34, 0), Vector2(0, 0.5), Vector2(-0.34, 0)]), 0.05, rim)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.38), Vector2(0.26, 0), Vector2(0, 0.38), Vector2(-0.26, 0)]), 0.075, body)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.15), Vector2(0.10, 0), Vector2(0, 0.15), Vector2(-0.10, 0)]), 0.09, PropFx.paint("5A2352")))


## The laughing mask in gold, or the weeping one in silver-white.
static func mask(far := false) -> ArrayMesh:
	return PropFx.made("theater_mask_%s" % far, func(st: SurfaceTool) -> void:
		var skin := PropFx.paint("EFECFA" if far else "FFC848", 0.35)
		var ink := PropFx.paint("2A1430")
		var rim := PackedVector2Array()
		for i in 22:
			var a := TAU * i / 22.0
			# Broad at the brow, narrow at the chin.
			rim.append(Vector2(cos(a) * (0.40 + 0.06 * sin(a)), sin(a) * 0.5))
		PropFx.sheet(st, rim, 0.14, skin, Vector3.ZERO, PropFx.paint("A79FC0" if far else "C98A1C", 0.1))
		var s := -1.0 if far else 1.0
		var bow := func(at: Vector2, wide: float, high: float, thick: float) -> PackedVector2Array:
			var out := PackedVector2Array()
			for i in 9:
				var u := i / 4.0 - 1.0
				out.append(at + Vector2(u * wide, high * (1.0 - u * u)))
			for i in 9:
				var u := 1.0 - i / 4.0
				out.append(at + Vector2(u * wide * 0.96, high * (1.0 - u * u) - thick * (1.02 - u * u)))
			return out
		for side in [-1.0, 1.0]:
			PropFx.sheet(st, bow.call(Vector2(0.17 * side, 0.10 if not far else 0.16), 0.11, 0.09 * s, 0.075), 0.17, ink)
		PropFx.sheet(st, bow.call(Vector2(0, -0.13 if not far else -0.30), 0.23, -0.14 * s, 0.10 * s), 0.17, ink)
		if far:
			PropFx.sheet(st, PackedVector2Array([Vector2(0.17, 0.02), Vector2(0.21, -0.12), Vector2(0.17, -0.16), Vector2(0.13, -0.12)]), 0.18, PropFx.paint("FFFFFF", 0.8)))


## One fold of a velvet curtain hanging down from y = 1 to 0.
static func fold() -> ArrayMesh:
	return PropFx.made("theater_fold", func(st: SurfaceTool) -> void:
		var at := func(i: int, y: float) -> Vector3:
			return Vector3((i / 12.0 - 0.5) * 0.46, y, 0.065 * sin(i * PI / 2.0 + 0.4))
		for i in 12:
			var lit := 0.5 + 0.5 * sin(i * PI / 2.0 + 0.4)
			var velvet := PropFx.paint("8A2A78", 0.06).darkened(0.45 * (1.0 - lit))
			PropFx.face(st, [at.call(i, 0.08), at.call(i, 1.0), at.call(i + 1, 1.0), at.call(i + 1, 0.08)], velvet)
			PropFx.face(st, [at.call(i, 0.0), at.call(i, 0.09), at.call(i + 1, 0.09), at.call(i + 1, 0.0)], PropFx.paint("FFCB48", 0.35 * lit + 0.1)))


# ------------------------------------------------------------------ motion

## A stage light from the flies onto `at`: a soft cone and a pool on the deck.
static func light(root: Node3D, at: Vector3, far: bool, r: float, life: float, delay := 0.0) -> void:
	var cols: Array = SILVER if far else GOLD
	var lean := Vector3(1.6 if far else -1.6, 5.2, -1.2)
	RayFx.light(root, [Color(cols[0]).lightened(0.1), Color(cols[1]).lightened(0.15), cols[2]], [[at, lean, r * 1.7, delay]], life, {"foot": 0.02, "tip": 0.7, "taper": 0.8, "flow": 0.0, "boil": 0.0, "strength": 0.5})
	StrandFx.up(root, StrandFx.hoop(), cols, [[Transform3D(Basis.from_scale(Vector3(r, 1, r * 0.92)), at + Vector3(0, 0.07, 0)), delay, 0.12]], life, {"swell": Vector2(0.7, 1.0), "taper": 0.0})


## Curtain folds in a ring `r` wide that drop from above, stand a moment and
## are drawn up again, open toward the camera.
static func curtain(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, fold(), count, life + delay, r + tall * 2.0, func(i: int, t: float) -> Transform3D:
		var own := t - delay - 0.02 * absf(i - (count - 1) * 0.5)
		if own <= 0.0:
			return PropFx.GONE
		var a := PI + (i - (count - 1) * 0.5) * (TAU * 0.68 / maxf(count - 1, 1.0))
		var down := 1.0 - pow(1.0 - clampf(own / 0.18, 0.0, 1.0), 2.0)
		var up := smoothstep(life - 0.28, life, own)
		var long := tall * (0.15 + 0.85 * down) * (1.0 - 0.98 * up)
		var sway := 0.06 * sin(own * 13.0 + i) * (1.0 - own / life)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, sway) * Basis.from_scale(Vector3(tall * 0.62 * r, long, tall * 0.8)), Vector3(sin(a) * r, tall - long + 0.03, cos(a) * r)), VELVET)


static func toss(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, mesh, count, life + delay, out * life + up + 1.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life) if t > delay else PropFx.GONE, PAPER)


## Roses that come down on them from the house and lie there.
static func bouquet(root: Node3D, count: int, r: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, rose(), count, life + delay, r + 3.0, func(i: int, t: float) -> Transform3D:
		var own := t - delay - 0.05 * RiseFx.odd(i * 3)
		if own <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i)) / count
		var k := clampf(own / 0.34, 0.0, 1.0)
		var here := Vector3(sin(a), 0, cos(a)) * r * (0.6 + 0.5 * RiseFx.odd(i * 7)) * lerpf(1.7, 1.0, k)
		here.y = 2.4 * (1.0 - k * k) + 0.10
		return Transform3D(Basis(Vector3.UP, a * 2.0) * Basis(Vector3.RIGHT, lerpf(-2.2, 1.35, k)) * Basis.from_scale(Vector3.ONE * 0.42 * clampf((life - own) / 0.25, 0.01, 1.0)), here), PAPER)
