extends RefCounted
## Icarus's prop (SkinProps): four glowing feathers that keep falling after her.
## Each lies flat on its own pivot, its tip toward +Z.

const PARTS := {"feathers": ["a", "b", "c", "d"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var at := {"a": Vector3(0.42, 0.03, 0.30), "b": Vector3(-0.50, 0.03, 0.12), "c": Vector3(0.24, 0.03, -0.48), "d": Vector3(-0.22, 0.03, 0.55)}
	for id: String in at:
		var p := SkinProps._pivot(r, id, at[id])
		p.rotation_degrees.y = {"a": 35.0, "b": -70.0, "c": 150.0, "d": -15.0}[id]
		var lit := SkinProps._glow("FFC24A" if id in ["a", "c"] else "FFE7A6", 1.3)
		SkinProps._part(p, ChampionModel.sphere(0.5, 10), lit, Vector3(0, 0, 0.02), Vector3.ZERO, Vector3(0.075, 0.012, 0.21))
		SkinProps._part(p, ChampionModel.sphere(0.5, 8), lit, Vector3(0, 0.004, 0.085), Vector3.ZERO, Vector3(0.045, 0.012, 0.10))
		SkinProps._part(p, ChampionModel.cyl(0.004, 0.006, 0.25, 5), m.mat_team if id == "a" else SkinProps._paint("FFF6E0"), Vector3(0, 0.006, -0.02), Vector3(90, 0, 0))
