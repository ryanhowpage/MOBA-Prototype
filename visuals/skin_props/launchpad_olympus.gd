extends RefCounted
## The gold light Olympus rises from (SkinProps): a low broken ring on the
## floor, 2 m wide, that turns on the pivot `ring`. Grow the root in x and z
## from 0.05 to 1 to let it spread. The clouds round it are an effect.

const PARTS := {"clouds": ["ring"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.cyl(0.8, 0.8, 0.008, 40), SkinProps._ghost("FFE7A8", 0.1), Vector3(0, 0.012, 0))
	SkinProps._part(r, ChampionModel.torus(0.955, 1.0, 44), m.mat_team, Vector3(0, 0.014, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	var ring := SkinProps._pivot(r, "ring", Vector3(0, 0.02, 0))
	var lit := SkinProps._glow("FFCB52", 1.8)
	var pale := SkinProps._glow("FFF1C4", 1.4)
	for i in 6:
		# Six arcs with a gap between them, and a ray in every gap.
		var from := TAU * i / 6.0
		for j in 7:
			var a := from + 0.12 * (j - 3)
			SkinProps._part(ring, ChampionModel.box(0.108, 0.016, 0.05), lit, Vector3(sin(a) * 0.86, 0, cos(a) * 0.86), Vector3(0, rad_to_deg(a), 0))
			if j > 0 and j < 6:
				SkinProps._part(ring, ChampionModel.box(0.09, 0.012, 0.02), pale, Vector3(sin(a) * 0.73, 0, cos(a) * 0.73), Vector3(0, rad_to_deg(a), 0))
		var g := from + TAU / 12.0
		SkinProps._part(ring, SkinProps._slab([[-0.03, 0.0], [0.03, 0.0], [0.0, 0.24]], 1.0, 0.012), lit, Vector3(sin(g) * 0.66, 0, cos(g) * 0.66), Vector3(90, rad_to_deg(g), 0))
