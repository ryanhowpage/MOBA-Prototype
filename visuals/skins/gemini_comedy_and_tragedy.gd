extends SkinKit
## Comedy And Tragedy (Deep Space).

const LEFT := "E6E9FF"


func _init() -> void:
	glow = "FFD98A"


## Each half has a light of its own: gold for Comedy, silver for Tragedy.
func relight(m: ChampionModel) -> void:
	super(m)
	for n in ["_visor_l", "_barrel_mat"]:
		var mat: StandardMaterial3D = m.get(n)
		if mat != null:
			mat.albedo_color = Color(LEFT)
			mat.emission = Color(LEFT)
