extends RefCounted
## What Black Heart brings out for its recall and death (SkinProps): the empty
## cage, 0.6 m tall and bent, standing on its bottom ring. It has one pivot,
## `rings`, at the floor in its middle: turn it to let the cage rock and ring.

const PARTS := {"cage": ["rings"]}
const BARS := 8


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var iron := SkinProps._paint("2C303C", true)
	var p := SkinProps._pivot(r, "rings", Vector3.ZERO)
	SkinProps._part(p, ChampionModel.torus(0.27, 0.31, 28), iron, Vector3(0, 0.025, 0))
	SkinProps._part(p, ChampionModel.torus(0.255, 0.272, 28), m.mat_team, Vector3(0, 0.035, 0))
	SkinProps._part(p, ChampionModel.torus(0.05, 0.075, 16), iron, Vector3(0.04, 0.6, 0.02), Vector3(80, 25, 0))
	for i in BARS:
		var a := TAU * i / BARS
		# Every bar bends its own way; two of them are torn open at the top.
		var out := 0.3 + 0.05 * sin(i * 2.7)
		var torn := i == 1 or i == 4
		var way := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.06 * sin(i * 1.9)
		var line := [way * 0.29 + Vector3(0, 0.03, 0), way * out + side + Vector3(0, 0.24, 0), way * (0.42 if torn else 0.22) + side + Vector3(0, 0.44, 0), way * 0.5 + Vector3(0, 0.5, 0) if torn else Vector3(0.04, 0.54, 0.02)]
		for j in 3:
			_rod(p, line[j], line[j + 1], 0.014, iron)


## A round bar from `a` to `b`.
static func _rod(r: Node3D, a: Vector3, b: Vector3, thick: float, mat: Material) -> void:
	var rod := SkinProps._part(r, ChampionModel.cyl(thick, thick, a.distance_to(b) + thick, 7), mat, (a + b) * 0.5)
	rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
