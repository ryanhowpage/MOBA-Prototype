extends SkinKit
## Samurai (Deep Space).


func _init() -> void:
	glow = "FFD27A"
	colors = {"Q": ["FFC84A", "FFF0BE"], "W": ["FFC84A", "FFF0BE"], "E": ["FFD67A", "FFF0BE"], "R": ["FFC84A", "FFF0BE"], "passive": ["FFC84A", "FFF0BE"]}
	tones = ["FFC85A", "FFE0A0"]
	moments = ["vortex", "fold", "scatter"]
	stuff = ["air", "leaf"]
	# A clean blade: the torch's sparks are gone.
	body_fx = {"hide": ["_sparks[0]", "_sparks[1]", "_sparks[2]", "_sparks[3]", "_sparks[4]"], "fx": []}
