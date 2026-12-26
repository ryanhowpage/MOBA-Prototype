extends SkinKit
## Foghorn (Deep Space).


func _init() -> void:
	glow = "FFF0B0"
	tones = ["FFE8A0", "4AA8A8"]
	moments = ["pulse", "blink", "dissolve"]
	stuff = ["water", "lamp"]
	body_fx = {"fx": [
		{"kind": "mote", "on": "_kelp_l", "at": Vector3(0, -0.2, 0), "dir": Vector3.DOWN, "n": 4, "ring": 0.10, "size": Vector3(0.03, 0.40, 0.10), "up": 2.4,
			"col": ["2FA0A8", "A8ECE8", "FFFFFF"], "power": [0.6, 0.6, 0.1, 0.4, 1.0], "set": {"life": 1.1}},
		{"kind": "mote", "on": "_kelp_r", "at": Vector3(0, -0.2, 0), "dir": Vector3.DOWN, "n": 4, "ring": 0.10, "size": Vector3(0.03, 0.40, 0.10), "up": 2.4,
			"col": ["2FA0A8", "A8ECE8", "FFFFFF"], "power": [0.6, 0.6, 0.1, 0.4, 1.0], "set": {"life": 1.3}},
	]}
