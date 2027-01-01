extends SkinKit
## Tennis Pro (Orbit): everything she fires is a tennis ball.


func _init() -> void:
	glow = "FFE27A"
	colors = {
		"Q": ["DCE83C", "FFFFF0"],
		"W": ["E6EC50", "FFFFFF"],
		"E": ["F4EFD8", "FFB468"],
		"R": ["E2EC44", "FFFFFF"],
		"passive": ["E6EE58", "FFFFF0"],
	}
	moments = ["pulse", "launch", "scatter"]
	stuff = ["air", "drop"]
