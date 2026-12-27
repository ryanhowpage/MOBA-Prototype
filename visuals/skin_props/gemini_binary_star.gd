extends RefCounted
## What Binary Star brings out (SkinProps): the orbit the two share, a flat
## circle of light on the floor 1.8 m wide with a small star on each side.

## gold and violet are the two stars, each pivot in the star's own middle, on
## the circle at their right and their left: move them to circle them in (x and
## z on the floor, 0.9 m out at first, y up). line holds the circle in STEPS
## pieces, children 0 to STEPS - 1 in the order it draws itself, from the gold
## star round the front: show the first n of them.
const PARTS := {"orbit": ["gold", "violet", "line"]}
const STEPS := 48
const REACH := 0.9
const STARS := {"gold": ["FFC04A", "FFF6D2", -1.0], "violet": ["E0B4FF", "FFFFFF", 1.0]}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	var line := SkinProps._pivot(r, "line", Vector3(0, 0.02, 0))
	var step := TAU / STEPS
	for i in STEPS:
		# From the gold star's place (-x) by way of +z, gold turning to violet and back.
		var a := PI - step * (i + 0.5)
		var share := absf(1.0 - 2.0 * (i + 0.5) / STEPS)
		var mat := SkinProps._glow(Color("E0B4FF").lerp(Color("FFC04A"), share).to_html(false), 1.6)
		SkinProps._part(line, ChampionModel.box(0.020, 0.006, REACH * step * 0.80), mat, Vector3(cos(a) * REACH, 0, sin(a) * REACH), Vector3(0, -rad_to_deg(a), 0))
	for k: String in STARS:
		var at := SkinProps._pivot(r, k, Vector3(STARS[k][2] * REACH, 0.09, 0))
		SkinProps._part(at, ChampionModel.sphere(0.055, 14), SkinProps._glow(STARS[k][1], 2.4))
		SkinProps._part(at, ChampionModel.sphere(0.085, 14), SkinProps._ghost(STARS[k][0], 0.35))
		for i in 4:
			SkinProps._part(at, SkinProps._gem(0.03, 4), SkinProps._glow(STARS[k][0], 2.0), Vector3.ZERO, Vector3(0, 0, 45.0 * i), Vector3(0.5, 5.2 if i % 2 == 0 else 3.4, 0.5))
