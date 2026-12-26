extends RefCounted
## Nightmare's dark (SkinProps): a soft pool of night on the floor, like a
## blanket. `cover` is the half she pulls over herself, hinged at the back edge
## of the pool: rotation.x 0 lies flat, -PI / 2 stands up behind her.

const PARTS := {"dark": ["cover"]}
const WIDE := 0.95


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var night := SkinProps._flat("0B0818")
	var fold := SkinProps._paint("1D1538")
	SkinProps._part(r, ChampionModel.cyl(WIDE, WIDE, 0.012, 40), night, Vector3(0, 0.012, 0))
	SkinProps._part(r, ChampionModel.torus(WIDE - 0.035, WIDE, 48), m.mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	# Wide, low folds, so it reads as cloth and not as a hole.
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		SkinProps._part(r, ChampionModel.sphere(0.24, 14), fold, Vector3(cos(a) * 0.56, 0.01, sin(a) * 0.56), Vector3(0, -rad_to_deg(a), 0), Vector3(0.6, 0.14, 1.5))
	for e: Array in [[0.42, 0.52, 20.0], [-0.5, 0.34, -25.0], [0.02, 0.68, 0.0], [0.62, 0.02, 40.0]]:
		_shut_eye(r, Vector3(e[0], 0.055, e[1]), e[2])
	var cover := SkinProps._pivot(r, "cover", Vector3(0, 0.04, -0.8))
	var sheet := func(u: float, v: float) -> Vector3:
		var wide := 0.62 * sqrt(maxf(1.0 - pow(maxf(v - 0.35, 0.0) / 0.68, 2.0), 0.0)) + 0.08
		return Vector3(u * wide, 0.02 + 0.025 * sin(u * 9.0) * v, v * 1.5)
	var cloth: StandardMaterial3D = SkinProps._paint("241A46")
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	SkinProps._part(cover, SkinProps._sheet(sheet, 0.0, 1.0), cloth)
	SkinProps._part(cover, ChampionModel.box(0.86, 0.02, 0.045), m.mat_team, Vector3(0, 0.055, 1.12))
	_shut_eye(cover, Vector3(-0.24, 0.07, 0.72), 12.0)
	_shut_eye(cover, Vector3(0.22, 0.07, 0.5), -10.0)


## A closed eye lying flat: a curved lid with three lashes.
static func _shut_eye(at: Node3D, pos: Vector3, turn: float) -> void:
	var eye := Node3D.new()
	eye.position = pos
	eye.rotation_degrees.y = turn
	at.add_child(eye)
	var line := SkinProps._flat("C9B4FF")
	for i in 5:
		var a := deg_to_rad(-52.0 + 26.0 * i)
		SkinProps._part(eye, ChampionModel.box(0.044, 0.008, 0.012), line, Vector3(sin(a) * 0.09, 0, cos(a) * 0.09 - 0.06), Vector3(0, rad_to_deg(a), 0))
		if i % 2 == 0:
			SkinProps._part(eye, ChampionModel.box(0.009, 0.008, 0.035), line, Vector3(sin(a) * 0.115, 0, cos(a) * 0.115 - 0.06), Vector3(0, rad_to_deg(a), 0))
