extends SkinKit
## Salt And Pepper (Orbit): cream for Near, warm pepper brown for Far.

const LEFT := "B9B2C8"


func _init() -> void:
	glow = "FFF0D8"
	tones = ["FFEBC4", "D8AE78"]
	colors = {
		"Q": ["FFF2DA", "E0B884"],
		"W": ["F0D9B4", "FFFFFF"],
		"E": ["FFF6E6", "C89A62"],
		"R": ["E8C08A", "FFFFFF"],
		"passive": ["FFEFD2", "E6C290"],
	}
	moments = ["vortex", "fold", "scatter"]
	stuff = ["air", "tile"]

## Each half has a light of its own.
func relight(m: ChampionModel) -> void:
	super(m)
	for n in ["_visor_l", "_barrel_mat"]:
		var mat: StandardMaterial3D = m.get(n)
		if mat != null:
			mat.albedo_color = Color(LEFT)
			mat.emission = Color(LEFT)
