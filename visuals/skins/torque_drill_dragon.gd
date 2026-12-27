extends SkinKit
## Drill Dragon (Deep Space).


func _init() -> void:
	glow = "FF8A2A"
	colors = {
		"Q": ["FFAA48", "F4DEB4"],
		"W": ["E8BE80", "FFB040"],
		"E": ["F0B468", "F6E8CC"],
		"R": ["FFA032", "FFE6B0"],
		"passive": ["E8B878", "FFB040"],
	}
	moments = ["vortex", "sink", "freeze"]
	stuff = ["rock", "spike"]
	# Hot breath from the nostrils and a glow of sparks in the throat.
	body_fx = {"fx": [
		{"kind": "gas", "on": "head", "at": Vector3(0, 0.08, 0.56), "dir": Vector3(0, 0.25, 0.9), "n": 5, "ring": 0.05, "size": Vector3(0.06, 0.55, 0.28), "up": 0.6,
			"col": ["4A3A2E", "9A8A78", "FFB05A60"], "power": [0.45, 0.3, 0.6, 0.6, 1.0], "set": {"life": 1.2, "dense": 0.4}},
		{"kind": "mote", "on": "_jaw", "at": Vector3(0, 0.0, 0.2), "dir": Vector3(0, 0.6, 0.6), "n": 6, "ring": 0.05, "size": Vector3(0.035, 0.6, 0.2), "up": -0.3,
			"col": ["FF7A1A", "FFB03A", "FFF0B0"], "power": [0.3, 0.2, 0.7, 0.8, 1.0], "set": {"life": 0.9}},
	]}
