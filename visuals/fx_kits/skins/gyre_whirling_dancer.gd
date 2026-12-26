extends "res://visuals/fx_kits/gyre.gd"
## Whirling Dancer's effects: the wind is the turning of a skirt. Wide gold
## rings, lengths of cream and blue silk flying round, and a circle of cloth
## that opens when she casts. The reach, timing and warnings are all Gyre's own.

## Outer glow, body and heart of a gold thread.
const THREAD := ["B97A1C", "FFD070", "FFFBEC"]
## Shadow and light of the air that the cloth moves.
const AIR := [Color("A89470"), Color("FFF6E0")]
const LOOK := {"glow": 1.0, "rough": 0.7}


func _init() -> void:
	super()
	motes = false


static func cream() -> ArrayMesh:
	return DanceFx.silk("cream", "FFF4DC")


## The same for a whole storm, cut narrow so it hides nobody.
static func sash(n: int) -> ArrayMesh:
	return DanceFx.silk("sash_%d" % n, ["FFF4DC", "2A8FC4"][n], DanceFx.GOLD, 1.0, 0.13)


static func blue() -> ArrayMesh:
	return DanceFx.silk("blue", "2A8FC4")


## The skirt thrown open flat, `r` wide, turning, `y` off the deck.
static func open_skirt(root: Node3D, r: float, y: float, life: float, spin := 9.0, delay := 0.0, from := 0.3) -> void:
	DanceFx.whirl(root, DanceFx.skirt("white", "FFF7E6", "2A8FC4"), Vector3(r * from, r * 0.9, r * from), Vector3(r, r * 0.45, r), life, {"spin": spin, "y": y, "delay": delay, "look": LOOK})


## Two lengths of silk flying round after each other.
static func silks(root: Node3D, r: float, tall: float, y: float, life: float, spin := 9.0, delay := 0.0) -> void:
	DanceFx.whirl(root, cream(), Vector3(r * 0.6, tall * 0.6, r * 0.6), Vector3(r, tall, r), life, {"spin": spin, "y": y, "delay": delay, "look": LOOK})
	DanceFx.whirl(root, blue(), Vector3(r * 0.5, tall * 0.5, r * 0.5), Vector3(r * 0.86, tall * 0.8, r * 0.86), life, {"spin": spin * 1.15, "y": y, "turn": PI, "delay": delay, "look": LOOK})


## Gold threads left in the air where the hem passes.
static func threads(root: Node3D, r: float, y: float, life: float, count := 3, spin := -8.0) -> void:
	var rows := []
	for i in count:
		var wide := r * (1.0 - 0.1 * i)
		rows.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0, y + 0.16 * i, 0)), 0.04 * i, 0.12])
	StrandFx.up(root, StrandFx.arc(3.6), THREAD, rows, life, {"spin": spin, "swell": Vector2(0.5, 1.0)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"squall_line":
			open_skirt(root, 1.05 * sc, 0.18, 0.5, 12.0)
			threads(root, 1.15 * sc, 0.4, 0.45, 2)
		"storm_wall":
			open_skirt(root, 1.35 * sc, 0.12, 0.75)
			DanceFx.rings(root, 3, 1.05 * sc, 0.2, 1.5 * sc, 0.6)
			PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(8, 0.8 * sc, 0.5 * sc, 1.8, 0.3), 0.6, 0.35)
		"red_spot":
			open_skirt(root, 1.75 * sc, 0.12, 1.0, 11.0)
			silks(root, 1.35 * sc, 1.5 * sc, 0.3, 0.9, 10.0)
			DanceFx.rings(root, 5, 1.2 * sc, 0.2, 2.3 * sc, 0.75, 1.5)
			PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(10, 1.0 * sc, 0.6 * sc, 2.6, 0.4), 0.7, 0.4)
		"calm_eye":
			# The turning slows: three rings settle, one inside the other.
			DanceFx.rings(root, 3, 1.05 * sc, 0.5 * sc, 1.7 * sc, 0.8, 0.75, 0.05)
			silks(root, 0.95 * sc, 1.0 * sc, 0.2, 0.75, 5.0)
		_:
			DanceFx.rings(root, 2, 0.85 * sc, 0.2, 1.0 * sc, 0.55)
			threads(root, 0.95 * sc, 0.3, 0.5, 2)


## Pressure Front: a length of silk whips round the dasher's feet.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var sc := AbilityFx._scale(target)
	silks(root, 1.05 * sc, 0.55 * sc, 0.1, 0.8, 13.0)
	DanceFx.rings(root, 2, 1.1 * sc, 0.9 * sc, 0.2, 0.7, 0.7)
	return true


## Squall: she throws the whole skirt open. Hems of silk roll down the cone,
## one after another, with gold rings skipping through them.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var far: float = strike.length
	var half := deg_to_rad(float(strike.angle) * 0.5)
	for n in 3:
		var cloth := hem(half * 0.92, n % 2 == 1)
		PropFx.play(root, cloth, 1, 0.75, far * 1.2, func(_i: int, t: float) -> Transform3D:
			var at := t - 0.07 * n
			var s := PropFx.pop(at, 0.52, 0.08, 0.2)
			if s <= 0.0:
				return PropFx.GONE
			var k := at / 0.52
			var reach := far * lerpf(0.2, 0.96 - 0.13 * n, 1.0 - (1.0 - k) * (1.0 - k))
			return Transform3D(Basis(Vector3.UP, 0.05 * sin(at * 24.0 + n)) * Basis.from_scale(Vector3(reach, (0.75 + 0.2 * n) * s, reach)), Vector3(0, 0.1 + 0.18 * n, 0)), LOOK)
	var count := 5
	PropFx.play(root, DanceFx.hoop(), count, 0.7, far * 1.2, func(i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - 0.04 * i, 0.55, 0.08, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var a := half * 0.75 * (2.0 * i / (count - 1.0) - 1.0)
		var k := (t - 0.04 * i) / 0.55
		var way := Vector3(sin(a), 0, cos(a)) * far * lerpf(0.2, 0.86 - 0.12 * (i % 2), 1.0 - (1.0 - k) * (1.0 - k))
		var size := far * 0.085 * s * (1.0 + 0.4 * (i % 2))
		return Transform3D(Basis(Vector3.UP, a + t * 12.0) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(size, 1.4, size)), way + Vector3(0, 0.4 + 0.45 * absf(sin(k * 7.0 + i)), 0)), {"rough": 0.25, "glow": 1.0})
	var arcs := []
	for i in 4:
		var size := far * (0.95 - 0.16 * i)
		arcs.append([Transform3D(Basis.from_scale(Vector3(size, 1, size)), Vector3(0, 0.2 + 0.2 * i, 0)), 0.05 * i, 0.2])
	StrandFx.up(root, StrandFx.arc(half * 1.8), THREAD, arcs, 0.5, {"swell": Vector2(0.15, 1.0)})
	var clouds := []
	for i in 10:
		var a := half * 0.85 * (2.0 * (i + 0.5) / 10.0 - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		clouds.append([way * 0.8 + Vector3(0, 0.2, 0), way * far * (3.0 + 1.2 * RiseFx.odd(i)), 0.7, 0.02 * (i % 3)])
	PuffFx.burst(root, AIR[0], AIR[1], clouds, 0.6, 0.35, {"drag": 5.0, "grow": 1.8})
	return true


## A wavy hem of silk standing on an arc `2 * half` wide, one unit out.
static func hem(half: float, blue_one: bool) -> ArrayMesh:
	return PropFx.made("gyre_hem_%d_%s" % [int(half * 100.0), blue_one], func(st: SurfaceTool) -> void:
		var n := 60
		var body := PropFx.paint("2A8FC4" if blue_one else "FFF4DC", 0.14)
		var gold := PropFx.paint(DanceFx.GOLD, 0.4)
		var at := func(i: int, h: float) -> Vector3:
			var u := float(i) / n
			var a := lerpf(-half, half, u)
			var tall := h * clampf(minf(u, 1.0 - u) * 5.0, 0.12, 1.0)
			var r := 1.0 + 0.03 * sin(u * 26.0) - 0.16 * h
			return Vector3(sin(a) * r, tall * (1.0 + 0.13 * sin(u * 19.0)), cos(a) * r)
		for i in n:
			for row: Array in [[0.0, 0.16, gold], [0.16, 0.86, body], [0.86, 1.0, gold]]:
				PropFx.face(st, [at.call(i, row[0]), at.call(i, row[1]), at.call(i + 1, row[1]), at.call(i + 1, row[0])], row[2]))


## Eye of the Storm: silk is wound round them both and tied with a gold ring.
func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	silks(root, 1.05 * sc, 1.35 * sc, 0.15, 1.15, 5.5)
	DanceFx.rings(root, 4, 1.0 * sc, 0.2, 1.9 * sc, 0.95, 0.8)
	return true


## Storm Wall and Great Red Spot (abilities/ally_storm.gd): the hem of a skirt
## goes round whoever she guards, with rings riding on it, for as long as it lasts.
func dress(storm, root: Node3D, rec: Dictionary) -> bool:
	if not storm is AllyStorm:
		return false
	SkinKit.painting = null
	var r: float = storm.radius
	var big: bool = rec.ground == "red_spot"
	var left: float = storm.time_left()
	var tall := 1.5 if big else 1.05
	VeilFx.raise(root, ["B08A4C", "FFF0D2", "FFFFFF"], r * 0.92, tall, left, {"spin": 3.0, "climb": 0.8, "cover": 0.36, "thick": 0.5, "flare": 0.14})
	for n in 3 if big else 2:
		PropFx.play(root, sash(n % 2), 1, left, r * 1.2, func(_i: int, t: float) -> Transform3D:
			var s := clampf(minf(t / 0.3, (left - t) / 0.35), 0.02, 1.0)
			return Transform3D(Basis(Vector3.UP, TAU * n / 2.7 + t * (4.2 + 0.7 * n)) * Basis.from_scale(Vector3(r * 0.95 * s, tall * 0.62, r * 0.95 * s)), Vector3(0, 0.12 + 0.1 * n, 0)), LOOK)
	var hoops := 3 if big else 2
	PropFx.play(root, DanceFx.hoop(0.011), hoops, left, r * 1.3, func(i: int, t: float) -> Transform3D:
		var s := clampf(minf(t / 0.3, (left - t) / 0.35), 0.02, 1.0)
		var size := r * (0.97 - 0.05 * i) * s
		return Transform3D(Basis(Vector3.UP, t * 2.5 + i * 2.0) * Basis(Vector3.RIGHT, 0.05 + 0.035 * i) * Basis.from_scale(Vector3(size, 1.6, size)),
			Vector3(0, 0.25 + (tall * 0.75) * (i + 0.5 + 0.35 * sin(t * 3.0 + i * 2.1)) / hoops, 0)), {"rough": 0.25, "glow": 1.0})
	threads(root, r, 0.2, left, 3, -4.6)
	return true


## She turns as she goes: hoops and a trail of silk are left along the way.
func dash(u, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	WakeFx.behind(u, 1.0, func(root: Node3D, _way: Vector3, n: int) -> void:
		DanceFx.whirl(root, DanceFx.hoop(), Vector3(0.35, 1.2, 0.35), Vector3(0.95, 1.2, 0.95), 0.6, {"y": 0.25, "climb": 0.5, "tilt": 0.2 if n % 2 == 0 else -0.2, "look": {"rough": 0.25, "glow": 1.0}})
		if n % 2 == 0:
			silks(root, 0.7, 0.5, 0.15, 0.6, 10.0)
		PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(4, 0.3, 0.5, 1.0, 0.3), 0.5, 0.3), 1.0)
	return true


## Basic attack: a cymbal, spinning flat on the end of a gold thread.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PropFx.play(node, cymbal(), 1, HandShots.FLIGHT, 0.6, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, t * 22.0) * Basis.from_scale(Vector3.ONE * 0.3), Vector3.ZERO), {"rough": 0.2, "glow": 1.0})
	HandShots.streak(node, THREAD, 1.0, 0.13)
	StrandFx.up(node, StrandFx.helix(2.0, 0.3), THREAD, [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(0.24, 1.0, 0.24)), Vector3.ZERO), 0.0, 0.07]], HandShots.FLIGHT, {"spin": 14.0, "taper": 0.4})


static func cymbal() -> ArrayMesh:
	return PropFx.made("gyre_cymbal", func(st: SurfaceTool) -> void:
		var g := PropFx.paint(DanceFx.GOLD, 0.35)
		var dark := PropFx.paint("C8842A", 0.15)
		DanceFx.turned(st, [[1.0, 0.0, g], [0.86, 0.09, dark], [0.8, 0.1, g], [0.5, 0.16, dark], [0.45, 0.17, g], [0.3, 0.32, g], [0.0, 0.38, g]], 20))


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, THREAD, 0.36, 0.26)
	HandShots.hoop(f, THREAD, 0.22, 0.26, 0.3, 0.08, 0.05)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	# It rings: rings of gold run out from the blow.
	for i in 3:
		StrandFx.up(root, StrandFx.hoop(), THREAD, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * (0.4 + 0.22 * i)), Vector3.ZERO), 0.05 * i, 0.09]], 0.34, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	HandShots.burst(root, THREAD, 6, 0.45, 0.1, 0.2, -0.5)


## The skirt has closed round her like a flower and she is gone. What is left is
## the last of the turning: her rings go up, drawing in, with a little silk.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	PropFx.play(root, DanceFx.hoop(), 5, 1.3, 9.0, func(i: int, t: float) -> Transform3D:
		var at := t - 0.08 * i
		var s := PropFx.pop(at, 1.0, 0.1, 0.3)
		if s <= 0.0:
			return PropFx.GONE
		var size := lerpf(1.1, 0.25, at) * sc * s
		return Transform3D(Basis(Vector3.UP, at * 9.0 + i) * Basis(Vector3.RIGHT, 0.14) * Basis.from_scale(Vector3(size, 1.5, size)), Vector3(0, (1.4 + 5.0 * at * at) * sc, 0)), {"rough": 0.25, "glow": 1.1})
	DanceFx.whirl(root, cream(), Vector3(0.8, 1.2, 0.8) * sc, Vector3(0.25, 2.6, 0.25) * sc, 0.95, {"spin": 14.0, "y": 1.3 * sc, "climb": 3.0 * sc, "look": LOOK})
	threads(root, 1.2 * sc, 0.1, 0.8, 3)
	DanceFx.drift(root, DanceFx.petal("cream", "FFF4DC", DanceFx.GOLD), 10, 0.3 * sc, 1.8 * sc, 0.17 * sc, 1.25, 1.0 * sc, 0.4)
	return true


## The skirt lies round her like a flower. When she is gone the cloth gives one
## last slow turn, sinks flat and is taken by the air.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	threads(root, 1.2 * sc, 0.15, 0.9, 2, -3.0)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		DanceFx.whirl(root, DanceFx.skirt("white", "FFF7E6", "2A8FC4"), Vector3(1.15, 0.9, 1.15) * sc, Vector3(1.55, 0.12, 1.55) * sc, 1.25, {"spin": 0.9, "y": 0.04, "sink": 0.45, "look": LOOK})
		DanceFx.whirl(root, DanceFx.hoop(), Vector3(1.1, 1.4, 1.1) * sc, Vector3(1.7, 1.4, 1.7) * sc, 1.1, {"spin": 1.5, "y": 0.1, "sink": 0.4, "look": {"rough": 0.25, "glow": 1.0}})
		DanceFx.drift(root, DanceFx.petal("cream", "FFF4DC", DanceFx.GOLD), 12, 0.5 * sc, 0.7 * sc, 0.18 * sc, 1.4, 0.8 * sc, 0.6))
	return true
