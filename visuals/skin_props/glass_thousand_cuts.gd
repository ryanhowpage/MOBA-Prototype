extends RefCounted
## What Thousand Cuts leaves behind (SkinProps). "slipper": one glass slipper,
## 0.32 m, toe toward +Z, standing on its sole beside the right foot.

const PARTS := {"slipper": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var at := SkinProps._pivot(r, "shoe", Vector3(-0.2, 0, 0.1))
	at.scale = Vector3.ONE * 1.45
	var glass := SkinProps._glow("CFF2FF", 0.7)
	var clear := SkinProps._ghost("EAF9FF", 0.5)
	SkinProps._part(at, ChampionModel.sphere(0.05, 14), glass, Vector3(0, 0.03, 0.07), Vector3.ZERO, Vector3(0.8, 0.55, 1.15))
	SkinProps._part(at, ChampionModel.box(0.06, 0.014, 0.15), glass, Vector3(0, 0.045, -0.01), Vector3(28, 0, 0))
	SkinProps._part(at, ChampionModel.sphere(0.046, 14), clear, Vector3(0, 0.1, -0.075), Vector3.ZERO, Vector3(0.8, 0.9, 0.9))
	SkinProps._part(at, ChampionModel.cyl(0.02, 0.009, 0.08, 10), glass, Vector3(0, 0.04, -0.09))
	SkinProps._part(at, ChampionModel.sphere(0.017, 8), m.mat_team, Vector3(0, 0.1, -0.1))
	SkinProps._part(at, ChampionModel.sphere(0.016, 8), SkinProps._glow("FFFFFF", 1.8), Vector3(0, 0.062, 0.085))
