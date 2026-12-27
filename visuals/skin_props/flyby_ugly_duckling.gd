extends RefCounted
## The pond at the Ugly Duckling's feet (SkinProps). pond: a flat round pond,
## 1.8 m wide, reeds on her left and a rim in the team's light; scale it from 0
## to let it spread. ripple: the ring on the water, scale it to send it out
## (1.0 reaches the rim). picture: a white swan of light lying on the water
## under her, facing forward, for the end of the recall, when only the picture
## flies away. It starts hidden; move it over the water or lift it off.

const Wild := preload("res://visuals/wild_shapes.gd")
const PARTS := {"pond": ["ripple", "picture"]}
const REED := Color("6E7A40", 0)
const REED_HI := Color("C6CC86", 0)
const CAT := Color("7A4E32", 0)


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint()
	SkinProps._part(r, ChampionModel.cyl(0.9, 0.9, 0.016, 48), SkinProps._ghost("2C3A66", 0.82), Vector3(0, 0.016, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SkinProps._part(r, ChampionModel.torus(0.875, 0.915, 56), m.mat_team, Vector3(0, 0.022, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	SkinProps._part(r, PropFx.made("duckling_reeds", _reeds), paint)
	var ripple := SkinProps._pivot(r, "ripple", Vector3(0, 0.03, 0))
	SkinProps._part(ripple, ChampionModel.torus(0.84, 0.865, 48), SkinProps._glow("E8ECFF", 0.9), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1))
	SkinProps._part(ripple, ChampionModel.torus(0.60, 0.615, 40), SkinProps._glow("E8ECFF", 0.6), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1))
	var picture := SkinProps._pivot(r, "picture", Vector3(0, 0.034, 0))
	SkinProps._part(picture, PropFx.made("duckling_picture", swan), paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	picture.visible = false


## Reeds, cattails and two lily pads along her left side.
static func _reeds(st: SurfaceTool) -> void:
	for i in 13:
		var a := 0.75 + 1.75 * i / 12.0
		var d := 0.93 + 0.07 * RiseFx.odd(i * 3)
		var foot := Vector3(sin(a) * d, 0, cos(a) * d)
		var tall := 0.45 + 0.42 * RiseFx.odd(i * 7 + 2)
		var lean := Vector3(sin(a) * 0.12, 0, cos(a) * 0.12) * (RiseFx.odd(i) + 0.2)
		if i % 3 == 1:
			Wild.stem(st, [foot, foot + lean * 0.4 + Vector3.UP * tall * 0.6, foot + lean + Vector3.UP * tall], 0.009, 0.006, REED, REED_HI, 5)
			var top := foot + lean + Vector3.UP * tall
			Wild.stem(st, [top - Vector3.UP * 0.01, top + Vector3.UP * 0.02, top + Vector3.UP * 0.12, top + Vector3.UP * 0.14], 0.024, 0.02, CAT, CAT.lightened(0.15), 7)
		else:
			Wild.leaf(st, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.1 + 0.25 * RiseFx.odd(i * 5)), foot), tall, 0.05, REED, REED_HI, 0.12)
	for p: Array in [[-0.55, 0.42, 0.15, 0.4], [0.42, -0.52, 0.12, 2.0], [-0.3, -0.62, 0.1, 4.0]]:
		PropFx.lathe(st, [[p[2], 0.03, Color("7E9A56", 0)], [p[2] * 0.9, 0.036, Color("A9C27A", 0)], [0.0, 0.038, Color("A9C27A", 0)]], 14, p[3], p[3] + TAU * 0.92, Vector3(p[0], 0, p[1]))


## A swan seen from above, wings open, flying along +Z: all of light.
static func swan(st: SurfaceTool) -> void:
	var white := Color("FFF6E0", 0.75)
	var gold := Color("FFD98A", 0.85)
	var flat := func(pts: Array, y: float, col: Color) -> void:
		var q := []
		for p: Vector2 in pts:
			q.append(Vector3(p.x, y, p.y))
		PropFx.face(st, q, col)
	for s: float in [1.0, -1.0]:
		var side := func(pts: Array) -> Array:
			var out := pts.map(func(p: Vector2) -> Vector2: return Vector2(p.x * s, p.y))
			if s > 0.0:
				out.reverse()
			return out
		flat.call(side.call([Vector2(0, 0.24), Vector2(0.09, 0.12), Vector2(0.1, -0.12), Vector2(0, -0.3)]), 0.004, white)
		# Six long feathers a side, the outer ones swept back.
		for i in 6:
			var root := Vector2(0.05 + 0.055 * i, 0.12 + 0.05 * sin(i * 0.6))
			var a := lerpf(-1.15, 0.12, i / 5.0)
			var d := Vector2(cos(a), sin(a) - 0.18).normalized()
			var n := Vector2(-d.y, d.x)
			var l := lerpf(0.26, 0.40, i / 5.0)
			flat.call(side.call([root - n * 0.03, root + d * l * 0.7 - n * 0.045, root + d * l, root + d * l * 0.7 + n * 0.04, root + n * 0.03]), 0.006 + 0.002 * i, gold if i % 2 else white)
		flat.call(side.call([Vector2(0, 0.6), Vector2(0.022, 0.52), Vector2(0.026, 0.2), Vector2(0, 0.18)]), 0.018, white)
		flat.call(side.call([Vector2(0, -0.5), Vector2(0, -0.26), Vector2(0.07, -0.24), Vector2(0.11, -0.42)]), 0.012, gold)
	flat.call([Vector2(-0.03, 0.66), Vector2(0.0, 0.76), Vector2(0.03, 0.66), Vector2(0.0, 0.58)], 0.02, gold)
