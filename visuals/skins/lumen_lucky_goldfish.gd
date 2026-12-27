extends SkinKit
## Lucky Goldfish (Deep Space).


func _init() -> void:
	glow = "9FF4FF"
	tones = ["FF9A3A", "7AE0FF"]
	moments = ["fountain", "launch", "ascend"]
	stuff = ["water", "drop"]
	# Bubbles where the drone had a thruster.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_mouth", "at": Vector3(0, 0.0, 0.06), "dir": Vector3(0, 0.25, 1), "n": 5, "size": Vector3(0.075, 0.22, 0.16), "up": -1.6,
			"col": ["4FC8E8", "BFF4FF", "FFFFFF"], "power": [0.6, 0.0, 0.2, 0.6, 1.2], "set": {"life": 1.6}},
		{"kind": "mote", "on": "_drone", "at": Vector3(0, -0.34, -0.1), "dir": Vector3.DOWN, "n": 7, "ring": 0.16, "size": Vector3(0.06, 0.30, 0.30), "up": 0.6,
			"col": ["4FC8E8", "BFF4FF", "FFFFFF"], "power": [0.5, 0.4, 0.0, 0.2, 0.8], "set": {"life": 1.4}},
	]}
