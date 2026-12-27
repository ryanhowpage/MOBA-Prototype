extends SkinKit
## Plague Doctor (Deep Space).

const MIASMA := ["2F4A12", "9BC63C", "E9F7A060"]
const LAMP := ["5E9E1E", "B6F05A", "F8FFE0"]
const EMBER := ["C2560C", "FFA02E", "FFF0C8"]


func _init() -> void:
	glow = "8CFF5A"
	tones = ["B8D84A", "8A6AD8"]
	moments = ["fountain", "sink", "dissolve"]
	stuff = ["air", "drop"]
	body_fx = {
		"hide": ["_haze[0]", "_haze[1]", "_haze[2]", "_haze[3]", "_haze[4]", "_haze[5]", "_haze[6]", "_haze[7]", "_haze[8]", "_haze[9]", "_bolt"],
		"fx": [
			# Miasma: it creeps out from under the closed coat and hangs behind him.
			{"kind": "gas", "each": ["_haze[0]", "_haze[4]", "_haze[8]"], "n": 4, "size": Vector3(0.2, 0.3, 0.44), "up": 0.4,
				"trail": 0.3, "col": MIASMA, "set": {"life": 1.7, "dense": 0.3, "glow": 0.35}},
			{"kind": "gas", "on": "_coat", "scaled": true, "at": Vector3(0, -1.25, -0.06), "dir": Vector3.DOWN, "n": 9, "ring": 0.26, "size": Vector3(0.24, 0.35, 0.6),
				"trail": 0.4, "col": MIASMA, "set": {"life": 1.6, "dense": 0.42, "glow": 0.35}},
			{"kind": "orb", "on": "_bolt", "scaled": true, "size": Vector3(0.18, 0, 0), "extra": 1.1, "col": LAMP},
			# Condensed Form: the bottles boil over and the tanks vent.
			{"kind": "gas", "on": "_c_roots[1]", "scaled": true, "at": Vector3(0, 0.62, -0.2), "n": 5, "ring": 0.08, "size": Vector3(0.07, 0.7, 0.32), "up": 1.0,
				"trail": 0.4, "col": ["3A2A1E", "8A6A4A", "FFC47A40"], "set": {"life": 1.1, "dense": 0.4, "glow": 0.3}},
			{"kind": "mote", "on": "_c_roots[1]", "scaled": true, "at": Vector3(0.02, 0.17, 0.13), "n": 9, "size": Vector3(0.032, 0.42, 0.18), "up": -0.5, "col": EMBER, "set": {"life": 0.8}},
			{"kind": "blade", "each": ["_blade_l", "_blade_r"], "scaled": true, "at": Vector3(0.034, 0.02, -0.02), "dir": Vector3.DOWN, "size": Vector3(0.12, 0.72, 1), "col": EMBER,
				"power": [0.3, 0.0, 0.5, 0.6, 0.6]},
		],
	}
