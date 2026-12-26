extends RefCounted
## Thirteenth Moon's moon (SkinProps): it stands upright behind her. `shade` is
## the dark disc in front of it, moved 1.4 m aside at rest: position.x 0 covers
## the moon, and -1.4 has slid off the other way. It is drawn only where it lies
## on the moon, so nothing dark floats beside it.

const PARTS := {"moon": ["shade"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var up := Vector3(90, 0, 0)
	var back := Vector3(0, 1.15, -0.5)
	var pale := SkinProps._flat("DCE6F6")
	_stencil(pale, BaseMaterial3D.STENCIL_FLAG_WRITE, BaseMaterial3D.STENCIL_COMPARE_ALWAYS)
	var disc := SkinProps._part(r, ChampionModel.cyl(0.68, 0.68, 0.02, 48), pale, back, up)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SkinProps._part(r, ChampionModel.torus(0.68, 0.715, 48), m.mat_team, back, up)
	# Its seas: flat rounds a shade darker.
	var sea := SkinProps._flat("B4C2DC")
	_stencil(sea, BaseMaterial3D.STENCIL_FLAG_WRITE, BaseMaterial3D.STENCIL_COMPARE_ALWAYS)
	for s: Array in [[-0.22, 0.24, 0.17], [0.12, 0.3, 0.1], [-0.3, -0.08, 0.11], [0.26, -0.02, 0.15], [0.04, -0.34, 0.12], [-0.06, 0.04, 0.07]]:
		SkinProps._part(r, ChampionModel.cyl(s[2], s[2], 0.004, 24), sea, back + Vector3(s[0], s[1], 0.012), up)
	var shade := SkinProps._pivot(r, "shade", Vector3(1.4, 1.15, -0.46))
	var night := SkinProps._flat("0D1530")
	night.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # drawn after the moon
	_stencil(night, BaseMaterial3D.STENCIL_FLAG_READ, BaseMaterial3D.STENCIL_COMPARE_EQUAL)
	var dark := SkinProps._part(shade, ChampionModel.cyl(0.675, 0.675, 0.01, 48), night, Vector3.ZERO, up)
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _stencil(m: StandardMaterial3D, flags: int, compare: int) -> void:
	m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	m.stencil_flags = flags
	m.stencil_compare = compare
	m.stencil_reference = 13
