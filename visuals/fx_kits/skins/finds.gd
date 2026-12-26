extends RefCounted
## What the swamp, the harbor, the bath house and the bone bed leave lying
## around: solid props for the effects of Swamp Thing, Foghorn, Hot Spring
## Monkey, Bone Shark and Bone Digger. Every mesh is about one unit tall, stands
## on the deck and faces +Z. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
## When what comes after a death may start: a skin's own death is still in view
## until 1.75 s, longer than VoyagerMoments.BODY_GONE.
const AFTER := 1.55
const BONE_LOW := Color("A88A5C")
const BONE_HIGH := Color("FFF6E0")


## Draws in the colors it is given, whatever skin is being painted.
static func own(draw: Callable) -> void:
	var was := SkinKit.painting
	SkinKit.painting = null
	draw.call()
	SkinKit.painting = was


## Props that pop up at `places` (each [Transform3D, delay]), sway a little and
## sink away. `drift` lifts them over their life.
static func stand(root: Node3D, mesh: Mesh, places: Array, life: float, look := {}) -> PropFx.Props:
	var reach := 1.0
	for p: Array in places:
		reach = maxf(reach, p[0].origin.length() + p[0].basis.get_scale().length())
	var last := 0.0
	for p: Array in places:
		last = maxf(last, p[1])
	var sway: float = look.get("sway", 0.05)
	var drift: float = look.get("drift", 0.0)
	var turn: float = look.get("turn", 0.0)
	var paint := look.duplicate()
	for k in ["sway", "drift", "turn"]:
		paint.erase(k)
	return PropFx.play(root, mesh, places.size(), life + last, reach + absf(drift) * life, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = places[i][0]
		var s := PropFx.pop(t - places[i][1], life, 0.16, 0.22)
		if s <= 0.0:
			return PropFx.GONE
		var lean := Basis(Vector3(1, 0, 0.6).normalized(), sway * sin(t * 3.1 + i * 2.1)) * Basis(Vector3.UP, turn * t)
		return Transform3D(lean * at.basis * Basis.from_scale(Vector3(s, s, s)), at.origin + Vector3.UP * drift * t), paint)


## `count` places in a ring `r` wide, `size` tall, turned out from the middle and
## leaning by `lean` (negative: inward). The near ones are shorter.
static func ring(count: int, r: float, size: float, lean := 0.0, delay := 0.0, rough := 0.35, turn := 0.0) -> Array:
	return RiseFx.ring(count, r, Vector3.ONE * size, lean, delay, rough, turn)


## Props thrown up from `at`, tumbling.
static func throw(root: Node3D, mesh: Mesh, count: int, at: Vector3, out_v: float, up_v: float, size: float, life := 0.95, look := {}) -> void:
	PropFx.play(root, mesh, count, life, out_v * life + 2.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out_v, up_v, size, life), look)


# ---------------------------------------------------------------- building

## A bent tube through `pts` with one radius per point. `flat` squeezes it along
## Z. Closed at both ends.
static func tube(st: SurfaceTool, pts: Array, radii: Array, col: Callable, sides := 7, flat := 1.0) -> void:
	var rings := []
	for i in pts.size():
		var way: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3(0, 0, 1))
		side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
		var up := side.cross(way)
		var row := []
		for k in sides:
			var a := TAU * k / sides
			row.append((pts[i] as Vector3) + (side * cos(a) + up * sin(a) * flat) * float(radii[i]))
		rings.append(row)
	for i in pts.size() - 1:
		for k in sides:
			var n := (k + 1) % sides
			PropFx.face(st, [rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k]], col.call(float(i) / maxf(pts.size() - 2, 1)))
	var top: Array = rings[-1].duplicate()
	PropFx.face(st, top, col.call(1.0))
	var foot: Array = rings[0].duplicate()
	foot.reverse()
	PropFx.face(st, foot, col.call(0.0))


static func _blend(a: String, b: String, lit := 0.0) -> Callable:
	return func(t: float) -> Color:
		var c := Color(a).lerp(Color(b), t)
		return Color(c, lit)


# ------------------------------------------------------------------- bones

## A rib that arches up and in over the middle of its ring.
static func rib() -> ArrayMesh:
	return PropFx.made("finds_rib", func(st: SurfaceTool) -> void:
		var pts := []
		var r := []
		for i in 9:
			var t := i / 8.0
			pts.append(Vector3(0, sin(t * PI * 0.56) * 1.0, 0.36 * sin(t * PI * 0.8) - 0.5 * t * t))
			r.append(lerpf(0.050, 0.010, t * t) * (1.25 if i == 0 else 1.0))
		tube(st, pts, r, _blend("B0905E", "FFF6E0", 0.06), 6))


## A long bone with a knuckle at each end, lying along Y.
static func bone() -> ArrayMesh:
	return PropFx.made("finds_bone", func(st: SurfaceTool) -> void:
		var pale := _blend("EFDDB6", "FFF6E0", 0.05)
		tube(st, [Vector3(0, -0.42, 0), Vector3(0, -0.2, 0), Vector3(0.01, 0.2, 0), Vector3(0, 0.42, 0)], [0.10, 0.07, 0.07, 0.10], pale, 7)
		for y in [-0.44, 0.44]:
			for x in [-0.085, 0.085]:
				PropFx.lathe(st, [[0.0, -0.11, Color("F6E6C2")], [0.085, -0.07, Color("F6E6C2")], [0.11, 0.0, Color("FFF6E0")], [0.085, 0.07, Color("FFF6E0")], [0.0, 0.11, Color("FFF6E0")]], 7, 0.0, TAU, Vector3(x, y, 0)))


## One link of a backbone, its spine up.
static func vertebra() -> ArrayMesh:
	return PropFx.made("finds_vertebra", func(st: SurfaceTool) -> void:
		var pale := _blend("D8BE8E", "FFF6E0", 0.05)
		tube(st, [Vector3(0, 0.3, -0.26), Vector3(0, 0.3, -0.12), Vector3(0, 0.3, 0.12), Vector3(0, 0.3, 0.26)], [0.27, 0.19, 0.19, 0.27], pale, 8)
		tube(st, [Vector3(0, 0.45, 0.02), Vector3(0, 0.75, -0.08), Vector3(0, 1.0, -0.2)], [0.10, 0.075, 0.03], pale, 5)
		for s in [-1.0, 1.0]:
			tube(st, [Vector3(0.14 * s, 0.32, 0), Vector3(0.42 * s, 0.38, -0.06), Vector3(0.6 * s, 0.34, -0.14)], [0.085, 0.06, 0.025], pale, 5))


## A shark's fin with nothing left of it but the rays, swept back from +Z.
static func bare_fin() -> ArrayMesh:
	return PropFx.made("finds_fin", func(st: SurfaceTool) -> void:
		var pale := _blend("C2A06A", "FFF6E0", 0.10)
		for i in 5:
			var z := 0.5 - 0.22 * i
			var tall: float = [1.0, 0.93, 0.78, 0.60, 0.40][i]
			tube(st, [Vector3(0, -0.05, z), Vector3(0, tall * 0.55, z - 0.16), Vector3(0, tall, z - 0.50 - 0.05 * i)], [0.06, 0.045, 0.012], pale, 5)
		tube(st, [Vector3(0, 0.40, 0.42), Vector3(0, 0.36, 0.0), Vector3(0, 0.26, -0.5)], [0.022, 0.022, 0.016], pale, 4))


## A hooked tooth standing on its root, flat to +Z.
static func fang() -> ArrayMesh:
	return PropFx.made("finds_fang", func(st: SurfaceTool) -> void:
		tube(st, [Vector3(0, -0.08, 0), Vector3(0, 0.12, 0), Vector3(0.02, 0.5, 0.02), Vector3(-0.06, 0.82, 0.05), Vector3(-0.16, 1.0, 0.08)], [0.36, 0.34, 0.22, 0.10, 0.01], _blend("A88450", "FFFBEE", 0.08), 7, 0.5))


## A museum's label on a short stake.
static func label() -> ArrayMesh:
	return PropFx.made("finds_label", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.3, 0), Vector3(0.045, 0.62, 0.045), PropFx.paint("B8863A", 0.1))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.34, 0.52), Vector2(0.34, 0.52), Vector2(0.34, 0.92), Vector2(0.24, 1.0), Vector2(-0.24, 1.0), Vector2(-0.34, 0.92)]), 0.035, PropFx.paint("F8EED2", 0.12), Vector3.ZERO, PropFx.paint("C49A56"))
		for i in 3:
			for z in [0.022, -0.022]:
				PropFx.box(st, Vector3(-0.03 * i, 0.62 + 0.09 * i, z), Vector3(0.42 - 0.07 * i, 0.03, 0.012), PropFx.paint("4A3A30")))


# ------------------------------------------------------------------- swamp

## A cattail with two leaves.
static func reed() -> ArrayMesh:
	return PropFx.made("finds_reed", func(st: SurfaceTool) -> void:
		tube(st, [Vector3(0, 0, 0), Vector3(0.01, 0.45, 0), Vector3(0.05, 1.0, 0)], [0.020, 0.016, 0.008], _blend("4E6A26", "9AAE4A"), 5)
		tube(st, [Vector3(0.02, 0.62, 0), Vector3(0.022, 0.65, 0), Vector3(0.035, 0.86, 0), Vector3(0.04, 0.89, 0)], [0.018, 0.05, 0.05, 0.018], _blend("6E3E1C", "9A5E2C"), 7)
		for s in [-1.0, 1.0]:
			tube(st, [Vector3(0.01 * s, 0, 0.02), Vector3(0.10 * s, 0.36, 0.03), Vector3(0.28 * s, 0.66, 0.05)], [0.030, 0.034, 0.003], _blend("3E5A22", "A8B84E"), 5, 0.35))


## A lily pad one unit across with a pink flower, flat on the water.
static func lily() -> ArrayMesh:
	return PropFx.made("finds_lily", func(st: SurfaceTool) -> void:
		var rim := PackedVector2Array([Vector2.ZERO])
		for i in 15:
			var a := deg_to_rad(20.0 + 320.0 * i / 14.0)
			rim.append(Vector2(cos(a), sin(a)) * 0.5)
		var up := Basis(Vector3.RIGHT, -PI / 2.0)
		for i in range(1, 15):
			if i + 1 < rim.size():
				PropFx.face(st, [up * Vector3(0, 0, 0.03), up * Vector3(rim[i].x, rim[i].y, 0.05), up * Vector3(rim[i + 1].x, rim[i + 1].y, 0.05)], PropFx.paint("7E9A3A" if i % 2 else "93AE48", 0.05))
		for row in 2:
			for i in 6 - row:
				var a := TAU * (i + 0.5 * row) / (6.0 - row)
				var way := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-way.z, 0, way.x) * 0.055
				var lift := 0.13 + 0.10 * row
				var far := 0.20 - 0.08 * row
				for flip in 2:
					var leaf := [way * 0.02 + Vector3(0, 0.05, 0), way * far * 0.6 + side + Vector3(0, 0.05 + lift * 0.5, 0), way * far + Vector3(0, 0.05 + lift, 0), way * far * 0.6 - side + Vector3(0, 0.05 + lift * 0.5, 0)]
					if flip == 1:
						leaf.reverse()
					PropFx.face(st, leaf, PropFx.paint(["E890C0", "FFDCEC"][row], 0.15)))


## A frog, sitting.
static func frog() -> ArrayMesh:
	return PropFx.made("finds_frog", func(st: SurfaceTool) -> void:
		var skin := _blend("6E8A2A", "B8CC50", 0.05)
		tube(st, [Vector3(0, 0.22, -0.40), Vector3(0, 0.30, -0.25), Vector3(0, 0.42, 0.05), Vector3(0, 0.50, 0.30), Vector3(0, 0.48, 0.44)], [0.12, 0.28, 0.33, 0.25, 0.10], skin, 9)
		for s in [-1.0, 1.0]:
			tube(st, [Vector3(0.20 * s, 0.25, -0.18), Vector3(0.44 * s, 0.38, 0.02), Vector3(0.42 * s, 0.06, -0.24), Vector3(0.52 * s, 0.03, 0.12)], [0.14, 0.11, 0.07, 0.05], skin, 6)
			tube(st, [Vector3(0.20 * s, 0.34, 0.22), Vector3(0.27 * s, 0.14, 0.30), Vector3(0.30 * s, 0.02, 0.42)], [0.08, 0.055, 0.06], skin, 5)
			PropFx.lathe(st, [[0.0, -0.10, Color("8AA038")], [0.10, 0.0, Color("F8E070", 0.6)], [0.07, 0.07, Color("F8E070", 0.6)], [0.0, 0.10, Color("1A1A10")]], 7, 0.0, TAU, Vector3(0.15 * s, 0.68, 0.26)))


## Two eyes looking out at +Z, shining.
static func eyes() -> ArrayMesh:
	return PropFx.made("finds_eyes", func(st: SurfaceTool) -> void:
		for s in [-1.0, 1.0]:
			PropFx.sheet(st, PropFx.round_(0.19, 12, Vector2(0.27 * s, 0), 0.75), 0.02, Color("E4FF6A", 1.0))
			PropFx.sheet(st, PropFx.round_(0.06, 8, Vector2(0.27 * s, 0), 2.1), 0.02, Color("16200A"), Vector3(0, 0, 0.018)))


## Pairs of eyes in a ring that open, blink and shut. They look at the camera.
static func watch(root: Node3D, count: int, r: float, y: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, eyes(), count, life + delay, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 3)) / count
		var s := PropFx.pop(t - delay - 0.08 * RiseFx.odd(i), life - 0.1, 0.12, 0.12)
		if s <= 0.0:
			return PropFx.GONE
		var blink := 1.0 - 0.95 * exp(-pow((fposmod(t + i * 0.37, 0.9) - 0.45) * 22.0, 2.0))
		return Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3(size, size * blink, size) * s), Vector3(sin(a) * r, y * (0.75 + 0.5 * RiseFx.odd(i * 7)), cos(a) * r)))


# ------------------------------------------------------------------ harbor

## A strand of kelp, waving, with its floats.
static func kelp() -> ArrayMesh:
	return PropFx.made("finds_kelp", func(st: SurfaceTool) -> void:
		var pts := []
		var r := []
		for i in 10:
			var t := i / 9.0
			pts.append(Vector3(0.10 * sin(t * 7.0) * (0.4 + t), t, 0.05 * cos(t * 5.0)))
			r.append(0.085 * sin(PI * clampf(t * 0.86 + 0.12, 0.0, 1.0)) + 0.004)
		tube(st, pts, r, _blend("1F5A56", "5EA89A", 0.05), 6, 0.3)
		for i in 3:
			var at: Vector3 = pts[2 + i * 2] + Vector3(0.10 * (1.0 if i % 2 else -1.0), 0.03, 0.02)
			PropFx.lathe(st, [[0.0, -0.05, Color("C8B450")], [0.04, 0.0, Color("E8D880")], [0.0, 0.05, Color("E8D880")]], 6, 0.0, TAU, at))


## A harbor buoy with a lamp in its cage.
static func buoy() -> ArrayMesh:
	return PropFx.made("finds_buoy", func(st: SurfaceTool) -> void:
		var brass := PropFx.paint("C89A44", 0.05)
		var teal := PropFx.paint("2E6E78")
		var cream := PropFx.paint("F4E8C8", 0.05)
		PropFx.lathe(st, [[0.10, -0.06, teal], [0.40, 0.02, teal], [0.46, 0.14, cream], [0.42, 0.24, teal], [0.30, 0.32, brass], [0.12, 0.34, brass], [0.0, 0.35, brass]], 12)
		for i in 4:
			var a := TAU * i / 4.0 + 0.4
			tube(st, [Vector3(cos(a) * 0.27, 0.30, sin(a) * 0.27), Vector3(cos(a) * 0.11, 0.78, sin(a) * 0.11)], [0.025, 0.02], _blend("8A6A2E", "D8AC58"), 4)
		PropFx.lathe(st, [[0.10, 0.62, Color("FFF2C0", 1.0)], [0.12, 0.70, Color("FFF6D8", 1.0)], [0.10, 0.78, brass], [0.17, 0.80, brass], [0.0, 0.94, brass]], 8))


# -------------------------------------------------------------- bath house

## A cedar plank with its top cut round, standing up.
static func plank() -> ArrayMesh:
	return RiseFx.cut("finds_plank", PackedVector2Array([Vector2(-0.36, 0.0), Vector2(0.36, 0.0), Vector2(0.38, 0.86), Vector2(0.26, 0.97), Vector2(0.0, 1.0), Vector2(-0.26, 0.97), Vector2(-0.38, 0.86)]), 0.16)


## A yuzu with its leaf.
static func yuzu() -> ArrayMesh:
	return PropFx.made("finds_yuzu", func(st: SurfaceTool) -> void:
		var rows := []
		for i in 7:
			var a := -PI / 2.0 + PI * i / 6.0
			rows.append([cos(a) * 0.5, sin(a) * 0.45, Color(Color("F08A1C").lerp(Color("FFC83C"), i / 6.0), 0.1)])
		PropFx.lathe(st, rows, 12)
		tube(st, [Vector3(0, 0.44, 0), Vector3(0.18, 0.60, 0), Vector3(0.42, 0.62, 0)], [0.03, 0.11, 0.005], _blend("5A7A2A", "A8B848"), 5, 0.25))


## A wooden bucket.
static func bucket() -> ArrayMesh:
	return PropFx.made("finds_bucket", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("D89A58")
		var hoop := PropFx.paint("C47840", 0.05)
		PropFx.lathe(st, [[0.0, 0.0, wood], [0.36, 0.0, wood], [0.39, 0.16, hoop], [0.405, 0.24, wood], [0.45, 0.60, hoop], [0.46, 0.68, wood], [0.47, 0.80, wood], [0.41, 0.80, PropFx.paint("9AE0F0", 0.2)], [0.0, 0.72, PropFx.paint("DFFBFF", 0.3)]], 14))
