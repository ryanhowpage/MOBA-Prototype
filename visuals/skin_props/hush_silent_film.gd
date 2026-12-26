extends RefCounted
## How a silent film ends (SkinProps). "iris": an upright black frame, 1.1 m
## in radius and open in the middle, just in front of her. ring is the same
## frame again, standing at its center: scale it from 1 down to close the
## picture to a small circle. The team's light runs round the inside of both.

const PARTS := {"iris": ["ring"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	_frame(r, m, Vector3(0, 1.0, 0.5), 1.04, 1.14)
	_frame(SkinProps._pivot(r, "ring", Vector3(0, 1.0, 0.5)), m, Vector3.ZERO, 0.84, 1.03)


static func _frame(at: Node3D, m: ChampionModel, pos: Vector3, inner: float, outer: float) -> void:
	SkinProps._part(at, ChampionModel.torus(inner, outer, 48), SkinProps._paint("0C0B0D"), pos, Vector3(90, 0, 0), Vector3(1, 0.22, 1))
	SkinProps._part(at, ChampionModel.torus(inner - 0.02, inner + 0.006, 48), m.mat_team, pos, Vector3(90, 0, 0))
