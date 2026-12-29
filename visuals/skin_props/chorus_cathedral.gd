extends RefCounted
## What Cathedral brings out for her recall and death (SkinProps).

## rose: a round stained glass window lying flat, 2 m up and 1.5 m wide, with
## an open middle she can rise through.
##   rose/glass is all of the glass; it turns on rotation.y.
const PARTS := {"rose": ["glass"]}
const HIGH := 2.0
const WIDE := 0.75
const PANES := ["2456E0", "FFB52E", "7A3CE0", "5FB4FF", "E8489A"]


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint("DDA42E", true)
	var lead := SkinProps._paint("17131F")
	var up := Vector3(0, HIGH, 0)
	SkinProps._part(r, ChampionModel.torus(WIDE - 0.03, WIDE + 0.03, 40), gold, up)
	SkinProps._part(r, ChampionModel.torus(WIDE + 0.03, WIDE + 0.065, 40), m.mat_team, up, Vector3.ZERO, Vector3(1, 0.8, 1))
	var glass := SkinProps._pivot(r, "glass", up)
	SkinProps._part(glass, ChampionModel.torus(0.285, 0.325, 32), gold)
	SkinProps._part(glass, ChampionModel.torus(0.495, 0.52, 36), lead)
	# Two rings of panes, ten and twenty, each a flat wedge between lead bars.
	for ring: Array in [[10, 0.32, 0.50, 0], [20, 0.515, 0.725, 2]]:
		var n: int = ring[0]
		for i in n:
			var a := TAU * i / n
			var wide := TAU / n * 0.5 - 0.02
			var mat := SkinProps._ghost(PANES[(i * 3 + int(ring[3])) % PANES.size()], 0.85)
			mat.emission_energy_multiplier = 1.1
			var pts := []
			for p: Array in [[-wide, ring[1]], [wide, ring[1]], [wide, ring[2]], [0.0, ring[2]], [-wide, ring[2]]]:
				pts.append([sin(p[0]) * p[1], cos(p[0]) * p[1]])
			SkinProps._part(glass, SkinProps._slab(pts, 1.0, 0.014), mat, Vector3.ZERO, Vector3(90, rad_to_deg(a), 0))
			var b := a + TAU / n * 0.5
			var mid: float = (ring[1] + ring[2]) * 0.5
			SkinProps._part(glass, ChampionModel.box(0.018, 0.03, ring[2] - ring[1]), lead, Vector3(sin(b) * mid, 0, cos(b) * mid), Vector3(0, rad_to_deg(b), 0))
