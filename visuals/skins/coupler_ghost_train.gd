extends SkinKit
## Ghost Train (Deep Space).


func _init() -> void:
	glow = "8AFFD8"
	tones = ["5AE0D0", "D88A5A"]
	moments = ["pulse", "blink", "eclipse"]
	stuff = ["void", "lamp"]
	# The furnace smoke leaves by the funnel, pale and a little green.
	body_fx = {"fx": [{"kind": "gas", "on": "_funnel", "at": Vector3(0, 0.44, 0), "n": 9, "size": Vector3(0.16, 1.0, 0.55), "up": 0.8, "col": ["2A3432", "8FB0A6", "C4DCD200"], "power": [0.8, 0.3, 0.0, 0.2, 0.7], "set": {"life": 1.9, "dense": 0.5}}]}
