extends SkinKit
## Binary Star (Flagship): two embers, then first light, then the bright pair.

const LEFT := "DDB0FF"


func _init() -> void:
	glow = "FFD27A"
	forms = 3
	tones = ["FFC24A", "DDB0FF"]
	colors = {
		"Q": ["FFC650", "F0DCFF"],
		"W": ["E2B8FF", "FFE09A"],
		"E": ["FFC24A", "E2B8FF"],
		"R": ["DDB0FF", "FFF0C4"],
		"passive": ["FFCE6A", "EBD0FF"],
	}
	moments = ["orbit", "implode", "eclipse"]
	stuff = ["light", "star"]
	kill = "gemini_binary_star"

## Each half has a light of its own: gold on the right, violet on the left.
func relight(m: ChampionModel) -> void:
	super(m)
	for n in ["_visor_l", "_barrel_mat", "_coal_mat_l"]:
		var mat: StandardMaterial3D = m.get(n)
		if mat != null:
			mat.albedo_color = Color(LEFT)
			mat.emission = Color(LEFT)
