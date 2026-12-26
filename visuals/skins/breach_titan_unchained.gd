extends SkinKit
## Titan Unchained (Flagship): a stone prisoner who breaks his chains and turns
## to bronze with the mountain on his shoulders.


func _init() -> void:
	glow = "FFA338"
	forms = 3
	colors = {
		"Q": ["F0A23C", "FFE0A8"],
		"W": ["D9A860", "FFF1D6"],
		"E": ["E6C48A", "FFB64A"],
		"R": ["FFB03A", "FFEBB4"],
		"passive": ["E8B060", "FFF0D0"],
	}
	moments = ["cage", "shatter", "scatter"]
	stuff = ["rock", "link"]
	kill = "chains_burst"
