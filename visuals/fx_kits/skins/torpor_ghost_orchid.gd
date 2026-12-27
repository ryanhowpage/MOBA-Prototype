extends "res://visuals/fx_kits/torpor.gd"
## Ghost Orchid: no frost and no moths. Pale petals open wherever she reaches,
## gold pollen sifts down, and thin roots of light hang out of the air. Every
## width, range and time is Torpor's own.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Glow, body and heart of pollen, and of a root.
const POLLEN := ["C98A24", "FFDF9A", "FFFCEC"]
const ROOT := ["8A78B0", "E9E2F6", "FFFFFF"]
const FINE := "FFE08A"
## A petal at its heel and at its tip.
const HEEL := Color("A982C8")
const PETAL := Color("FFFBF2")
const HEART := Color("FFE08A")
const LEAFY := [Color("6E7D50"), Color("DDE6BE")]
const HAZE := [Color("C6A868"), Color("FFF3D2")]
## Night mist, where she has gone.
const MIST := [Color("B4A8C8"), Color("FBF7FF")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/torpor_ghost_orchid.gdshader")


# ----------------------------------------------------------------- pieces

func _haze(root: Node3D, puffs: Array, life: float, thick := 0.3, look := {}) -> void:
	PuffFx.burst(root, HAZE[0], HAZE[1], puffs, life, thick, {"glow": 0.3}.merged(look, true))


func _pollen(root: Node3D, count: int, at: Vector3, r: float, up: float, life := 1.3) -> void:
	Night.motes(root, FINE, count, at, r, up, 0.11, life)


## One loose petal, a meter long, cupped, violet at the heel.
static func petal_mesh() -> ArrayMesh:
	return PropFx.made("ghost_orchid_petal", func(st: SurfaceTool) -> void:
		var low := PropFx.paint("CFAEE6", 0.45)
		var high := PropFx.paint("FFFBF2", 0.75)
		var wide := [0.05, 0.20, 0.30, 0.33, 0.28, 0.16, 0.0]
		for i in 6:
			var z0 := i / 6.0 - 0.5
			var z1 := (i + 1) / 6.0 - 0.5
			for s in [1.0, -1.0]:
				var p := [Vector3(0, 0.16 - 0.5 * z0 * z0, z0), Vector3(0, 0.16 - 0.5 * z1 * z1, z1), Vector3(wide[i + 1] * s, 0.24 - 0.5 * z1 * z1, z1), Vector3(wide[i] * s, 0.24 - 0.5 * z0 * z0, z0)]
				PropFx.face(st, p, low.lerp(high, (i + 1) / 6.0)))


## Loose petals thrown out that rock their way down.
func _petals(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life: float) -> void:
	Night.drift(root, petal_mesh(), count, at, out, up, size, life)


## Flowers that open flat on the deck: `spots` of [where, how tall a petal, delay].
func _blossoms(root: Node3D, spots: Array, life: float, open := 1.25) -> void:
	var pieces := []
	for i in spots.size():
		pieces += GrowFx.flower(spots[i][0], spots[i][1], 5, open, spots[i][2], i * 1.7)
	GrowFx.up(root, GrowFx.petal(), HEEL, PETAL, pieces, life, {"soft": true, "glow": 0.35, "veins": 1.2, "open_time": 0.35, "sway": 0.02, "heart": Color(HEART, 0.9), "solid": 0.92})
	PropFx.play(root, grain(), spots.size(), life, 12.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - float(spots[i][2]) - 0.15, life - float(spots[i][2]) - 0.15, 0.2, 0.25)
		return Transform3D(Basis.from_scale(Vector3(1.0, 0.8, 1.0) * float(spots[i][1]) * 0.34 * maxf(k, 0.001)), spots[i][0] + Vector3(0, float(spots[i][1]) * 0.24, 0)), {"glow": 1.7})


static var _roots := {}


## A hanging root: it wanders down one meter from the origin.
static func _root(kind: int) -> ArrayMesh:
	if not _roots.has(kind):
		var pts := []
		for i in 13:
			var y := i / 12.0
			pts.append(Vector3(0.10 * sin(y * 5.0 + kind * 2.1) * y, -y, 0.08 * cos(y * 4.0 + kind) * y))
		_roots[kind] = StrandFx.strip(pts)
	return _roots[kind]


## Roots of light let down in a ring `r` wide from `high` meters, `long` meters each.
func _hang(root: Node3D, count: int, r: float, high: float, long: float, life: float, delay := 0.0, wide := 0.07) -> void:
	for kind in 3:
		var pieces := []
		for i in range(kind, count, 3):
			var a := TAU * i / count + 0.5 * RiseFx.odd(i * 3)
			var far := r * (0.72 + 0.28 * RiseFx.odd(i * 7 + 1))
			var l := long * (0.65 + 0.5 * RiseFx.odd(i * 5 + 2))
			pieces.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(l, l, l)), Vector3(sin(a) * far, high, cos(a) * far)), delay + 0.03 * i, wide])
		if not pieces.is_empty():
			StrandFx.up(root, _root(kind), ROOT, pieces, life, {"draw_time": 0.4, "taper": 0.7, "wisp": 0.25, "strength": 0.9, "beads": 2.0, "bead_speed": -0.6})


# ------------------------------------------------------------------ casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"wingbeat":
			_haze(root, PuffFx.ring(6, 0.5 * sc, 0.5 * sc, 1.3, 0.7), 0.6)
			_pollen(root, 14, Vector3(0, 1.1, 0) * sc, 0.8 * sc, 0.4, 0.9)
		"cocoon":
			_pollen(root, 12, Vector3(0, 0.9, 0) * sc, 0.6 * sc, 0.8, 0.9)
			_petals(root, 5, Vector3(0, 1.3, 0) * sc, 0.9, 0.5, 0.24 * sc, 1.0)
		"drift":
			_blossoms(root, [[Vector3.ZERO, 0.75 * sc, 0.0]], 0.9)
			_petals(root, 7, Vector3(0, 0.8, 0) * sc, 1.4, 0.7, 0.24 * sc, 1.0)
			_pollen(root, 14, Vector3(0, 0.8, 0) * sc, 0.9 * sc, 0.7, 1.0)
		"long_winter":
			# She stands in the heart of a great flower as it opens.
			var pieces := GrowFx.ring(7, 0.35 * sc, Vector3(1.05, 1.7, 1.0) * sc, 1.05, 0.0, 0.05)
			GrowFx.up(root, GrowFx.petal(), HEEL, PETAL, pieces, 1.4, {"soft": true, "glow": 0.4, "veins": 1.2, "shut": -0.15, "open_time": 0.6, "sway": 0.0, "heart": Color(HEART, 0.9), "solid": 0.8})
			_pollen(root, 34, Vector3(0, 1.2, 0) * sc, 1.3 * sc, 1.4, 1.5)
			_hang(root, 9, 1.2 * sc, 3.4 * sc, 1.9 * sc, 1.2)
		_:
			_pollen(root, 10, Vector3(0, 1.0, 0) * sc, 0.6 * sc, 0.5, 0.8)
			_petals(root, 3, Vector3(0, 1.2, 0) * sc, 0.8, 0.4, 0.2 * sc, 0.8)


## Wingbeat: her four petals clap shut, and a gust of pollen and loose petals
## runs down the cone.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	var pieces := []
	for s in [-1.0, 1.0]:
		for i in 2:
			var lean := Basis(Vector3.BACK, -s * (0.55 + 0.78 * i))
			pieces.append([Transform3D(lean * Basis.from_scale(Vector3(1.25, 1.0 - 0.22 * i, 1.0) * 1.85), Vector3(s * 0.12, 0.8, -0.1)), 0.02 * i, 1.05])
	GrowFx.up(root, GrowFx.petal(), HEEL, PETAL, pieces, 0.55, {"soft": true, "glow": 0.45, "veins": 1.2, "shut": -0.95, "open_at": 0.02, "open_time": 0.16, "sprout": 0.08, "heart": Color(HEART, 0.9), "sway": 0.0, "solid": 0.8})
	var puffs := []
	for i in 20:
		var odd := RiseFx.odd(i * 3 + 1)
		var a := half * 0.86 * (2.0 * RiseFx.odd(i * 7 + 2) - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * (0.6 + far * 0.62 * odd) + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 5), 0), way * far * (1.55 - 0.9 * odd) + Vector3(0, 0.4, 0), 0.6 + 0.6 * odd, 0.05 + 0.10 * odd])
	_haze(root, puffs, 0.75, 0.28, {"drag": 3.2})
	# Loose petals and grains, carried by the gust and tumbling out of it.
	PropFx.play(root, petal_mesh(), 16, 1.05, far + 1.0, func(i: int, t: float) -> Transform3D:
		return _blown(i, 16, t - 0.05, far, half, 0.26 + 0.14 * RiseFx.odd(i * 5), 1.0), {"glow": 1.0})
	PropFx.play(root, grain(), 46, 1.05, far + 1.0, func(i: int, t: float) -> Transform3D:
		return _blown(i + 40, 46, t - 0.03, far, half, 0.075, 1.0), {"glow": 2.2})
	var arcs := []
	for i in 3:
		arcs.append([Transform3D(Basis.from_scale(Vector3(far, 1, far) * (0.95 - 0.17 * i)), Vector3(0, 0.4 + 0.2 * i, 0)), 0.03 + 0.05 * i, 0.26 - 0.05 * i])
	StrandFx.up(root, StrandFx.arc(half * 1.9), POLLEN, arcs, 0.5, {"swell": Vector2(0.18, 1.0), "wisp": 0.55, "strength": 0.7})
	return true


static func grain() -> ArrayMesh:
	return PropFx.made("ghost_orchid_grain", func(st: SurfaceTool) -> void:
		var c := PropFx.paint(FINE, 1.0)
		for i in 4:
			var a := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0)) * 0.5
			var b := Vector3(cos(TAU * (i + 1) / 4.0), 0, sin(TAU * (i + 1) / 4.0)) * 0.5
			PropFx.face(st, [Vector3.UP * 0.6, a, b], c)
			PropFx.face(st, [Vector3.DOWN * 0.6, b, a], c))


## Where something light is after `t` seconds in a gust `far` long: it never
## leaves the cone.
static func _blown(i: int, _count: int, t: float, far: float, half: float, size: float, life: float) -> Transform3D:
	if t <= 0.0:
		return PropFx.GONE
	var a := half * 0.88 * (2.0 * RiseFx.odd(i * 7 + 3) - 1.0)
	var reach := far * (0.35 + 0.6 * RiseFx.odd(i * 3 + 5)) * (1.0 - exp(-4.2 * t))
	var p := Vector3(sin(a), 0, cos(a)) * (0.5 + reach * 0.93)
	p.y = maxf(1.0 + 0.5 * RiseFx.odd(i * 11) + 0.25 * sin(t * 6.0 + i) - 1.5 * maxf(t - 0.25, 0.0) * (0.6 + 0.6 * RiseFx.odd(i)), 0.06)
	var turn := Basis(Vector3.UP, a + t * 3.0 + i) * Basis(Vector3.RIGHT, t * (7.0 - 5.0 * t) + i)
	return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * clampf((life - t) / 0.25, 0.001, 1.0) * smoothstep(0.0, 0.08, t)), p)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground == "drift":
		_pollen(root, 14, Vector3(0, 0.6, 0) * sc, 0.7 * sc, 0.8, 1.0)
		_blossoms(root, [[Vector3.ZERO, 0.6 * sc, 0.0]], 0.8)
		return true
	if rec.get("cue", "") == "healed":
		_opens(root, sc)
		return true
	if AbilityFx._ok(src) and src != u:
		var line := StrandFx.cord(src, u, 0.65, ROOT, [], 0.14)
		if line != null:
			line.sag = 0.35
	_haze(root, PuffFx.ring(6, 0.7 * sc, 0.4 * sc, -0.6, 0.6), 0.7)
	_pollen(root, 14, Vector3(0, 0.9, 0) * sc, 0.8 * sc, 0.4, 1.0)
	AbilityFx.aura(u, rec, float(rec.get("dur", 3.0)))
	return true


## Cocoon: a closed bud. Five petals stand round the body and lean together over
## it, sepals at the foot, roots of light reaching down the sides.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "cocoon":
		return
	root.set_meta("cocoon", true)
	GrowFx.up(root, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(5, 0.66 * sc, Vector3(1.35, 2.15, 1.0) * sc, -0.16, 0.0, 0.03), life, {"soft": true, "glow": 0.42, "veins": 1.3, "shut": 0.9, "open_time": 0.35,
		"sway": 0.0, "solid": 0.42, "heart": Color(HEART, 0.7)})
	GrowFx.up(root, GrowFx.leaf(), LEAFY[0], LEAFY[1], GrowFx.ring(7, 0.62 * sc, Vector3(0.62, 0.62, 0.8) * sc, 0.45, 0.05, 0.1, 0.4), life, {"soft": true, "glow": 0.2, "veins": 0.8, "open_time": 0.3, "sway": 0.0, "solid": 0.8})
	var turns := []
	for i in 3:
		turns.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(0.80, 1.9, 0.80) * sc), Vector3(0, 0.05, 0)), 0.08 * i, 0.07 * sc])
	StrandFx.up(root, StrandFx.helix(0.7, 0.4), ROOT, turns, life, {"spin": 0.25, "draw_time": 0.5, "taper": 0.5, "strength": 0.8})
	OrbFx.hang(root, OrbFx.SUN, POLLEN, [[Vector3(0, 2.15 * sc, 0), 0.07 * sc, 0.1, 0.0]], life, {"reach": 2.6, "boil": 0.0, "power": 0.6})


## The bud has done its work and opens flat.
func _opens(root: Node3D, sc: float) -> void:
	GrowFx.up(root, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(5, 0.45 * sc, Vector3(1.0, 1.35, 1.0) * sc, 1.35, 0.0, 0.03), 0.95, {"soft": true, "glow": 0.45, "veins": 1.2, "shut": 0.2, "open_time": 0.3, "sprout": 0.05, "sway": 0.0, "solid": 0.8, "heart": Color(HEART, 0.9)})
	GrowFx.shine(root, HEART, 1.2 * sc, 0.9, 0.45)
	_pollen(root, 26, Vector3(0, 0.4, 0) * sc, 0.8 * sc, 1.7, 1.1)


## The bud torn open: its petals fly.
func _torn(root: Node3D, sc: float, u) -> void:
	for n in u.get_children():
		if n.has_meta("cocoon"):
			n.queue_free()
	_petals(root, 9, Vector3(0, 1.1, 0) * sc, 2.0, 0.9, 0.42 * sc, 1.0)
	_pollen(root, 16, Vector3(0, 1.0, 0) * sc, 1.1 * sc, -0.3, 0.8)


## Drift: petals and pollen sift down behind her, and where they land small
## flowers open and are gone again.
func dash(u, _rec: Dictionary) -> bool:
	return WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var spots := []
		for i in 2:
			spots.append([side * (RiseFx.odd(n * 5 + i * 11) - 0.5) * 2.0 + way * 0.5 * i, 0.30 + 0.16 * RiseFx.odd(n + i * 7), 0.12 + 0.1 * i])
		_blossoms(root, spots, 1.0)
		_petals(root, 3, Vector3(0, 1.3, 0), 0.9, 0.1, 0.24, 1.0)
		_pollen(root, 12, Vector3(0, 1.1, 0), 0.9, -0.9, 1.1)
		_haze(root, PuffFx.ring(3, 0.4, 0.6, 0.4, 0.2), 0.8, 0.2), 1.25) != null


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "long_winter":
		return
	_petals(root, 4, Vector3(0, 0.4, 0), 1.0, 0.5, 0.22 * sc, 0.8)
	_pollen(root, 12, Vector3(0, 0.3, 0), 0.7 * sc, 0.3, 0.8)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	if target != null and what in ["wake", "w_mend", "w_break"]:
		var sc := AbilityFx._scale(target)
		match what:
			"wake":
				_petals(root, 8, Vector3(0, 1.6, 0) * sc, 1.6, 0.9, 0.26 * sc, 0.9)
				_pollen(root, 24, Vector3(0, 1.4, 0) * sc, 1.2 * sc, 0.6, 0.8)
			"w_mend":
				_opens(root, sc)
			"w_break":
				_torn(root, sc, target)
		return
	super(what, ev, u, target, root, rec)


# ------------------------------------------------------------ Long Winter

func gather(at: Node3D, r: float, secs: float) -> void:
	if secs <= 0.0:
		return
	_hang(at, 15, r * 0.9, 3.6, 2.2, secs + 0.3)
	_pollen(at, 30, Vector3(0, 2.6, 0), r * 0.9, -1.6, secs + 0.4)
	StrandFx.up(at, StrandFx.hoop(), POLLEN, [[Transform3D(Basis.from_scale(Vector3(r * 0.95, 1, r * 0.95)), Vector3(0, 0.2, 0)), 0.0, 0.18]], secs + 0.25, {"taper": 0.0, "wisp": 0.6, "strength": 0.6, "draw_time": secs})


## The night garden: flowers open all over the ground, roots of light hang over
## them and pollen snows down until it thins to nothing.
func fall(root: Node3D, r: float, life: float) -> void:
	_haze(root, PuffFx.ring(12, r * 0.55, 0.8, 1.8, 0.4), 1.2, 0.3)
	VeilFx.raise(root, ["8A78B0", "F3EAF8", "FFFFFF"], r * 0.97, 2.1, life + 0.3, {"spin": 0.25, "climb": -0.4, "cover": 0.24, "thick": 0.4, "flare": -0.05, "glow": 0.12, "grain": Vector2(2.0, 1.2)})
	# A rim of petals lying open just inside the edge, and flowers between.
	GrowFx.up(root, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(18, r * 0.74, Vector3(1.0, r * 0.235, 1.0), 1.36, 0.05, 0.15), life, {"soft": true, "glow": 0.32, "veins": 1.2, "open_time": 0.6, "sway": 0.03, "heart": Color(HEART, 0.8), "solid": 0.7})
	var spots := []
	for i in 11:
		var a := i * 2.39996
		spots.append([Vector3(sin(a), 0, cos(a)) * r * 0.62 * sqrt((i + 0.6) / 11.0), 0.42 + 0.26 * RiseFx.odd(i * 3), 0.1 + 0.05 * i])
	_blossoms(root, spots, life)
	_hang(root, 21, r * 0.88, 3.9, 2.5, life, 0.05, 0.09)
	var falling := 0.0
	while falling < life - 0.6:
		Night.motes(root, FINE, 34, Vector3(0, 3.0, 0), r * 0.92, -2.8, 0.13, 2.0, falling)
		Night.drift(root, petal_mesh(), 5, Vector3(0, 3.0, 0), r * 0.75, 0.1, 0.26, 2.4, falling)
		falling += 1.0


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	_haze(root, PuffFx.disc(10, area.radius * 0.8, 1.2, 1.0), 1.0, 0.3)
	_pollen(root, 40, Vector3(0, 2.0, 0), area.radius * 0.9, -1.6)


# -------------------------------------------------------------- Wing Dust

## The third dust: a small bud shuts over their head, and the eye with it.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	_pollen(root, 26, Vector3(0, 1.7, 0) * sc, 1.0 * sc, -0.9, 1.3)
	var over := Node3D.new()
	over.position.y = 3.35 * sc
	root.add_child(over)
	GrowFx.up(over, GrowFx.petal(), HEEL, PETAL, GrowFx.ring(5, 0.10 * sc, Vector3(0.7, 0.85, 0.7) * sc, 0.02, 0.0, 0.0), 1.25, {"soft": true, "glow": 0.45, "veins": 1.2, "shut": 1.5, "open_time": 0.55, "sway": 0.0, "solid": 0.85, "heart": Color(HEART, 0.9)})
	var sign := Node3D.new()
	sign.position.y = 0.4 * sc
	over.add_child(sign)
	StrandFx.up(sign, StrandFx.sign_of("shut_eye", LID, false), POLLEN, [[StrandFx.facing(Vector3(0, 0, 0.5), 0.9 * sc), 0.35, 0.12 * sc]], 1.0, {"taper": 0.0, "draw_time": 0.25})
	return true


# ----------------------------------------------------------- basic attack

## Basic attack: a small flower that turns as it flies, shedding pollen.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	PropFx.play(node, _flower(), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 9.0) * Basis.from_scale(Vector3.ONE * 0.36), Vector3.ZERO), {"glow": 1.0})
	OrbFx.hang(node, OrbFx.SUN, POLLEN, [[Vector3(0, 0, 0.05), 0.07, 0.0, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "reach": 2.6, "boil": 0.0, "power": 0.9})
	HandShots.threads(node, POLLEN, 3, 0.09, 1.0, 0.10, {"wisp": 0.45})
	AbilityFx.particles(node, {"tex": "dot", "col": Color(1.6, 1.3, 0.75), "sphere": 0.12, "amount": 10, "life": 0.55, "speed": 0.25, "spread": 180.0, "size": 0.07, "world": true})


## Five petals round a gold heart, facing the way it flies.
static func _flower() -> ArrayMesh:
	return PropFx.made("ghost_orchid_flower", func(st: SurfaceTool) -> void:
		for i in 5:
			var b := Basis(Vector3.BACK, TAU * i / 5.0)
			for s in [1.0, -1.0]:
				PropFx.face(st, [b * Vector3(0, 0.05, 0.10), b * Vector3(0.24 * s, 0.34, -0.02), b * Vector3(0, 0.36, 0.04)], PropFx.paint("D9BEEA", 0.2))
				PropFx.face(st, [b * Vector3(0, 0.36, 0.04), b * Vector3(0.24 * s, 0.34, -0.02), b * Vector3(0, 0.66, -0.06)], PropFx.paint("FFFBF2", 0.35))
		PropFx.lathe(st, [[0.0, -0.08, PropFx.paint("E9B64A", 0.6)], [0.11, 0.0, PropFx.paint("FFE08A", 0.9)], [0.0, 0.10, PropFx.paint("FFF3C4", 1.0)]], 7))


## Each dust on an enemy: one small flower hanging in the air beside them.
func settled(_rec: Dictionary) -> Node3D:
	var out := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _flower()
	m.basis = Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -0.7) * Basis.from_scale(Vector3.ONE * 0.42)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	m.material_override = mat
	out.add_child(m)
	return out


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, POLLEN, 0.30, 0.26)
	PuffFx.burst(f, HAZE[0], HAZE[1], HandShots.puffs(4, 0.22, 0.7, 1.2), 0.35, 0.3)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	PropFx.play(root, petal_mesh(), 5, 0.6, 2.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, 5, t, Vector3.ZERO, 1.8, 1.6, 0.20, 0.6))
	_pollen(root, 9, Vector3.ZERO, 0.5, 0.2, 0.7)
	HandShots.burst(root, POLLEN, 6, 0.45, 0.10, 0.24, -0.6)


# ------------------------------------------------------- recall and death

## The bud has gone into the ground with her: the floor closes over it, a breath
## of pollen comes back up and one petal is left to fall.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, 0.5 * sc, 0.6 * sc, 0.9, 0.3), 0.9, 0.3, {"glow": 0.3})
	StrandFx.up(root, StrandFx.hoop(), POLLEN, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.12, 0)), 0.0, 0.12]], 0.7, {"swell": Vector2(1.0, 0.15), "taper": 0.0, "wisp": 0.5})
	_pollen(root, 34, Vector3(0, 0.15, 0), 0.8 * sc, 2.4, 1.8)
	_petals(root, 3, Vector3(0, 1.5, 0) * sc, 0.6, 0.2, 0.28 * sc, 2.0)
	return true


## Her petals have dropped one by one and she lies among them. As she goes, the
## last of the pollen lifts off her toward the small bud at her side.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	for i in 4:
		MomentKit.later(root, 0.04 + 0.13 * i, func() -> void: _pollen(root, 7, Vector3(0.4 - 0.27 * i, 1.0, -0.1) * sc, 0.4 * sc, -0.7, 0.8))
	MomentKit.later(root, Night.REST, func() -> void:
		PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 0.8, 0.25), 1.0, 0.26, {"glow": 0.3})
		_petals(root, 5, Vector3(0, 0.25, 0) * sc, 0.8, 0.5, 0.26 * sc, 1.2)
		_pollen(root, 34, Vector3(0, 0.25, 0) * sc, 0.9 * sc, 1.9, 1.5))
	return true
