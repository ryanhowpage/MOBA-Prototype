extends RefCounted
## What the Oathkeeper brings out for her recall and her death (SkinProps).
## wings: two feathered wings of pale light, 1.5 m long, open behind her. Each
## hangs on a pivot at the shoulder: turn y to fold it (left: negative, right:
## positive), z to raise it (left: positive, right: negative).
const PARTS := {"wings": ["l", "r"]}
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var light := Shapes.spirit("FFC24A", "FFF6D8", 0.4)
	for side: float in [1.0, -1.0]:
		var at := SkinProps._pivot(r, "l" if side > 0.0 else "r", Vector3(0.1 * side, 1.3, -0.24))
		Shapes.show(at, Shapes.wing(side), light)
		Shapes.show(at, Shapes.wing_edge(side), m.mat_team)
