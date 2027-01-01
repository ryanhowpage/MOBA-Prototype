extends RefCounted
## Ghost Orchid's own flower (SkinProps). bud: four tall petals round her,
## 1.9 m high, on a low cushion of roots. p1 (in front), p2 (her left), p3
## (behind) and p4 (her right) hinge at the floor: rotation.x 0 is a shut bud,
## 0.55 stands open round her, 1.35 lies open on the floor. Scale a petal's y
## from 0 to grow it. In the recall the whole bud sinks (position.y -2.1).
## sprout: the small new bud beside her after a death, 0.4 m high; put it about
## 0.7 m to her side and scale it up from 0.

const Wild := preload("res://visuals/wild_shapes.gd")
const PARTS := {"bud": ["p1", "p2", "p3", "p4"], "sprout": []}
const BARK := Color("5E6E4A", 0)
const ROOT := Color("C4CFA4", 0)
const LEAFY := Color("C2D49C", 0.03)
const PALE := Color("FFFBEE", 0.10)
const VIOLET := Color("9A6CC8", 0.10)


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint()
	if id == "sprout":
		SkinProps._part(r, PropFx.made("orchid_sprout", _sprout), paint)
		SkinProps._part(r, ChampionModel.torus(0.035, 0.05, 16), m.mat_team, Vector3(0.05, 0.225, 0))
		return
	SkinProps._part(r, PropFx.made("orchid_foot", _foot), paint)
	SkinProps._part(r, ChampionModel.torus(0.50, 0.535, 40), m.mat_team, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
	for i in 4:
		var at := Node3D.new()
		at.rotation.y = TAU * i / 4.0
		r.add_child(at)
		var p := SkinProps._pivot(at, "p%d" % (i + 1), Vector3(0, 0.05, 0.2))
		SkinProps._part(p, PropFx.made("orchid_petal_%d" % (i % 2), _petal.bind(i % 2)), paint)
		SkinProps._part(p, PropFx.made("orchid_petal_light", _light), m.mat_team)


static func _at(u: float, v: float, wide := 1.0, off := 0.0) -> Vector3:
	var a := (u * 2.0 - 1.0) * 0.98 * wide * (1.0 - 0.25 * v)
	var out := (0.2 + 0.36 * sin(PI * pow(v, 0.62))) * (1.0 - 0.72 * pow(v, 3.0)) + off
	return Vector3(sin(a) * out, 1.88 * v - 0.16 * v * (u * 2.0 - 1.0) * (u * 2.0 - 1.0), cos(a) * out - 0.2)


## One petal, cupped round her, with violet veins; its outside is greener.
static func _petal(st: SurfaceTool, odd: int) -> void:
	var off := 0.02 * odd
	var at := func(u: float, v: float) -> Vector3: return _at(u, v, 1.0, off + 0.012 * sin(u * 20.0) * v)
	var vein := func(u: float) -> float: return pow(maxf(cos(u * TAU * 5.0), 0.0), 8.0)
	Wild.grid(st, at, 20, 12,
		func(u: float, v: float) -> Color: return LEAFY.lerp(PALE, smoothstep(0.05, 0.55, v)).lerp(VIOLET, 0.45 * vein.call(u) * (1.0 - v)),
		func(u: float, v: float) -> Color: return Color("D8BCEC", 0.14).lerp(PALE, smoothstep(0.0, 0.6, v)).lerp(VIOLET, 0.6 * vein.call(u) * (1.0 - v)))


## The team's light down the middle of each petal, on the outside.
static func _light(st: SurfaceTool) -> void:
	var line := []
	for j in 8:
		line.append(_at(0.5, 0.12 + 0.62 * j / 7.0, 1.0, 0.03))
	Wild.stem(st, line, 0.014, 0.006, Color.WHITE, Color.WHITE, 5)


static func _foot(st: SurfaceTool) -> void:
	PropFx.lathe(st, [[0.5, 0.0, BARK], [0.42, 0.045, BARK], [0.0, 0.06, BARK.lightened(0.1)]], 22)
	for i in 14:
		var a := TAU * i / 14.0 + 0.2 * RiseFx.odd(i)
		var d := Vector3(sin(a), 0, cos(a))
		var side := Vector3(d.z, 0, -d.x) * (0.07 if i % 2 else -0.07)
		var l := 0.62 + 0.2 * RiseFx.odd(i * 3 + 1)
		Wild.stem(st, [d * 0.3 + Vector3.UP * 0.05, d * 0.48 + side + Vector3.UP * 0.05, d * l * 0.85 - side * 0.4 + Vector3.UP * 0.02, d * l + side + Vector3.UP * 0.008], 0.024, 0.005, BARK, ROOT, 5)


static func _sprout(st: SurfaceTool) -> void:
	Wild.stem(st, [Vector3.ZERO, Vector3(-0.02, 0.1, 0), Vector3(0.02, 0.18, 0), Vector3(0.05, 0.24, 0)], 0.016, 0.012, BARK, ROOT)
	for i in 3:
		Wild.leaf(st, Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, 1.1), Vector3(0, 0.02, 0)), 0.16, 0.06, BARK, LEAFY, 0.3)
	for i in 4:
		Wild.leaf(st, Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis(Vector3.RIGHT, 0.1), Vector3(0.05, 0.23, 0) + Basis(Vector3.UP, TAU * i / 4.0) * Vector3(0, 0, 0.018)), 0.19, 0.085, LEAFY, PALE, 0.16)
