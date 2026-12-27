extends SkinKit
## Figure Skater (Orbit): ice under her, only where she goes.


func _init() -> void:
	glow = "D8C0FF"
	tones = ["C8B4F4", "F6F0FF"]
	colors = {
		"passive": ["CDBBF6", "FAF6FF"],
		"Q": ["CDBBF6", "FAF6FF"],
		"W": ["D8C8FA", "FFFFFF"],
		"E": ["BFA9F0", "F6F0FF"],
		"R": ["C4B0F2", "FAF6FF"],
	}
	moments = ["helix", "launch", "shatter"]
	stuff = ["ice", "crystal"]
	body_fx = {}
