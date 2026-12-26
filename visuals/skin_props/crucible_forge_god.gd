extends RefCounted
## What the Forge God brings out for its recall (SkinProps).
## mold: a black casting mold in two standing halves, 1.6 m high, open to the
## front. half_l and half_r are hinged at the back: shut at rotation 0, half_l
## opens with a positive Y and half_r with a negative one.
const PARTS := {"mold": ["half_l", "half_r"]}
const HIGH := 1.6
const SIDES := 6  ## flat faces to a half


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	for side in [1.0, -1.0]:
		var half := SkinProps._pivot(r, "half_l" if side > 0.0 else "half_r", Vector3(0, 0, -0.55))
		_half(half, m, side)


static func _half(at: Node3D, m: ChampionModel, side: float) -> void:
	var sand := SkinProps._paint("2A2728")
	var iron := SkinProps._paint("5A5456", true)
	var hot := SkinProps._glow("FFB43A", 1.4)
	var mid := Vector3(0, 0, 0.55)
	for i in SIDES:
		var a := PI * (i + 0.5) / SIDES
		var out := Vector3(sin(a) * side, 0, -cos(a))
		var turn := rad_to_deg(atan2(out.x, out.z))
		SkinProps._part(at, ChampionModel.box(0.31, HIGH, 0.11), sand, mid + out * 0.55 + Vector3(0, HIGH * 0.5, 0), Vector3(0, turn, 0))
		for y in [0.22, 0.8, 1.38]:
			SkinProps._part(at, ChampionModel.box(0.34, 0.075, 0.05), iron, mid + out * 0.615 + Vector3(0, y, 0), Vector3(0, turn, 0))
		# The lid, one slice each, with the hole the gold goes in at the middle.
		SkinProps._part(at, ChampionModel.box(0.28, 0.08, 0.46), sand, mid + out * 0.33 + Vector3(0, HIGH, 0), Vector3(0, turn, 0))
	# The seam at the front: hot metal, and the team's light beside it.
	SkinProps._part(at, ChampionModel.box(0.03, HIGH - 0.06, 0.12), hot, Vector3(0.018 * side, HIGH * 0.5, 1.1))
	SkinProps._part(at, ChampionModel.box(0.035, HIGH - 0.06, 0.04), m.mat_team, Vector3(0.075 * side, HIGH * 0.5, 1.165))
	# The same light on the outside and at the back.
	SkinProps._part(at, ChampionModel.box(0.04, HIGH * 0.7, 0.08), m.mat_team, Vector3(0.61 * side, HIGH * 0.5, 0.55))
	SkinProps._part(at, ChampionModel.box(0.04, HIGH * 0.7, 0.03), m.mat_team, Vector3(0.1 * side, HIGH * 0.5, -0.07))
	# An eye to lift it by.
	SkinProps._part(at, ChampionModel.torus(0.045, 0.08, 14), iron, Vector3(0.34 * side, HIGH + 0.09, 0.55), Vector3(90, 0, 0))
