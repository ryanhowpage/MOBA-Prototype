extends RefCounted
## Star Atlas's prop (SkinProps): a page of the sky standing in the air 0.6 m
## in front, 1.5 m wide and 1.7 m high. Only its gold lines and stars are
## there, so the player sees through it. `star` is the one they tap.

const PARTS := {"chart": ["star"]}
## Stars of the drawing on a page 1 wide and 1 high, and the lines between.
const STARS := [
	[-0.38, 0.80], [-0.24, 0.88], [-0.10, 0.78], [0.06, 0.86], [0.20, 0.76], [0.36, 0.84],
	[-0.34, 0.52], [-0.18, 0.60], [0.30, 0.56], [0.40, 0.40],
	[-0.38, 0.22], [-0.22, 0.30], [-0.08, 0.18], [0.12, 0.26], [0.28, 0.16],
]
const LINES := [
	[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [6, 7], [7, 2], [4, 8], [8, 9],
	[10, 11], [11, 12], [12, 13], [13, 14], [6, 10], [14, 9],
]
const WIDE := 1.5
const HIGH := 1.7
const FRONT := 0.6


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._glow("FFCF66", 1.1)
	var white := SkinProps._glow("FFF3CC", 2.0)
	# The page's edge, with the team's light at its foot.
	for y in [0.03, HIGH]:
		_line(r, Vector2(-WIDE * 0.5, y), Vector2(WIDE * 0.5, y), 0.010, m.mat_team if y < 1.0 else gold)
	for s in [-1.0, 1.0]:
		_line(r, Vector2(s * WIDE * 0.5, 0.03), Vector2(s * WIDE * 0.5, HIGH), 0.010, gold)
		for y in [0.03, HIGH]:
			SkinProps._part(r, SkinProps._gem(0.034, 4), gold, Vector3(s * WIDE * 0.5, y, FRONT))
	# The rings of the sky chart and its pole star.
	for q: Array in [[0.30, 0.0035], [0.50, 0.005], [0.62, 0.0035]]:
		SkinProps._part(r, ChampionModel.torus(q[0] - q[1], q[0] + q[1], 48), gold, Vector3(0, HIGH * 0.5, FRONT), Vector3(90, 0, 0))
	for i in 24:
		var a := TAU * i / 24.0
		var at := Vector2(sin(a), cos(a))
		var mid := Vector2(0, HIGH * 0.5)
		_line(r, mid + at * 0.505, mid + at * (0.545 if i % 2 else 0.61), 0.003, gold)
	for l: Array in LINES:
		_line(r, _at(l[0]), _at(l[1]), 0.006, gold)
	for i in STARS.size():
		var p := _at(i)
		_star(r, Vector3(p.x, p.y, FRONT), 0.034 + 0.014 * (i % 3), white)
	var star := SkinProps._pivot(r, "star", Vector3(0, HIGH * 0.5 + 0.06, FRONT))
	_star(star, Vector3.ZERO, 0.095, white)
	SkinProps._part(star, ChampionModel.torus(0.066, 0.074, 28), gold, Vector3.ZERO, Vector3(90, 0, 0))


static func _at(i: int) -> Vector2:
	return Vector2(STARS[i][0] * WIDE, STARS[i][1] * HIGH)


static func _line(r: Node3D, a: Vector2, b: Vector2, wide: float, mat: Material) -> void:
	var d := b - a
	var c := (a + b) * 0.5
	SkinProps._part(r, ChampionModel.box(wide, d.length(), wide), mat, Vector3(c.x, c.y, FRONT), Vector3(0, 0, rad_to_deg(-atan2(d.x, d.y))))


static func _star(r: Node3D, at: Vector3, size: float, mat: Material) -> void:
	for a in [0.0, 90.0]:
		SkinProps._part(r, SkinProps._gem(size, 4), mat, at, Vector3(0, 0, a), Vector3(0.2, 1.25 if a == 0.0 else 1.0, 0.2))
