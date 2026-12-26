extends SkinKit
## Mirror Queen (Flagship): silver glass, then black briars, then a gilt court
## of skies.


func _init() -> void:
	glow = "DCE6FF"
	forms = 3
	colors = {
		"passive": ["E4ECFF", "F2C862"],
		"Q": ["EAF2FF", "B79CFF"],
		"W": ["C9D8FF", "F2C862"],
		"E": ["DCE6FF", "A98BFF"],
		"R": ["D6C8FF", "FFE08A"],
	}
	stuff = ["glass", "shard"]
	kill = "albedo_mirror_queen"
