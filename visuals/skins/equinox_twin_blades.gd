extends SkinKit
## Twin Blades (Flagship): one duelist, then their ink twin, then both in one
## body. Paper white and ink, with a little violet in the black.


func _init() -> void:
	glow = "F6F2E8"
	forms = 3
	colors = {
		"passive": ["F6F2E8", "4A4070"],
		"Q": ["F6F2E8", "4A4070"],
		"W": ["5A4E86", "F6F2E8"],
		"E": ["F6F2E8", "5A4E86"],
		"R": ["FFFFFF", "3E3560"],
	}
	kill = "equinox_twin_blades"
