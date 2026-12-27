extends RefCounted
## What the Solar Clipper brings out (SkinProps): `clipper`, an open hull of
## light 1.6 m long with its bow along +Z, and `sail` on its mast (scale the
## pivot on Y from 0 to raise it); and `shroud`, the gray sail that has come
## down over somebody lying along Z.

const PARTS := {"clipper": ["sail"], "shroud": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"clipper":
			# Half a hull: u from stern to bow, v from the rail to the keel.
			for s: float in [-1.0, 1.0]:
				var side := func(u: float, v: float) -> Vector3:
					var slim := 1.0 - pow(maxf(u, 0.0), 2.4) - 0.35 * pow(maxf(-u, 0.0), 2.0)
					var rail := 0.35 + 0.13 * pow(maxf(u, 0.0), 2.0) + 0.05 * u * u
					return Vector3(s * 0.3 * slim * cos(v * PI * 0.5), lerpf(rail, 0.04 + 0.1 * pow(maxf(u, 0.0), 3.0), v), u * 0.8)
				SkinProps._part(r, SkinProps._sheet(side, 0.0, 1.0), SkinProps._ghost("FFD886", 0.55)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for i in 16:
					var u := -1.0 + 2.0 * (i + 0.5) / 16.0
					var a: Vector3 = side.call(u - 0.065, 0.0)
					var b: Vector3 = side.call(u + 0.065, 0.0)
					var rail := SkinProps._part(r, ChampionModel.box(0.035, 0.035, a.distance_to(b)), m.mat_team, (a + b) * 0.5)
					rail.rotation = Vector3(-asin((b.y - a.y) / a.distance_to(b)), atan2(b.x - a.x, b.z - a.z), 0)
				for u: float in [-0.7, -0.3, 0.1, 0.5]:
					for q in 4:
						SkinProps._part(r, ChampionModel.sphere(0.018, 6), SkinProps._glow("FFF3C8", 1.2), side.call(u, 0.15 + 0.22 * q))
			SkinProps._part(r, ChampionModel.cyl(0.018, 0.03, 0.42, 8), SkinProps._glow("FFF3C8", 1.4), Vector3(0, 0.55, 0.95), Vector3(62, 0, 0))
			SkinProps._part(r, ChampionModel.cyl(0.02, 0.03, 1.6, 10), SkinProps._paint("E8B048", true), Vector3(0, 0.9, -0.3))
			var sail := SkinProps._pivot(r, "sail", Vector3(0, 0.45, -0.3))
			# The sunrise in three bands, full of wind. It leaves the space over
			# her head free.
			var canvas := func(low: float, high: float) -> Callable:
				return func(u: float, v: float) -> Vector3:
					var t := lerpf(low, high, v)
					return Vector3(u * lerpf(0.55, 0.26, t), 1.2 * t, -0.04 - 0.2 * sin(t * PI) * (1.0 - u * u * 0.6))
			for band in [[0.0, 0.34, "FFE9A0"], [0.34, 0.68, "FFAE62"], [0.68, 1.0, "E8709A"]]:
				SkinProps._part(sail, SkinProps._sheet(canvas.call(band[0], band[1]), 0.0, 1.0), SkinProps._ghost(band[2], 0.8)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			SkinProps._part(sail, ChampionModel.box(1.14, 0.03, 0.03), SkinProps._paint("E8B048", true), Vector3(0, 0, -0.04))
			SkinProps._part(sail, ChampionModel.box(0.56, 0.025, 0.025), SkinProps._paint("E8B048", true), Vector3(0, 1.2, -0.04))
		"shroud":
			var cloth := func(u: float, v: float) -> Vector3:
				var z := lerpf(-0.75, 0.75, v)
				var body := 0.3 * exp(-pow(u * 1.9, 2.0)) * (0.75 + 0.25 * cos(z * 4.2)) * smoothstep(0.75, 0.5, absf(z))
				var fold := 0.02 * sin(u * 9.0 + z * 5.0) + 0.015 * sin(z * 13.0 - u * 4.0)
				return Vector3(u * (0.52 + 0.05 * sin(z * 7.0)), 0.03 + body + fold * smoothstep(1.0, 0.7, absf(u)), z)
			var gray := SkinProps._paint("A8A294")
			gray.cull_mode = BaseMaterial3D.CULL_DISABLED
			SkinProps._part(r, SkinProps._sheet(cloth, 0.0, 1.0), gray)
			# The hem still has the team's light in it, and one broken yard lies across.
			for s: float in [-1.0, 1.0]:
				for i in 12:
					var a: Vector3 = cloth.call(s, i / 12.0)
					var b: Vector3 = cloth.call(s, (i + 1) / 12.0)
					var hem := SkinProps._part(r, ChampionModel.box(0.03, 0.03, a.distance_to(b)), m.mat_team, (a + b) * 0.5)
					hem.rotation.y = atan2(b.x - a.x, b.z - a.z)
			SkinProps._part(r, ChampionModel.cyl(0.02, 0.026, 1.0, 8), SkinProps._paint("B08A3C", true), Vector3(0.05, 0.08, -0.7), Vector3(0, 8, 88))
