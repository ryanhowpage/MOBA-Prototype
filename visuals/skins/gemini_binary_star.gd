extends SkinKit
## Binary Star (Flagship).

const LEFT := "DDB0FF"


func _init() -> void:
	glow = "FFD27A"
	forms = 3

## Each half has a light of its own: gold on the right, violet on the left.
func relight(m: ChampionModel) -> void:
	super(m)
	for n in ["_visor_l", "_barrel_mat", "_coal_mat_l"]:
		var mat: StandardMaterial3D = m.get(n)
		if mat != null:
			mat.albedo_color = Color(LEFT)
			mat.emission = Color(LEFT)
