extends SkinKit
## Storm Caller (Flagship): Ion as a kite flyer, a storm coat and a cloud giant.
## Ability effects: visuals/fx_kits/skins/ion_storm_caller.gd.

const BOLT := ["6E4BD0", "C3A8FF", "FFFFFF"]
const RAIN := ["8F86C8", "D2CCF6", "FFFFFF"]


func _init() -> void:
	glow = "D2BEFF"
	forms = 3
	colors = {
		"passive": ["CDBBFF", "FFFFFF", "charged_ring", "kit", ""],
		"Q": ["C0A6FF", "FFFFFF", "key_strike", "kit", "key_bolt"],
		"W": ["A99BEE", "EDE6FF", "rain_floor", "kit", ""],
		"E": ["D3C2FF", "FFFFFF", "forked_fan", "kit", ""],
		"R": ["B49CFF", "FFFFFF", "storm_front", "kit", "thunder_wall"],
	}
	moments = ["pulse", "blink", "dissolve"]
	stuff = ["spark", "water"]
	kill = "storm_caller"
	body_fx_forms = [
		{"hide": ["_arc"], "fx": _hands(0.35) + [
			{"kind": "arc", "on": "_key", "at": Vector3(0, -0.02, 0.02), "to": "hand_r", "to_at": Vector3(0, -0.06, 0), "size": Vector3(0.10, 0, 0), "col": BOLT,
				"power": [0.0, 0.0, 0.5, 0.6, 0.9]},
		]},
		{"hide": ["_arc"], "fx": _hands(0.8) + [
			_rain("_storm[1]"), _rain("_storm[4]"),
			{"kind": "arc", "on": "_storm[0]", "to": "_storm[2]", "size": Vector3(0.18, 0, 0), "col": BOLT, "power": [0.5, 0.2, 0.4, 0.5, 1.0]},
			{"kind": "arc", "on": "_storm[3]", "to": "_storm[5]", "size": Vector3(0.18, 0, 0), "col": BOLT, "power": [0.4, 0.2, 0.4, 0.5, 1.0]},
		]},
		{"hide": ["_arc"], "fx": _hands(0.9) + [
			{"kind": "arc", "on": "_giant_l", "at": Vector3(0, 0.05, 0), "to": "_rods", "to_at": Vector3(0.12, 0.25, 0), "size": Vector3(0.2, 0, 0), "col": BOLT, "power": [0.55, 0.3, 0.5, 0.7, 1.0]},
			{"kind": "arc", "on": "_giant_r", "at": Vector3(0, 0.05, 0), "to": "_rods", "to_at": Vector3(-0.12, 0.25, 0), "size": Vector3(0.2, 0, 0), "col": BOLT, "power": [0.55, 0.3, 0.5, 0.7, 1.0]},
			{"kind": "mote", "each": ["_giant_l", "_giant_r"], "at": Vector3(0, 0.1, 0), "n": 6, "ring": 0.1, "size": Vector3(0.03, 0.4, 0.3), "up": 0.6, "col": BOLT,
				"power": [0.6, 0.3, 0.4, 0.6, 1.0], "set": {"life": 0.8}},
		]},
	]


## The charge between their hands.
func _hands(power: float) -> Array:
	return [
		{"kind": "arc", "on": "hand_l", "at": Vector3(0, -0.06, 0), "to": "hand_r", "to_at": Vector3(0, -0.06, 0), "size": Vector3(0.36, 0, 0), "col": BOLT,
			"power": [power, 0.0, power * 0.7, 0.7, 0.9]},
		{"kind": "mote", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.06, 0), "n": 4, "size": Vector3(0.032, 0.22, 0.25), "up": 1.2, "col": BOLT,
			"power": [power * 0.5, 0.0, 0.4, 0.6, 1.0], "set": {"life": 0.45, "streak": 0.6}},
	]


## Rain falling out of the coat.
func _rain(on: String) -> Dictionary:
	return {"kind": "mote", "on": on, "at": Vector3(0, -0.06, 0), "dir": Vector3.DOWN, "n": 7, "ring": 0.12, "size": Vector3(0.022, 0.5, 0.05), "up": -1.0, "col": RAIN,
		"power": [0.9, 0.7, 0.6, 0.6, 1.0], "set": {"life": 0.45, "streak": 0.9}}
