extends SkinKit
## Drowned Admiral (Deep Space).


func _init() -> void:
	glow = "7CFFD0"
	tones = ["3AD8D0", "7A90C8"]
	moments = ["vortex", "sink", "dissolve"]
	stuff = ["water", "hook"]
	# Seawater that never stops dripping from his hat and coat.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_hat", "at": Vector3(0, 0.02, 0.0), "dir": Vector3.DOWN, "n": 6, "ring": 0.24, "size": Vector3(0.035, 0.42, 0.10), "up": 2.4,
			"col": ["2FA6B6", "9FE8EC", "FFFFFF"], "power": [0.6, 0.6, 0.1, 0.4, 1.0], "set": {"life": 1.1}},
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.02, 0.0), "dir": Vector3.DOWN, "n": 6, "ring": 0.30, "size": Vector3(0.035, 0.36, 0.10), "up": 2.4,
			"col": ["2FA6B6", "9FE8EC", "FFFFFF"], "power": [0.5, 0.6, 0.1, 0.4, 1.0], "set": {"life": 1.3}},
	]}
