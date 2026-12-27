extends RefCounted
## Dragon Gate's prop (SkinProps): a temple gate that stands round Bulkhead for
## the recall. `leaf_l` and `leaf_r` turn on their outer edges (rotation.y: 0 is
## shut, 1.4 on the left and -1.4 on the right is open toward the front). `bar`
## rests across both; lift it by position.y.

const PARTS := {"gate": ["leaf_l", "leaf_r", "bar"]}
const FRONT := 0.62


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var red := SkinProps._paint("B8281E")
	var dark := SkinProps._paint("4A1C16")
	var gold := SkinProps._paint("D79A34", true)
	var lamp := SkinProps._glow("FFC24A", 1.4)
	for q: float in [1.0, -1.0]:
		SkinProps._part(r, ChampionModel.cyl(0.055, 0.06, 1.62, 12), red, Vector3(0.74 * q, 0.81, FRONT))
		SkinProps._part(r, ChampionModel.cyl(0.075, 0.08, 0.10, 12), gold, Vector3(0.74 * q, 0.05, FRONT))
		SkinProps._part(r, ChampionModel.cyl(0.07, 0.07, 0.06, 12), gold, Vector3(0.74 * q, 1.52, FRONT))
		# A lantern on each post, in the team's color.
		SkinProps._part(r, ChampionModel.box(0.03, 0.03, 0.14), gold, Vector3(0.74 * q, 1.36, FRONT + 0.09))
		SkinProps._part(r, ChampionModel.cyl(0.05, 0.05, 0.12, 8), m.mat_team, Vector3(0.74 * q, 1.24, FRONT + 0.14))
		for y: float in [1.17, 1.31]:
			SkinProps._part(r, ChampionModel.cyl(0.06, 0.06, 0.02, 8), gold, Vector3(0.74 * q, y, FRONT + 0.14))
		# The turned-up ends of the roof.
		SkinProps._part(r, ChampionModel.box(0.26, 0.05, 0.30), dark, Vector3(0.80 * q, 1.80, FRONT), Vector3(0, 0, 22 * q))
		SkinProps._part(r, ChampionModel.sphere(0.03, 8), gold, Vector3(0.93 * q, 1.86, FRONT))
		var leaf := SkinProps._pivot(r, "leaf_l" if q > 0.0 else "leaf_r", Vector3(0.69 * q, 0.0, FRONT))
		SkinProps._part(leaf, ChampionModel.box(0.68, 1.46, 0.05), red, Vector3(-0.345 * q, 0.75, 0))
		SkinProps._part(leaf, ChampionModel.box(0.03, 1.46, 0.06), gold, Vector3(-0.675 * q, 0.75, 0))
		for y: float in [0.06, 1.44]:
			SkinProps._part(leaf, ChampionModel.box(0.68, 0.05, 0.06), gold, Vector3(-0.345 * q, y, 0))
		for i in 3:
			for j in 4:
				SkinProps._part(leaf, ChampionModel.sphere(0.024, 8), gold, Vector3((-0.13 - 0.18 * i) * q, 0.26 + 0.32 * j, 0.028))
		# The ring that the dragons hold.
		SkinProps._part(leaf, ChampionModel.cyl(0.075, 0.075, 0.02, 14), gold, Vector3(-0.56 * q, 0.92, 0.03), Vector3(90, 0, 0))
		SkinProps._part(leaf, ChampionModel.cyl(0.045, 0.045, 0.024, 12), lamp, Vector3(-0.56 * q, 0.92, 0.032), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.box(1.60, 0.10, 0.12), red, Vector3(0, 1.60, FRONT))
	SkinProps._part(r, ChampionModel.box(1.50, 0.06, 0.32), dark, Vector3(0, 1.74, FRONT))
	SkinProps._part(r, ChampionModel.box(1.40, 0.05, 0.10), gold, Vector3(0, 1.79, FRONT))
	SkinProps._part(r, ChampionModel.box(1.36, 0.03, 0.02), m.mat_team, Vector3(0, 1.60, FRONT + 0.065))
	# Seen from behind it shows its team too.
	SkinProps._part(r, ChampionModel.box(1.36, 0.03, 0.02), m.mat_team, Vector3(0, 1.60, FRONT - 0.065))
	var bar := SkinProps._pivot(r, "bar", Vector3(0, 0.62, FRONT + 0.07))
	SkinProps._part(bar, ChampionModel.box(1.20, 0.10, 0.07), dark, Vector3.ZERO)
	for x: float in [-0.52, 0.52]:
		SkinProps._part(bar, ChampionModel.box(0.06, 0.12, 0.09), gold, Vector3(x, 0, 0))
