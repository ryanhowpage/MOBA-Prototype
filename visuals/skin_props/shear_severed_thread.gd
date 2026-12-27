extends RefCounted
## Severed Thread's props (SkinProps). `thread`: a bright thread that hangs down
## from out of sight, with a loop to tie round the waist (`knot`, turns and
## slides on its own). `curl`: the cut end, lying in a curl on the floor.

const PARTS := {"thread": ["knot"], "curl": []}
const TOP := 2.6
const WAIST := 1.05


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"thread":
			SkinProps._part(r, ChampionModel.cyl(0.011, 0.011, TOP - WAIST, 6), m.mat_team, Vector3(0, (TOP + WAIST) * 0.5, 0.20))
			var knot := SkinProps._pivot(r, "knot", Vector3(0, WAIST, 0))
			var loop := TorusMesh.new()
			loop.inner_radius = 0.225
			loop.outer_radius = 0.249
			loop.rings = 28
			loop.ring_segments = 5
			SkinProps._part(knot, loop, m.mat_team, Vector3.ZERO, Vector3.ZERO, Vector3(1.05, 1, 0.84))
			for s: float in [-1.0, 1.0]:
				SkinProps._part(knot, ChampionModel.sphere(0.035, 8), SkinProps._glow("E4CCFF", 1.4), Vector3(0.035 * s, 0.012, 0.205), Vector3(0, 0, 30 * s), Vector3(1.4, 0.7, 0.6))
		"curl":
			var lit := SkinProps._glow("C99CFF", 1.6)
			var last := Vector3.ZERO
			for i in 25:
				# A flat spiral that opens out, its end trailing off in a wave.
				var t := i / 24.0
				var a := t * TAU * 1.6
				var here := Vector3(sin(a), 0, cos(a)) * (0.05 + 0.20 * t) + Vector3(0, 0.02 + 0.02 * absf(sin(a * 1.5)), 0.05)
				if i > 0:
					var way := here - last
					var bit := SkinProps._part(r, ChampionModel.cyl(0.010, 0.010, way.length() * 1.1, 5), m.mat_team if i > 20 else lit, (here + last) * 0.5)
					bit.basis = Basis(Quaternion(Vector3.UP, way.normalized()))
				last = here
