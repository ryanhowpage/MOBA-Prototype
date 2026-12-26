extends RefCounted
## What Unbroken Line brings out for its recall and its death (SkinProps).
## line: two ghosts of the line, 1.5 m tall, one at each side behind a shield
## with the team's mark, looking +Z. Each stands on a pivot at its own feet:
## turn y to face about, move z to march, x to close ranks.
const PARTS := {"line": ["l", "r"]}
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var light := Shapes.spirit("3F86FF", "E6F7FF", 0.34)
	for side: float in [1.0, -1.0]:
		var at := SkinProps._pivot(r, "l" if side > 0.0 else "r", Vector3(0.7 * side, 0, 0))
		Shapes.show(at, Shapes.bearer(), light)
		Shapes.show(at, Shapes.shield(), light, Vector3(0, 0.66, 0.26), Vector3.ZERO, Vector3(0.78, 0.86, 1.0))
		# The mark on the shield: a chevron and the bar over it.
		for s: float in [1.0, -1.0]:
			Shapes.show(at, ChampionModel.box(0.25, 0.055, 0.02), m.mat_team, Vector3(0.095 * s, 0.75, 0.30), Vector3(0, 0, -40.0 * s))
		Shapes.show(at, ChampionModel.box(0.44, 0.03, 0.02), m.mat_team, Vector3(0, 1.0, 0.30))
