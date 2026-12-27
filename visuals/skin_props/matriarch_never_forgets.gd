extends RefCounted
## Never Forgets' five oil lamps (SkinProps), in a half circle on the floor
## before her, l1 on her left to l5 on her right. Each pivot stands on its
## lamp's wick and holds only what is lit: the flame, its glow and the light on
## the floor. Scale 0 is out, 1 is lit. The middle lamp (l3) burns in the
## team's color. The lamps are bronze in every form.

const PARTS := {"lamps": ["l1", "l2", "l3", "l4", "l5"]}
const FAR := Vector2(0.95, 1.42)  ## How far the half circle reaches to the side and to the front.


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var body := SkinProps._paint("C8923E", true)
	var rim := SkinProps._paint("7A3463")
	var oil := SkinProps._paint("4A2E18")
	for i in 5:
		var a := deg_to_rad(64.0 - 32.0 * i)
		var at := Vector3(sin(a) * FAR.x, 0, cos(a) * FAR.y)
		var on := Node3D.new()
		on.position = at
		on.rotation.y = a
		r.add_child(on)
		SkinProps._part(on, ChampionModel.cyl(0.050, 0.075, 0.030, 12), body, Vector3(0, 0.015, 0))
		SkinProps._part(on, ChampionModel.cyl(0.022, 0.030, 0.055, 10), body, Vector3(0, 0.055, 0))
		SkinProps._part(on, ChampionModel.cyl(0.092, 0.040, 0.045, 14), body, Vector3(0, 0.100, 0))
		SkinProps._part(on, ChampionModel.torus(0.080, 0.096, 14), rim, Vector3(0, 0.122, 0))
		SkinProps._part(on, ChampionModel.cyl(0.082, 0.082, 0.004, 14), oil, Vector3(0, 0.119, 0))
		SkinProps._part(on, ChampionModel.prism(0.075, 0.07, 0.03), body, Vector3(0, 0.108, 0.098), Vector3(90, 0, 0))
		SkinProps._part(on, ChampionModel.cyl(0.006, 0.006, 0.04, 6), SkinProps._paint("E8DCC0"), Vector3(0, 0.128, 0.100), Vector3(35, 0, 0))
		var team := i == 2
		var lit := SkinProps._pivot(r, "l%d" % (i + 1), at + Vector3(sin(a) * 0.112, 0.140, cos(a) * 0.112))
		# A tall drop of light, brighter inside: the lamps' real flames come with the recall's effects.
		SkinProps._part(lit, ChampionModel.cyl(0.0, 0.022, 0.075, 8), m.mat_team if team else SkinProps._glow("FFB43C", 2.0), Vector3(0, 0.055, 0))
		SkinProps._part(lit, ChampionModel.sphere(0.022, 8), m.mat_team if team else SkinProps._glow("FFB43C", 2.0), Vector3(0, 0.018, 0))
		SkinProps._part(lit, ChampionModel.sphere(0.011, 8), SkinProps._glow("FFF4D0", 2.6), Vector3(0, 0.018, 0.013), Vector3.ZERO, Vector3(1, 1.8, 1))
		var pool := StandardMaterial3D.new()
		pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pool.albedo_color = Color(m.mat_team.albedo_color if team else Color("FFC060"), 0.05)
		for k in 4:  # softer toward its edge
			SkinProps._part(lit, ChampionModel.cyl(0.10 + 0.055 * k, 0.10 + 0.055 * k, 0.002, 24), pool, Vector3(0, -0.132 + 0.002 * k, 0))
