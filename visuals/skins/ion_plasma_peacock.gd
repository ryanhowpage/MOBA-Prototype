extends SkinKit
## Plasma Peacock (Deep Space).


func _init() -> void:
	glow = "8AFFF0"
	tones = ["7A6AFF", "4AE0E8"]
	moments = ["halo", "fold", "scatter"]
	stuff = ["volt", "drop"]
	# Teal plasma between the hands, and a glimmer rising off the fan.
	body_fx = {"hide": ["_arc"], "fx": [
		{"kind": "arc", "on": "hand_l", "at": Vector3(0, -0.06, 0), "to": "hand_r", "to_at": Vector3(0, -0.06, 0), "size": Vector3(0.38, 0, 0),
			"col": ["2A6FD0", "5CEBE0", "F0FFFD"], "power": [0.7, 0.0, 0.5, 0.6, 0.7]},
		{"kind": "mote", "on": "_fan", "at": Vector3(0, 0.45, 0), "n": 7, "ring": 0.42, "size": Vector3(0.035, 0.4, 0.16), "up": 0.5,
			"col": ["7A4BF0", "8AFFF0", "FFFFFF"], "power": [0.4, 0.1, 0.4, 0.6, 1.0], "set": {"life": 1.1}},
	]}
