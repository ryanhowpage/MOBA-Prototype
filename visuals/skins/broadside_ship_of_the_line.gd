extends SkinKit
## Ship Of The Line (Flagship): a paper hat, then a frigate, then a first rate
## of one hundred guns.


func _init() -> void:
	glow = "FFD98A"
	forms = 3
	colors = {
		"Q": ["F2C468", "FFF8E4"],
		"W": ["FFD27A", "F4FFF8"],
		"E": ["9ADCC8", "F8FFF6"],
		"R": ["FFCB66", "E6FFF4"],
		"passive": ["FFD584", "F8FFF6"],
	}
	moments = ["vortex", "sink", "dissolve"]
	stuff = ["water", "star"]
	kill = "broadside_ship_of_the_line"
