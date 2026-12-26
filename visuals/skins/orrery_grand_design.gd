extends SkinKit
## Grand Design (Flagship): Orrery as a bench model, a cathedral's clockwork,
## and the solar system with its own small sun.

const SUN := ["E8780A", "FFC03A", "FFF6CC"]


func _init() -> void:
	glow = "FFC45A"
	forms = 3
	colors = {
		"passive": ["FFC45A", "B88CFF"],
		"Q": ["FFC45A", "FFF0C0"],
		"W": ["FFD88A", "B88CFF"],
		"E": ["FFC45A", "9FB4FF"],
		"R": ["FFCE5A", "FFFFFF"],
	}
	moments = ["orbit", "fold", "eclipse"]
	stuff = ["light", "cog"]
	kill = "orrery_grand_design"
	body_fx_forms = [
		{"fx": [
			{"kind": "orb", "on": "torso", "at": Vector3(0, 0.38, 0.17), "size": Vector3(0.11, 0, 0), "extra": 0.5, "col": SUN, "power": [0.7, 0.0, 0.2, 0.3, 0.5]},
		]},
		{"fx": [
			{"kind": "orb", "on": "torso", "at": Vector3(0, 0.38, 0.17), "size": Vector3(0.13, 0, 0), "extra": 0.8, "col": SUN, "power": [0.9, 0.0, 0.2, 0.3, 0.5]},
		]},
		# The true sun: a real corona, and light on the wind.
		{"fx": [
			{"kind": "orb", "on": "torso", "at": Vector3(0, 0.38, 0.17), "size": Vector3(0.15, 0, 0), "extra": 1.4, "col": SUN, "power": [1.0, 0.0, 0.3, 0.4, 0.7]},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.38, 0.1), "n": 12, "ring": 0.2, "size": Vector3(0.032, 0.6, 0.4), "up": 0.2, "col": SUN, "power": [0.8, 0.1, 0.3, 0.5, 0.8], "set": {"life": 1.6}},
		]},
	]
