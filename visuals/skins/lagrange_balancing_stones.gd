extends SkinKit
## Balancing Stones (Deep Space).


func _init() -> void:
	glow = "BFFF8A"
	tones = ["A8B87A", "E8E0D0"]
	moments = ["stack", "launch", "scatter"]
	stuff = ["rock", "drop"]
	# Petals off the little tree.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_tree", "at": Vector3(0, 0.32, 0), "dir": Vector3.DOWN, "n": 5, "size": Vector3(0.045, 0.8, 0.26), "up": 0.4,
			"col": ["C8B8E8", "ECE2FF", "FFFFFF"], "power": [0.6, 0.3, 0.1, 0.3, 0.8], "set": {"life": 2.4}},
	]}
