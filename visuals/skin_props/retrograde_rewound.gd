extends RefCounted
## What Rewound brings out for its recall (SkinProps): `shards`, a clock face on
## the floor in four broken quarters. `s1` to `s4` at zero make one whole dial,
## 1.6 m wide; push each out along its own corner (s1 +X+Z, s2 +X-Z, s3 -X-Z,
## s4 -X+Z) and turn it a little to break the dial.

const PARTS := {"shards": ["s1", "s2", "s3", "s4", "hour", "minute"]}
const R := 0.80


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var face := SkinProps._paint("F3ECDA")
	var gold := SkinProps._paint("D9A441", true)
	var ink := SkinProps._paint("3A2A5A")
	var glow := SkinProps._glow("D9B8FF", 1.0)
	for i in 4:
		var s := SkinProps._pivot(r, "s%d" % (i + 1), Vector3.ZERO)
		# This quarter runs from a0 to a0 + 90 degrees, 0 at +Z.
		var a0 := PI * 0.5 * i
		SkinProps._part(s, _quarter(a0, 0.0, R - 0.06, 0.03, i), face, Vector3.ZERO)
		SkinProps._part(s, _quarter(a0, R - 0.06, R, 0.045, i), gold, Vector3.ZERO)
		SkinProps._part(s, _quarter(a0, R * 0.60, R * 0.625, 0.034, i), glow, Vector3.ZERO)
		SkinProps._part(s, _quarter(a0, R - 0.105, R - 0.085, 0.034, i), m.mat_team, Vector3.ZERO)
		for h in 3:
			var a := a0 + deg_to_rad(15.0 + 30.0 * h)
			SkinProps._part(s, ChampionModel.box(0.045 if h == 1 else 0.026, 0.012, 0.13 if h == 1 else 0.09), ink, Vector3(sin(a) * 0.60, 0.034, cos(a) * 0.60), Vector3(0, rad_to_deg(a), 0))
	for hand: Array in [["hour", 0.34, 0.05, 0.046], ["minute", 0.54, 0.034, 0.054]]:
		var p := SkinProps._pivot(r, hand[0], Vector3(0, hand[3], 0))
		SkinProps._part(p, ChampionModel.box(hand[2], 0.012, hand[1]), gold, Vector3(0, 0, hand[1] * 0.42))
		SkinProps._part(p, ChampionModel.prism(hand[2] * 2.4, 0.11, 0.012), gold, Vector3(0, 0, hand[1] * 0.95), Vector3(90, 0, 0))
		SkinProps._part(p, ChampionModel.cyl(0.05, 0.05, 0.014, 14), gold, Vector3.ZERO)


## A quarter of a flat ring from radius `r0` to `r1`, `high` thick, with a
## jagged crack along both straight sides (the same crack on both neighbors).
static func _quarter(a0: float, r0: float, r1: float, high: float, i: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 9
	var rows := maxi(1, int((r1 - r0) / 0.12))
	var at := func(u: int, v: int, y: float) -> Vector3:
		var d := lerpf(r0, r1, v / float(rows))
		var a := a0 + PI * 0.5 * u / steps
		if u == 0 or u == steps:
			var side := i if u == 0 else (i + 1) % 4
			a += 0.055 * sin(d * 31.0 + side * 2.3) * clampf(d * 3.0, 0.0, 1.0)
		return Vector3(sin(a) * d, y, cos(a) * d)
	for u in steps:
		for v in rows:
			for q in [[u, v], [u + 1, v + 1], [u, v + 1], [u, v], [u + 1, v], [u + 1, v + 1]]:
				st.add_vertex(at.call(q[0], q[1], high))
		for q in [[u, 1], [u + 1, 0], [u, 0], [u, 1], [u + 1, 1], [u + 1, 0]]:
			st.add_vertex(at.call(q[0], rows, high * q[1]))
	for v in rows:
		for u: int in [0, steps]:
			var tri := [[0, 1], [1, 1], [1, 0], [0, 1], [1, 0], [0, 0]]
			if u == 0:
				tri.reverse()
			for q: Array in tri:
				st.add_vertex(at.call(u, v + q[0], high * q[1]))
	st.generate_normals()
	return st.commit()
