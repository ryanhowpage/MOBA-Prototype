extends RefCounted
## What Nutcracker brings out (SkinProps): the gift box she came in, 2.28 m high so her crown fits,
## standing upright and open to the front, with tissue paper and a ribbon in
## the team's light.

## lid is the front side, hinged at the box's left edge (her left): rotation.y 0
## is shut, 1.9 folded back out of the way (how it starts). ribbon holds the
## band and the bow, its pivot in the middle of the box's top: scale.y 0.05 is
## rolled up on top, 1 hangs down all four sides (it starts at 0.05).
const PARTS := {"box": ["lid", "ribbon"]}
const OPEN := 1.9
const WIDE := 1.0
const TALL := 2.28
const BACK := -0.76
const FRONT := 0.18
const PLUM := "8A2F6C"
const CREAM := "F4DDAE"
const GOLD := "EDB53F"


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var paper := _paper(CREAM)
	var plum := _paper(PLUM)
	var gold := SkinProps._paint(GOLD, true)
	var deep := FRONT - BACK
	var mid := (FRONT + BACK) * 0.5
	SkinProps._part(r, ChampionModel.box(WIDE, 0.04, deep), plum, Vector3(0, 0.02, mid))
	SkinProps._part(r, ChampionModel.box(WIDE + 0.06, 0.05, deep + 0.06), plum, Vector3(0, TALL, mid))
	SkinProps._part(r, ChampionModel.box(WIDE + 0.08, 0.02, deep + 0.08), gold, Vector3(0, TALL - 0.035, mid))
	SkinProps._part(r, ChampionModel.box(WIDE, TALL - 0.05, 0.03), paper, Vector3(0, TALL * 0.5, BACK))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(0.03, TALL - 0.05, deep), paper, Vector3(s * WIDE * 0.5, TALL * 0.5, mid))
		_diamonds(r, Vector3(s * (WIDE * 0.5 + 0.018), 0, mid), 90.0 * s, deep, plum, gold)
	_diamonds(r, Vector3(0, 0, BACK - 0.018), 180.0, WIDE, plum, gold)
	# Tissue paper: crumpled points round the floor and in the corners.
	var tissue := _paper("FFFFFF")
	for i in 14:
		var a := TAU * i / 14.0
		var at := Vector3(sin(a) * WIDE * 0.42, 0.04, mid + cos(a) * deep * 0.40)
		var tall := 0.13 + 0.09 * SkinProps._dice(i)
		SkinProps._part(r, ChampionModel.prism(0.24, tall, 0.10), tissue, at + Vector3(0, tall * 0.45, 0), Vector3(14.0 * cos(a), rad_to_deg(a) + 24.0 * SkinProps._dice(i + 7), 18.0 * (SkinProps._dice(i + 3) - 0.5)))
	var lid := SkinProps._pivot(r, "lid", Vector3(WIDE * 0.5, 0, FRONT))
	lid.rotation.y = OPEN
	SkinProps._part(lid, ChampionModel.box(WIDE, TALL - 0.05, 0.03), paper, Vector3(-WIDE * 0.5, TALL * 0.5, 0))
	_diamonds(lid, Vector3(-WIDE * 0.5, 0, 0.018), 0.0, WIDE, plum, gold)
	var ribbon := SkinProps._pivot(r, "ribbon", Vector3(0, TALL + 0.03, mid))
	ribbon.scale.y = 0.05
	for q in [[Vector3(0, -TALL * 0.5, deep * 0.5 + 0.03), Vector3(0.11, TALL, 0.012)], [Vector3(0, -TALL * 0.5, -deep * 0.5 - 0.03), Vector3(0.11, TALL, 0.012)],
			[Vector3(WIDE * 0.5 + 0.035, -TALL * 0.5, 0), Vector3(0.012, TALL, 0.11)], [Vector3(-WIDE * 0.5 - 0.035, -TALL * 0.5, 0), Vector3(0.012, TALL, 0.11)],
			[Vector3(0, 0, 0), Vector3(0.11, 0.012, deep + 0.07)], [Vector3(0, 0, 0), Vector3(WIDE + 0.08, 0.012, 0.11)]]:
		SkinProps._part(ribbon, ChampionModel.box(q[1].x, q[1].y, q[1].z), m.mat_team, q[0])
	for s: float in [-1.0, 1.0]:
		SkinProps._part(ribbon, ChampionModel.torus(0.055, 0.095, 18), m.mat_team, Vector3(0.10 * s, 0.07, 0), Vector3(90, 0, 28.0 * s), Vector3(1.25, 1.6, 0.8))
		SkinProps._part(ribbon, ChampionModel.box(0.20, 0.012, 0.07), m.mat_team, Vector3(0.12 * s, 0.02, 0.10), Vector3(0, -40.0 * s, -8.0 * s))
	SkinProps._part(ribbon, ChampionModel.sphere(0.045, 12), m.mat_team, Vector3(0, 0.05, 0))


## Painted diamonds in two columns on one side of the box.
static func _diamonds(at: Node3D, pos: Vector3, yaw: float, wide: float, one: Material, two: Material) -> void:
	var side := SkinProps._pivot(at, "side", pos)
	side.rotation_degrees.y = yaw
	for i in 5:
		for s: float in [-1.0, 1.0]:
			SkinProps._part(side, ChampionModel.box(0.13, 0.13, 0.008), one if (i + int(s > 0.0)) % 2 == 0 else two, Vector3(s * wide * 0.29, 0.28 + 0.43 * i, 0), Vector3(0, 0, 45), Vector3(1, 1, 1))


static func _paper(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
