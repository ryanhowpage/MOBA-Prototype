extends SkinKit
## Lava Panther (Deep Space).


func _init() -> void:
	glow = "FF8A3A"
	colors = {
		"Q": ["FFA436", "FFE6B0"],
		"W": ["FFB040", "FFF0C8"],
		"E": ["FFA032", "FFD890"],
		"R": ["FF9C2A", "FFE6B0"],
		"passive": ["FFA436", "C8BEDC"],
	}
	moments = ["pulse", "sink", "freeze"]
	stuff = ["fire", "shard"]
	# Heat leaking out of the glass: sparks off her back, a lick of flame at the
	# tail's tip and along the blades when she swings.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_fin[1]", "at": Vector3(0, 0.05, -0.05), "dir": Vector3(0, 0.8, -0.5), "n": 8, "ring": 0.10, "size": Vector3(0.035, 0.75, 0.25), "up": -0.35,
			"col": ["FF7A1A", "FFB03A", "FFF0B0"], "power": [0.7, 0.4, 0.2, 0.3, 0.8], "set": {"life": 1.1}},
		{"kind": "flame", "on": "_tail[3]", "at": Vector3(0.18, 0.28, -0.09), "n": 2, "ring": 0.02, "size": Vector3(0.13, 0.24, 1), "up": 1.0, "trail": 0.09,
			"col": ["C8380A", "FF7A1F", "FFE08A"], "power": [0.6, 0.2, 0.2, 0.3, 0.5]},
		{"kind": "blade", "each": ["_blades[0]", "_blades[1]"], "at": Vector3(0, 0.1, 0.045), "dir": Vector3.DOWN, "size": Vector3(0.13, 0.58, 1),
			"col": ["D9500C", "FF9A1F", "FFE97A"], "power": [0.15, 0.0, 0.6, 0.9, 0.8]},
	]}
