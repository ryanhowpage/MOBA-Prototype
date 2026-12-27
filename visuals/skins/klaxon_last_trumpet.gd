extends SkinKit
## Last Trumpet (Flagship): Klaxon as a one-horn bugler, a herald with six and
## the angel with the last one.
## Ability effects: visuals/fx_kits/skins/klaxon_last_trumpet.gd.


func _init() -> void:
	glow = "FFE08A"
	forms = 3
	colors = {
		"passive": ["FFC93E", "FFF2CC"],
		"Q": ["FFC93E", "FFF2CC"],
		"W": ["FFBE4A", "C7A6FF"],
		"E": ["FFD35A", "FFFFFF"],
		"R": ["FFDC7A", "FFFFFF"],
	}
	moments = ["pulse", "launch", "dissolve"]
	stuff = ["light", "note"]
	kill = "last_trumpet"
