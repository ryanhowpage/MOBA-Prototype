extends "res://visuals/fx_kits/matriarch.gd"
## Coral Reef (Matriarch): she carries the sea with her. Water runs where the
## dust did, coral grows out of the floor and crumbles again, schools of small
## fish dart away, and a herd of sea elephants made of water runs in her
## Stampede. Presentation only: reach, timing and team lines are her own.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const HERD_WATER := preload("res://visuals/fx_kits/skins/matriarch_reef_herd.gdshader")
## Pale green water, far from blue: deep, lit, foam.
const WATER := [Color("3E6460"), Color("A4CCC4"), Color("F6FFFA")]
const ORANGE := Color("FFB04E")
const VIOLET := Color("B486E4")
const BONE := Color("F2EADC")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/matriarch_coral_reef.gdshader")
	night = [Color("4C6E6A"), Color("B2D6CE"), Color("FFFFFF")]
	sound = [Color("5A3F86"), Color("C39AEE"), Color("FFF2E2")]
	gold = [Color("8A5A20"), Color("FFC87A"), Color("FFF6E6")]


# -------------------------------------------------------------- the reef

## Branching coral one unit tall: 0 violet, 1 orange, 2 bone white.
static func coral(kind: int) -> ArrayMesh:
	return [Deep.coral(Color("5C3C86"), Color("D6B0F6"), 0.35), Deep.coral(Color("9A5420"), Color("FFC884"), 0.35), Deep.coral(Color("B8AC9C"), Color("FFFFFF"), 0.25)][kind]


## A sea fan one unit tall: ribs that fork, with a net of coral between them.
static func fan(kind: int) -> ArrayMesh:
	return PropFx.made("reef_fan%d" % kind, func(st: SurfaceTool) -> void:
		var low := Color(["5C3C86", "9A5420"][kind])
		var high := Color(["D6B0F6", "FFC884"][kind])
		var tint := func(v: float, lit := 0.0) -> Color: return Color(low.lerp(high, clampf(v, 0.0, 1.0)), lit)
		Wild.stem(st, [Vector3.ZERO, Vector3(0.01, 0.12, 0), Vector3(0, 0.26, 0)], 0.055, 0.04, tint.call(0.0), tint.call(0.25), 6)
		for i in 9:
			var a := (i - 4) * 0.27
			var far := 0.76 * (1.0 - 0.02 * (i - 4) * (i - 4))
			var foot := Vector3(0, 0.2, 0)
			var tip := foot + Vector3(sin(a) * far, cos(a) * far, 0.10 * sin(a * 3.0))
			Wild.stem(st, [foot, foot.lerp(tip, 0.5) + Vector3(0.03 * sin(i * 2.0), 0, 0.03), tip], 0.03, 0.012, tint.call(0.2), tint.call(1.0, 0.35), 5)
		for k in 5:
			var share := 0.38 + 0.14 * k
			var arc := []
			for i in 17:
				var a := (i - 8) * 0.135
				arc.append(Vector3(0, 0.2, 0) + Vector3(sin(a), cos(a), 0) * 0.76 * share * (1.0 - 0.004 * (i - 8) * (i - 8)) + Vector3(0, 0.012 * (i % 2), 0.03))
			Wild.stem(st, arc, 0.011, 0.011, tint.call(share), tint.call(share), 4))


static func fish(kind: int) -> ArrayMesh:
	return Deep.fish([Color("F08A2A"), Color("8A5CC8"), Color("F0D9A0")][kind], [Color("FFF0D6"), Color("FFD27A"), Color("FFFFFF")][kind])


## Fish that dart away on all sides.
static func startle(root: Node3D, count: int, at: Vector3, far: float, size: float, life := 0.8, delay := 0.0) -> void:
	for k in 3:
		Deep.scatter(root, fish(k), maxi(count / 3, 1), at + Vector3(0, 0.12 * k, 0), far * (0.8 + 0.15 * k), size, life, delay + 0.03 * k)


## Fish that swim round together.
static func school(root: Node3D, count: int, r: float, y: float, size: float, life: float, laps := 0.45, delay := 0.0) -> void:
	for k in 3:
		Deep.circle(root, fish(k), maxi(count / 3, 1), r * (0.86 + 0.14 * k), y + 0.14 * k, Vector3.ONE * size, life, {"laps": laps, "nose": true, "spread": 0.4, "bob": 0.08, "turn": k * 0.7, "from": 1.5, "delay": delay})


static func bubbles(root: Node3D, count: int, r: float, high := 1.6, life := 1.1, size := 0.15) -> void:
	Sea.bubbles(root, Color("E4F6F0"), count, r, high, life, size)


## Coral that grows at `pieces` and crumbles when its time is up.
static func grow(root: Node3D, pieces: Array, life: float) -> void:
	var bits := []
	for k in 4:
		var mine := []
		for i in pieces.size():
			if i % 4 == k:
				mine.append(pieces[i])
				bits.append((pieces[i][0] as Transform3D).origin)
		if not mine.is_empty():
			Wild.stand(root, [coral(0), fan(1), coral(1), fan(0)][k], mine, life, {}, 0.05, 0.22)
	var last := maxf(life - 0.16, 0.1)
	for i in mini(bits.size(), 6):
		Wild.scatter(root, coral(2), 2, bits[i] + Vector3(0, 0.2, 0), 0.9, 1.4, 0.16, 0.55, last)


# --------------------------------------------------------------- her pieces

## Spray and fine mist.
func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, WATER[1].lerp(WATER[0], 0.25), WATER[2], puffs, life, thick * 0.6, {"dense": 0.15, "rise": 0.3, "glow": 0.15})


## Sand off the sea floor.
func _earth(root: Node3D, puffs: Array, life := 0.7, thick := 0.5) -> void:
	PuffFx.burst(root, Color("A08A68"), Color("F0E2C4"), puffs, life, thick, {"dense": 0.25, "rise": 0.2})


func _stars(root: Node3D, count: int, at: Vector3, ring: float, _speed := 1.2, life := 0.9) -> void:
	var p := Sea.bubbles(root, Color("E4F6F0"), count, ring, 1.2, life, 0.13)
	p.position += at


func _slabs(root: Node3D, pieces: Array, life: float) -> void:
	var up := []
	for i in pieces.size():
		var at: Transform3D = pieces[i][0]
		up.append([Transform3D(at.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * at.basis.get_scale().y * 1.7), at.origin), pieces[i][1]])
	grow(root, up, life + 0.3)


func _chips(root: Node3D, count: int, at: Vector3, way: Vector3) -> void:
	# A school goes with the kick.
	for k in 3:
		PropFx.play(root, fish(k), maxi(count / 3, 2), 0.75, 7.0, func(i: int, t: float) -> Transform3D:
			var u := (t - 0.1 - 0.02 * i) / 0.6
			if u <= 0.0 or u >= 1.0:
				return PropFx.GONE
			var a := (i * 3 + k - 4) * 0.13
			var d := way.rotated(Vector3.UP, a)
			var p := at + d * 3.2 * (1.0 - (1.0 - u) * (1.0 - u)) + Vector3(0, 0.15 * sin(t * 9.0 + i) + 0.35 * RiseFx.odd(i * 3 + k), 0)
			return Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.UP, 0.35 * sin(t * 24.0 + i)) * Basis.from_scale(Vector3.ONE * 0.42 * clampf(u / 0.15, 0.001, 1.0) * clampf((1.0 - u) / 0.3, 0.001, 1.0)), p))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	super(root, rec, sc)
	match rec.ground:
		"chase":
			bubbles(root, 16, 0.9 * sc)
			startle(root, 6, Vector3(0, 1.1, 0) * sc, 1.4 * sc, 0.32 * sc)
		"hind_kick", "ride":
			Sea.splash(root, WATER, Vector3(0, 0.1, 0), 1.1 * sc, 14)
			Sea.pool(root, WATER, 1.3 * sc, 0.7)
		"trumpet":
			Sea.pool(root, WATER, 1.5 * sc, 1.0)
			bubbles(root, 14, 1.0 * sc)
		"stampede":
			Sea.pool(root, WATER, 2.0 * sc, 1.0)
			Sea.splash(root, WATER, Vector3(0, 0.1, 0), 1.5 * sc, 20)
			TideFx.wave(root, WATER, 0.7 * sc, 2.3 * sc, 0.8 * sc, 0.6)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	super(what, ev, u, target, root, rec)
	match what:
		"kick":
			var here := root.global_position
			var way := Vector3(float(ev.get("px", here.x)) - here.x, 0, float(ev.get("pz", here.z + 1.0)) - here.z).normalized()
			Sea.splash(root, WATER, way * 1.1, 1.3, 16, 0.08)
			bubbles(root, 14, 1.2)
		"call":
			# Her song: two waves run out and the reef answers it.
			var r := float(ev.get("r", 3.0))
			Sea.pool(root, WATER, r * 0.98, 1.0)
			TideFx.wave(root, WATER, r * 0.2, r * 0.96, 0.75, 0.6)
			startle(root, 15, Vector3(0, 0.5, 0), r * 0.85, 0.42, 0.85, 0.05)
			bubbles(root, 30, r * 0.85, 2.0, 1.3, 0.18)
		"lift":
			var on: Node3D = AbilityFx.attach_root(target, 1.3) if target != null else null
			if on != null:
				school(on, 9, 0.85, 0.8, 0.3, 1.2, 0.8)
				bubbles(on, 14, 0.7)
		"ram":
			Sea.splash(root, WATER, Vector3(0, 0.8, 0.2), 0.8, 10)
			startle(root, 3, Vector3(0, 0.9, 0), 1.2, 0.3, 0.55)


## She wades: water thrown to both sides, and coral where each foot came down.
func dash(u, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	GearFx.wake(u, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		var side := Vector3.UP.cross(way)
		var out := 1.0 if n % 2 == 0 else -1.0
		Sea.pool(root, WATER, 0.85, 0.9)
		_dust(root, [[side * 0.5 + Vector3(0, 0.3, 0), side * 2.6 - way * 0.6 + Vector3(0, 1.2, 0), 1.0, 0.0], [side * -0.5 + Vector3(0, 0.3, 0), side * -2.6 - way * 0.6 + Vector3(0, 1.2, 0), 1.0, 0.02]], 0.65, 0.55)
		Sea.splash(root, WATER, side * out * 0.7, 0.8, 9)
		grow(root, [[Transform3D(Basis(Vector3.UP, n * 1.3) * Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * (0.6 + 0.25 * RiseFx.odd(n))), side * out * 0.75), 0.05]], 0.85)
		if n % 2 == 0:
			startle(root, 3, Vector3(0, 0.8, 0), 1.3, 0.3, 0.6))
	return true


func ear_dust(root: Node3D, ahead: Vector3, side: Vector3, _rec: Dictionary) -> void:
	_dust(root, [[side * 0.75 + ahead * 0.55 + Vector3(0, 1.7, 0), -ahead * 1.8 + side * 0.4, 0.36, 0.0], [side * -0.75 + ahead * 0.55 + Vector3(0, 1.7, 0), -ahead * 1.8 - side * 0.4, 0.36, 0.0]], 0.7, 0.35)
	_stars(root, 4, ahead * 0.4 + Vector3(0, 0.6, 0), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	Sea.splash(root, WATER, Vector3(0, -0.2, 0), 0.8 * sc, 10)
	if rec.ground in ["trumpet", "stampede"]:
		startle(root, 6, Vector3.ZERO, 1.2 * sc, 0.3 * sc, 0.6)


# ------------------------------------------------------------- the stampede

func herd_paint(_rec: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HERD_WATER
	return mat


func herd_dust(root: Node3D, ahead: Vector3, side: Vector3, w: float, n: int, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var puffs := []
	for i in 4:
		var x := (i - 1.5 + RiseFx.odd(n * 5 + i) - 0.5) * w * 0.24
		puffs.append([side * x + Vector3(0, 0.25, 0), ahead * 2.4 + Vector3(0, 1.0, 0) + side * x * 0.5, 0.9, 0.05 * i])
	_dust(root, puffs, 0.65, 0.4)
	if n % 3 == 0:
		Sea.pool(root, WATER, w * 0.36, 1.0)
	else:
		Sea.splash(root, WATER, side * w * (RiseFx.odd(n) - 0.5) * 0.7, 1.0, 9)
	if n % 3 == 1:
		var out := []
		for s: float in [-1.0, 1.0]:
			out.append([Transform3D(Basis(Vector3.UP, n + s) * Basis.from_scale(Vector3.ONE * (0.55 + 0.3 * RiseFx.odd(n * 3))), side * w * 0.42 * s), 0.1])
		grow(root, out, 1.2)


func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var reach := clampf(gap - 0.1, 0.9, 2.2)
	StrokeFx.sweep(pivot, night, 1.7, 0.26, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.35), 0.0]], 0.3)
	Sea.splash(pivot, WATER, Vector3(0, -0.2, reach), 0.55, 9, 0.04)
	Deep.scatter(pivot, fish(0), 2, Vector3(0, 0, reach), 0.9, 0.24, 0.5, 0.05)
	return true


# ------------------------------------------------------- recall and death

## She waded down out of sight: the tide draws in after her, and the last fish
## follows.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.5 * sc, 1.3)
	TideFx.wave(root, WATER, 1.7 * sc, 0.2, 0.3 * sc, 0.7, {"spray": false})
	bubbles(root, 26, 0.8 * sc, 1.5 * sc, 1.5, 0.17)
	Deep.gather(root, fish(0), 5, 1.6 * sc, 0.34 * sc, 0.7, 0.15)
	return true


## Her color goes out; she kneels at 0.54 s and lies over by 1.14 s. Bubbles
## leave her, an orange coral buds on her shoulder from 1.1 s, and where she lay a small reef starts with one orange coral.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	bubbles(root, 22, 0.9 * sc, 2.4 * sc, 1.8, 0.14)
	_earth(root, PuffFx.ring(9, 0.8 * sc, 0.8 * sc, 1.2, 0.3, 0.52), 0.9, 0.4)
	_earth(root, PuffFx.ring(12, 0.9 * sc, 1.0 * sc, 1.6, 0.3, 1.1), 1.0, 0.45)
	# White hides a glow, so the new coral throws small orange buds instead.
	Wild.scatter(root, coral(1), 7, Vector3(0.1, 1.1, 0.2) * sc, 0.7, 1.5, 0.2 * sc, 0.8, 1.12)
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		SkinKit.painting = null
		_earth(root, PuffFx.ring(11, 0.7 * sc, 1.1 * sc, 0.8, 0.4), 1.0, 0.55)
		Sea.pool(root, WATER, 1.3 * sc, 1.6)
		Wild.stand(root, coral(2), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(-0.5, 0, -0.1) * sc), 0.1], [Transform3D(Basis(Vector3.UP, 2.0) * Basis.from_scale(Vector3.ONE * 0.42 * sc), Vector3(0.52, 0, 0.1) * sc), 0.16]], 1.6, {}, 0.03, 0.3)
		Wild.stand(root, coral(1), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3.ZERO), 0.22]], 1.7, {"glow": 2.0}, 0.03, 0.4)
		Deep.circle(root, fish(0), 2, 0.7 * sc, 0.6 * sc, Vector3.ONE * 0.26 * sc, 1.6, {"laps": 0.4, "nose": true, "from": 2.0, "enter": 0.6, "delay": 0.3}))
	return true
