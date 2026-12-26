extends RefCounted
## Titan Unchained's props (SkinProps): two heavy chains that hang from nothing,
## with a cuff on the end of each. He wraps them round his fists to haul himself
## out, and they hold his wrists when he falls. `l` and `r` turn at the top.

const PARTS := {"chains": ["l", "r"]}
const TOP := 2.6
const LINK := 0.17


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var iron := SkinProps._paint("7C6A58", true)
	var bronze := SkinProps._paint("C98A3C", true)
	var link := TorusMesh.new()
	link.inner_radius = 0.034
	link.outer_radius = 0.074
	link.rings = 10
	link.ring_segments = 6
	for q: float in [1.0, -1.0]:
		var chain := SkinProps._pivot(r, "l" if q > 0.0 else "r", Vector3(0.30 * q, TOP, 0.46))
		for i in 7:
			# Every other link stands at right angles to the last.
			SkinProps._part(chain, link, iron if i % 3 else bronze, Vector3(0, -0.10 - LINK * 0.74 * i, 0), Vector3(90, 90 * (i % 2), 0), Vector3(0.85, 1.0, 1.35))
		var y := -0.10 - LINK * 0.74 * 7.0 - 0.06
		SkinProps._part(chain, ChampionModel.cyl(0.10, 0.10, 0.12, 14), bronze, Vector3(0, y, 0))
		SkinProps._part(chain, ChampionModel.cyl(0.106, 0.106, 0.03, 14), m.mat_team, Vector3(0, y, 0))
		SkinProps._part(chain, ChampionModel.cyl(0.078, 0.078, 0.124, 14), SkinProps._flat("1E1712"), Vector3(0, y, 0))
