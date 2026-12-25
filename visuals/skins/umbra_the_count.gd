extends SkinKit
## The Count (Deep Space).


func _init() -> void:
	glow = "FF3048"
	tones = ["E03A86", "FFC0DC"]
	moments = ["cage", "blink", "scatter"]
	stuff = ["void", "bird"]
	# No crown of fire: the night drips off his cape, and a blood moon rises
	# over his fist for Full Eclipse.
	body_fx = {"fx": [
		{"kind": "gas", "on": "_cape", "at": Vector3(0, -1.05, -0.2), "dir": Vector3.DOWN, "n": 6, "ring": 0.32, "size": Vector3(0.2, 0.35, 0.45), "up": 0.1,
			"trail": 0.3, "col": ["120A16", "3A1420", "7A1C3860"], "power": [0.6, 0.2, 0.1, 0.1, 0.4], "set": {"life": 1.6, "dense": 0.4}},
		{"kind": "orb", "on": "_corona", "scaled": true, "size": Vector3(0.2, 0, 0), "extra": 0.4, "col": ["4A0628", "B01C62", "F07AB0"],
			"power": [0.0], "keys": {"R": 0.8}},
	]}
