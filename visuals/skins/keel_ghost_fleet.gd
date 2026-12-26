extends SkinKit
## Ghost Fleet (Flagship): a deckhand, then the admiral, then the figurehead of
## the fleet that sank with him. Sea mist follows him, thicker in every form.

const MIST := ["0F5A4C", "7FE0C4", "F0FFFA40"]
const DRIP := ["3FB89C", "A6FFE2", "FFFFFF"]


func _init() -> void:
	glow = "8CFFD8"
	forms = 3
	colors = {
		"Q": ["7CEFCC", "F0FFF8"],
		"W": ["B8F4E0", "8CFFD8"],
		"E": ["6FE0C4", "E8FFF6"],
		"R": ["8CFFD8", "F0E6C0"],
		"passive": ["9CF6DA", "F2FFFA"],
	}
	moments = ["vortex", "sink", "dissolve"]
	stuff = ["water", "link"]
	kill = "keel_ghost_fleet"
	body_fx_forms = [_wet(0.45, 0.0), _wet(0.6, 0.45), _wet(0.7, 0.8)]


## Sea water that `drip`s off him, and `mist` trailing low behind.
func _wet(drip: float, mist: float) -> Dictionary:
	var fx := [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.04, 0), "dir": Vector3.DOWN, "n": 6, "ring": 0.26, "size": Vector3(0.030, 0.40, 0.10), "up": 2.0,
			"col": DRIP, "power": [drip, 0.4, 0.1, 0.4, 1.0], "set": {"life": 1.2}},
	]
	if mist > 0.0:
		fx.append({"kind": "gas", "on": "hips", "at": Vector3(0, -0.10, -0.20), "dir": Vector3(0, -0.15, -1), "n": 6, "ring": 0.16, "size": Vector3(0.16, 0.55, 0.45), "up": 0.1, "trail": 0.35,
			"col": MIST, "power": [mist, 0.0, 0.1, 0.2, 0.7], "set": {"life": 1.7, "dense": 0.4, "glow": 0.25}})
	return {"fx": fx}
