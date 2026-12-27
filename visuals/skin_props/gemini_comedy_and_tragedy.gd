extends RefCounted
## What Comedy And Tragedy bring out (SkinProps): a small stage of their own, an
## arch 1.9 m high behind them with a gilded pelmet and footlights in the
## team's light in front of it.

## curtain_l and curtain_r hang from the outer ends of the front rail, their
## pivots at the top. They stand gathered at the sides (scale.x 1) and meet in
## the middle, in front of the two, at scale.x SHUT.
const PARTS := {"stage": ["curtain_l", "curtain_r"]}
const SHUT := 3.0
const WIDE := 0.86
const TALL := 1.9
const BACK := -0.44
const FRONT := 0.50
const VELVET := "7B2C66"
const GOLD := "E3A935"


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint(GOLD, true)
	var plum := SkinProps._paint(VELVET)
	var cream := SkinProps._paint("F6E9CC")
	# The arch: two posts with a base and a cap each, and a curved head.
	for s: float in [-1.0, 1.0]:
		var x := s * WIDE
		SkinProps._part(r, ChampionModel.box(0.10, TALL - 0.24, 0.09), cream, Vector3(x, (TALL - 0.24) * 0.5, BACK))
		SkinProps._part(r, ChampionModel.box(0.15, 0.10, 0.14), gold, Vector3(x, 0.05, BACK))
		SkinProps._part(r, ChampionModel.box(0.15, 0.06, 0.14), gold, Vector3(x, TALL - 0.25, BACK))
		for i in 3:
			SkinProps._part(r, ChampionModel.box(0.075, 0.075, 0.02), plum if i % 2 == 0 else gold, Vector3(x, 0.45 + 0.42 * i, BACK + 0.05), Vector3(0, 0, 45))
		# The thin rail each curtain hangs from, out to the front.
		SkinProps._part(r, ChampionModel.cyl(0.013, 0.013, FRONT - BACK, 6), gold, Vector3(x, TALL - 0.16, (FRONT + BACK) * 0.5), Vector3(90, 0, 0))
		SkinProps._part(r, ChampionModel.sphere(0.03, 8), gold, Vector3(x, TALL - 0.16, FRONT))
	var head := func(u: float, v: float) -> Vector3:
		var low := TALL - 0.20 + 0.10 * (1.0 - u * u) + 0.018 * absf(sin(u * PI * 3.0))
		return Vector3(u * (WIDE + 0.07), lerpf(low, TALL - 0.06 + 0.16 * (1.0 - u * u), v), BACK)
	SkinProps._part(r, SkinProps._sheet(head, 0.0, 1.0), _cloth(GOLD))
	# Three swags of velvet under the head.
	var swag := func(u: float, v: float) -> Vector3:
		var sag := absf(sin(u * PI * 1.5))
		return Vector3(u * WIDE, TALL - 0.13 + 0.06 * (1.0 - u * u) - (0.06 + 0.13 * sag) * (1.0 - v), BACK + 0.05 + 0.03 * sin(v * PI))
	SkinProps._part(r, SkinProps._sheet(swag, 0.0, 1.0), _cloth(VELVET))
	# A round of light over the middle, and the footlights.
	SkinProps._part(r, ChampionModel.cyl(0.085, 0.085, 0.03, 18), gold, Vector3(0, TALL + 0.06, BACK + 0.01), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.055, 0.055, 0.04, 16), m.mat_team, Vector3(0, TALL + 0.06, BACK + 0.015), Vector3(90, 0, 0))
	for i in 5:
		var x := (i - 2) * 0.30
		var at := Vector3(x, 0.0, FRONT + 0.16 - 0.10 * absf(x))
		SkinProps._part(r, ChampionModel.box(0.15, 0.05, 0.07), gold, at + Vector3(0, 0.025, 0))
		SkinProps._part(r, ChampionModel.box(0.12, 0.035, 0.03), m.mat_team, at + Vector3(0, 0.055, -0.025))
	for s: float in [-1.0, 1.0]:
		var at := SkinProps._pivot(r, "curtain_l" if s > 0.0 else "curtain_r", Vector3(s * WIDE, TALL - 0.16, FRONT))
		var fall := func(u: float, v: float) -> Vector3:
			var x := (u + 1.0) * 0.5
			return Vector3(-s * x * WIDE / SHUT, (v - 1.0) * (TALL - 0.20), 0.045 * cos(u * PI * 3.0) * (1.0 - 0.6 * v))
		SkinProps._part(at, SkinProps._sheet(fall, 0.0, 1.0), _cloth(VELVET))
		var hem := func(u: float, v: float) -> Vector3:
			return fall.call(u, 0.02 + 0.05 * v) + Vector3(0, 0, 0.004)
		SkinProps._part(at, SkinProps._sheet(hem, 0.0, 1.0), _cloth(GOLD))
		var tie := func(u: float, v: float) -> Vector3:
			return fall.call(u, 0.42 + 0.03 * v) + Vector3(0, 0, 0.006)
		SkinProps._part(at, SkinProps._sheet(tie, 0.0, 1.0), m.mat_team)


## Cloth seen from both sides.
static func _cloth(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.75
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
