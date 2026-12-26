extends SkinKit
## Thousand Cuts (Flagship): clear glass at the ball, then petals, then a
## broken stained window.


func _init() -> void:
	glow = "D8F2FF"
	forms = 3
	colors = {
		"passive": ["D8F2FF", "FF9AD8"],
		"Q": ["CFEFFF", "FFB4E4"],
		"W": ["BFE4FF", "E3B0FF"],
		"E": ["FFC0EA", "D8F2FF"],
		"R": ["EAF6FF", "FF8FD6"],
	}
	stuff = ["glass", "shard"]
	kill = "glass_thousand_cuts"
