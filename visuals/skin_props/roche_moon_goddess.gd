extends RefCounted
## Moon Goddess's prop (SkinProps): a silver crescent moon on its back, 1.7 m
## from horn to horn, for her to sit in like a boat. The team's light runs
## along the keel.

const PARTS := {"crescent": []}
const Shape := preload("res://visuals/skin_props/equinox_day_and_night.gd")


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var silver := SkinProps._paint("E6ECFF", true)
	silver.emission_enabled = true
	silver.emission = Color("9FB4F0")
	silver.emission_energy_multiplier = 0.35
	SkinProps._part(r, Shape.crescent(0.86, 0.34, 0.42, 104.0), silver, Vector3(0, 0.88, 0))
	# The keel, just proud of the hull.
	for i in 15:
		var a := deg_to_rad(lerpf(-70.0, 70.0, i / 14.0))
		SkinProps._part(r, ChampionModel.box(0.11, 0.022, 0.05), m.mat_team, Vector3(sin(a), -cos(a), 0) * 0.862 + Vector3(0, 0.88, 0), Vector3(0, 0, rad_to_deg(a)))
	# Shallow craters on both sides.
	for c: Array in [[-58.0, 0.045], [-34.0, 0.06], [-10.0, 0.04], [16.0, 0.07], [42.0, 0.045], [64.0, 0.035]]:
		var a := deg_to_rad(c[0])
		var p := Vector3(sin(a), -cos(a), 0) * 0.71 + Vector3(0, 0.88, 0)
		for z in [-1.0, 1.0]:
			var w: float = 1.0 - pow(absf(c[0]) / 104.0, 2.0)
			SkinProps._part(r, ChampionModel.sphere(1.0, 12), SkinProps._flat("A9B8E2"), p + Vector3(0, 0, z * 0.21 * lerpf(w, sqrt(w), 0.5)), Vector3.ZERO, Vector3(c[1], c[1], 0.012))
