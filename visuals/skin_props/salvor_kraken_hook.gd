extends RefCounted
## What is under the floor when Kraken Hook goes home (SkinProps): four big
## arms round Salvor, 0.8 m out. Each stands on a pivot at its foot with its
## suckers toward the middle: scale.y brings one up, rotation bends it over
## him (each pivot's own +Z points at him, so rotation.x leans it in).

const PARTS := {"arms": ["a", "b", "c", "d"]}
const TALL := 2.1


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var skin := SkinProps._paint("7A34A8")
	var tip := SkinProps._paint("C46AD0")
	var cup := SkinProps._paint("F8DCEC")
	for k in 4:
		var a := deg_to_rad(45.0 + 90.0 * k)
		var arm := SkinProps._pivot(r, "abcd"[k], Vector3(sin(a) * 0.8, 0, cos(a) * 0.8))
		arm.rotation.y = a + PI
		SkinProps._part(arm, SkinProps._sheet(_skin.bind(0.0, 0.62), 0.0, 1.0), skin)
		SkinProps._part(arm, SkinProps._sheet(_skin.bind(0.6, 1.0), 0.0, 1.0), tip)
		for i in 11:
			var v := 0.1 + 0.075 * i
			var at := _line(v)
			var way := (_line(v + 0.01) - _line(v - 0.01)).normalized()
			var face := way.cross(Vector3.RIGHT).normalized()
			if face.z < 0.0 and v < 0.6:
				face = -face
			var wide := _thick(v)
			for s: float in [-1.0, 1.0]:
				var sucker := SkinProps._part(arm, ChampionModel.sphere(wide * 0.34, 8), cup, at + face * wide * 0.86 + Vector3.RIGHT * wide * 0.36 * s)
				sucker.basis = Basis(Quaternion(Vector3.BACK, face)).scaled_local(Vector3(1, 1, 0.55))
		# A ring of lit water where it breaks the floor.
		SkinProps._part(arm, ChampionModel.torus(0.17, 0.2, 24), m.mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
		SkinProps._part(arm, ChampionModel.torus(0.23, 0.26, 24), SkinProps._glow("9A6AE8", 0.8), Vector3(0, 0.015, 0), Vector3.ZERO, Vector3(1, 0.3, 1))


## The middle of an arm at `v` (0 foot, 1 tip): up, over toward him, and curled.
static func _line(v: float) -> Vector3:
	var bend := clampf((v - 0.45) / 0.55, 0.0, 1.0)
	if bend <= 0.0:
		return Vector3(0, TALL * v, -0.10 * sin(v / 0.45 * PI))
	# Past the middle it follows a spiral that tightens to the tip.
	var turn := bend * PI * 1.55
	var wide := lerpf(0.34, 0.16, bend)
	return Vector3(0, TALL * 0.45 + 0.34 * sin(minf(turn, PI * 0.5)) + (wide * (sin(turn) - 1.0) if turn > PI * 0.5 else 0.0), 0.34 * (1.0 - cos(minf(turn, PI * 0.5))) + (wide * -cos(turn) if turn > PI * 0.5 else 0.0))


static func _thick(v: float) -> float:
	return lerpf(0.115, 0.014, pow(v, 0.85) if v > 0.0 else 0.0)


## A point on the skin of the part between `from` and `to`.
static func _skin(u: float, t: float, from: float, to: float) -> Vector3:
	var v := lerpf(from, to, t)
	var way := (_line(v + 0.01) - _line(v - 0.01)).normalized()
	var out := Vector3.RIGHT.cross(way).normalized()
	return _line(v) + (Vector3.RIGHT * cos(u * PI) + out * sin(-u * PI)) * _thick(v)
