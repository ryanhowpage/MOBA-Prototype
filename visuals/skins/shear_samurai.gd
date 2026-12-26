extends SkinKit
## Samurai (Deep Space).


func _init() -> void:
	glow = "FFD27A"
	tones = ["FFC85A", "FF9A6A"]
	moments = ["vortex", "fold", "scatter"]
	stuff = ["air", "leaf"]
	# A clean blade: the torch's sparks are gone.
	body_fx = {"hide": ["_sparks[0]", "_sparks[1]", "_sparks[2]", "_sparks[3]", "_sparks[4]"], "fx": []}
