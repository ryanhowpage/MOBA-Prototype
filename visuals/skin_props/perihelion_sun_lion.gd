extends RefCounted
## What Sun Lion brings out for her recall (SkinProps): the great low sun that
## sets behind her, the team light along its lower edge.

const PARTS := {"sun": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	# Flat colors that take no shadow, so she reads dark against it.
	for d: Array in [[1.2, "FF7A24", -0.9], [1.08, "FF9A34", -0.885], [0.92, "FFB848", -0.87]]:
		var disc := SkinProps._part(r, ChampionModel.cyl(d[0], d[0], 0.02, 44), SkinProps._flat(d[1]), Vector3(0, 1.2, d[2]), Vector3(90, 0, 0))
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 13:
		var a := deg_to_rad(-72.0 + 12.0 * i)
		SkinProps._part(r, ChampionModel.box(0.255, 0.045, 0.03), m.mat_team, Vector3(sin(a) * 1.2, 1.2 - cos(a) * 1.2, -0.87), Vector3(0, 0, rad_to_deg(a)))
