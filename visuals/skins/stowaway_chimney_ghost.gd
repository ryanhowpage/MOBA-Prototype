extends SkinKit
## Chimney Ghost (Deep Space).


func _init() -> void:
	glow = "FF8A2A"
	colors = {
		"Q": ["FFA436", "FFE6B0"],
		"W": ["9A90A8", "FFB050"],
		"E": ["FFAA48", "D8D0E0"],
		"R": ["FF9C2A", "FFE0A0"],
		"passive": ["E8A860", "CFC6D8"],
	}
	moments = ["beam", "launch", "burnout"]
	stuff = ["fire", "tile"]
	# The hat is a chimney: smoke and sparks out of the top. Embers fall off her coat.
	body_fx = {"fx": [
		{"kind": "gas", "on": "_hat", "at": Vector3(0.08, 0.38, -0.04), "n": 6, "size": Vector3(0.1, 0.75, 0.34), "up": 0.8,
			"col": ["17151A", "4A444A", "FF9A3A60"], "power": [0.6, 0.2, 0.2, 0.3, 0.9], "set": {"life": 1.5, "dense": 0.45}},
		{"kind": "mote", "on": "_hat", "at": Vector3(0.08, 0.36, -0.04), "n": 6, "ring": 0.08, "size": Vector3(0.035, 0.7, 0.2), "up": -0.5,
			"col": ["FF7A1A", "FFB03A", "FFF0B0"], "power": [0.6, 0.3, 0.4, 0.6, 1.0], "set": {"life": 1.2}},
		{"kind": "mote", "on": "_tarp", "at": Vector3(0, -0.45, -0.2), "dir": Vector3(0, 0.3, -1), "n": 5, "ring": 0.16, "size": Vector3(0.03, 0.4, 0.2), "up": -0.2,
			"col": ["FF7A1A", "FFB03A", "FFF0B0"], "power": [0.4, 0.6, 0.3, 0.5, 0.9], "set": {"life": 1.1}},
	]}
