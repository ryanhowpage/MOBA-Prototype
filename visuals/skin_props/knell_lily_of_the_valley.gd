extends RefCounted
## What Lily Of The Valley brings out (SkinProps): six small white bell flowers
## that come up in a circle round her.

const Wild := preload("res://visuals/wild_shapes.gd")
## ring: 1.6 m wide on the floor. ring/b1 to b6: one flower each, its pivot at
## its root, b1 in front (+Z) and the rest counterclockwise seen from above.
## Scale one up from 0 to grow it; turn x (positive leans out) or z to ring it.
## b1 is lit in the team's light.
const PARTS := {"ring": ["b1", "b2", "b3", "b4", "b5", "b6"]}
const TALL := 0.52


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint(0.5)
	for i in 6:
		var a := TAU * i / 6.0
		var p := SkinProps._pivot(r, "b%d" % (i + 1), Vector3(sin(a) * 0.8, 0, cos(a) * 0.8))
		p.rotation.y = a
		var size := 1.0 + 0.10 * (i % 2)
		SkinProps._part(p, PropFx.made("lily_bell_flower", _flower), paint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * size)
		var heart := Vector3(0, TALL - 0.155, -0.165) * size
		if i == 0:
			SkinProps._part(p, ChampionModel.sphere(0.030, 12), m.mat_team, heart)
			SkinProps._part(p, ChampionModel.torus(0.088, 0.102, 24), m.mat_team, heart + Vector3(0, -0.012, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
			SkinProps._part(p, ChampionModel.torus(0.06, 0.075, 20), m.mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
		else:
			SkinProps._part(p, ChampionModel.sphere(0.024, 10), SkinProps._glow("FFF6D2", 1.4), heart)


## One flower: two broad leaves, a stem that bows inward (-Z) and a white bell.
static func _flower(st: SurfaceTool) -> void:
	var low := Color("3E5A3A", 0)
	var high := Color("9DBE86", 0)
	var pts := []
	for k in 10:
		var t := k / 9.0
		pts.append(Vector3(0, TALL * sin(minf(t * 1.28, 1.0) * PI * 0.5) - 0.045 * maxf(0.0, t - 0.78) / 0.22, -0.165 * t * t))
	Wild.stem(st, pts, 0.013, 0.007, low, high, 6)
	for s: float in [1.0, -1.0]:
		Wild.leaf(st, Transform3D(Basis(Vector3.UP, s * 1.35) * Basis(Vector3.RIGHT, 0.34), Vector3.ZERO), 0.36, 0.15, low, high, 0.35)
	# The bell: six points that curl out at the rim.
	var top := Vector3(0, TALL - 0.045, -0.165)
	var bell := func(u: float, v: float) -> Vector3:
		var w := v * TAU
		var r := 0.094 * sin(minf(u * 1.25, 1.0) * PI * 0.5) + 0.022 * smoothstep(0.78, 1.0, u)
		var tip := 0.5 + 0.5 * cos(w * 6.0)
		return top + Vector3(cos(w) * r, -0.135 * u + 0.022 * (1.0 - tip) * smoothstep(0.7, 1.0, u), sin(w) * r)
	var out := func(u: float, _v: float) -> Color: return Color(Color("DDE8C4").lerp(Color("FFFFFF"), smoothstep(0.0, 0.35, u)), 0.18)
	var inner := func(u: float, _v: float) -> Color: return Color(Color("FFF2C4").lerp(Color("FFFFFF"), u), 0.45)
	Wild.grid(st, bell, 8, 24, inner, out)
