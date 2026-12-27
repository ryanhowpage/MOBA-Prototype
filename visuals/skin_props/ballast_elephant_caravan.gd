extends RefCounted
## What Elephant Caravan brings out for his recall (SkinProps): the silk
## curtains of the howdah. They hang from this prop's own origin, the middle of
## the canopy's eaves, and drop with scale.y, so keep it at _canopy's place.

const PARTS := {"curtain": []}
const HALF := Vector2(0.4, 0.28)
const DROP := 0.5


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	for side in 4:
		var along := HALF.x if side % 2 == 0 else HALF.y
		var out := HALF.y if side % 2 == 0 else HALF.x
		var turn := side * 90.0
		for half in 2:
			var silk := SkinProps._paint(["C22A34", "EE8A34"][(side + half) % 2])
			silk.cull_mode = BaseMaterial3D.CULL_DISABLED
			var at := func(u: float, v: float) -> Vector3:
				var x := along * (u * 0.5 + (0.5 if half == 1 else -0.5))
				return Vector3(x, -DROP * (1.0 - v), out + 0.018 * cos(u * 12.0))
			SkinProps._part(r, SkinProps._sheet(at, 0.0, 1.0), silk, Vector3.ZERO, Vector3(0, turn, 0))
		var hem := Basis(Vector3.UP, deg_to_rad(turn))
		SkinProps._part(r, ChampionModel.box(along * 2.0, 0.03, 0.05), m.mat_team, hem * Vector3(0, -DROP * 0.8, out), Vector3(0, turn, 0))
		SkinProps._part(r, ChampionModel.box(along * 2.0, 0.03, 0.05), SkinProps._paint("E2AC3C", true), hem * Vector3(0, -DROP, out), Vector3(0, turn, 0))
