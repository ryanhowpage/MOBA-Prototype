extends RefCounted
## The great trumpet flower Hummingbird drinks from and leaves in (SkinProps).
## flower: stands on its own foot, 1.6 m high; put it about 0.9 m ahead of her
## (position.z), where its mouth looks back at her and up. bloom is the whole
## head on its stem (rotation.x nods it). p1 to p5 are the petals round the
## mouth: rotation.x 0 is a shut bud, about 0.75 half open, 1.35 wide open.
## Scale the flower's y from 0 to grow it out of the floor.

const Wild := preload("res://visuals/wild_shapes.gd")
const PARTS := {"flower": ["bloom", "p1", "p2", "p3", "p4", "p5"]}
const STEM := Color("6E8A3E", 0)
const STEM_HI := Color("B8CC74", 0)
const DEEP := Color("8A3C8E", 0.05)
const WARM := Color("F2A048", 0.12)
const CREAM := Color("FFEBC0", 0.18)


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint()
	SkinProps._part(r, PropFx.made("hummingbird_stem", _stem), paint)
	var bloom := SkinProps._pivot(r, "bloom", Vector3(0, 1.17, 0.13))
	var cup := SkinProps._pivot(bloom, "cup", Vector3.ZERO)
	cup.rotation.x = -0.86
	SkinProps._part(cup, PropFx.made("hummingbird_cup", _cup), paint)
	SkinProps._part(cup, ChampionModel.torus(0.105, 0.128, 24), m.mat_team, Vector3(0, 0.27, 0))
	for i in 5:
		var at := Node3D.new()
		at.rotation.y = TAU * i / 5.0
		cup.add_child(at)
		var p := SkinProps._pivot(at, "p%d" % (i + 1), Vector3(0, 0.33, 0.148))
		SkinProps._part(p, PropFx.made("hummingbird_petal", _petal), paint)


static func _stem(st: SurfaceTool) -> void:
	Wild.stem(st, [Vector3(0, 0, 0), Vector3(0.02, 0.35, 0.1), Vector3(-0.02, 0.75, 0.2), Vector3(0, 1.08, 0.21), Vector3(0, 1.17, 0.13)], 0.045, 0.03, STEM, STEM_HI, 8)
	for i in 6:
		Wild.leaf(st, Transform3D(Basis(Vector3.UP, TAU * i / 6.0 + 0.3) * Basis(Vector3.RIGHT, 1.15), Vector3(0, 0.02, 0)), 0.42 + 0.08 * (i % 2), 0.17, STEM, STEM_HI, 0.3)
	Wild.leaf(st, Transform3D(Basis(Vector3.UP, 1.4) * Basis(Vector3.RIGHT, 0.7), Vector3(0.02, 0.42, 0.12)), 0.36, 0.14, STEM, STEM_HI, 0.35)
	Wild.leaf(st, Transform3D(Basis(Vector3.UP, -1.6) * Basis(Vector3.RIGHT, 0.8), Vector3(-0.01, 0.68, 0.18)), 0.32, 0.13, STEM, STEM_HI, 0.35)


## The trumpet along +Y, its sepals and three stamens tipped with light.
static func _cup(st: SurfaceTool) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var wide := 0.045 + 0.105 * v * v + 0.022 * sin(v * PI)
		return Vector3(cos(u * TAU) * wide, 0.34 * v, sin(u * TAU) * wide)
	Wild.grid(st, at, 20, 6, func(_u: float, v: float) -> Color: return STEM_HI.lerp(WARM, clampf(v * 1.6, 0.0, 1.0)), func(_u: float, v: float) -> Color: return CREAM.lerp(DEEP, 1.0 - v))
	for i in 5:
		Wild.leaf(st, Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 5.0) * Basis(Vector3.RIGHT, 0.32), Vector3(0, -0.02, 0)), 0.17, 0.07, STEM, STEM_HI, 0.0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var tip := Vector3(cos(a) * 0.06, 0.47, sin(a) * 0.06)
		Wild.stem(st, [Vector3.ZERO, tip * 0.6, tip], 0.008, 0.006, CREAM, CREAM, 5)
		PropFx.box(st, tip, Vector3.ONE * 0.034, Color("FFD060", 0.9), 0.5)


## A petal along +Y from the rim, cupped round the axis, its face inward.
static func _petal(st: SurfaceTool) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var w := 0.105 * (1.0 + 1.15 * sin(v * PI * 0.80)) * sqrt(maxf(1.0 - pow(v, 5.0), 0.0))
		var x := (u * 2.0 - 1.0) * w
		return Vector3(x, 0.44 * v, 0.055 * sin(v * PI) - 0.115 * v * v - x * x * 1.5 + 0.012 * sin(u * 18.0) * v)
	Wild.grid(st, at, 8, 8, func(_u: float, v: float) -> Color: return WARM.lerp(Color("C98AE0", 0.12), v * v), func(u: float, v: float) -> Color: return DEEP.lerp(CREAM, smoothstep(0.0, 0.7, v + 0.12 * cos(u * 25.0))))
