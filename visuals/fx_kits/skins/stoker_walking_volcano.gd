extends "res://visuals/fx_kits/stoker.gd"
## Walking Volcano (Stoker, Flagship): basalt columns that rise and sink, seams
## of gold rock in the floor and slow falling ash. The stone is there from the
## start; the seams open with the second form, and the third erupts.

const Wild := preload("res://visuals/wild_shapes.gd")
const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const LAVA_GOLD := ["C8740A", "FFA824", "FFF0B4"]
const WHITE_HOT := ["E08A10", "FFC448", "FFF8DC"]
const BASALT := [Color("24211F"), Color("6E675F")]
const ASHES := [Color("4A4540"), Color("C4BCB0")]
const FLAKE := Color("B8B0A4")


func _init() -> void:
	super()
	fire = LAVA_GOLD
	hot = WHITE_HOT
	steam = [Color("8A8278"), Color("E8E2D6")]
	scorch = [Color(0.10, 0.09, 0.08, 0.72), Color(0.07, 0.06, 0.06, 0.55)]


## A six-sided column one unit tall and about one wide, its top cut at a slant.
static func column() -> ArrayMesh:
	return RiseFx._made("basalt_column", func(st: SurfaceTool) -> void:
		var foot := []
		var top := []
		for i in 6:
			var a := TAU * i / 6.0
			foot.append(Vector3(cos(a) * 0.5, 0, sin(a) * 0.5))
			top.append(Vector3(cos(a) * 0.47, 0.96 + 0.05 * cos(a - 0.6), sin(a) * 0.47))
		for i in 6:
			var j := (i + 1) % 6
			RiseFx._face(st, [foot[i], foot[j], top[j], top[i]])
		RiseFx._face(st, [top[0], top[1], top[2], top[3], top[4], top[5]]))


## Columns out of the floor. From the second form their caps glow at the edge.
static func columns(root: Node3D, pieces: Array, life: float, f: int) -> void:
	RiseFx.up(root, column(), BASALT[0], BASALT[1] if f == 1 else Color("E87E0C"), pieces, life, 0.1 if f == 1 else 0.35 + 0.15 * f, 0.0 if f == 1 else 0.93)


## Clusters: three columns of uneven height at each place of a ring.
static func cluster(count: int, r: float, wide: float, tall: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		var side := Vector3(way.z, 0, -way.x)
		# The ones toward the camera stay low.
		var low := 0.5 if way.z > 0.4 else 1.0
		for k in 3:
			var high: float = tall * low * [1.0, 0.68, 0.46][k] * (0.75 + 0.5 * RiseFx.odd(i * 3 + k))
			out.append([Transform3D(Basis.from_scale(Vector3(wide, high, wide)), way * (r + 0.02 * k) + side * wide * 0.88 * [0.0, 1.0, -1.0][k] + way * wide * 0.3 * k), delay + 0.015 * i + 0.03 * k])
	return out


## Slow flakes coming down over a disc `r` wide.
static func ash(root: Node3D, count: int, r: float, high := 2.4, life := 1.6) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": FLAKE, "size": 0.055, "amount": count, "life": life, "ring": [0.0, r], "dir": Vector3.DOWN, "spread": 25.0,
		"speed": 0.55, "gravity": Vector3(0.12, -0.5, 0), "pos": Vector3(0, high, 0), "once": true})


static func stones(root: Node3D, count: int, at: Vector3, f: int, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), BASALT[0], BASALT[1] if f == 1 else Color(LAVA_GOLD[1]), count, at,
		{"size": 0.15, "out": 2.6, "up": 3.4, "life": 0.8, "heat": 0.05 if f == 1 else 0.8, "metal": 0.0, "rough": 0.95}.merged(opts, true))


static func seams(root: Node3D, n: int, r0: float, r1: float, life: float, width := 0.16, delay := 0.0) -> void:
	FireRock.crack(root, E.star(n, r0, r1, delay), life, width, LAVA_GOLD)


static func grit(root: Node3D, count: int, r: float, size: float, out: float, delay := 0.0) -> void:
	PuffFx.burst(root, ASHES[0], ASHES[1], PuffFx.ring(count, r, size, out, 0.6, delay), 0.8, 0.45)


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := E.form(rec)
	match rec.ground:
		"shovel_arc":
			columns(root, RiseFx.ring(4 + f, 0.72 * sc, Vector3(0.3, 0.42 + 0.1 * f, 0.3) * sc, 0.12, 0.0, 0.5), 0.55, f)
			if f > 1:
				FlameFx.light(root, fire, FlameFx.ring(2 + f, 0.45 * sc, 0.5, 0.7 * sc), 0.35)
			grit(root, 5, 0.6 * sc, 0.45 * sc, 1.0)
		"coal_bed":
			stones(root, 5 + 2 * f, Vector3(0, 0.2, 0), f, {"ring": 0.4 * sc, "out": 1.4})
			if f > 1:
				seams(root, 4, 0.2 * sc, 0.9 * sc, 0.5, 0.12)
		"steam_vent":
			# The mountain breathes out, and the floor lets go of his feet.
			PuffFx.burst(root, steam[0], steam[1], PuffFx.ring(10 + 3 * f, 0.6 * sc, 0.7, 2.6, 0.7), 1.0, 0.55)
			columns(root, RiseFx.ring(5 + 2 * f, 0.95 * sc, Vector3(0.3, 0.3, 0.3) * sc, 0.2, 0.0, 0.6), 0.5, f)
			ash(root, 10 + 8 * f, 1.6 * sc)
			if f > 1:
				seams(root, 4 + f, 0.3 * sc, 1.3 * sc, 0.6, 0.12)
		"furnace_grate":
			_erupt(root, sc, f)
		_:
			columns(root, RiseFx.ring(3 + f, 0.55 * sc, Vector3(0.22, 0.3, 0.22) * sc, 0.1, 0.0, 0.5), 0.5, f)


## Burn The Pile: a crown of basalt shoots up round him. The second form
## splits the floor between, and the third throws the mountain's own fire.
func _erupt(root: Node3D, sc: float, f: int) -> void:
	columns(root, cluster(5 + f, 1.15 * sc, 0.30 * sc, (0.85 + 0.25 * f) * sc), 1.1 + 0.1 * f, f)
	stones(root, 8 + 6 * f, Vector3(0, 0.3, 0), f, {"ring": 0.5 * sc, "up": 4.6 + f, "life": 1.1})
	grit(root, 8 + 2 * f, 0.9 * sc, 0.8 * sc, 2.2)
	ash(root, 16 + 14 * f, 2.2 * sc, 3.0, 1.8)
	FlameFx.light(root, hot if f > 1 else fire, FlameFx.ring(2 + f, 0.35 * sc, 0.7 * sc, (0.9 + 0.45 * f) * sc, 0.25), 0.6)
	if f > 1:
		seams(root, 6 + 2 * f, 0.4 * sc, (1.5 + 0.3 * f) * sc, 1.1, 0.18, 0.05)
		FlameFx.light(root, fire, FlameFx.ring(8, 0.85 * sc, 0.7, 0.9 * sc, 0.32), 0.8)
	if f > 2:
		MoltenFx.drops(root, 26, Vector3(0, 2.2 * sc, -0.2), 0.2, 2.4, 6.4, 0.16, 1.3, 0.12)
		E.ring_out(root, hot, 1.7 * sc, 2, 0.6, 0.2, 0.08)
		PuffFx.burst(root, Color("2A2624"), Color("8A7F74"), PuffFx.ring(8, 0.35 * sc, 1.0 * sc, 0.8, 3.0, 0.15), 1.3, 0.6)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "coal_bed":
		return
	var f := E.form(rec)
	var way := AbilityFx.aim_dir(ev, u)
	stones(root, 12 + 4 * f, way * 0.7 + Vector3(0, 1.0, 0), f, {"aim": way, "out": 6.5, "up": 2.4, "size": 0.17, "life": 0.55, "ring": 0.2})
	if f > 2:
		MoltenFx.drops(root, 10, way * 0.7 + Vector3(0, 1.1, 0), 0.15, 0.8, 1.6, 0.13, 0.7, 0.0, way * 5.0)


## Scatter Coals: a floor of low basalt columns, some still hot, with seams
## between them and ash coming down.
func _strew(glow: Bed, spots: Array, z) -> void:
	var f := SkinKit.form_shown("stoker", z.caster if is_instance_valid(z.caster) else z)
	var life := maxf(z.left, 0.5)
	var cold := []
	var warm := []
	for i in spots.size():
		var big := 0.26 + 0.16 * RiseFx.odd(i + 11)
		var piece := [Transform3D(Basis(Vector3.UP, i * 0.7) * Basis.from_scale(Vector3(big, 0.10 + 0.16 * RiseFx.odd(i * 3), big)), spots[i] - Vector3(0, 0.05, 0)), 0.006 * i]
		(warm if i % 3 == 1 else cold).append(piece)
	RiseFx.up(glow, column(), BASALT[0], BASALT[1], cold, life, 0.08)
	RiseFx.up(glow, column(), Color("5A2E0A"), Color("FFB43A"), warm, life, 1.1 + 0.5 * f)
	if f > 1:
		var lines := []
		for i in 3 + 2 * f:
			var a: Vector3 = spots[(i * 9 + 1) % spots.size()]
			var b: Vector3 = spots[(i * 9 + 16) % spots.size()]
			lines.append([a, b, 0.05 * i])
		FireRock.crack(glow, lines, life, 0.13, LAVA_GOLD)
	for i in 1 + f:
		var over := Node3D.new()
		over.position = spots[(i * 13 + 5) % spots.size()]
		glow.add_child(over)
		ash(over, 9, 1.0, 1.8, 1.8)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var f := SkinKit.form_shown("stoker", src) if rec.get("skin_form") == null else E.form(rec)
	if f > 1:
		super(root, rec, sc, u, src)
	if rec.ground != "shovel_arc":
		return
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	columns(feet, RiseFx.ring(3 + f, 0.6 * sc, Vector3(0.26, 0.5 + 0.12 * f, 0.26) * sc, 0.18, 0.0, 0.5), 0.55, f)
	stones(root, 4 + 2 * f, Vector3.ZERO, f, {"deck": -0.95 * sc, "life": 0.6})


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	_form = E.form(rec)
	super(what, ev, u, target, root, rec)
	if what == "coal":
		columns(root, RiseFx.ring(3, 0.3, Vector3(0.2, 0.32, 0.2), 0.1, 0.0, 0.5), 0.5, _form)


## The form the swing being drawn is in.
var _form := 1


## The flat swing: columns stand up behind the blade one after another, as far
## as it reaches. The fire on them comes with the later forms.
func _swing(root: Node3D, reach: float, dir: Vector3, share: float) -> void:
	var f := _form
	root.rotation.y = atan2(dir.x, dir.z)
	var half := deg_to_rad(70.0)
	var cut := Node3D.new()
	cut.position.y = 0.85
	root.add_child(cut)
	var steel: Array = [Color("6A5F54"), Color("C8BCA8"), Color("FFF6E4")]
	RibbonFx.slash(cut, steel if f == 1 else fire, reach, reach * 0.5, half, -half, 0.10, 0.06, 0.26)
	if f > 1 and share > 0.9:
		RibbonFx.slash(cut, hot, reach * 0.98, reach * 0.18, half, -half, 0.10, 0.06, 0.22).position.y = 0.03
	var row := []
	var tongues := []
	var lines := []
	var n := 7 + 2 * f
	for i in n:
		var at := (i + 0.5) / n
		var a := lerpf(half * 0.92, -half * 0.92, at)
		var way := Vector3(sin(a), 0, cos(a))
		var wide := 0.30 + 0.08 * RiseFx.odd(i * 5)
		var high := (0.34 + 0.12 * f + 0.3 * RiseFx.odd(i * 3)) * (0.6 + 0.4 * share)
		row.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(wide, high, wide)), way * reach * (0.84 if i % 2 == 0 else 0.66)), 0.03 + 0.10 * at])
		if i % 2 == 0:
			tongues.append([way * reach * 0.8, 0.55, (0.6 + 0.5 * RiseFx.odd(i)) * (0.55 + 0.45 * share), 0.03 + 0.09 * at, (Vector3.UP + way * 0.4).normalized()])
			lines.append([way * reach * 0.2, way * reach * 0.86, 0.02 + 0.08 * at])
	columns(root, row, 0.55, f)
	if f > 1:
		FlameFx.light(root, fire, tongues, 0.5, Vector2(sin(half) * reach * 0.7, reach * 0.45))
		FireRock.crack(root, lines, 0.55, 0.13, LAVA_GOLD)
	stones(root, 5 + 3 * f, Vector3(0, 0.3, reach * 0.5), f, {"aim": Vector3.BACK, "out": 2.4, "ring": 0.6, "life": 0.6})
	if f > 2:
		MoltenFx.drops(root, 12, Vector3(0, 0.7, reach * 0.55), 0.5, 1.6, 2.6, 0.12, 0.7)


## Basic attack: a stone blade, then one that leaves a seam of light.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := E.form(rec)
	var reach := clampf(gap + 0.2, 1.4, 2.3)
	RibbonFx.slash(root, [Color("6A5F54"), Color("C8BCA8"), Color("FFF6E4")] if f == 1 else fire, reach, reach * (0.24 + 0.05 * f), 0.95, -0.95, 0.09, 0.03, 0.2)
	stones(root, 2 + 2 * f, Vector3(0, 0, reach * 0.8), f, {"size": 0.09, "out": 1.6, "up": 1.6, "life": 0.5, "deck": -0.9})
	if f > 2:
		FireRock.embers(root, 8, 0.4, Vector3(0, 0, reach * 0.8), {"speed": 2.2, "life": 0.5})
	return true


## The mouth of the cone, and the hearth in its back.
func _pile(m) -> Array:
	var f: int = m.form
	var tall := 0.5 + 0.35 * f
	return [_flames(m, m._crater, [[Vector3(0, -0.05, 0.02), 0.26 + 0.08 * f, tall, 0.0], [Vector3(0.05, -0.04, 0.03), 0.24, tall * 0.65, 0.0], [Vector3(-0.05, -0.04, 0), 0.24, tall * 0.75, 0.0]]),
		_flames(m, m._fire, [[Vector3(0, -0.12, -0.08), 0.36, 0.6, 0.0, Vector3(0, 0.7, -0.7)], [Vector3(0.09, -0.08, -0.08), 0.24, 0.42, 0.0, Vector3(0.3, 0.7, -0.6)], [Vector3(-0.09, -0.08, -0.08), 0.24, 0.42, 0.0, Vector3(-0.3, 0.7, -0.6)]])]


# ------------------------------------------------------------- departures

## The island has gone under (the model's own recall): the ring of water closes
## over it, and steam comes up where the mountain was.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	var foam := [Color("8FA39C"), Color("DCE8E0"), Color("FFFFFF")]
	var rings := []
	for i in 2 + f:
		rings.append([Transform3D(Basis.from_scale(Vector3(1.6, 1, 1.6) * sc), Vector3(0, 0.06, 0)), 0.14 * i, 0.16])
	StrandFx.up(root, StrandFx.hoop(), foam, rings, 0.9, {"swell": Vector2(0.1, 1.0), "taper": 0.0, "strength": 0.7})
	PuffFx.burst(root, steam[0], steam[1], PuffFx.ring(8 + 2 * f, 0.45 * sc, 0.6 * sc, 0.7, 1.4), 1.2, 0.45)
	if f > 1:
		ash(root, 8 * f, 1.3 * sc, 2.2)
	return true


## Where the smoke leaves the heap he falls into, when there is no body to ask.
const MOUTH := Vector3(-0.12, 0.66, -0.24)


## The heap: columns packed round his crater at `mouth`, lower and lower to the floor.
static func low_cone(sc: float, mouth: Vector3) -> Array:
	var out := []
	for ring: Array in [[4, 0.17, 0.27, 0.62], [8, 0.42, 0.29, 0.40], [11, 0.62, 0.27, 0.18]]:
		for i: int in ring[0]:
			var odd: float = RiseFx.odd(i * 7 + int(ring[0]))
			var a := TAU * (i + 0.4 * odd) / float(ring[0])
			var at := Vector3(sin(a), 0, cos(a)) * float(ring[1]) * sc + Vector3(mouth.x, 0, mouth.z) * (1.2 - float(ring[1]))
			var size := Vector3(float(ring[2]), float(ring[3]) * (0.8 + 0.4 * odd), float(ring[2]))
			out.append([Transform3D(Basis(Vector3.UP, odd * 1.3) * Basis.from_scale(size * sc), at), 0.0])
	return out


## He has broken off in columns down to a low cone. What stays when he is gone:
## that cone, a last seam or two, and one thread of smoke.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	var who := Wild.body(root)
	for i in 3:
		MomentKit.later(root, [0.62, 0.95, 1.2][i], func() -> void:
			stones(root, 4 + f, Vector3([0.4, -0.4, 0.0][i], 0.9 - 0.25 * i, -0.1) * sc, 1, {"out": 1.3, "up": 0.6, "size": 0.16 * sc})
			grit(root, 5, 0.5 * sc, 0.4 * sc, 0.8))
	MomentKit.later(root, E.AFTER, func() -> void:
		var mouth := Wild.lies(root, who, func(m) -> Node3D: return m.get("_crater"), Transform3D(Basis(), MOUTH * sc)).origin
		# The same stone as his: pale in the first form, burned black after it.
		RiseFx.up(root, column(), BASALT[0] if f == 1 else Color("070607"), Color("837E79") if f == 1 else Color("2C2729"), low_cone(sc, mouth), 1.6, 0.05)
		if f > 1:
			seams(root, 3 + f, 0.6 * sc, 1.2 * sc, 1.2, 0.12)
		var thread := []
		for i in 9:
			thread.append([mouth + Vector3(0.03 * sin(i * 1.7), 0, 0), Vector3(0.05, 0.85, 0), 0.22 + 0.02 * i, 0.10 * i])
		PuffFx.burst(root, ASHES[0], ASHES[1], thread, 1.0, 0.5, {"drag": 0.2}))
	return true
