extends RefCounted
## What End Of Days brings out (SkinProps). `clock`: a clock face, 1 m in
## radius, lying flat on the floor with twelve toward -Z (behind her). Its hands turn on
## `hour` and `minute`: rotation.y 0 is twelve, negative runs clockwise.

const PARTS := {"clock": ["hour", "minute"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.cyl(1.0, 1.0, 0.012, 64), SkinProps._paint("161A30"), Vector3(0, 0.012, 0))
	SkinProps._part(r, ChampionModel.torus(0.97, 1.01, 64), SkinProps._paint("CBD5E6", true), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	SkinProps._part(r, ChampionModel.torus(0.665, 0.675, 64), SkinProps._glow("C9D8FF", 1.0), Vector3(0, 0.018, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	for i in 60:
		if i % 5 != 0:
			var a := TAU * i / 60.0
			SkinProps._part(r, ChampionModel.box(0.008, 0.006, 0.035), SkinProps._paint("CBD5E6", true), Vector3(sin(a) * 0.93, 0.022, -cos(a) * 0.93), Vector3(0, -rad_to_deg(a), 0))
	# Roman numerals: bars and slants, in the team's color.
	var text := ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i in 12:
		var a := TAU * i / 12.0
		var at := Node3D.new()
		at.position = Vector3(sin(a) * 0.8, 0.022, -cos(a) * 0.8)
		at.rotation.y = -a
		r.add_child(at)
		var wide := 0.0
		for c in text[i]:
			wide += 0.042 if c == "I" else 0.085
		var x := -wide * 0.5
		for c in text[i]:
			var w := 0.042 if c == "I" else 0.085
			for lean: float in {"I": [0.0], "V": [-15.0, 15.0], "X": [-27.0, 27.0]}[c]:
				SkinProps._part(at, ChampionModel.box(0.017, 0.008, 0.17), m.mat_team, Vector3(x + w * 0.5 + (signf(lean) * 0.022 if c == "V" else 0.0), 0, 0), Vector3(0, -lean if c == "V" else lean, 0))
			x += w
	for h: Array in [["hour", 0.42, 0.05, "F4F8FF", 0.034], ["minute", 0.68, 0.034, "FFE9A8", 0.046]]:
		var p := SkinProps._pivot(r, h[0], Vector3(0, h[4], 0))
		var ln: float = h[1]
		var w: float = h[2]
		var hand := SkinProps._slab([[-w * 0.3, -0.08], [w * 0.3, -0.08], [w * 0.25, ln * 0.62], [w, ln * 0.74], [0.0, ln], [-w, ln * 0.74], [-w * 0.25, ln * 0.62]], 1.0, 0.01)
		SkinProps._part(p, hand, SkinProps._glow(h[3], 1.4), Vector3.ZERO, Vector3(-90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.06, 0.05, 20), SkinProps._paint("CBD5E6", true), Vector3(0, 0.035, 0))
