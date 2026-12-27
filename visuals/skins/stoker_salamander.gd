extends SkinKit
## Salamander (Deep Space): the furnace is a nest of black stones. Ability
## effects: visuals/fx_kits/skins/stoker_salamander.gd.

const FIRE := ["E07A10", "FFC22E", "FFF3B0"]


func _init() -> void:
	glow = "FFC23A"
	colors = {
		"Q": ["FFC22E", "FFF3B0"],
		"W": ["FFB31F", "FFE88A"],
		"E": ["FFD24A", "FFF6CC"],
		"R": ["FFAE1A", "FFE88A"],
		"passive": ["FFC22E", "FFF0A8"],
	}
	moments = ["orbit", "sink", "burnout"]
	stuff = ["fire", "stone"]
	# Low flames lick up out of the nest, and sparks off the eggs on the blade.
	body_fx = {"fx": [
		{"kind": "flame", "on": "_fire", "at": Vector3(0, 0.02, -0.03), "dir": Vector3(0, 1, -0.35), "n": 5, "ring": 0.13, "size": Vector3(0.17, 0.36, 1), "up": 0.7, "grow": 0.4,
			"col": FIRE, "power": [0.7, 0.15, 0.3, 0.4, 0.3], "keys": {"Q": 1.2, "E": 1.0, "R": 2.6}},
		{"kind": "gas", "on": "_fire", "at": Vector3(0, 0.2, -0.05), "n": 9, "size": Vector3(0.14, 1.2, 0.7), "up": 0.6, "col": ["C8C0A8", "FFFFFF", "FFFFFF60"],
			"power": [0.0], "keys": {"E": 1.5}, "set": {"life": 0.9, "dense": 0.6}},
		{"kind": "mote", "on": "_load", "at": Vector3(0, 0, 0.05), "n": 6, "size": Vector3(0.028, 0.45, 0.16), "up": -0.5, "col": FIRE,
			"power": [0.4, 0.1, 0.5, 0.8, 0.6], "keys": {"W": 1.6}, "set": {"life": 0.9}},
	]}
