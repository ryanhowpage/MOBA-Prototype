extends SkinKit
## Comedy And Tragedy (Deep Space): a laughing mask in gold and a weeping one
## in silver-white, and a small stage wherever they go.

const LEFT := "E6E0F8"


func _init() -> void:
	glow = "FFD98A"
	tones = ["FFCB48", "D9D4EA"]
	colors = {
		"Q": ["FFCB48", "F2EEFC"],
		"W": ["E9E3F6", "FFD776"],
		"E": ["FFC848", "ECE7FA"],
		"R": ["D98AC8", "FFE6A8"],
		"passive": ["FFD062", "EFEBFB"],
	}
	moments = ["halo", "bloom", "scatter"]
	stuff = ["light", "petal"]

## Each half has a light of its own: gold on the right, silver on the left.
func relight(m: ChampionModel) -> void:
	super(m)
	for n in ["_visor_l", "_barrel_mat"]:
		var mat: StandardMaterial3D = m.get(n)
		if mat != null:
			mat.albedo_color = Color(LEFT)
			mat.emission = Color(LEFT)
