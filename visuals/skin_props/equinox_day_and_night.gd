extends RefCounted
## Day And Night's props (SkinProps): a small gold sun and a small silver
## moon, 0.3 m wide, flat-lit so that they stay readable as they cross.
## Both turn round their own middle, at the origin.

const PARTS := {"sun": [], "moon": []}


static func build(id: String, r: Node3D, _m: ChampionModel) -> void:
	match id:
		"sun":
			var gold := SkinProps._flat("FFC93C")
			SkinProps._part(r, ChampionModel.cyl(0.085, 0.085, 0.03, 24), gold, Vector3.ZERO, Vector3(90, 0, 0))
			SkinProps._part(r, ChampionModel.cyl(0.064, 0.064, 0.036, 24), SkinProps._flat("FFF0B0"), Vector3.ZERO, Vector3(90, 0, 0))
			for i in 12:
				var long := i % 2 == 0
				var a := TAU * i / 12.0
				SkinProps._part(r, ChampionModel.prism(0.034, 0.055 if long else 0.034, 0.018), gold if long else SkinProps._flat("F09A24"),
						Vector3(sin(a), cos(a), 0) * (0.121 if long else 0.110), Vector3(0, 0, -rad_to_deg(a)))
		"moon":
			SkinProps._part(r, crescent(0.15, 0.085, 0.034, 150.0), SkinProps._flat("DCE6FF"), Vector3.ZERO, Vector3(0, 0, -90))


## A solid crescent in the XY plane, lying like a boat: `r` is its outer
## radius, `wide` and `deep` its middle, and its horns end `reach` degrees up
## either side.
static func crescent(r: float, wide: float, deep: float, reach: float) -> ArrayMesh:
	return SkinProps._sheet(func(u: float, v: float) -> Vector3:
		var a := deg_to_rad(u * reach)
		var w := maxf(1.0 - u * u, 0.0)
		w = lerpf(w, sqrt(w), 0.5)
		var out := Vector3(sin(a), -cos(a), 0)
		var b := v * TAU
		return out * (r - wide * w * 0.5 + cos(b) * wide * w * 0.5) + Vector3(0, 0, sin(b) * deep * w * 0.5), 0.0, 1.0)
