extends SkinKit
## Ugly Duckling (Flagship): a wet gray duckling, then nearly a swan, then the
## swan. The water she lands on grows up with her.


func _init() -> void:
	glow = "FFE2A0"
	forms = 3
	colors = {
		"passive": ["EDE6F6", "FFF0CC"],
		"Q": ["EDE6F6", "FFFFFF"],
		"W": ["FFF0CC", "FFFFFF"],
		"E": ["E2DCEE", "FFF4DC"],
		"R": ["FFE8B4", "FFFFFF"],
	}
	moments = ["shell", "bloom", "dissolve"]
	stuff = ["water", "petal"]
	kill = "ugly_duckling"
	body_fx = {}
