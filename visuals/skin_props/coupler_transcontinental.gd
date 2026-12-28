extends RefCounted
## What Transcontinental lays out for its recall (SkinProps).
## track: 1.1 m of railroad on the floor, from behind him to in front of him, its
## rails edged with the team's light. bend: the next piece, hinged where the
## track ends in front; flat at rotation 0, it climbs with a negative X.
const PARTS := {"track": ["bend"]}
const GAUGE := 0.26


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	_lay(r, m, -0.55, 0.55, 6)
	var bend := SkinProps._pivot(r, "bend", Vector3(0, 0, 0.55))
	_lay(bend, m, 0.0, 0.6, 4)


## Rails and ties from `z0` to `z1`.
static func _lay(at: Node3D, m: ChampionModel, z0: float, z1: float, ties: int) -> void:
	var steel := SkinProps._paint("D9A038", true)
	var wood := SkinProps._paint("5A3A26")
	var mid := (z0 + z1) * 0.5
	var ln := z1 - z0
	for side in [-1.0, 1.0]:
		SkinProps._part(at, ChampionModel.box(0.045, 0.05, ln), steel, Vector3(GAUGE * side, 0.055, mid))
		SkinProps._part(at, ChampionModel.box(0.014, 0.03, ln), m.mat_team, Vector3((GAUGE + 0.031) * side, 0.055, mid))
	for i in ties:
		var z := lerpf(z0, z1, (i + 0.5) / ties)
		SkinProps._part(at, ChampionModel.box(0.74, 0.035, 0.085), wood, Vector3(0, 0.0175, z))
