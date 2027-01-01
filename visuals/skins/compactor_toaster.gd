extends SkinKit
## Toaster (Dock).


func _init() -> void:
	glow = "FFC27A"
	tones = ["FFAA3C", "FFF0D0"]
	body_fx = {
		"fx": [
			# Steam off the two slices.
			{"kind": "gas", "on": "_cube", "at": Vector3(-0.12, 0.12, 0.0), "n": 5, "ring": 0.08, "size": Vector3(0.05, 0.45, 0.2), "up": 0.9, "col": ["8A8078", "E8E0D6", "FFFFFF00"], "power": [0.6, 0.3, 0.3, 0.3, 0.9], "set": {"life": 1.7, "dense": 0.4}},
			{"kind": "gas", "on": "_cube", "at": Vector3(0.14, 0.08, 0.1), "n": 4, "ring": 0.06, "size": Vector3(0.04, 0.4, 0.18), "up": 0.9, "col": ["8A8078", "E8E0D6", "FFFFFF00"], "power": [0.6, 0.3, 0.3, 0.3, 0.9], "set": {"life": 1.5, "dense": 0.4}},
		],
	}
