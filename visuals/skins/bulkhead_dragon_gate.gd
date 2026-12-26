extends SkinKit
## Dragon Gate (Flagship): a temple door that wakes its dragons and opens on a
## gold sky.


func _init() -> void:
	glow = "FFB42E"
	forms = 3
	colors = {
		"Q": ["E9B24A", "FFE9B0"],
		"W": ["FFCE66", "FFF6DA"],
		"E": ["F2C26A", "FFF1C8"],
		"R": ["FFBE3C", "FFF0B8"],
		"passive": ["E6B45A", "FFEFC4"],
	}
	moments = ["cage", "fold", "scatter"]
	stuff = ["air", "plate"]
	kill = "dragon_doors"
