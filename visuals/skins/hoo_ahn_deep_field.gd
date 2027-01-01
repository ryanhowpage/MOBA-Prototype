extends SkinKit
## Deep Field (Flagship): a flashlight in a tent, a dome with a chart of the
## stars, and a mirror that sees the first one.


func _init() -> void:
	glow = "FFE3A0"
	forms = 3
	kill = "first_star"
	colors = {
		"Q": ["F2C766", "FFF8E4"],
		"W": ["A689F2", "EFE6FF"],
		"E": ["D8B66A", "F1E8FF"],
		"R": ["9674EA", "FFE4A6"],
		"CQ": ["FFDC8C", "FFFFFF"],
		"CE": ["B79AF4", "FFF0C4"],
		"CR": ["8A6BD8", "FFE9B8"],
		"passive": ["F0C86C", "ECE2FF"],
	}
	moments = ["halo", "pillar", "eclipse"]
	stuff = ["light", "star"]
	body_fx_forms = [
		# Dust turning in the flashlight's beam.
		{"fx": [
			{"kind": "mote", "on": "_lamp", "at": Vector3(0, 0, 0.35), "n": 5, "ring": 0.09, "size": Vector3(0.02, 0.3, 0.14), "up": 0.12, "col": ["C9A860", "FFEBB8", "FFFDF2"], "power": [0.5, 0.2, 0.2, 0.3, 0.8], "set": {"life": 1.8}},
		]},
		# A few stars off the chart.
		{"fx": [
			{"kind": "mote", "on": "_hull", "at": Vector3(0, 0.75, 0), "n": 6, "ring": 0.42, "size": Vector3(0.03, 0.35, 0.2), "up": 0.3, "col": ["C98E2C", "FFDF94", "FFFDF0"], "power": [0.6, 0.2, 0.3, 0.4, 0.9], "set": {"life": 1.9}},
		]},
		# Starlight falls into the mirror.
		{"fx": [
			{"kind": "mote", "on": "_hull", "at": Vector3(0, 0.8, 0), "n": 9, "ring": 0.5, "size": Vector3(0.034, 0.5, 0.26), "up": 0.4, "col": ["7E4CF0", "CDB2FF", "FFF9FF"], "power": [0.7, 0.2, 0.3, 0.5, 0.9], "set": {"life": 1.9}},
			{"kind": "mote", "on": "_lamp", "n": 5, "ring": 0.10, "size": Vector3(0.022, 0.25, 0.14), "up": 0.2, "col": ["FFC24A", "FFE6A0", "FFFDF0"], "power": [0.6, 0.1, 0.3, 0.4, 0.9], "set": {"life": 1.4}},
		]},
	]
