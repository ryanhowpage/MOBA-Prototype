extends RefCounted
## What Obsidian Crown falls into on her death (SkinProps): a heap of black
## glass shards with violet edges. Grow it by scale.

const PARTS := {"shards": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var glass := SkinProps._paint("17121F", true)
	glass.roughness = 0.12
	var seam := SkinProps._glow("B45CFF", 1.8)
	for i in 22:
		var a := TAU * SkinProps._dice(i)
		var far := 0.38 * sqrt(SkinProps._dice(i + 50))
		var size := 0.07 + 0.09 * SkinProps._dice(i + 90)
		var at := Vector3(cos(a) * far, 0.03 + (0.4 - far) * 0.42 * SkinProps._dice(i + 130), sin(a) * far)
		var turn := Vector3(70.0 * SkinProps._dice(i + 7) - 35.0, 360.0 * SkinProps._dice(i + 11), 80.0 * SkinProps._dice(i + 23) - 40.0)
		var shard := SkinProps._part(r, SkinProps._gem(size, 4), glass, at, turn, Vector3(0.75, 1.5, 0.4))
		if i % 3 == 0:
			SkinProps._part(shard, ChampionModel.box(size * 0.12, size * 1.7, size * 0.12), seam, Vector3(size * 0.62, 0, 0))
	SkinProps._part(r, ChampionModel.box(0.3, 0.03, 0.03), m.mat_team, Vector3(0, 0.05, 0.36))
