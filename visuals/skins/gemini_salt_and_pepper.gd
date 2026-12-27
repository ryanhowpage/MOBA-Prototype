extends SkinKit
## Salt And Pepper (Orbit).

const LEFT := "B9B2C8"


func _init() -> void:
	glow = "FFF0D8"


## Each half has a light of its own: warm white for Salt, smoky gray for Pepper.
func relight(m: ChampionModel) -> void:
	super(m)
	for n in ["_visor_l", "_barrel_mat"]:
		var mat: StandardMaterial3D = m.get(n)
		if mat != null:
			mat.albedo_color = Color(LEFT)
			mat.emission = Color(LEFT)
