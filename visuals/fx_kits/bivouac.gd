extends FxKit
## Bivouac's effects: foam that swells and sets, canvas cushions that pop up
## full of air, and the air hissing back out. Timing and warnings are in
## visuals/bivouac_fx.gd, which calls in here for the soft things.

const FOAM := Color("FFF8E8")
const WET := Color("C9B893")
const CANVAS := Color("EFD9A0")
const FOLD := Color("A98D58")
const AIR := [Color("C8C2B4"), Color("FFFDF4")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/bivouac.gdshader")
	grounds = ["pressure", "seal", "patchwork", "bounce", "canvas", "dent", "valve"]
	shapes = ["foam"]


## A fat square canvas cushion, one unit tall and wide, drawn in at its corners
## and round the seam at half height.
static func cushion() -> ArrayMesh:
	return RiseFx._made("cushion", func(st: SurfaceTool) -> void:
		var at := func(i: int, k: int) -> Vector3:
			var a := TAU * i / 20.0
			var e := PI * (k / 8.0 - 0.5)
			var square := pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0)
			var wide := 0.5 / pow(square, 0.25) * (1.0 + 0.14 * pow(absf(sin(a * 2.0)), 3.0) * cos(e))
			var fat := pow(maxf(cos(e), 0.0), 0.55) - 0.07 * exp(-e * e * 30.0)
			return Vector3(cos(a) * wide * fat, 0.5 + 0.5 * sin(e) * (1.0 - 0.18 * cos(e) * pow(absf(sin(a * 2.0)), 2.0)), sin(a) * wide * fat)
		for i in 20:
			for k in 8:
				var face := [at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1)]
				# The top and bottom rows end in a point.
				if k == 0:
					face.remove_at(1)
				elif k == 7:
					face.remove_at(2)
				RiseFx._face(st, face)
		# Cloth, not a cut stone.
		st.generate_normals())


## Cushions that pop up in a ring `r` wide and sag again.
static func cushions(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, cushion(), FOLD, CANVAS, RiseFx.ring(count, r, size, 0.25, delay, 0.15), life, 0.08)


## Air let out along the deck, from `r` outward.
static func vent(root: Node3D, count: int, r: float, size: float, out: float, up := 0.4, delay := 0.0) -> void:
	PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(count, r, size, out, up, delay), 0.75, 0.6, {"drag": 4.5})


## A hard jet of air from `at` toward `way`: fast, narrow, spreading as it slows.
static func jet(root: Node3D, at: Vector3, way: Vector3, size: float, secs := 0.4) -> void:
	var puffs := []
	for i in 9:
		var spread := Vector3(RiseFx.odd(i * 3) - 0.5, RiseFx.odd(i * 5) - 0.5, RiseFx.odd(i * 7) - 0.5) * 0.35
		puffs.append([at, (way + spread) * (5.0 + 2.0 * RiseFx.odd(i)), size * (0.6 + 0.5 * RiseFx.odd(i * 11)), secs * i / 9.0])
	PuffFx.burst(root, AIR[0], AIR[1], puffs, 0.55, 0.65, {"drag": 5.0, "grow": 2.6})


## Foam sprayed `length` m along +Z: a fat wet stream that lands and swells.
static func spray(root: Node3D, length: float, width: float) -> void:
	var puffs := []
	var n := 30
	for i in n:
		var u := (i + 0.5) / n
		var side := (RiseFx.odd(i * 3) - 0.5) * width * (0.35 + 0.55 * u)
		puffs.append([Vector3(side, lerpf(1.0, 0.35, u), 0.5 + u * (length - 0.6)), Vector3(side * 0.6, 0.4 - 0.6 * RiseFx.odd(i), 2.2),
			0.42 + 0.3 * RiseFx.odd(i * 7), 0.2 * u])
	PuffFx.burst(root, WET, FOAM, puffs, 0.65, 0.95, {"dense": 0.7, "grow": 1.7, "rise": -0.5})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"seal":
			vent(root, 8, 0.4 * sc, 0.55 * sc, 1.6, 0.7)
		"patchwork":
			cushions(root, 6, 0.75 * sc, Vector3(0.5, 0.34, 0.5) * sc, 0.6)
			vent(root, 8, 0.6 * sc, 0.5 * sc, 1.8, 0.5)
		"bounce":
			cushions(root, 7, 0.55 * sc, Vector3(0.62, 0.5, 0.62) * sc, 0.45)
		"canvas":
			# The canister lets go: air blasts out all around him.
			for i in 5:
				var a := TAU * (i + 0.5) / 5.0
				jet(root, Vector3(0, 1.0 * sc, 0), Vector3(cos(a), 0.35, sin(a)), 0.6 * sc)
			vent(root, 12, 0.5 * sc, 0.8 * sc, 3.6, 0.6)
		"valve":
			for x in [-1.0, 1.0]:
				jet(root, Vector3(0.35 * x, 1.45, 0) * sc, Vector3(x, 0.55, 0.15), 0.42 * sc)
		_:
			# The suit fills up: seams snap tight and the valves blow off.
			var hoops := []
			for i in 4:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.62 * sc), Vector3(0, 0.35 + 0.38 * i, 0) * sc), 0.05 * i, 0.2 * sc])
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.accent), hoops, 0.6, {"taper": 0.0, "swell": Vector2(0.8, 1.25)})
			for x in [-1.0, 1.0]:
				jet(root, Vector3(0.3 * x, 1.5, 0) * sc, Vector3(x * 0.8, 0.8, 0.1), 0.34 * sc, 0.25)


## Patch's bubble gives out: the skin tears and the air rushes off it.
func moment(what: String, _ev: Dictionary, _u, _target, root: Node3D, rec: Dictionary) -> void:
	if what != "bubble_pop":
		return
	vent(root, 12, 0.8, 0.6, 2.8, 1.0)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(0, 1.0, 0)), 0.0, 0.3], [Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.5, 0)), 0.05, 0.2]], 0.35, {"swell": Vector2(0.65, 1.2), "taper": 0.0})
	for i in 3:
		var a := TAU * (i + 0.2) / 3.0
		jet(root, Vector3(cos(a) * 0.6, 1.1, sin(a) * 0.6), Vector3(cos(a), 0.4, sin(a)), 0.45)


## Burst Seal's glob: wet foam boiling over itself.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var puffs := []
	for i in 12:
		var a := i * 2.4
		var back := RiseFx.odd(i * 3)
		puffs.append([Vector3(cos(a) * 0.3 * w * (1.0 - 0.5 * back), sin(a) * 0.28 * w, w * (0.35 - 1.1 * back)), Vector3.ZERO, w * (0.62 - 0.25 * back), 0.0])
	PuffFx.burst(node, WET, FOAM, puffs, 2.5, 1.0, {"dense": 0.75, "grow": 1.3, "rise": 0.0})


## The hop itself: only the air he leaves behind.
func dash(u, _rec: Dictionary) -> bool:
	var t := PuffFx.trail(u, AIR[0], AIR[1], 0.55)
	if t != null:
		t.size = 0.5
		t.count = 2
		t.dashing = true
	return true
