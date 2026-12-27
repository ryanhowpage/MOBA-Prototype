extends SkinKit
## Hummingbird (Deep Space): blossoms, nectar and wings too fast to see.


func _init() -> void:
	glow = "FFD98A"
	colors = {
		"passive": ["FFDF9A", "F4E8FF"],
		"Q": ["FFDF9A", "FFF4DC"],
		"W": ["F0DCFF", "FFF4DC"],
		"E": ["FFE0EE", "FFE3A0"],
		"R": ["FFD98A", "FFF6E2"],
	}
	moments = ["shell", "sink", "scatter"]
	stuff = ["air", "petal"]
	body_fx = {}
