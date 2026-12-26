extends RefCounted
## What the Mirror Queen brings out (SkinProps). "mirror": the tall gilt mirror
## he backs into, its glass see-through; leaf_l and leaf_r hinge on its two
## sides (turn about Y) and fold shut in front of it like a book. "panes": the
## three broken panes a, b and c that land around him, each with another sky.

const PARTS := {"mirror": ["leaf_l", "leaf_r"], "panes": ["a", "b", "c"]}
const GOLD := "EDBB4A"
## Two bands of sky and a sun, moon or lightning gray for each pane.
const SKIES := [["FFB078", "B873C8", "FFF0B8"], ["7CC8F6", "2A78D0", "FFF6C8"], ["3E5AB0", "11143C", "FFF1C4"]]


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"mirror":
			_mirror(r, m)
		"panes":
			for i in 3:
				_pane(SkinProps._pivot(r, ["a", "b", "c"][i], [Vector3(0.62, 0.02, 0.25), Vector3(-0.58, 0.02, 0.42), Vector3(0.05, 0.02, 0.72)][i]), SKIES[i], m)


static func _mirror(r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint(GOLD)
	# The glass, standing 0.35 m behind the feet, and its frame.
	SkinProps._part(r, ChampionModel.box(0.96, 1.72, 0.012), SkinProps._ghost("C9D8FF", 0.16), Vector3(0, 0.98, -0.35))
	for s in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(0.09, 1.78, 0.09), gold, Vector3(0.52 * s, 0.98, -0.35))
		SkinProps._part(r, ChampionModel.box(0.03, 1.6, 0.03), m.mat_team, Vector3(0.52 * s, 0.98, -0.295))
		SkinProps._part(r, ChampionModel.sphere(0.075, 12), gold, Vector3(0.52 * s, 1.9, -0.35))
		SkinProps._part(r, ChampionModel.box(0.16, 0.08, 0.34), gold, Vector3(0.52 * s, 0.04, -0.35))
		# A leaf reaches to the middle. Open, it lies back in line with the frame.
		var leaf := SkinProps._pivot(r, "leaf_l" if s > 0.0 else "leaf_r", Vector3(0.57 * s, 0, -0.33))
		SkinProps._part(leaf, ChampionModel.box(0.54, 1.66, 0.03), SkinProps._paint("26367E"), Vector3(0.29 * s, 0.98, 0))
		for h in [0.18, 0.98, 1.78]:
			SkinProps._part(leaf, ChampionModel.box(0.56, 0.05, 0.05), gold, Vector3(0.29 * s, h, 0))
		SkinProps._part(leaf, ChampionModel.box(0.05, 1.66, 0.05), gold, Vector3(0.55 * s, 0.98, 0))
		SkinProps._part(leaf, ChampionModel.box(0.42, 0.045, 0.06), m.mat_team, Vector3(0.29 * s, 1.38, 0))
		SkinProps._part(leaf, ChampionModel.prism(0.2, 0.34, 0.05), SkinProps._flat("C9D8FF"), Vector3(0.29 * s, 0.62, 0))
	SkinProps._part(r, ChampionModel.box(1.12, 0.1, 0.1), gold, Vector3(0, 0.12, -0.35))
	SkinProps._part(r, ChampionModel.box(1.12, 0.1, 0.1), gold, Vector3(0, 1.86, -0.35))
	SkinProps._part(r, ChampionModel.prism(0.62, 0.22, 0.07), gold, Vector3(0, 2.0, -0.35))
	SkinProps._part(r, ChampionModel.sphere(0.06, 12), SkinProps._glow("FFF1C4", 1.6), Vector3(0, 1.99, -0.3))


## A broken pane, 0.4 m, flat on the floor with its face up.
static func _pane(p: Node3D, sky: Array, m: ChampionModel) -> void:
	SkinProps._part(p, ChampionModel.box(0.36, 0.02, 0.34), SkinProps._paint(GOLD), Vector3.ZERO)
	SkinProps._part(p, ChampionModel.box(0.31, 0.024, 0.15), SkinProps._flat(sky[0]), Vector3(0, 0.002, 0.07))
	SkinProps._part(p, ChampionModel.box(0.31, 0.024, 0.14), SkinProps._flat(sky[1]), Vector3(0, 0.002, -0.075))
	SkinProps._part(p, ChampionModel.cyl(0.04, 0.04, 0.028, 14), SkinProps._flat(sky[2]), Vector3(0.05, 0.002, -0.05))
	var crack := SkinProps._part(p, ChampionModel.box(0.34, 0.03, 0.006), SkinProps._flat("FFFFFF"), Vector3(0, 0.002, 0.01))
	crack.rotation.y = 0.6
	SkinProps._part(p, ChampionModel.box(0.36, 0.024, 0.025), m.mat_team, Vector3(0, 0.002, 0.16))
