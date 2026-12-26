extends RefCounted
## What Last Winter brings out for its recall (SkinProps): two dragon wings of
## clear ice that close round him.

const Shapes := preload("res://visuals/skin_props/winter_shapes.gd")
## wings/l and /r hinge on the floor behind him. At 0 they are shut, tips
## crossed in front; turn l round Y above 0 and r below 0 to open them, up to
## about 100 degrees, and X a little to lay them back.
const PARTS := {"wings": ["l", "r"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var skin := SkinProps._ghost("7CC4FF", 0.34)
	var bone := SkinProps._paint("DDF2FF")
	for q: float in [1.0, -1.0]:
		var at := SkinProps._pivot(r, "l" if q > 0 else "r", Vector3(0.04 * q, 0, -0.66))
		# u runs round his side from the hinge to the tip in front, v up the wing.
		var wide := 0.7 if q > 0 else 0.66
		var place := func(u: float, v: float) -> Vector3:
			var a := PI * (1.0 - u * 1.07) * q
			var top := 1.25 + 0.45 * sin(PI * minf(u * 1.15, 1.0)) - 0.28 * maxf(0.0, u - 0.75) * 4.0
			var low := 0.05 + 0.22 * absf(sin(PI * u * 4.0)) * (0.3 + 0.7 * u)
			var y := lerpf(low, top, v)
			var w := wide * (0.86 + 0.2 * sin(PI * clampf(y / 1.7, 0.0, 1.0)) - 0.16 * maxf(0.0, y - 1.2))
			return Vector3(sin(a) * w, y, cos(a) * w + 0.66)
		SkinProps._part(at, Shapes.sheet(place, 24, 8), skin)
		# The arm along the top edge, fingers down from it, light in two of them.
		var arm := []
		for i in 13:
			arm.append(place.call(i / 12.0, 1.0))
		Shapes.line(at, arm, 0.045, 0.02, bone)
		for f in 4:
			var pts := []
			for i in 7:
				pts.append(place.call(0.25 * (f + 1) if f < 3 else 0.985, 1.0 - i / 6.0))
			Shapes.line(at, pts, 0.024, 0.008, m.mat_team if f % 2 == 0 else bone, 5)
		Shapes.rod(at, arm[6], arm[6] + Vector3(0.06 * q, 0.16, 0.05), 0.035, 0.002, bone)
