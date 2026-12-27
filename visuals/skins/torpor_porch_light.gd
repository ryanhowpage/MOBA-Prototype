extends SkinKit
## Porch Light (Orbit): a lamp left on, and what comes to it.


func _init() -> void:
	glow = "FFD98A"
	tones = ["FFD58C", "FFF0D4"]
	colors = {
		"passive": ["FFD58C", "FFF4DC"],
		"Q": ["FFD58C", "FFF4DC"],
		"W": ["FFCF80", "FFF4DC"],
		"E": ["FFDC9C", "FFF4DC"],
		"R": ["FFD58C", "FFF6E2"],
	}
	moments = ["orbit", "blink", "eclipse"]
	stuff = ["light", "lamp"]
