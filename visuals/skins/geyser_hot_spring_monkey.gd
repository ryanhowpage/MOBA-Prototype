extends SkinKit
## Hot Spring Monkey (Deep Space).


func _init() -> void:
	glow = "FFD0A0"
	tones = ["FFB060", "9AE0F0"]
	moments = ["fountain", "sink", "dissolve"]
	stuff = ["water", "leaf"]
	body_fx = {"fx": [
		{"kind": "gas", "on": "_body", "at": Vector3(0, 0.46, 0.05), "dir": Vector3.UP, "n": 8, "ring": 0.38, "size": Vector3(0.18, 0.85, 0.5), "up": 0.2,
			"col": ["A89C90", "FFF6EA", "FFFFFF00"], "power": [0.7, 0.8, 0.4, 1.0, 1.2], "set": {"life": 2.0, "dense": 0.45}},
	]}
