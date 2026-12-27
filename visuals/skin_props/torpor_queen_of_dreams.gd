extends RefCounted
## What the Queen Of Dreams brings to bed (SkinProps). bed: a small canopy bed,
## 1.8 m long, head end at -Z, its mattress top 0.44 m over the floor; the team's
## light runs along the headboard. Stand it about 0.95 m beside her. blanket:
## scale.z 0.08 is rolled up at the foot, 1.0 is drawn up to the pillow. flame:
## the light of the candle on the headboard; hide it (scale 0.001) when she
## blows it out. dream: a small bubble with a moon in it, 0.3 m wide, that
## floats up from her after a death and pops.

const Wild := preload("res://visuals/wild_shapes.gd")
const PARTS := {"bed": ["blanket", "flame"], "dream": []}
const WOOD := Color("4A3560", 0)
const WOOD_HI := Color("7A5C98", 0)
const LINEN := Color("F4ECFA", 0.05)
const SILK := Color("6B4AA0", 0.04)
const SILK_HI := Color("B79AE0", 0.06)
const SILVER := Color("D9DCEC", 0.1)
const MOON := Color("FFEBB4", 0.8)


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint()
	if id == "dream":
		SkinProps._part(r, ChampionModel.sphere(0.15, 20), SkinProps._ghost("DCC8FF", 0.3)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		SkinProps._part(r, PropFx.made("queen_dream", func(st: SurfaceTool) -> void: _moon(st, Vector3.ZERO, 0.08, 0.02)), paint)
		SkinProps._part(r, ChampionModel.torus(0.142, 0.152, 28), SkinProps._glow("F0E4FF", 0.8), Vector3.ZERO, Vector3(90, 0, 0))
		return
	SkinProps._part(r, PropFx.made("queen_bed", _bed), paint)
	SkinProps._part(r, ChampionModel.box(0.86, 0.035, 0.03), m.mat_team, Vector3(0, 0.78, -0.862))
	SkinProps._part(r, ChampionModel.box(0.86, 0.035, 0.03), m.mat_team, Vector3(0, 0.78, -0.948))
	SkinProps._part(r, ChampionModel.box(0.86, 0.03, 0.03), m.mat_team, Vector3(0, 0.30, 0.93))
	var blanket := SkinProps._pivot(r, "blanket", Vector3(0, 0.44, 0.84))
	SkinProps._part(blanket, PropFx.made("queen_blanket", _blanket), paint)
	var flame := SkinProps._pivot(r, "flame", Vector3(0.36, 1.13, -0.905))
	SkinProps._part(flame, ChampionModel.sphere(0.022, 10), SkinProps._glow("FFD27A", 2.0), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(0.8, 1.7, 0.8))


static func _bed(st: SurfaceTool) -> void:
	PropFx.box(st, Vector3(0, 0.24, 0), Vector3(0.94, 0.12, 1.8), WOOD)
	PropFx.box(st, Vector3(0, 0.36, 0), Vector3(0.86, 0.14, 1.70), LINEN)
	# Head and foot boards with a rounded top.
	for z: float in [-0.905, 0.905]:
		var tall := 0.62 if z < 0.0 else 0.3
		var out := PackedVector2Array([Vector2(-0.47, 0.1), Vector2(0.47, 0.1), Vector2(0.47, 0.3 + tall * 0.6)])
		for i in 9:
			var a := PI * i / 8.0
			out.append(Vector2(cos(a) * 0.46, 0.3 + tall * 0.6 + sin(a) * tall * 0.45))
		out.append(Vector2(-0.47, 0.3 + tall * 0.6))
		PropFx.sheet(st, out, 0.05, WOOD_HI if z < 0.0 else WOOD, Vector3(0, 0, z), WOOD)
	_moon(st, Vector3(0, 0.93, -0.87), 0.09, 0.02)
	# Four posts and a cloth roof with a scalloped hem.
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.9, 0.9]:
			PropFx.lathe(st, [[0.028, 0.0, WOOD], [0.022, 0.2, WOOD_HI], [0.03, 0.5, WOOD], [0.018, 0.56, WOOD_HI], [0.018, 1.46, SILVER], [0.036, 1.5, SILVER], [0.0, 1.56, SILVER]], 8, 0.0, TAU, Vector3(x, 0, z))
	var roof := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 0.94, 1.40 + 0.17 * sin(PI * u), (v - 0.5) * 1.84)
	var dots := func(u: float, v: float) -> Color:
		return SILK.lerp(SILK_HI, 0.5 + 0.5 * cos(v * TAU * 4.0))
	Wild.grid(st, roof, 10, 16, dots, func(_u: float, _v: float) -> Color: return SILK_HI)
	for x: float in [-0.47, 0.47]:
		Wild.grid(st, func(u: float, v: float) -> Vector3: return Vector3(x + 0.012 * sin(u * 50.0) * v, 1.41 - v * (0.15 + 0.05 * absf(sin(u * PI * 6.0))), (u - 0.5) * 1.84), 24, 2, func(_u: float, v: float) -> Color: return SILK.lerp(SILVER, v), func(_u: float, _v: float) -> Color: return SILK)
	# Two pillows and the candle.
	for x: float in [-0.21, 0.21]:
		Wild.grid(st, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var b := (v - 0.5) * PI
			return Vector3(x, 0.5, -0.66) + Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.6) * 0.2, 0.0, signf(sin(a)) * pow(absf(sin(a)), 0.6) * 0.14) * pow(cos(b), 0.6) + Vector3.UP * sin(b) * 0.08, 16, 8, func(_u: float, _v: float) -> Color: return LINEN)
	PropFx.lathe(st, [[0.05, 0.98, SILVER], [0.052, 1.0, SILVER], [0.02, 1.005, LINEN], [0.02, 1.12, LINEN], [0.0, 1.125, LINEN]], 10, 0.0, TAU, Vector3(0.36, 0, -0.905))
	PropFx.lathe(st, [[0.012, 0.86, SILVER], [0.05, 0.98, SILVER]], 8, 0.0, TAU, Vector3(0.36, 0, -0.905))


## A quilt from its roll at the foot toward the pillow (-Z), over both edges.
static func _blanket(st: SurfaceTool) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 1.36
		var over := maxf(absf(x) - 0.44, 0.0)
		return Vector3(clampf(x, -0.46, 0.46) + signf(x) * over * 0.12, 0.045 - over * 1.02 + 0.018 * absf(sin(v * PI * 5.0)) * absf(sin(u * PI * 6.0)), -1.24 * v)
	Wild.grid(st, at, 24, 16, func(u: float, v: float) -> Color: return MOON if posmod(int(u * 6.0) * 3 + int(v * 5.0) * 5, 11) == 0 and absf(fposmod(u * 6.0, 1.0) - 0.5) + absf(fposmod(v * 5.0, 1.0) - 0.5) < 0.22 else SILK.lerp(SILK_HI, 0.5 + 0.5 * sin(v * 9.0 + u * 5.0)), func(_u: float, _v: float) -> Color: return LINEN)
	# The roll at the foot, lying across the bed.
	Wild.grid(st, func(u: float, v: float) -> Vector3:
		var r := 0.055 if v > 0.02 and v < 0.98 else 0.0
		return Vector3((v - 0.5) * 0.94, 0.03 + r * sin(u * TAU), 0.03 + r * cos(u * TAU)), 12, 8, func(_u: float, _v: float) -> Color: return SILK_HI)


static func _moon(st: SurfaceTool, at: Vector3, r: float, thick: float) -> void:
	var out := PackedVector2Array()
	for i in 11:
		var a := lerpf(-1.9, 1.9, i / 10.0) + PI
		out.append(Vector2(cos(a), sin(a)) * r)
	for i in 9:
		var a := lerpf(1.45, -1.45, i / 8.0) + PI
		out.append(Vector2(cos(a) * 0.8 + 0.28, sin(a) * 0.92) * r)
	PropFx.sheet(st, out, thick, MOON, at)
