extends RefCounted
## What Tides Of Time brings out (SkinProps): `tide`, a round piece of sea that
## comes in to their feet (`low`, flat, with ripples) and lifts round them
## (`high`, a curling wave; raise it by scaling it on Y); and `stones`, the
## seven moon stones the gown leaves lying in a ring.

const PARTS := {"tide": ["low", "high"], "stones": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"tide":
			var low := SkinProps._pivot(r, "low", Vector3.ZERO)
			SkinProps._part(low, ChampionModel.cyl(0.93, 0.95, 0.025, 40), SkinProps._ghost("1F78A8", 0.55), Vector3(0, 0.015, 0))
			SkinProps._part(low, ChampionModel.torus(0.9, 0.95, 40), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			for i in 4:
				var far := 0.2 + 0.18 * i
				SkinProps._part(low, ChampionModel.torus(far, far + 0.03, 32), SkinProps._ghost("CFF6FA", 0.7), Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
			# The wave stands outside the ring and leans in over it.
			var high := SkinProps._pivot(r, "high", Vector3.ZERO)
			var ring := func(low_v: float, high_v: float) -> Callable:
				return func(u: float, v: float) -> Vector3:
					var t := lerpf(low_v, high_v, v)
					var a := u * PI
					var crest := 1.0 + 0.16 * sin(a * 5.0) + 0.08 * sin(a * 11.0)
					var lean := 0.9 + 0.08 * sin(t * PI) - 0.34 * maxf(t - 0.55, 0.0)
					return Vector3(sin(a) * lean, crest * 0.62 * sin(minf(t, 1.0) * PI * 0.62), cos(a) * lean)
			for band in [[0.0, 0.45, "12507E", 0.6], [0.45, 0.8, "3FB4D8", 0.55], [0.8, 1.0, "F2FFFF", 0.85]]:
				var wave := SkinProps._part(high, SkinProps._sheet(ring.call(band[0], band[1]), 0.0, 1.0), SkinProps._ghost(band[2], band[3]))
				wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in 14:
				var a := TAU * i / 14.0
				SkinProps._part(high, ChampionModel.sphere(0.03 + 0.012 * (i % 3), 8), SkinProps._ghost("FFFFFF", 0.85), Vector3(sin(a) * 0.74, 0.6 + 0.09 * sin(a * 5.0), cos(a) * 0.74))
		"stones":
			for i in 7:
				var a := TAU * (i + 0.5) / 7.0 + 0.1 * sin(i * 2.3)
				var size := 0.1 + 0.03 * sin(i * 1.7)
				var stone := SkinProps._pivot(r, "stone%d" % i, Vector3(sin(a) * 0.55, size * 0.5, cos(a) * 0.55))
				stone.rotation_degrees = Vector3(20 * sin(i * 3.1), 50.0 * i, 14 * cos(i * 2.0))
				SkinProps._part(stone, SkinProps._gem(size, 6), SkinProps._paint("DCE6EC"), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.7, 0.85))
				SkinProps._part(stone, SkinProps._gem(size * 0.7, 5), SkinProps._paint("AFC2CE"), Vector3(size * 0.35, -0.01, size * 0.2), Vector3(0, 40, 20), Vector3(1, 0.7, 0.9))
				# The crack in each still holds a little light.
				SkinProps._part(stone, ChampionModel.box(size * 1.3, 0.012, 0.014), m.mat_team if i % 2 == 0 else SkinProps._glow("9CE8F6", 1.2), Vector3(0, size * 0.6, 0), Vector3(0, 30.0 * i, 0))
