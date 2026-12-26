extends SkinKit
## Bone Digger (Deep Space).


func _init() -> void:
	glow = "FFC05A"
	tones = ["FFB84A", "F4ECD8"]
	moments = ["vortex", "sink", "scatter"]
	stuff = ["rock", "spike"]
	body_fx = {"fx": [
		{"kind": "mote", "on": "_ribs_l", "at": Vector3(0, 0, 0), "dir": Vector3.DOWN, "n": 4, "ring": 0.18, "size": Vector3(0.035, 0.45, 0.2), "up": 1.2,
			"col": ["B8904E", "F0DDB0", "FFF6E0"], "power": [0.4, 0.8, 0.2, 0.8, 1.0], "set": {"life": 1.4}},
		{"kind": "mote", "on": "_ribs_r", "at": Vector3(0, 0, 0), "dir": Vector3.DOWN, "n": 4, "ring": 0.18, "size": Vector3(0.035, 0.45, 0.2), "up": 1.2,
			"col": ["B8904E", "F0DDB0", "FFF6E0"], "power": [0.4, 0.8, 0.2, 0.8, 1.0], "set": {"life": 1.6}},
	]}
