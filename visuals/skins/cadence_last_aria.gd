extends SkinKit
## Last Aria (Flagship): Cadence on opening night, as the black swan, and as
## the organ that plays her last note.
## Ability effects: visuals/fx_kits/skins/cadence_last_aria.gd.


func _init() -> void:
	glow = "FFE7A6"
	forms = 3
	colors = {
		"passive": ["FFD27A", "D8C8FF"],
		"Q": ["FFD27A", "FFF6E0"],
		"W": ["FFE09A", "FFFFFF"],
		"E": ["C7B2FF", "FFF6E0"],
		"R": ["FFDC8C", "FFFFFF"],
	}
	moments = ["helix", "bloom", "spiral"]
	stuff = ["light", "note"]
	kill = "last_aria"
