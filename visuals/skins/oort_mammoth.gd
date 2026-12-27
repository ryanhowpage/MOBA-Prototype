extends SkinKit
## Mammoth (Deep Space).


func _init() -> void:
	glow = "FFD8A0"
	tones = ["D8905A", "F4F0E8"]
	moments = ["rain", "sink", "freeze"]
	stuff = ["ice", "slab"]
	# Her breath in the cold, and snow that never quite leaves her wool.
	body_fx = {"fx": [
		{"kind": "gas", "on": "head", "at": Vector3(0, -0.14, 0.24), "dir": Vector3(0, -0.2, 1), "n": 4, "size": Vector3(0.06, 0.5, 0.28), "up": 0.2,
			"col": ["A8BCCB", "F2F9FF", "FFFFFF00"], "power": [0.4, 0.3, 0.4, 0.5, 0.5], "most": 1.3, "set": {"life": 1.8, "dense": 0.26, "glow": 0.2}},
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.55, 0), "dir": Vector3.DOWN, "n": 6, "size": Vector3(0.035, 0.6, 0.42), "up": 0.5,
			"col": ["C8DCEA", "F6FBFF", "FFFFFF"], "power": [0.5, 0.5, 0.1, 0.4, 0.8], "set": {"life": 1.7}},
	]}
