extends SkinKit
## Issue Number One (Flagship): pencil, printed dots, full color. Ability
## effects: visuals/fx_kits/skins/sapper_issue_number_one.gd.


func _init() -> void:
	glow = "FFC24A"
	forms = 3
	colors = {
		"Q": ["FFC83A", "FFFBEA"],
		"W": ["F0E8D4", "FFC83A"],
		"E": ["F2E8D0", "FFD62E"],
		"R": ["FFB41E", "FFFBEA"],
		"passive": ["FFD062", "FFFBEA"],
	}
	moments = ["stack", "fold", "scatter"]
	stuff = ["air", "tile"]
	# kill = "comic_panels"
