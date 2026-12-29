extends SkinKit
## The Wooden Horse (Deep Space): old planks, bronze and rope.


func _init() -> void:
	glow = "FFC766"
	colors = {
		"Q": ["DDA04A", "FFE8BC"],
		"W": ["C9A064", "F6E6C2"],
		"E": ["C8862F", "F4DDA6"],
		"R": ["BE7F2E", "FFDC96"],
		"CQ": ["F0B858", "FFF2D4"],
		"passive": ["D9A04A", "FFEBC4"],
	}
	moments = ["stack", "sink", "crater"]
	stuff = ["metal", "plate"]
	body_fx = {
		"fx": [
			# Dust and chaff sift out of its seams.
			{"kind": "mote", "on": "_hull", "at": Vector3(0, -0.15, 0), "n": 7, "ring": 0.42, "size": Vector3(0.024, 0.35, 0.2), "up": -0.25, "col": ["B98A4A", "E8CC7E", "FFF0C4"], "power": [0.5, 0.4, 0.3, 0.4, 0.8], "set": {"life": 1.9}},
		],
	}
