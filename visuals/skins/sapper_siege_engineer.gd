extends SkinKit
## Siege Engineer (Deep Space): black powder. Ability effects:
## visuals/fx_kits/skins/sapper_siege_engineer.gd.


func _init() -> void:
	glow = "FFC24A"
	colors = {
		"Q": ["FFAC3A", "FFF2C4"],
		"W": ["E8A03C", "F4E6C8"],
		"E": ["C8B48C", "FFD890"],
		"R": ["FFB53C", "FFF2C4"],
		"passive": ["E8A440", "F4E2B8"],
	}
	moments = ["stack", "sink", "crater"]
	stuff = ["rock", "crate"]
