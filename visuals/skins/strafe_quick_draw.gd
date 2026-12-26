extends SkinKit
## Quick Draw (Deep Space).

## Both her guns are six-shooters: no lightning (visuals/strafe_guns.gd).
var powder := true


func _init() -> void:
	glow = "FFC060"
	tones = ["FFC060", "FFF0C0"]
	moments = ["rain", "launch", "scatter"]
	stuff = ["rock", "casing"]
