extends "res://visuals/fx_kits/bloom.gd"
## Four Seasons (Bloom): blossom petals in spring, ripe fruit in summer, turned
## leaves and the first frost in autumn. The same garden each time, a season
## later. Presentation only.

const Winter := preload("res://visuals/fx_kits/skins/winter.gd")
const Ice := preload("res://visuals/fx_kits/skins/ice.gd")
## Per season: petal low and high, leaf low and high, light, haze low and high.
const YEAR := [
	{"petal": [Color("A03A98"), Color("FFB0EA")], "leaf": [Color("5A7A1E"), Color("C8E66A")], "light": ["A8489C", "FFB6EC", "FFFFFF"], "haze": [Color("9A5A92"), Color("FFD2F2")]},
	{"petal": [Color("C8860E"), Color("FFE45A")], "leaf": [Color("4E6E14"), Color("B4D83C")], "light": ["A87E10", "FFE464", "FFFFE8"], "haze": [Color("8A8A22"), Color("F2F09A")]},
	{"petal": [Color("A85A0C"), Color("FFB43C")], "leaf": [Color("8A5210"), Color("F0A02E")], "light": ["B06A10", "FFC45A", "FFF8E4"], "haze": [Color("8A6A3A"), Color("F6E0B4")]},
]


## What falls and flies in season `f`: petals and all their kin.
static func _thing(f: int, i := 0) -> ArrayMesh:
	match f:
		1:
			return Winter.fruit(i % 3)
		2:
			return Winter.maple(i % 3)
	return PropFx.made("winter_petal", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.5), Vector2(0.3, -0.1), Vector2(0.34, 0.25), Vector2(0.14, 0.5), Vector2(0, 0.38), Vector2(-0.14, 0.5), Vector2(-0.34, 0.25), Vector2(-0.3, -0.1)]), 0.03, PropFx.paint("FFB0EA", 0.6), Vector3.ZERO, PropFx.paint("FFFFFF", 0.7)))


## A handful of the season thrown up: two kinds at once.
func _shed(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8, way := Vector3.ZERO) -> void:
	var big: float = size * [0.85, 0.62, 1.0][f]
	Winter.toss(root, _thing(f, 0), count - count / 2, at, out, up, big, life, 0.0, way, 0.7)
	Winter.toss(root, _thing(f, 1), count / 2, at, out * 0.8, up * 1.1, big, life, 0.04, way, 0.7)


func _rise(root: Node3D, f: int, count: int, r: float, high: float, size: float, life: float) -> void:
	Winter.wind(root, _thing(f, 0), count - count / 2, r, high, size * [0.85, 0.62, 1.0][f], life, 0.7, 0.0, 0.7)
	Winter.wind(root, _thing(f, 2), count / 2, r * 0.9, high, size * [0.85, 0.62, 1.0][f], life, 0.9, 0.05, 0.7)


func _petals_of(root: Node3D, f: int, pieces: Array, life: float) -> void:
	var y: Dictionary = YEAR[f]
	GrowFx.up(root, GrowFx.petal() if f < 2 else GrowFx.leaf(), y.petal[0], y.petal[1], pieces, life, {"soft": true, "glow": 0.8, "veins": 0.4, "shut": -0.12, "open_time": 0.4, "heart": Color("FFF0A0", 0.9)})


func _leaves_of(root: Node3D, f: int, count: int, r: float, tall: float, life: float, open := 1.0) -> void:
	var y: Dictionary = YEAR[f]
	GrowFx.up(root, GrowFx.leaf(), y.leaf[0], y.leaf[1], GrowFx.ring(count, r, Vector3.ONE * tall, open), life, {"soft": true, "veins": 0.8, "glow": 0.5})


## The first frost, on everything the third form does.
func _frost(root: Node3D, f: int, r: float, sc: float, life: float) -> void:
	if f == 2:
		Ice.grow(root, RiseFx.ring(6, r, Vector3(0.16, 0.36, 0.16) * sc, 0.45, 0.08), life)
		Ice.burst(root, Vector3(0, 0.6, 0) * sc, 6, 1.4, 1.4, 0.13 * sc, life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	match rec.ground:
		"graft":
			_leaves_of(root, f, 7, 0.55 * sc, 0.75 * sc, 0.7)
			_shed(root, f, 6 + 2 * f, Vector3(0, 0.7, 0) * sc, 1.5, 1.6, 0.26 * sc)
		"spores":
			_leaves_of(root, f, 6, 0.55 * sc, 0.6 * sc, 0.6)
			PuffFx.burst(root, YEAR[f].haze[0], YEAR[f].haze[1], PuffFx.ring(6, 0.5 * sc, 0.7 * sc, 1.2, 0.6), 0.7, 0.45, {"glow": 0.3})
			_shed(root, f, 4 + 2 * f, Vector3(0, 0.5, 0) * sc, 2.0, 1.4, 0.22 * sc)
		"heartwood":
			GrowFx.up(root, GrowFx.vine(), WOOD, YEAR[f].leaf[1], GrowFx.ring(7, 0.6 * sc, Vector3.ONE * 0.95 * sc, 0.2), 0.7, {"glow": 0.4})
			_rise(root, f, 6 + 2 * f, 0.8 * sc, 1.6 * sc, 0.26 * sc, 0.8)
			_frost(root, f, 0.85 * sc, sc, 0.7)
		"verdant":
			_leaves_of(root, f, 8, 1.15 * sc, 1.2 * sc, 1.35, 1.25)
			_petals_of(root, f, GrowFx.ring(9, 0.85 * sc, Vector3.ONE * 1.45 * sc, 1.05, 0.05, 0.08) + GrowFx.ring(7, 0.6 * sc, Vector3.ONE * 1.2 * sc, 0.62, 0.12, 0.08, 0.3), 1.3)
			_rise(root, f, 14 + 4 * f, 1.4 * sc, 2.8 * sc, 0.34 * sc, 1.3)
			GrowFx.shine(root, Color(YEAR[f].light[1]), 2.0 * sc, 1.3, 0.45)
			_frost(root, f, 1.5 * sc, sc * 1.6, 1.2)
		_:
			_petals_of(root, f, GrowFx.ring(6, 0.5 * sc, Vector3.ONE * 0.55 * sc, 1.0, 0.0, 0.1), 0.7)
			_shed(root, f, 4, Vector3(0, 0.5, 0) * sc, 1.2, 1.4, 0.2 * sc)


## Verdant Ring: the season sweeps out as far as it heals.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "verdant":
		return
	var f := Winter.form(rec)
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null and a.ally_radius > 0.0 else 8.0))
	var beds := []
	var grass := []
	for i in 18:
		var far := sqrt((i + 3.5) / 21.0) * r * 0.94
		var turn := i * 2.39996
		var at := Vector3(sin(turn), 0, cos(turn)) * far
		var wait := 0.05 + 0.4 * far / r
		if i % 2 == 0 or f == 0:
			beds += GrowFx.flower(at, 0.34 + 0.2 * RiseFx.odd(i), 5, 0.95, wait, turn)
		grass.append([Transform3D(Basis(Vector3.UP, turn + 0.8) * Basis.from_scale(Vector3.ONE * (0.45 + 0.25 * RiseFx.odd(i))), at), wait, 0.7])
	_petals_of(root, f, beds, 1.0)
	GrowFx.up(root, GrowFx.leaf(), YEAR[f].leaf[0], YEAR[f].leaf[1], grass, 1.0, {"soft": true, "veins": 0.6, "glow": 0.5})
	Winter.hoops(root, YEAR[f].light, [[0.25, r, 0.28, 0.0]], 0.7, {"swell": Vector2(0.1, 1.0), "wisp": 0.6})
	# Petals blow out, fruit drops, leaves come down.
	PropFx.play(root, _thing(f, 0), 16 + 4 * f, 1.5, r + 4.0, func(i: int, t: float) -> Transform3D:
		var far := sqrt((i + 1.0) / (17.0 + 4 * f)) * r * 0.95
		t -= 0.4 * far / r
		if t <= 0.0 or t >= 1.1:
			return PropFx.GONE
		var high := 1.7 * (1.0 - t / 1.1) if f != 1 else maxf(1.5 - 6.0 * t * t, 0.12)
		var at := Vector3(sin(i * 2.39996) * far + (0.2 * sin(t * 5.0 + i) if f != 1 else 0.0), high + 0.08, cos(i * 2.39996) * far)
		return Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), i + t * 3.0) * Basis(Vector3.RIGHT, 0.0 if f == 1 else 1.0 + 0.5 * sin(t * 4.0 + i)) * Basis.from_scale(Vector3.ONE * [0.26, 0.24, 0.36][f] * PropFx.pop(t, 1.1, 0.12, 0.25)), at), {"glow": 0.7})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	var y: Dictionary = YEAR[f]
	match rec.ground:
		"heartwood":
			var look := {"glow": 0.3, "veins": 0.7, "rough": 0.9, "shut": 0.95, "open_time": 0.28, "sway": 0.0, "bands": 0.0}
			GrowFx.up(root, GrowFx.bark(), WOOD, SAPWOOD, GrowFx.ring(6, 0.82 * sc, Vector3(1.5, 1.45, 1.1) * sc, -0.10, 0.0, 0.12), 1.35, look)
			_leaves_of(root, f, 7, 0.95 * sc, 0.55 * sc, 1.3, 1.1)
			Winter.orbit(root, _thing(f, 1), 4 + f, 0.95 * sc, 1.2 * sc, [0.24, 0.2, 0.32][f] * sc, 1.3, 0.25)
			_frost(root, f, 1.0 * sc, sc, 1.2)
			_tie(src, u, 0.55, [WOOD, SAPWOOD, y.leaf[1]])
		"graft":
			_petals_of(root, f, GrowFx.ring(8, 0.72 * sc, Vector3.ONE * 0.9 * sc, 1.0, 0.1, 0.1), 1.15)
			_leaves_of(root, f, 6, 0.9 * sc, 0.75 * sc, 1.2, 1.2)
			_rise(root, f, 7 + 2 * f, 0.75 * sc, 1.8 * sc, 0.24 * sc, 1.0)
			GrowFx.shine(root, Color(y.light[1]), 1.3 * sc, 1.1, 0.4)
			_tie(src, u, 0.7, [y.leaf[0], y.leaf[1], POLLEN])
		"verdant":
			_petals_of(root, f, GrowFx.ring(7, 0.7 * sc, Vector3.ONE * 0.75 * sc, 1.0, 0.15, 0.1), 1.3)
			_rise(root, f, 6 + 2 * f, 0.7 * sc, 1.7 * sc, 0.24 * sc, 1.1)
			GrowFx.shine(root, Color(y.light[1]), 1.1 * sc, 1.2, 0.35)
		"spores":
			pass
		_:
			_petals_of(root, f, GrowFx.ring(5, 0.62 * sc, Vector3.ONE * 0.4 * sc, 1.05, 0.0, 0.1), 0.8)
			_shed(root, f, 2, Vector3(0, 1.0, 0) * sc, 0.6, 0.8, 0.18 * sc, 0.6)
	return true


func _tie(src, u, life: float, rope: Array) -> void:
	if AbilityFx._ok(src) and src != u:
		var c := StrandFx.cord(src, u, life, ["8A7A1A", "F0E07A", "FFFBD8"], rope, 0.32)
		if c != null:
			c.sag = 0.35


## Pollinate has no form to go by, so it is what every season has: seeds.
func pollinate(root: Node3D, r: float) -> void:
	SkinKit.painting = null
	PuffFx.burst(root, Color("A8863A"), Color("FFF2C4"), PuffFx.ring(7, 0.35, 0.65, 1.6, 0.9), 0.75, 0.4, {"glow": 0.35, "dense": 0.1})
	AbilityFx.particles(root, {"tex": "petal", "col": Color("FFD88A"), "pos": Vector3(0, 0.7, 0), "amount": 12, "life": 1.1, "speed": r * 0.9,
		"dir": Vector3.UP, "spread": 80.0, "damping": r * 0.7, "gravity": Vector3(0, -0.8, 0), "size": 0.17, "spin": true, "once": true})
	Winter.hoops(root, ["9A7A1E", "FFE48A", "FFFBE0"], [[0.12, r, 0.15, 0.0]], 0.7, {"swell": Vector2(0.1, 1.0), "wisp": 0.8, "strength": 0.6})


## Spore Cloud: petals on the haze, fruit in the grass, or a cold leaf fall.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if field.ability == null:
		return
	var f := Winter.form(rec)
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	var y: Dictionary = YEAR[f]
	if f == 0:
		var beds := []
		for i in 7:
			beds += GrowFx.flower(Vector3(sin(TAU * i / 7.0), 0, cos(TAU * i / 7.0)) * r * 0.8, 0.5, 5, 0.9, 0.05 * i, i)
		_petals_of(zone, f, beds, from + last)
	else:
		PropFx.play(zone, _thing(f, 0), 10, from + last, r + 2.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 10.0
			var on: float = PropFx.pop(t - 0.03 * i, from + last - 0.03 * i, 0.15, 0.3) * [0.0, 0.4, 0.62][f]
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.0 if f == 1 else -1.25) * Basis.from_scale(Vector3.ONE * maxf(on, 0.001)), Vector3(sin(a) * r * 0.82, 0.2 if f == 1 else 0.12, cos(a) * r * 0.82)), {"glow": 0.5})
		_leaves_of(zone, f, 9, r * 0.8, 0.45, from + last, 1.0)
	if f == 2:
		Ice.grow(zone, RiseFx.ring(9, r * 0.9, Vector3(0.18, 0.34, 0.18), 0.4, from, 0.6), last)
	var puffs := []
	var waves := maxi(1, ceili(last / 0.75))
	for w in waves:
		for p: Array in PuffFx.disc(9, r * 0.74, 1.35, 0.35, from + w * last / waves):
			p[0] += Vector3(0, 0.12, 0)
			puffs.append(p)
	PuffFx.burst(zone, y.haze[0], y.haze[1], puffs, minf(1.7, last), 0.55, {"rise": 0.22, "drag": 0.8, "grow": 1.35, "glow": 0.3, "dense": 0.12})
	Winter.orbit(zone, _thing(f, 2), 6, r * 0.55, 0.5, [0.2, 0.17, 0.26][f], last, 0.12, from, 0.8)


## Basic attack: one blossom, one fruit, one leaf.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	var y: Dictionary = YEAR[f]
	var spin := HandShots.spinner(node, [10.0, 6.0, 14.0][f])
	if f == 0:
		var face := Node3D.new()
		face.basis = HandShots.FORE
		spin.add_child(face)
		_petals_of(face, f, GrowFx.flower(Vector3(0, -0.02, 0), 0.44, 6, 1.3), HandShots.FLIGHT)
	else:
		Winter.one(spin, _thing(f, 0), HandShots.FLIGHT, 2.0, func(_t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * (0.32 if f == 1 else 0.5)), Vector3.ZERO), 0.9)
	HandShots.threads(node, y.light, 2, 0.05, 1.0, 0.13, {"wriggle": 0.09, "wriggle_size": 2.0})
	AbilityFx.particles(node, {"tex": "petal", "col": y.petal[1], "sphere": 0.1, "amount": 9, "life": 0.5, "speed": 0.5, "spread": 180.0, "size": 0.12, "spin": true, "add": false, "world": true})


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(at, YEAR[Winter.form(rec)].light, 0.28)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	_shed(root, f, 4 + f, Vector3.ZERO, 1.6, 1.3, 0.17, 0.5)
	HandShots.hoop(root, YEAR[f].light, 0.36, 0.28, 0.0, 0.1)
	if f == 2:
		Ice.burst(root, Vector3.ZERO, 5, 1.4, 1.0, 0.11, 0.45)


# --------------------------------------------------------- leaving and dying

## The year is over: snow comes down on the place, and one petal with it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Ice.fall(root, 1.2 * sc, 2.4 * sc, 12 + 6 * f, 1.5, 0.14 * sc)
	_shed(root, f, 6 + 3 * f, Vector3(0, 2.0, 0) * sc, 1.2, 0.6, 0.26 * sc, 1.4)
	Ice.puffs(root, PuffFx.ring(7, 0.6 * sc, 0.55 * sc, 1.0, 0.3), 0.9, 0.4)
	return true


## All the leaves at once. The bud that stays is the model's own; when it goes
## with the body (1.6 s), green comes up in a wide ring.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	_shed(root, f, 14 + 5 * f, Vector3(0, 1.4, 0) * sc, 2.0, 1.2, 0.3 * sc, 1.3)
	MomentKit.later(root, 1.6, func() -> void:
		SkinKit.painting = null
		GrowFx.up(root, GrowFx.leaf(), Color("5A7A1E"), Color("C4E45A"), GrowFx.ring(6 + f, 0.95 * sc, Vector3.ONE * 0.26 * sc, 0.6), 1.0, {"soft": true, "glow": 0.5})
		Winter.sparks(root, Color("FFF0A0"), Vector3(0, 0.25, 0), 8, 0.9))
	return true
