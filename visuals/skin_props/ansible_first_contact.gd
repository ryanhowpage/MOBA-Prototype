extends RefCounted
## First Contact's ring of letters (SkinProps): it comes down over Ansible, is
## read, and takes her along. The same ring lies over her when she falls.

const PARTS := {"letters": ["inner"]}


## `letters` lies flat, 0.7 m round, at the model's feet. `inner` turns the
## other way about Y.
static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var rose := SkinProps._glow("FF4FCB", 2.0)
	var amber := SkinProps._glow("FFC46A", 1.8)
	var dark := SkinProps._paint("2A1F56")
	SkinProps._part(r, _band(0.565, 0.585), m.mat_team, Vector3(0, 0.02, 0))
	SkinProps._part(r, _band(0.555, 0.595), dark, Vector3(0, 0.01, 0))
	for i in 12:
		var a := TAU * i / 12.0
		_letter(r, i, 0.062 if i % 3 else 0.078, rose, Vector3(sin(a), 0, cos(a)) * 0.68 + Vector3(0, 0.02, 0))
	var inner := SkinProps._pivot(r, "inner", Vector3(0, 0.02, 0))
	for i in 9:
		var a := TAU * i / 9.0
		_letter(inner, i + 20, 0.045, amber, Vector3(sin(a), 0, cos(a)) * 0.49)


static func _band(from: float, to: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = from
	t.outer_radius = to
	t.rings = 48
	t.ring_segments = 6
	return t


## A round letter lying flat: a ring with two or three marks on it.
static func _letter(at: Node3D, i: int, size: float, mat: Material, pos: Vector3) -> void:
	SkinProps._part(at, _band(size * 0.8, size), mat, pos)
	for j in 2 + i % 2:
		var a := i * 2.4 + j * (1.7 + 0.4 * (i % 3))
		SkinProps._part(at, ChampionModel.sphere(size * (0.17 + 0.05 * j), 8), mat, pos + Vector3(sin(a), 0, cos(a)) * size * (1.0 if j else 0.45))
