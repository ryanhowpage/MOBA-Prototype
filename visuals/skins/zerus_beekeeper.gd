extends SkinKit
## Beekeeper (Orbit).


func _init() -> void:
	glow = "FFD23A"
	tones = ["FFC83A", "8A5A2A"]
	moments = ["orbit", "launch", "dissolve"]
	stuff = ["life", "tile"]
	# Pale smoke from the bee smoker instead of gas.
	var smoke := ["6A6050", "C8BC9C", "F8F0D860"]
	body_fx = {
		"hide": ["_haze[0]", "_haze[1]", "_haze[2]", "_haze[3]", "_haze[4]", "_haze[5]", "_haze[6]", "_haze[7]", "_haze[8]", "_haze[9]", "_bolt"],
		"fx": [
			{"kind": "gas", "each": ["_haze[0]", "_haze[4]", "_haze[8]"], "n": 4, "size": Vector3(0.2, 0.3, 0.44), "up": 0.4, "trail": 0.3, "col": smoke, "set": {"life": 1.7, "dense": 0.35}},
			{"kind": "orb", "on": "_bolt", "scaled": true, "size": Vector3(0.18, 0, 0), "extra": 1.1, "col": ["8A6A3A", "FFD27A", "FFF6E0"]},
			{"kind": "blade", "each": ["_blade_l", "_blade_r"], "scaled": true, "at": Vector3(0.03, 0.12, 0), "dir": Vector3.DOWN, "size": Vector3(0.17, 0.8, 1), "col": ["8A6A3A", "FFD27A", "FFF6E0"],
				"power": [0.7, 0.0, 0.4, 0.5, 0.5]},
		],
	}
