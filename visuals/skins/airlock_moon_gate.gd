extends SkinKit
## Moon Gate (Deep Space): a round garden gate at night, with a moon that rises
## and shuts in it. Ability effects: visuals/fx_kits/skins/airlock_moon_gate.gd.


func _init() -> void:
	glow = "FFF0D0"
	colors = {
		"passive": ["F2E3C2", "FFF8E6"],
		"Q": ["E9DCC0", "FFF8E6"],
		"W": ["F6E7C4", "FFFBEF"],
		"E": ["DCCFB8", "FFF4DC"],
		"R": ["F2E3C2", "FFF8E6"],
	}
	moments = ["halo", "fold", "scatter"]
	stuff = ["light", "petal"]
	body_fx = {"fx": [
		# A plum blossom lets go now and then.
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, 0), "n": 5, "ring": 0.42, "size": Vector3(0.035, 0.5, 0.12), "up": -0.35, "col": ["8E5A78", "F4C6DC", "FFF2F8"],
			"power": [0.5, 0.2, 0.3, 0.5, 0.6], "set": {"life": 2.0}},
	]}
