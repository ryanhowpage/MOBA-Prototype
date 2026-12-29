extends RefCounted
## Painted pieces for the Worlds skins' effects (World Builder, Sleeping Giant,
## City That Walks, Top Of The World, Master Builder): small planets, turf,
## sheep, houses, trains, mountains and drawings. They are PropFx meshes,
## about one unit across or tall, and stand on y = 0 unless it says they turn
## around their middle. Greens stay yellow and bricks stay orange, clear of the
## team colors.

## Seconds after a death that its last beat starts: just before the body goes at
## 1.75 s, so the dust is up when it does.
const AFTER := 1.55
const Stone := preload("res://visuals/fx_kits/skins/stone_snow.gd")
const Wild := preload("res://visuals/wild_shapes.gd")

const PITS := [[Vector3(-0.4, 0.4, 0.8), 0.46], [Vector3(0.7, -0.1, 0.7), 0.32], [Vector3(0.1, -0.8, 0.5), 0.36], [Vector3(0.9, 0.4, -0.3), 0.4], [Vector3(-0.9, -0.2, -0.1), 0.38], [Vector3(0.1, 0.3, -0.95), 0.5], [Vector3(-0.2, 0.95, -0.2), 0.34]]
const PETALS := ["FFFFFF", "FFD84A", "F0A8E0", "9AD0FF"]


static func paint(hex: String, lit := 0.0) -> Color:
	return PropFx.paint(hex, lit)


## The form (1 to 3) that `by` shows of Voyager `id`; anything without a team
## finds the only one on the field.
static func form(id: String, by) -> int:
	return clampi(SkinKit.form_shown(id, by), 1, 3)


# --------------------------------------------------------------- planets

## A small planet around its middle, one unit across: 1 is bare rock, 2 an
## ocean with bands of cloud, 3 a garden with seas and white poles.
static func planet(kind: int) -> ArrayMesh:
	return PropFx.made("w_planet%d" % kind, func(st: SurfaceTool) -> void:
		Stone._ball(st, func(e: float, a: float) -> Array:
			var d := Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a))
			var land := sin(d.x * 4.1 + 1.0) + sin(d.y * 4.7 + 2.0 + d.x * 2.0) + sin(d.z * 4.4 + d.y * 2.0)
			if kind == 1:
				var r := 0.5
				var col := paint("9AA0AE", 0.04)
				for p: Array in PITS:
					var x := d.distance_to((p[0] as Vector3).normalized()) / float(p[1])
					if x < 1.0:
						r = minf(r, 0.5 - 0.05 * (1.0 - x * x))
					if x < 1.4:
						var rim := smoothstep(0.65, 1.0, x) * (1.0 - smoothstep(1.05, 1.4, x))
						col = col.lerp(paint("565C6C", 0.02), 1.0 - smoothstep(0.6, 1.0, x)).lerp(paint("D2D6E0", 0.06), rim)
				return [r, col]
			if absf(d.y) > 0.9:
				return [0.505, paint("FFFFFF", 0.15)]
			var bands := sin(d.y * 11.0 + 0.8 * sin(a * 2.0))
			if bands > (0.78 if kind == 2 else 0.985):
				return [0.515, paint("F4FAFF", 0.2)]
			if land > (1.25 if kind == 2 else -0.35):
				return [0.51, paint("F2DFA4" if kind == 2 or land < -0.15 else ("7CB83E" if land < 0.9 else "9CCB4E"), 0.12)]
			return [0.495, paint("2E8FA0" if land > -0.9 else "1A6478", 0.2)], 1.0, Vector3.ZERO, 26, 15, true))


## A curved piece of a planet's crust, standing up and facing +Z: stone, stone
## with a beach and surf on top, or turf with a sprig growing out of it.
static func crust(kind: int) -> ArrayMesh:
	return PropFx.made("w_crust%d" % kind, func(st: SurfaceTool) -> void:
		var low := "7C8290" if kind == 1 else "8A7458"
		var mid := "A2A8B4" if kind == 1 else "A88C66"
		for s: float in [-1.0, 0.0, 1.0]:
			var x := 0.3 * s
			var z := -0.07 * absf(s)
			var tall := 0.78 - 0.1 * absf(s) + 0.05 * s
			PropFx.box(st, Vector3(x, tall * 0.25, z), Vector3(0.32, tall * 0.5, 0.26), paint(low), 0.96)
			PropFx.box(st, Vector3(x, tall * 0.72, z), Vector3(0.31, tall * 0.46, 0.24), paint(mid), 0.9)
			if kind == 1:
				PropFx.box(st, Vector3(x + 0.04, tall * 0.6, z + 0.12), Vector3(0.12, 0.12, 0.04), paint("565C6C"))
			elif kind == 2:
				PropFx.box(st, Vector3(x, tall + 0.0, z), Vector3(0.33, 0.12, 0.3), paint("2E8FA0", 0.25))
				PropFx.box(st, Vector3(x, tall + 0.09, z + 0.03), Vector3(0.31, 0.08, 0.26), paint("F4FAFF", 0.3), 0.7)
			else:
				PropFx.box(st, Vector3(x, tall, z), Vector3(0.35, 0.14, 0.32), paint("7CB83E", 0.08), 0.86)
				PropFx.box(st, Vector3(x + 0.08, tall - 0.12, z + 0.13), Vector3(0.12, 0.16, 0.06), paint("6BA236"))
		if kind == 3:
			for i in 3:
				Wild.leaf(st, Transform3D(Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.82, 0)), 0.42, 0.2, paint("5E8A2A"), paint("B4E05A", 0.15))
			PropFx.box(st, Vector3(0.28, 0.82, 0.02), Vector3.ONE * 0.09, paint("FFD84A", 0.4))
			PropFx.box(st, Vector3(-0.3, 0.76, 0.05), Vector3.ONE * 0.08, paint("FFFFFF", 0.3)))


## A green shoot, one unit tall, with a bud that has just opened.
static func shoot() -> ArrayMesh:
	return PropFx.made("w_shoot", func(st: SurfaceTool) -> void:
		Wild.stem(st, [Vector3.ZERO, Vector3(0.03, 0.3, 0), Vector3(0.0, 0.62, 0.03), Vector3(0.04, 0.86, 0.02)], 0.045, 0.02, paint("5E8A2A"), paint("A4D64E"), 5)
		for i in 5:
			Wild.leaf(st, Transform3D(Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, 0.95 - 0.06 * i), Vector3(0.01, 0.12 + 0.14 * i, 0)), 0.5 - 0.05 * i, 0.24, paint("5E8A2A"), paint("B4E05A", 0.15))
		for i in 5:
			var a := TAU * i / 5.0
			PropFx.box(st, Vector3(0.04 + cos(a) * 0.09, 0.9, 0.02 + sin(a) * 0.09), Vector3(0.11, 0.05, 0.11), paint("FFFFFF", 0.3))
		PropFx.box(st, Vector3(0.04, 0.92, 0.02), Vector3.ONE * 0.09, paint("FFC83A", 0.6)))


# ------------------------------------------------------------ hill and wood

## A sod of turf standing on end: earth with roots below, grass on its back.
static func turf(flowers := false) -> ArrayMesh:
	return PropFx.made("w_turf%s" % flowers, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.4, -0.06), Vector3(0.9, 0.86, 0.2), paint("7A5F40"), 0.86)
		PropFx.box(st, Vector3(0.04, 0.44, -0.18), Vector3(0.6, 0.6, 0.1), paint("5E4830"), 0.7)
		PropFx.box(st, Vector3(0, 0.44, 0.09), Vector3(0.96, 0.92, 0.12), paint("76B040", 0.05), 0.88)
		PropFx.box(st, Vector3(-0.1, 0.92, 0.04), Vector3(0.7, 0.14, 0.2), paint("9CCB4E", 0.08), 0.7)
		for i in 6:
			Wild.leaf(st, Transform3D(Basis(Vector3.BACK, 0.9 * (RiseFx.odd(i * 3) - 0.5)), Vector3(-0.36 + 0.14 * i, 0.9, 0.08)), 0.26, 0.09, paint("76B040"), paint("BEE066", 0.1))
		if flowers:
			for i in 7:
				PropFx.box(st, Vector3(-0.34 + 0.115 * i, 0.2 + 0.6 * RiseFx.odd(i * 5 + 2), 0.17), Vector3.ONE * 0.09, paint(PETALS[i % 4], 0.35)))


## A clod of earth and grass, about its middle.
static func clod() -> ArrayMesh:
	return PropFx.made("w_clod", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, -0.12, 0), Vector3(0.7, 0.5, 0.6), paint("7A5F40"), 1.2)
		PropFx.box(st, Vector3(0, 0.2, 0), Vector3(0.86, 0.2, 0.76), paint("84BC44", 0.06), 0.8)
		for i in 4:
			Wild.leaf(st, Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, 0.4), Vector3(0, 0.26, 0)), 0.34, 0.12, paint("76B040"), paint("BEE066", 0.1)))


## A round field stone with moss on its back.
static func boulder() -> ArrayMesh:
	return PropFx.made("w_boulder", func(st: SurfaceTool) -> void:
		Stone._ball(st, func(e: float, a: float) -> Array:
			var bump := Stone._odd2(e, a, 0.9)
			if e > 0.45 + 0.28 * sin(a * 3.0 + 1.0):
				return [0.52 + 0.02 * bump, paint("84BC44" if bump > -0.2 else "6BA236", 0.05)]
			return [0.5 + 0.025 * bump, paint("A8A294" if bump > -0.4 else "8C8678", 0.02)], 0.8, Vector3(0, 0.34, 0), 12, 7))


## A tree: 0 is a round oak, 1 a pine.
static func tree(kind: int) -> ArrayMesh:
	return PropFx.made("w_tree%d" % kind, func(st: SurfaceTool) -> void:
		var bark := paint("6A4A30")
		if kind == 1:
			PropFx.lathe(st, [[0.05, 0.0, bark], [0.04, 0.25, bark], [0.0, 0.26, bark]], 7)
			for i in 3:
				var y := 0.16 + 0.24 * i
				var r := 0.3 - 0.07 * i
				PropFx.lathe(st, [[r, y, paint("6A9A34" if i % 2 == 0 else "7CAC3C", 0.04)], [0.0, y + 0.38, paint("9CCB4E")]], 9)
				PropFx.lathe(st, [[0.0, y + 0.03, paint("4E7426")], [r, y, paint("4E7426")]], 9)
			return
		PropFx.lathe(st, [[0.09, 0.0, bark], [0.05, 0.22, bark], [0.06, 0.45, bark], [0.0, 0.46, bark]], 7)
		for b: Array in [[Vector3(0, 0.68, 0), 0.31, "7CB03C"], [Vector3(0.2, 0.55, 0.06), 0.2, "6A9A34"], [Vector3(-0.2, 0.57, 0.02), 0.21, "8CC048"], [Vector3(0.02, 0.56, 0.2), 0.18, "9CCB4E"]]:
			Stone._ball(st, func(e: float, a: float) -> Array: return [float(b[1]) * (1.0 + 0.09 * sin(a * 5.0 + e * 4.0)), paint(b[2], 0.05)], 0.9, b[0], 8, 5))


## A sheep looking toward +Z.
static func sheep() -> ArrayMesh:
	return PropFx.made("w_sheep", func(st: SurfaceTool) -> void:
		Stone._ball(st, func(e: float, a: float) -> Array:
			var curl := sin(a * 6.0) * cos(e * 6.0)
			return [0.32 + 0.035 * curl, paint("FFFDF4" if curl > -0.3 else "E4DCC8", 0.12)], 0.82, Vector3(0, 0.48, -0.06), 11, 7)
		var dark := paint("3E3630")
		PropFx.box(st, Vector3(0, 0.56, 0.32), Vector3(0.19, 0.24, 0.24), dark, 0.8)
		PropFx.box(st, Vector3(0, 0.7, 0.27), Vector3(0.22, 0.1, 0.2), paint("FFFDF4", 0.12), 0.7)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.15 * s, 0.62, 0.28), Vector3(0.14, 0.05, 0.07), dark)
			PropFx.box(st, Vector3(0.05 * s, 0.6, 0.445), Vector3(0.035, 0.045, 0.02), paint("FFE9A8", 0.7))
			for z: float in [-0.2, 0.1]:
				PropFx.box(st, Vector3(0.13 * s, 0.12, z), Vector3(0.07, 0.26, 0.07), dark))


## A bird seen from any side, wings up. Scale its Y up and down to beat them.
static func bird() -> ArrayMesh:
	return PropFx.made("w_bird", func(st: SurfaceTool) -> void:
		var top := paint("4C5C80", 0.1)
		for s: float in [-1.0, 1.0]:
			PropFx.face(st, [Vector3(0, 0, 0.12), Vector3(0.3 * s, 0.28, 0.06), Vector3(0.28 * s, 0.24, -0.1), Vector3(0, 0, -0.12)], top)
			PropFx.face(st, [Vector3(0.3 * s, 0.28, 0.06), Vector3(0.62 * s, 0.3, -0.12), Vector3(0.28 * s, 0.24, -0.1)], paint("F4F0E4", 0.12))
		PropFx.box(st, Vector3(0, -0.01, 0), Vector3(0.1, 0.09, 0.34), paint("F4F0E4", 0.12), 0.7)
		PropFx.box(st, Vector3(0, 0.0, 0.2), Vector3(0.05, 0.04, 0.09), paint("FFC23A", 0.2)))


## Startled birds: they burst up out of a ring `r` wide and beat away.
static func birds(root: Node3D, count: int, r: float, life: float, size := 0.5, delay := 0.0) -> void:
	PropFx.play(root, bird(), count, life + delay, 9.0, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.05 * RiseFx.odd(i * 3)
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 7)) / count + 0.5 * t
		var out := r + (1.2 + 1.2 * RiseFx.odd(i * 5)) * t
		var y := 0.4 + (2.6 + 1.2 * RiseFx.odd(i * 11)) * t
		var beat := sin(t * 26.0 + i * 2.0)
		return Transform3D(Basis(Vector3.UP, a + 0.35) * Basis(Vector3.RIGHT, -0.4) * Basis.from_scale(Vector3(1, 0.15 + beat, 1) * size * PropFx.pop(t, life, 0.08, 0.3)), Vector3(sin(a) * out, y, cos(a) * out)))


## Sheep that hop away from the middle and bounce as they go.
static func flock(root: Node3D, count: int, r0: float, r1: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, sheep(), count, life + delay, r1 + 2.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var k := t / life
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count + 0.4
		var hop := absf(sin(t * 9.0 + i))
		var at := lerpf(r0, r1, 1.0 - (1.0 - k) * (1.0 - k))
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25 * cos(t * 9.0 + i)) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.1, 0.2)), Vector3(sin(a) * at, 0.45 * hop * size + 1.6 * size * maxf(0.0, 1.0 - k * 3.0), cos(a) * at)))


## A cottage with a thatched roof and lit windows on every side.
static func cottage(kind := 0) -> ArrayMesh:
	return PropFx.made("w_cottage%d" % kind, func(st: SurfaceTool) -> void:
		_house(st, 0.62, 0.42, 0.5, "F4EAD2", ["C89048", "7C8FB8", "D8A838"][kind % 3], 0.4, 1)
		PropFx.box(st, Vector3(0.18, 0.76, 0), Vector3(0.1, 0.3, 0.1), paint("A8A294"))
		PropFx.box(st, Vector3(0, 0.03, 0), Vector3(0.72, 0.08, 0.6), paint("A8A294")))


# ------------------------------------------------------------------ city

## Lit windows on all four sides of a box `size` across standing at `y`.
static func _windows(st: SurfaceTool, y: float, size: Vector3, cols: int, rows: int, dark := 0) -> void:
	var w := size.x / (cols * 2.0)
	var h := size.y / (rows * 1.9)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var wide := size.x if side % 2 == 0 else size.z
		var deep := size.z if side % 2 == 0 else size.x
		for i in cols:
			for j in rows:
				var off := dark > 0 and (i * 5 + j * 3 + side) % dark == 0
				var at := Vector3((i - (cols - 1) * 0.5) * wide / cols, y + (j + 0.5) * size.y / rows, deep * 0.5)
				var c := paint("3A4668", 0.05) if off else paint("FFCE6A", 0.95)
				_plate(st, turn, at, Vector3(w * wide / size.x, h, 0.03), c)


static func _plate(st: SurfaceTool, turn: Basis, at: Vector3, size: Vector3, c: Color) -> void:
	var h := size * 0.5
	var z := at.z + h.z
	PropFx.face(st, [turn * Vector3(at.x - h.x, at.y - h.y, z), turn * Vector3(at.x - h.x, at.y + h.y, z), turn * Vector3(at.x + h.x, at.y + h.y, z), turn * Vector3(at.x + h.x, at.y - h.y, z)], c)


## A house with a gable roof, its ridge along X.
static func _house(st: SurfaceTool, wide: float, tall: float, deep: float, wall: String, roof: String, peak_: float, rows: int) -> void:
	PropFx.box(st, Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep), paint(wall, 0.02))
	_windows(st, tall * 0.2, Vector3(wide, tall * 0.75, deep), 2, rows)
	_plate(st, Basis.IDENTITY, Vector3(0, tall * 0.22, deep * 0.5 + 0.005), Vector3(wide * 0.2, tall * 0.44, 0.03), paint("7A5236"))
	var x := wide * 0.5 + 0.05
	var z := deep * 0.5 + 0.07
	var y := tall - 0.04
	var top := tall + peak_
	PropFx.face(st, [Vector3(-x, y, z), Vector3(-x, top, 0), Vector3(x, top, 0), Vector3(x, y, z)], paint(roof, 0.03))
	PropFx.face(st, [Vector3(x, y, -z), Vector3(x, top, 0), Vector3(-x, top, 0), Vector3(-x, y, -z)], paint(roof, 0.03))
	for s: float in [-1.0, 1.0]:
		PropFx.face(st, [Vector3(wide * 0.5 * s, y, deep * 0.5), Vector3(wide * 0.5 * s, top - 0.04, 0), Vector3(wide * 0.5 * s, y, -deep * 0.5)], paint(wall))


const BRICK := "D08E50"
const BRICK_DARK := "B47438"


## A whole building one unit tall: a brick house, a row house of three floors
## or a tower of lit windows.
static func building(kind: int) -> ArrayMesh:
	return PropFx.made("w_building%d" % kind, func(st: SurfaceTool) -> void:
		if kind == 1:
			_house(st, 0.8, 0.6, 0.62, BRICK, "6A7694", 0.32, 1)
			for i in 5:
				PropFx.box(st, Vector3(0, 0.1 + 0.11 * i, 0), Vector3(0.815, 0.018, 0.635), paint("F0DCBC"))
			PropFx.box(st, Vector3(0.24, 0.9, 0), Vector3(0.12, 0.3, 0.12), paint(BRICK_DARK))
		elif kind == 2:
			PropFx.box(st, Vector3(0, 0.46, 0), Vector3(0.6, 0.92, 0.5), paint(BRICK, 0.02))
			_windows(st, 0.3, Vector3(0.6, 0.6, 0.5), 3, 2)
			_plate(st, Basis.IDENTITY, Vector3(-0.16, 0.13, 0.25), Vector3(0.13, 0.26, 0.03), paint("3F7FC4", 0.1))
			_plate(st, Basis.IDENTITY, Vector3(0.12, 0.15, 0.25), Vector3(0.26, 0.18, 0.03), paint("FFCE6A", 0.9))
			PropFx.box(st, Vector3(0.12, 0.27, 0.3), Vector3(0.32, 0.05, 0.14), paint("4C8FD8", 0.1))
			for y: float in [0.3, 0.6]:
				PropFx.box(st, Vector3(0, y, 0), Vector3(0.63, 0.03, 0.53), paint("F0DCBC"))
			PropFx.box(st, Vector3(0, 0.94, 0), Vector3(0.68, 0.07, 0.58), paint("F0DCBC"))
			PropFx.box(st, Vector3(0.18, 1.02, 0.1), Vector3(0.1, 0.14, 0.1), paint(BRICK_DARK))
		else:
			var steel := "566284"
			PropFx.box(st, Vector3(0, 0.3, 0), Vector3(0.44, 0.6, 0.44), paint(steel, 0.03))
			_windows(st, 0.04, Vector3(0.44, 0.54, 0.44), 4, 6, 5)
			PropFx.box(st, Vector3(0, 0.72, 0), Vector3(0.32, 0.26, 0.32), paint("667298", 0.03))
			_windows(st, 0.61, Vector3(0.32, 0.22, 0.32), 3, 3, 7)
			PropFx.box(st, Vector3(0, 0.89, 0), Vector3(0.2, 0.09, 0.2), paint("7C88AC", 0.03), 0.6)
			PropFx.box(st, Vector3(0, 1.0, 0), Vector3(0.03, 0.16, 0.03), paint("FFE2A0", 0.9))
			for y: float in [0.6, 0.85]:
				PropFx.box(st, Vector3(0, y, 0), Vector3(0.48 - 0.44 * (y - 0.6), 0.025, 0.48 - 0.44 * (y - 0.6)), paint("B48CFF", 0.8)))


## The front of a building as a shield: one unit tall, facing +Z and back.
static func front(kind: int) -> ArrayMesh:
	return PropFx.made("w_front%d" % kind, func(st: SurfaceTool) -> void:
		var wall: String = [BRICK, "C88A5C", "566284"][kind - 1]
		PropFx.box(st, Vector3(0, 0.45, 0), Vector3(0.66, 0.9, 0.16), paint(wall, 0.02))
		PropFx.box(st, Vector3(0, 0.93, 0), Vector3(0.74, 0.09, 0.24), paint("F0DCBC" if kind < 3 else "B48CFF", 0.0 if kind < 3 else 0.7))
		PropFx.box(st, Vector3(0, 0.03, 0), Vector3(0.74, 0.07, 0.24), paint("B9B4BE"))
		for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI)]:
			var cols: int = [2, 2, 4][kind - 1]
			var rows: int = [1, 3, 6][kind - 1]
			for i in cols:
				for j in rows:
					var h := 0.6 / rows
					if kind == 3 and (i * 5 + j * 3) % 6 == 0:
						continue
					_plate(st, turn, Vector3((i - (cols - 1) * 0.5) * 0.6 / cols, 0.26 + (j + 0.5) * h, 0.075), Vector3(0.3 / cols + 0.02, h * 0.62, 0.03), paint("FFCE6A", 0.95))
			if kind < 3:
				_plate(st, turn, Vector3(0, 0.14, 0.075), Vector3(0.16, 0.24, 0.04), paint("3F7FC4", 0.1))
				_plate(st, turn, Vector3(0.05, 0.15, 0.09), Vector3(0.025, 0.04, 0.04), paint("FFD84A", 0.6)))


## A loose brick, one unit long, about its middle.
static func brick() -> ArrayMesh:
	return PropFx.made("w_brick", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(1.0, 0.46, 0.5), paint(BRICK, 0.05), 0.96)
		PropFx.box(st, Vector3(0, 0.235, 0), Vector3(0.7, 0.04, 0.3), paint("F0DCBC")))


## A front door with a lion's knocker, one unit tall, about its middle.
static func door() -> ArrayMesh:
	return PropFx.made("w_door", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(0.66, 1.0, 0.12), paint("F0DCBC"))
		PropFx.box(st, Vector3(0, -0.03, 0), Vector3(0.5, 0.9, 0.17), paint("3F7FC4", 0.12))
		for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI)]:
			for s: float in [-1.0, 1.0]:
				_plate(st, turn, Vector3(0.12 * s, 0.24, 0.08), Vector3(0.17, 0.24, 0.03), paint("FFCE6A", 0.9))
				_plate(st, turn, Vector3(0.12 * s, -0.24, 0.08), Vector3(0.17, 0.3, 0.03), paint("6CA4E0", 0.15))
		PropFx.box(st, Vector3(0, 0.0, 0.11), Vector3(0.12, 0.12, 0.06), paint("FFD84A", 0.6), 0.8)
		PropFx.box(st, Vector3(0.2, -0.05, 0.1), Vector3(0.05, 0.05, 0.05), paint("FFD84A", 0.6)))


## One car of a train, one unit long and running toward +Z, on y = 0.
static func car() -> ArrayMesh:
	return PropFx.made("w_car", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.27, 0), Vector3(0.36, 0.38, 0.94), paint("F4EAD2", 0.05))
		PropFx.box(st, Vector3(0, 0.13, 0), Vector3(0.38, 0.14, 0.96), paint("3F7FC4", 0.1))
		PropFx.box(st, Vector3(0, 0.49, 0), Vector3(0.3, 0.07, 0.88), paint("8A94AC"), 0.8)
		PropFx.box(st, Vector3(0, 0.04, 0), Vector3(0.28, 0.07, 0.8), paint("3A3E50"))
		for turn: Basis in [Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, -PI / 2.0)]:
			for i in 4:
				_plate(st, turn, Vector3(-0.33 + 0.22 * i, 0.33, 0.17), Vector3(0.16, 0.16, 0.03), paint("FFCE6A", 1.0))
		_plate(st, Basis.IDENTITY, Vector3(0, 0.34, 0.47), Vector3(0.24, 0.14, 0.03), paint("FFF2C4", 1.0))
		for s: float in [-1.0, 1.0]:
			_plate(st, Basis.IDENTITY, Vector3(0.12 * s, 0.14, 0.48), Vector3(0.07, 0.06, 0.03), paint("FFFFFF", 1.0)))


## A train of `cars` running round `root`, `r` out and `high` up.
static func train(root: Node3D, cars: int, r: float, high: float, size: float, life: float, rate := 2.0) -> void:
	PropFx.play(root, car(), cars, life, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := t * rate - i * size * 1.04 / r
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.12, 0.2)), Vector3(sin(a) * r, high, cos(a) * r)))


## A street lamp, one unit tall.
static func lamp() -> ArrayMesh:
	return PropFx.made("w_lamp", func(st: SurfaceTool) -> void:
		var iron := paint("3A4668")
		PropFx.lathe(st, [[0.1, 0.0, iron], [0.06, 0.08, iron], [0.03, 0.14, iron], [0.025, 0.78, iron], [0.09, 0.8, paint("FFE2A0", 1.0)], [0.12, 0.9, paint("FFE2A0", 1.0)], [0.08, 0.97, iron], [0.0, 1.03, iron]], 8))


# ---------------------------------------------------------------- mountain

## A mountain one unit tall: blue shadow on one side, snow down from the top,
## and the last sun on its point.
static func peak(kind := 0) -> ArrayMesh:
	return PropFx.made("w_peak%d" % kind, func(st: SurfaceTool) -> void:
		var hs := [0.0, 0.16, 0.36, 0.56, 0.78, 1.0]
		var rs := [0.52, 0.44, 0.31, 0.2, 0.09, 0.0]
		var n := 9
		var at := func(k: int, i: int) -> Vector3:
			i = posmod(i, n)
			var odd := RiseFx.odd(i * 7 + k * 13 + kind * 31)
			var fold := 1.0 if i % 2 == 0 else 0.74
			var a := TAU * i / n
			var r: float = rs[k] * fold * (0.86 + 0.3 * odd)
			return Vector3(cos(a) * r + 0.06 * hs[k] * (kind - 1), hs[k] + (0.05 * (odd - 0.5) if k in [1, 2, 3, 4] else 0.0), sin(a) * r)
		for k in 5:
			for i in n:
				var q := [at.call(k, i), at.call(k + 1, i), at.call(k + 1, i + 1), at.call(k, i + 1)]
				var lit := cos(TAU * (i + 0.5) / n - 0.7)
				var line := 2 + (1 if RiseFx.odd(i * 5 + kind) > 0.6 else 0) - (1 if RiseFx.odd(i * 9 + kind) > 0.7 else 0)
				var col := paint("76809C" if lit > 0.0 else "56648C")
				if k >= line:
					col = paint("FFFFFF" if lit > 0.0 else "A8C8F4", 0.12)
				if k == 4 and lit > -0.2:
					col = paint("FFE2B4", 0.3)
				if k == 4:
					q.remove_at(2)
				PropFx.face(st, q, col))


## A block of packed snow broken off a slope, around its middle.
static func slab() -> ArrayMesh:
	return PropFx.made("w_slab", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.05, 0), Vector3(0.9, 0.34, 0.66), paint("FFFFFF", 0.14), 0.86)
		PropFx.box(st, Vector3(0.03, -0.16, 0), Vector3(0.84, 0.16, 0.6), paint("A8C8F4", 0.1), 1.06)
		PropFx.box(st, Vector3(-0.28, 0.24, 0.05), Vector3(0.36, 0.14, 0.42), paint("FFFFFF", 0.14), 0.7))


## The small orange flag on its pole, one unit tall, flying toward +X.
static func flag() -> ArrayMesh:
	return PropFx.made("w_flag", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.022, 0.0, paint("E9DFC8")], [0.018, 1.0, paint("FFD84A", 0.5)], [0.034, 1.02, paint("FFD84A", 0.5)], [0.0, 1.06, paint("FFD84A", 0.5)]], 7)
		for i in 4:
			var z := 0.03 * sin(i * 1.7)
			PropFx.box(st, Vector3(0.07 + 0.12 * i, 0.82, z), Vector3(0.125, 0.3 - 0.03 * i, 0.02), paint("FFA02E", 0.2))
			PropFx.box(st, Vector3(0.07 + 0.12 * i, 0.82, z), Vector3(0.125, 0.07, 0.028), paint("FFFFFF", 0.2)))


# --------------------------------------------------------------- helpers

## Pieces of `mesh` drawn in from a ring `r` wide to `y` over the middle,
## winding as they come.
static func gather(root: Node3D, mesh: Mesh, count: int, r: float, size: float, life: float, y: float, delay := 0.0, whirl := 1.8) -> void:
	PropFx.play(root, mesh, count, life + delay, r + y + 1.0, func(i: int, t: float) -> Transform3D:
		var k := clampf((t - delay - 0.06 * RiseFx.odd(i * 3)) / (life * 0.94), 0.0, 1.0)
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var u := k * k
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 5)) / count + whirl * u
		var out := lerpf(r * (0.85 + 0.3 * RiseFx.odd(i * 7)), 0.12, u)
		var big := size * (0.7 + 0.6 * RiseFx.odd(i * 11)) * minf(k / 0.15, 1.0) * (1.0 - 0.6 * u)
		return Transform3D(Basis(Vector3(0.4, 1, 0.2).normalized(), i + t * 7.0) * Basis.from_scale(Vector3.ONE * big), Vector3(sin(a) * out, lerpf(0.15, y, u) + 0.5 * sin(PI * k), cos(a) * out)))


## Pieces that circle `root` for as long as it lasts, those in front lower and
## smaller so whoever is inside stays in sight.
static func wear(root: Node3D, mesh: Mesh, count: int, r: float, size: float, rate := 0.7, turn := 0.0, high := 0.0) -> void:
	PropFx.play(root, mesh, count, 600.0, r * 2.5 + 2.0, func(i: int, t: float) -> Transform3D:
		var k := 1.0 - pow(1.0 - clampf((t - 0.03 * i) / 0.28, 0.0, 1.0), 3.0)
		var a := turn + TAU * i / count + rate * t
		var near := maxf(cos(a), 0.0)
		var out := lerpf(r * 1.9, r, k)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3.ONE * size * (1.0 - 0.38 * near) * maxf(k, 0.02)), Vector3(sin(a) * out, high * (1.0 - 0.5 * near) + 0.04 * sin(t * 2.0 + i), cos(a) * out)))


## `mesh` falling out of the sky onto `spots`, each [where, size, when it
## lands], `turns` radians on the way, and lying there until `life` is up.
static func drop(root: Node3D, mesh: Mesh, spots: Array, high: float, secs: float, life: float, turns := 4.0) -> void:
	PropFx.play(root, mesh, spots.size(), life, high + 6.0, func(i: int, t: float) -> Transform3D:
		var s: Array = spots[i]
		var k := clampf((t - float(s[2]) + secs) / secs, 0.0, 1.0)
		if k <= 0.0:
			return PropFx.GONE
		var at: Vector3 = s[0]
		var end := clampf((life - t) / 0.25, 0.0, 1.0)
		return Transform3D(Basis(Vector3(1, 0.4, 0.2).normalized(), (1.0 - k) * turns) * Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3.ONE * float(s[1]) * end), at + Vector3(0.0, high * (1.0 - k * k), 0.0)))


static func hoops(root: Node3D, colors: Array, r: float, life: float, swell: Vector2, width: float, heights: Array, delay := 0.0) -> void:
	var out := []
	for i in heights.size():
		out.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.07 * i)), Vector3(0, heights[i], 0)), delay + 0.03 * i, width])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0})
