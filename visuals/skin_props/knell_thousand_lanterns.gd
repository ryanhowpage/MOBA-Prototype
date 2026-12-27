extends RefCounted
## What Thousand Lanterns brings out (SkinProps): a bend of dark water with
## three paper lanterns on it.

const Wild := preload("res://visuals/wild_shapes.gd")
## river: flat on the floor, 1.8 m wide (X) and open in front of her, its
## nearest edge at the prop's origin (put it at z 0.35 or more so it starts
## before her feet). river/l1 to l3: a floating lantern each, the pivot at the
## waterline. l1 rests nearest to her and is the one she sets down, l3 is the
## one in the team's light. The water runs toward +X and away.
const PARTS := {"river": ["l1", "l2", "l3"]}
const AT := [Vector3(-0.12, 0.03, 0.30), Vector3(0.42, 0.03, 0.52), Vector3(-0.56, 0.03, 0.62)]


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, PropFx.made("lantern_river", _water), Wild.paint(0.12))
	for i in 3:
		var p := SkinProps._pivot(r, "l%d" % (i + 1), AT[i])
		p.rotation.y = [0.2, 0.9, -0.5][i]
		p.scale = Vector3.ONE * [1.0, 0.88, 0.94][i]
		SkinProps._part(p, PropFx.made("lantern_boat", _lantern), Wild.paint(0.7))
		if i == 2:
			for y in [0.045, 0.205]:
				SkinProps._part(p, ChampionModel.box(0.176, 0.018, 0.176), m.mat_team, Vector3(0, y, 0))
			SkinProps._part(p, ChampionModel.sphere(0.035, 10), m.mat_team, Vector3(0, 0.225, 0))
		else:
			SkinProps._part(p, ChampionModel.sphere(0.030, 10), SkinProps._glow("FFF0C0", 1.8), Vector3(0, 0.215, 0), Vector3.ZERO, Vector3(1, 1.4, 1))


## The bend: u runs with the water, v across it.
static func _bend(u: float, v: float) -> Vector3:
	var x := lerpf(-0.9, 0.9, u)
	var wide := 0.30 * pow(maxf(sin(PI * clampf(u * 0.94 + 0.03, 0.0, 1.0)), 0.001), 0.45)
	var mid := 0.44 + 0.15 * sin(u * TAU * 0.9 - 0.6)
	return Vector3(x, 0.012, mid + (v * 2.0 - 1.0) * wide)


static func _water(st: SurfaceTool) -> void:
	var paint := func(u: float, v: float) -> Color:
		var across := v * 2.0 - 1.0
		var c := Color("0B1720").lerp(Color("23414A"), smoothstep(0.55, 1.0, absf(across)))
		# Long lines of current, and warm light lying on the water.
		var line := smoothstep(0.86, 0.99, sin(across * 11.0 + sin(u * 9.0) * 1.3))
		c = c.lerp(Color("7FA0A0"), line * 0.45)
		var glow := 0.0
		for at: Vector3 in AT:
			glow += exp(-14.0 * Vector2(_bend(u, v).x - at.x, _bend(u, v).z - at.z).length_squared())
		c = c.lerp(Color("F2A74A"), clampf(glow * 0.42, 0.0, 0.6))
		return Color(c, clampf(0.05 + glow * 0.22, 0.0, 0.4))
	Wild.grid(st, func(u: float, v: float) -> Vector3: return _bend(u, 1.0 - v), 48, 22, func(u: float, v: float) -> Color: return paint.call(u, 1.0 - v))


## A square paper lantern on a small wooden raft, open at the top.
static func _lantern(st: SurfaceTool) -> void:
	var wood := Color("6A4526", 0)
	PropFx.box(st, Vector3(0, 0.008, 0), Vector3(0.22, 0.024, 0.22), wood)
	PropFx.box(st, Vector3(0, 0.026, 0), Vector3(0.17, 0.016, 0.17), Color("8A5E36", 0))
	for s: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		var n := Vector3(s.x, 0, s.y)
		var side := Vector3(-s.y, 0, s.x)
		# The paper glows most low down, where the light stands.
		for k in 4:
			var y0 := 0.036 + 0.042 * k
			var c := Color("FFD68A").lerp(Color("FFF1D2"), k / 3.0)
			var w0 := 0.078 + 0.004 * k
			var w1 := 0.082 + 0.004 * k
			PropFx.face(st, [n * w0 - side * w0 + Vector3.UP * y0, n * w0 + side * w0 + Vector3.UP * y0, n * w1 + side * w1 + Vector3.UP * (y0 + 0.042), n * w1 - side * w1 + Vector3.UP * (y0 + 0.042)], Color(c, 0.52 - 0.09 * k))
		PropFx.box(st, n * 0.083 + side * 0.083 + Vector3.UP * 0.12, Vector3(0.013, 0.172, 0.013), wood)
		PropFx.box(st, n * 0.092 + Vector3.UP * 0.204, Vector3(0.196 if s.y != 0 else 0.013, 0.012, 0.013 if s.y != 0 else 0.196), wood)
