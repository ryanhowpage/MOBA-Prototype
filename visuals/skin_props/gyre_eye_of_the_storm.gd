extends RefCounted
## What Eye Of The Storm brings out for her recall and death (SkinProps):
##   eye    the calm eye above her: a flat pale ring 2 m up that she rises
##          through. Its pivot "ring" turns (round Y); lashes stand out round it.
##   cloud  the one small cloud that stays over her when she falls. Its own
##          place is its middle, so move the prop itself (it starts at 1.1 m).

const PARTS := {"eye": ["ring"], "cloud": ["bell"]}
const CLOUD := preload("res://visuals/skins/cloud.gdshader")
const SMALL := preload("res://visuals/skins/clouds/small.png")


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"eye":
			var ring := SkinProps._pivot(r, "ring", Vector3(0, 2.0, 0))
			SkinProps._part(ring, ChampionModel.torus(0.66, 0.73, 40), SkinProps._paint("F4F8FF"), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1))
			SkinProps._part(ring, ChampionModel.torus(0.615, 0.645, 40), m.mat_team, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.6, 1))
			SkinProps._part(ring, ChampionModel.cyl(0.61, 0.61, 0.004, 40), SkinProps._ghost("BFE6FF", 0.16))
			for i in 12:
				var lash := SkinProps._pivot(ring, "lash%d" % i, Vector3.ZERO)
				lash.rotation_degrees.y = 30.0 * i
				SkinProps._part(lash, ChampionModel.cyl(0.002, 0.018, 0.2, 6), SkinProps._paint("D5DEEA", true), Vector3(0, 0.03, 0.82), Vector3(74, 0, 0))
				SkinProps._part(lash, ChampionModel.sphere(0.018, 6), SkinProps._glow("9CDCFF", 1.4), Vector3(0, 0.06, 0.925))
		"cloud":
			r.position.y = 1.1
			var mat := ShaderMaterial.new()
			mat.shader = CLOUD
			mat.set_shader_parameter("shape", SMALL)
			mat.set_shader_parameter("tile", Vector4(0.5, 0, 0.25, 1))
			mat.set_shader_parameter("lit", Color("DCE4F0"))
			mat.set_shader_parameter("shade", Color("6F7F9E"))
			var card := QuadMesh.new()
			card.size = Vector2(0.84, 0.84)
			var mi := SkinProps._part(r, card, mat, Vector3(0, 0.24, 0))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bell := SkinProps._pivot(r, "bell", Vector3(0, -0.06, 0))
			SkinProps._part(bell, ChampionModel.cyl(0.014, 0.034, 0.05, 10), SkinProps._paint("E8B850", true), Vector3(0, -0.03, 0))
			SkinProps._part(bell, ChampionModel.torus(0.02, 0.03, 10), m.mat_team, Vector3(0, -0.056, 0))
