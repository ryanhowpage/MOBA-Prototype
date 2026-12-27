extends SkinKit
## Lily Of The Valley (Deep Space): a robe of folded leaves, a hood like a
## white bell flower, and one great blossom for a bell.


func _init() -> void:
	glow = "FFF8E0"
	colors = {
		"passive": ["FFF3CC", "FFFFFF"],
		"Q": ["F6F5DE", "FFFFFF"],
		"W": ["FFF0C4", "FFFFF6"],
		"E": ["E6EAD2", "FFFFFF"],
		"R": ["FBF6D8", "FFFFFF"],
	}
	moments = ["helix", "bloom", "dissolve"]
	stuff = ["life", "petal"]
	# No candle: the blossom on her shoulder holds a light, and the great one
	# lets a little of its own fall when it rings.
	body_fx = {"fx": [
		{"kind": "orb", "on": "_lantern", "at": Vector3(0, 0.10, 0), "size": Vector3(0.12, 0, 0), "extra": 0.6, "col": ["C8A050", "FFE9B0", "FFFBEA"], "power": [0.7, 0.0, 0.1, 0.2, 0.5]},
		{"kind": "mote", "on": "_bell", "at": Vector3(0, -0.44, 0), "n": 8, "ring": 0.14, "size": Vector3(0.05, 0.45, 0.3), "up": -0.3, "col": ["D8D0A8", "FFF6DC", "FFFFFF"],
			"power": [0.0, 0.0, 0.0, 0.7, 0.4], "keys": {"Q": 1.3, "R": 1.5}, "set": {"life": 1.2}},
	]}
