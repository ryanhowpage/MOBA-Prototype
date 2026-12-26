extends SkinKit
## Sun Eater (Flagship): Corona as a sun, a red giant and a black hole.
## Ability effects: visuals/fx_kits/skins/corona_sun_king.gd.

## The star in the lantern is always the one she becomes next: a red giant, a
## black hole (drawn by her model), a white dwarf.
const NEXT := [["C8480A", "FF8A2A", "FFE2A8"], [], ["FFC890", "FFF0D8", "FFFFFF"]]
const HEM := ["D65A0C", "FFA22E", "FFF0B8"]
const GIANT := ["C8480A", "FF8C22", "FFE28A"]
const EMBER := ["FF8A1A", "FFB84A", "FFF0C0"]


func _init() -> void:
	glow = "FFC24A"
	forms = 3
	colors = {
		"passive": ["FFB02E", "FFF0C0"],
		"Q": ["FFA81E", "FFD36A"],
		"W": ["FF9A24", "FFE6A0"],
		"E": ["FFCF5A", "FFFFFF"],
		"R": ["FFB43A", "FFF6DC"],
	}
	moments = ["halo", "implode", "detonate"]
	stuff = ["fire", "star"]
	kill = "sun_eater"
	body_fx_forms = [
		{"hide": ["_sun"], "fx": _lantern(0) + _hem(0.55, 0.26) + _dwarf()},
		{"hide": ["_sun"], "fx": _lantern(1) + _hem(0.9, 0.36) + _dwarf() + [
			{"kind": "flame", "on": "torso", "at": Vector3(0.275, 0.77, 0), "n": 5, "ring": 0.055, "size": Vector3(0.26, 0.46, 1), "up": 0.75, "grow": 0.3,
				"col": GIANT, "power": [0.85, 0.15, 0.3, 0.3, 0.7], "keys": {"R": 1.6}},
			{"kind": "flame", "on": "torso", "at": Vector3(-0.275, 0.77, 0), "n": 5, "ring": 0.055, "size": Vector3(0.26, 0.46, 1), "up": 0.75, "grow": 0.3,
				"col": GIANT, "power": [0.85, 0.15, 0.3, 0.3, 0.7], "keys": {"R": 1.6}},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.85, -0.05), "n": 10, "size": Vector3(0.045, 0.8, 0.45), "up": -0.5, "col": EMBER,
				"power": [0.7, 0.2, 0.2, 0.3, 0.9], "set": {"life": 1.4}},
		]},
		{"hide": ["_sun"], "fx": _lantern(2) + _hem(0.7, 0.30) + _dwarf()},
	]


func _lantern(f: int) -> Array:
	var star := [] if f == 1 else [{"kind": "orb", "on": "_sun", "scaled": true, "size": Vector3(0.15, 0, 0), "extra": [1.3, 0.0, 0.8][f], "col": NEXT[f],
		"power": [1.0, 0.0, 0.3, 0.4, 0.5]}]
	return star + [
		{"kind": "mote", "on": "_lantern", "n": 7, "size": Vector3(0.045, 0.45, 0.14), "up": -0.5, "col": EMBER, "power": [0.6, 0.0, 0.4, 0.4, 0.8], "set": {"life": 1.1}},
	]


## Fire along the burnt hem of the cape.
func _hem(power: float, tall: float) -> Array:
	var out := []
	for i in 7:
		var u := (i - 3) / 3.3
		out.append({"kind": "flame", "on": "_cape_low", "at": Vector3(u * 0.45, -0.66 + 0.03 * (i % 2), -0.235 + 0.12 * u * u), "n": 3, "ring": 0.07,
			"size": Vector3(0.15, tall * (0.85 + 0.3 * (i % 2)), 1), "up": 0.7, "col": HEM, "power": [power, 0.3, 0.1, 0.2, 0.4]})
	return out


## What is left of her when she dies.
func _dwarf() -> Array:
	return [{"kind": "orb", "on": "_dwarf", "scaled": true, "size": Vector3(0.10, 0, 0), "extra": 0.9, "col": ["FFD9A0", "FFF6E0", "FFFFFF"], "dies": 40.0, "power": [1.3]}]
