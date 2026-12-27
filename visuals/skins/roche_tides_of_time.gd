extends SkinKit
## Tides Of Time (Flagship): Roche with the moon on a string, with the water it
## pulls, then dressed in the ocean. Ability effects: visuals/fx_kits/skins/roche_tides_of_time.gd.

const SPRAY := ["3E8FD0", "A8E4F2", "FFFFFF"]


func _init() -> void:
	glow = "CFEFFF"
	forms = 3
	tones = ["4C9CE0", "C8DCFF"]
	colors = {
		"passive": ["5AA8E0", "E8ECF6"],
		"Q": ["3C98D8", "D8F4FF"],
		"W": ["7FB4E8", "F2F0E4"],
		"E": ["2F86CC", "BDEBFA"],
		"R": ["5C8CE0", "F4F2E8"],
	}
	moments = ["orbit", "sink", "eclipse"]
	stuff = ["water", "slab"]
	kill = "tides_of_time"
	body_fx_forms = [
		{},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, 0), "n": 8, "ring": 0.42, "size": Vector3(0.034, 0.5, 0.15), "up": -0.5, "col": SPRAY, "power": [0.7, 0.3, 0.3, 0.6, 0.8], "set": {"life": 1.0}},
		]},
		{"fx": [
			{"kind": "mote", "on": "hips", "at": Vector3(0, -0.5, 0), "n": 14, "ring": 0.42, "size": Vector3(0.038, 0.6, 0.2), "up": 0.4, "col": SPRAY, "power": [0.8, 0.4, 0.3, 0.6, 0.9], "set": {"life": 1.2}},
			{"kind": "mote", "on": "_halo", "n": 8, "ring": 0.36, "size": Vector3(0.034, 0.5, 0.05), "up": -0.4, "col": SPRAY, "power": [0.8, 0.2, 0.3, 0.5, 0.8], "set": {"life": 1.2}},
		]},
	]
