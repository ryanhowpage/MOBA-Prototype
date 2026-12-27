extends "res://visuals/fx_kits/skins/flights.gd"
## Figure Skater: two blades cut white lines into a skin of ice that is only
## there while she needs it. Her burns are spins that throw frost, and every
## kick ends in a spray of crystals.

const ICE := ["8F7AC8", "E6DAFF", "FFFFFF"]
const FROST := [Color("B4A6D4"), Color("FBF8FF")]
const DEEP := Color("A58CDC")
const CLEAR := Color("FAF6FF")
const FINE := "F0E6FF"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/flyby_figure_skater.gdshader")


func _frost(root: Node3D, puffs: Array, life: float, thick := 0.36) -> void:
	PuffFx.burst(root, FROST[0], FROST[1], puffs, life, thick, {"glow": 0.3})


## A line cut into the ice through `pts` (y is ignored).
func _cut(root: Node3D, pts: Array, life: float, width := 0.10, delay := 0.0, draw := 0.15) -> void:
	var flat := pts.map(func(p: Vector3) -> Vector3: return Vector3(p.x, 0.07, p.z))
	StrandFx.up(root, StrandFx.strip(flat), ICE, [[Transform3D.IDENTITY, delay, width]], life, {"draw_time": draw, "taper": 0.15, "strength": 0.95})


## Ice thrown up by a hard edge: crystals and powder toward `way`.
func _spray(f: Node3D, at: Vector3, way: Vector3, size: float, count := 12) -> void:
	TossFx.fling(f, RiseFx.crystal(), DEEP, CLEAR, count, at, {"aim": way, "out": 4.2 * size, "up": 3.4 * size, "size": 0.26 * size, "life": 0.75, "heat": 0.8})
	var puffs := []
	for i in 7:
		var a := (i - 3) * 0.24
		var go := way.rotated(Vector3.UP, a)
		puffs.append([at + go * 0.2, go * 3.4 * size + Vector3(0, 1.3 * size, 0), 0.5 * size, 0.008 * i])
	_frost(f, puffs, 0.6)


## Crystals standing in a ring, leaning out.
func _crystals(f: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0, lean := 0.5) -> void:
	RiseFx.up(f, RiseFx.crystal(), DEEP, CLEAR, RiseFx.ring(count, r, Vector3(0.24, tall, 0.24), lean, delay), life, 0.7)


func _circle(root: Node3D, r: float, life: float, delay := 0.0, width := 0.10) -> void:
	StrandFx.up(root, StrandFx.hoop(), ICE, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.07, 0)), delay, width]], life, {"taper": 0.0, "draw_time": 0.2, "strength": 0.95})


func blow(f: Node3D, reach: float) -> void:
	SlashFx.cut(f, ICE, 2.4, [[SlashFx.at(-0.05, reach, 0.0, 0.5), 0.0, 1]], 0.26)


func blown(root: Node3D) -> void:
	TossFx.fling(root, RiseFx.crystal(), DEEP, CLEAR, 6, Vector3.ZERO, {"out": 1.6, "up": 1.8, "size": 0.16, "life": 0.55, "heat": 0.8})
	_frost(root, PuffFx.ring(5, 0.1, 0.30, 1.4, 0.4), 0.4)


func off(f: Node3D, heavy: bool) -> void:
	var sc := 1.25 if heavy else 1.0
	# She pushes off: a short hard edge across her path and what it throws back.
	_cut(f, [Vector3(-0.55, 0, -0.35), Vector3(0, 0, -0.1), Vector3(0.5, 0, -0.45)], 1.1, 0.13, 0.0, 0.06)
	_spray(f, Vector3(0, 0.15, -0.2), Vector3(0, 0, -1), sc)
	if heavy:
		_circle(f, 0.9, 1.0)
		_crystals(f, 6, 0.8, 0.6, 0.6)


func ride(f: Node3D, key: String) -> void:
	# Scarves of frost off both hands.
	var bow := []
	for s in [-1.0, 1.0]:
		bow.append([Vector3(0.45 * s, 0.1, 0.1), Vector3(0.15 * s, 0.1, -2.2), 0.75, 0.0])
	RayFx.light(f, ICE, bow, 0.9, {"flow": 9.0, "foot": 0.08, "tip": 0.8, "taper": 0.8, "power": 0.6})
	if key == "flyby:R":
		StrandFx.up(f, StrandFx.helix(2.0, 1.0), ICE, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.6, 2.4, 0.6)), Vector3(0, -0.1, 0.4)), 0.0, 0.12]], 0.9, {"spin": 9.0, "draw_time": 0.1, "taper": 0.7})


func step_(f: Node3D, n: int, far: float, key: String) -> void:
	# Two edges, weaving a little across each other like a real glide.
	for s in [-1.0, 1.0]:
		var pts := []
		for i in 7:
			var k := i / 6.0
			pts.append(Vector3(s * (0.13 + 0.10 * sin(PI * (k + n))), 0, lerpf(-far, far, k)))
		_cut(f, pts, 1.1, 0.085, 0.0, 0.05)
	GrowFx.shine(f, Color("DCD0FF"), 0.8, 0.9, 0.55)
	if n % 2 == 0 or key == "flyby:E":
		var s := 1.0 if n % 4 < 2 else -1.0
		_spray(f, Vector3(0.2 * s, 0.1, 0), Vector3(s, 0, -0.6).normalized(), 0.5, 4)


func wears(on: Node3D, i: int, secs: float) -> void:
	# The spin tightens and climbs with each stage. The last one keeps turning.
	var life := secs if i == 2 else 0.5
	var r: float = [0.95, 0.80, 0.68][i]
	var coils := []
	for k in 1 + i:
		coils.append([Transform3D(Basis(Vector3.UP, TAU * k / (1 + i)) * Basis.from_scale(Vector3(r, 1.4 + 0.35 * i, r)), Vector3(0, 0.08, 0)), 0.0, 0.10 + 0.03 * i])
	StrandFx.up(on, StrandFx.helix(1.3, 0.55), ICE, coils, life, {"spin": 7.0 + 3.0 * i, "draw_time": 0.12, "taper": 0.6, "wisp": 0.35, "strength": 0.8})
	if i == 2:
		AbilityFx.particles(on, {"tex": "dot", "col": Color(1.3, 1.2, 1.6), "amount": 22, "life": 0.7, "speed": 1.4, "spread": 180.0, "size": 0.09, "ring": [0.4, 0.8], "pos": Vector3(0, 0.7, 0), "world": true, "gravity": Vector3(0, -1.5, 0)})


func stage(f: Node3D, i: int) -> void:
	var r := 0.55 + 0.28 * i
	_circle(f, r, 1.0)
	_circle(f, r * 0.72, 0.9, 0.04, 0.07)
	_frost(f, PuffFx.ring(6 + 2 * i, r * 0.6, 0.45 + 0.08 * i, 1.9 + 0.7 * i, 0.5), 0.55)
	TossFx.fling(f, RiseFx.crystal(), DEEP, CLEAR, 4 + 3 * i, Vector3(0, 0.3, 0), {"out": 2.6 + 0.8 * i, "up": 2.6, "ring": r, "size": 0.2, "life": 0.6, "heat": 0.8})


func burn(f: Node3D) -> void:
	# A hockey stop: both blades turned across, and a wall of ice off them.
	for s in 2:
		_cut(f, [Vector3(-0.75, 0, 0.35 + 0.22 * s), Vector3(-0.2, 0, 0.62 + 0.22 * s), Vector3(0.35, 0, 0.62 + 0.22 * s), Vector3(0.85, 0, 0.3 + 0.22 * s)], 1.2, 0.14, 0.02 * s, 0.06)
	_spray(f, Vector3(0, 0.15, 0.7), Vector3(0, 0, 1), 1.25, 18)
	var wall := []
	for i in 11:
		var a := (i - 5) * 0.20
		var far := 1.55 + 0.35 * RiseFx.odd(i * 3)
		wall.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.55) * Basis.from_scale(Vector3(0.28, 1.25 - 0.10 * absf(i - 5.0), 0.28)), Vector3(sin(a) * far, 0, cos(a) * far)), 0.02 + 0.012 * absf(i - 5.0)])
	RiseFx.up(f, RiseFx.crystal(), DEEP, CLEAR, wall.map(func(p: Array) -> Array: return p), 0.7, 0.7)
	StrandFx.up(f, StrandFx.arc(1.7), ICE, [[Transform3D(Basis.from_scale(Vector3(2.3, 1, 2.3)), Vector3(0, 0.25, 0)), 0.03, 0.22]], 0.45, {"swell": Vector2(0.3, 1.0)})


func shield(on: Node3D, sc: float, secs: float) -> void:
	# A pane of ice each side, turning with her, held in two hoops.
	OrbitFx.hang(on, RiseFx.crystal(), DEEP, CLEAR, OrbitFx.ring(9, 0.98 * sc, 0.95 * sc, Vector3(0.22, 0.75, 0.22) * sc, 0.0, 0.25, 0.25), secs, {"spin": 2.2, "from_y": 0.2, "from_r": 1.8, "glow": 0.6})
	StrandFx.up(on, StrandFx.hoop(), ICE, [
		[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3.ONE * 1.0 * sc), Vector3(0, 0.55 * sc, 0)), 0.0, 0.13],
		[Transform3D(Basis(Vector3.RIGHT, -0.25) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 1.35 * sc, 0)), 0.06, 0.13]], secs, {"beads": 2.0, "bead_speed": 1.0, "taper": 0.0, "swell": Vector2(1.5, 1.0)})


func shield_off(at: Node3D, sc: float) -> void:
	TossFx.fling(at, RiseFx.crystal(), DEEP, CLEAR, 14, Vector3(0, 0.9 * sc, 0), {"out": 3.4, "up": 2.6, "ring": 0.8 * sc, "size": 0.26 * sc, "life": 0.7, "heat": 0.8})
	_frost(at, PuffFx.ring(7, 0.7 * sc, 0.45 * sc, 1.6, 0.6), 0.5)


func passed(f: Node3D, sc: float) -> void:
	_spray(f, Vector3(0, -0.2, 0), Vector3(0, 0, 1), 0.7 * sc, 8)
	StrandFx.up(f, StrandFx.arc(2.4), ICE, [[Transform3D(Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.0, 0)), 0.0, 0.26]], 0.4, {"swell": Vector2(0.6, 1.1)})


func assist(f: Node3D) -> void:
	# A three-turn: the line hooks round them, comes to a point and swings away.
	var pts := FlybyFx._sling(0.85, 0.0)
	_cut(f, pts, 1.1, 0.12, 0.0, 0.2)
	_cut(f, FlybyFx._sling(1.05, 0.0), 1.1, 0.08, 0.03, 0.2)
	StrandFx.up(f, StrandFx.strip(pts), ICE, [[Transform3D.IDENTITY, 0.0, 0.16]], 0.55, {"draw_time": 0.18, "wisp": 0.4})
	_spray(f, Vector3(0.6, 0.1, 0), Vector3(-0.5, 0, 0.85), 0.55, 6)


func carries(spin: Node3D) -> void:
	OrbitFx.hang(spin, RiseFx.crystal(), DEEP, CLEAR, [[0.82, 0.0, 0.0, Vector3(0.16, 0.42, 0.16), 0.0]], 5.0, {"spin": 0.0, "glow": 0.9})
	StrandFx.up(spin, StrandFx.arc(1.7), ICE, [[Transform3D(Basis(Vector3.UP, -0.85) * Basis.from_scale(Vector3.ONE * 0.82), Vector3.ZERO), 0.0, 0.16]], 5.0)


func spends(f: Node3D) -> void:
	SlashFx.cut(f, ICE, 2.4, [[SlashFx.at(1.0, 1.35, 0.0, 0.45), 0.0, 1]], 0.35)
	_spray(f, Vector3(0, 0.9, 0.2), Vector3(0, 0.1, 1), 0.95, 14)
	_crystals(f, 5, 0.55, 0.6, 0.5)


func loop(up: Node3D, r: float, ring: Array, path: Array, secs: float) -> void:
	# A flying camel round them: her circle cut in the ice, twice, and the wake.
	_cut(up, ring, secs + 0.45, 0.13, 0.0, secs * 0.8)
	_circle(up, r * 0.86, secs + 0.4, 0.06, 0.08)
	RibbonFx.strands(up, ICE, [path], 0.6, secs * 0.85, 0.25, 0.25)
	OrbitFx.hang(up, RiseFx.crystal(), DEEP, CLEAR, OrbitFx.ring(9, r * 0.95, 0.5, Vector3(0.14, 0.4, 0.14), 0.0, 0.4, 0.45), secs + 0.3, {"spin": 7.0, "from_y": 0.0, "from_r": 1.3, "glow": 0.6})
	_frost(up, PuffFx.ring(8, r * 0.8, 0.5, 0.5, 0.4), secs + 0.2, 0.28)


func kick(f: Node3D, far: float, secs: float) -> void:
	AbilityFx.flash(f, Vector3(0, 0.95, 0), CLEAR, 1.5, 0.18)
	_spray(f, Vector3(0, 0.6, 0.2), Vector3(0, 0.1, 1), 1.4, 20)
	SlashFx.cut(f, ICE, 3.0, [[SlashFx.at(0.9, 1.6, 0.0, 0.3), 0.0, 1]], 0.4)
	_crystals(f, 7, 0.8, 0.85, 0.6)
	if far > 0.3:
		_cut(f, [Vector3(0, 0, 0.2), Vector3(0.06, 0, far * 0.5), Vector3(0, 0, far)], secs + 0.7, 0.14, 0.0, secs * 0.6)


func mark(at: Node3D, secs: float) -> void:
	_circle(at, 0.8, secs + 0.35)
	_circle(at, 0.55, secs + 0.35, 0.05, 0.07)


func flung(ride_: Node3D, secs: float) -> void:
	StrandFx.up(ride_, StrandFx.helix(2.4, 1.0), ICE, [
		[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.75, 3.2, 0.75)), Vector3(0, 0, 0.4)), 0.0, 0.16],
		[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.6, 2.6, 0.6)), Vector3(0, 0, 0.3)), 0.03, 0.12]], secs + 0.4, {"spin": 12.0, "draw_time": 0.12, "taper": 0.8, "wisp": 0.3})
	AbilityFx.particles(ride_, {"tex": "dot", "col": Color(1.3, 1.2, 1.6), "amount": 30, "life": 0.5, "speed": 1.4, "dir": Vector3(0, 0.3, -1), "spread": 50.0, "size": 0.12, "sphere": 0.4, "world": true})


func flung_step(root: Node3D, n: int) -> void:
	_frost(root, [[Vector3(0, 0.3, 0), Vector3(0.7 if n % 2 == 0 else -0.7, 0.4, 0), 0.6, 0.0]], 0.6, 0.3)


func crash(f: Node3D, wall: bool) -> void:
	var sc := 1.35 if wall else 1.0
	AbilityFx.flash(f, Vector3(0, 0.6, 0), CLEAR, 1.4 * sc, 0.18)
	_crystals(f, 11, 0.95 * sc, 1.0 * sc, 0.85, 0.0, 0.7)
	_crystals(f, 7, 0.55 * sc, 0.6 * sc, 0.75, 0.05, 0.4)
	_frost(f, PuffFx.ring(11, 0.5 * sc, 0.7 * sc, 2.4 * sc, 0.8), 0.7, 0.42)
	# The ice stars under them.
	var spokes := []
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var way := Vector3(sin(a), 0, cos(a))
		spokes.append(PilotFx.span(way * 0.2 + Vector3(0, 0.07, 0), way * (1.1 + 0.6 * RiseFx.odd(i)) * sc + Vector3(0, 0.07, 0), 0.01 * i, 0.12))
	StrandFx.up(f, StrandFx.line(), ICE, spokes, 1.1, {"draw_time": 0.08, "taper": 0.7})
	if wall:
		_spray(f, Vector3(0, 0.9, 0.5), Vector3(0, 0.3, -1), 1.3, 18)
		StrandFx.up(f, StrandFx.hoop(), ICE, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.4), Vector3(0, 0.95, 0.5)), 0.0, 0.3]], 0.4, {"swell": Vector2(0.4, 1.1), "taper": 0.0})


func bowled(root: Node3D) -> void:
	_spray(root, Vector3(0, 0.4, 0), Vector3(0, 0.2, 1), 0.8, 9)
	_frost(root, PuffFx.ring(6, 0.4, 0.5, 1.6, 0.6), 0.45)
