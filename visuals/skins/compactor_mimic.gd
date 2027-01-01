extends SkinKit
## Mimic (Deep Space): a chest that eats people.


func _init() -> void:
	glow = "FFC24A"
	colors = {
		"Q": ["FFC93C", "FFF0B8"],
		"W": ["E8AE34", "FFE8A0"],
		"E": ["A04FD0", "EBC4FF"],
		"R": ["FFC040", "CE96F4"],
		"passive": ["F0BC44", "FFE9A8"],
	}
	moments = ["fountain", "sink", "scatter"]
	stuff = ["metal", "tile"]
	body_fx = {
		"fx": [
			# Its hoard glitters out from under the lid.
			{"kind": "mote", "on": "_cube", "at": Vector3(0, -0.15, 0.12), "n": 8, "ring": 0.28, "size": Vector3(0.03, 0.35, 0.2), "up": 0.4, "col": ["E8920C", "FFC93C", "FFF4C0"], "power": [0.7, 0.1, 0.3, 0.4, 0.9], "set": {"life": 1.3}},
		],
	}
