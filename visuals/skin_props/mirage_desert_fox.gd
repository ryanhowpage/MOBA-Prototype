extends RefCounted
## What Desert Fox brings out for her recall and death (SkinProps): the veil of
## sand her tail swishes up, and the low heap that covers her.

const PARTS := {"veil": [], "sand": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"veil":
			_veil(r, m)
		"sand":
			SkinProps._heap(r, SkinProps._paint("DDB06A"), 0.62, 0.2)
			SkinProps._heap(r, SkinProps._paint("F2D79C"), 0.4, 0.27)


## A curved sheet of drifting sand 1.6 m wide and 1.5 m high in front of her,
## its sides open. Grains thin it out toward the top; a line of her team's
## light runs through it, so she is never quite out of sight.
static func _veil(r: Node3D, m: ChampionModel) -> void:
	for i in 3:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://visuals/skin_props/mirage_desert_fox_veil.gdshader")
		mat.set_shader_parameter("power", [0.95, 0.7, 0.8][i])
		mat.set_shader_parameter("drift", [0.3, 0.5, 0.4][i])
		var at := func(u: float, v: float) -> Vector3:
			var a := u * 1.05
			var far := 0.8 + 0.07 * i + 0.05 * sin(u * 7.0 + i * 2.0) * v
			var top := 1.6 - 0.12 * i
			return Vector3(sin(a) * far * 1.04, 0.02 + v * top, cos(a) * far)
		SkinProps._part(r, SkinProps._sheet(at, 0.0, 1.0), mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 9:
		var a := (i - 4) * 0.235
		SkinProps._part(r, ChampionModel.box(0.2, 0.03, 0.02), m.mat_team, Vector3(sin(a) * 0.98, 0.72 + 0.05 * sin(i * 1.6), cos(a) * 0.96), Vector3(0, rad_to_deg(a), 0))
