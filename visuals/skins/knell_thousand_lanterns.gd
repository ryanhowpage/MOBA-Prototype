extends SkinKit
## Thousand Lanterns (Flagship): one paper lantern on a staff, a robe like a
## river with lanterns on it, and at last all of them.

const WARM := ["C87420", "FFC46A", "FFF2CE"]


func _init() -> void:
	glow = "FFE0A0"
	colors = {
		"passive": ["FFDCA0", "FFF8E6"],
		"Q": ["FFC66E", "FFF3D2"],
		"W": ["FFD28A", "FFF6DC"],
		"E": ["FFE0AC", "FFC66E"],
		"R": ["FFD48C", "FFF8E6"],
	}
	moments = ["halo", "bloom", "ascend"]
	stuff = ["light", "lamp"]
	kill = "thousand_lanterns"
	forms = 3
	body_fx_forms = [_fires(-0.27, 0.07, 4, 0.0), _fires(-0.44, 0.14, 8, 0.0), _fires(-0.44, 0.14, 12, 0.5)]


## The light in the first lantern, what falls out of a bell whose mouth is at
## height `mouth` when it rings, and the sparks round a robe full of lights.
static func _fires(mouth: float, wide: float, n: int, robe: float) -> Dictionary:
	var fx := [
		{"kind": "orb", "on": "_lantern", "at": Vector3(0, 0.13, 0), "size": Vector3(0.12, 0, 0), "extra": 0.5, "col": WARM, "power": [0.6, 0.0, 0.1, 0.2, 0.5]},
		{"kind": "mote", "on": "_bell", "at": Vector3(0, mouth, 0), "n": n, "ring": wide, "size": Vector3(0.05, 0.45, 0.3), "up": -0.3, "col": WARM,
			"power": [0.0, 0.0, 0.0, 0.7, 0.4], "keys": {"Q": 1.3, "R": 1.5}, "set": {"life": 1.2}},
	]
	if robe > 0.0:
		fx.append({"kind": "mote", "on": "hips", "at": Vector3(0, -0.5, 0), "n": 9, "ring": 0.40, "size": Vector3(0.034, 0.7, 0.4), "up": 0.4, "col": WARM,
			"power": [robe, 0.0, 0.1, 0.4, 0.4]})
	return {"fx": fx}
