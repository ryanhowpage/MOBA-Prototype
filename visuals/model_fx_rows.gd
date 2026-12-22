class_name ModelFxRows
extends RefCounted
## What each Voyager's body gives off, drawn by ModelFx. One entry per
## Voyager id:
##   "hide": parts (model variables, "_flames[0]" for one of a list) that were
##           solid stand-ins and stop drawing.
##   "fx":   a list of emitters, each with
##     "kind"  flame, jet, blade, arc, orb, gas or mote
##     "on"    the part it follows ("each": several parts, one emitter on each)
##     "at"    where on that part, in its own space; "dir" which way it burns
##     "to", "to_at"  for an arc, where its other end is
##     "size"  flame, jet, blade: x width, y length. orb: x the ball's width.
##             arc: x how wide it jumps. gas: y how far it blows, x and z its
##             first and last size. mote: y how far, x its size, z its scatter.
##     "col"   three colors, from the cool edge to the hot heart
##     "n"     how many tongues, puffs or motes; "ring" how wide they start
##     "up"    0 burns along "dir", 1 always straight up (a mote: its weight)
##     "extra" an orb: how far its corona licks
##     "power" [standing, + walking, + wind-up, + release, + casting], with
##             "keys" for single abilities; "of" also scales it by a part the
##             script shows, hides and stretches ("*" is this emitter's part)
##     "always" keep burning while the part it follows is hidden
##     "grow"  how much bigger it gets per unit of power over 1
##     "set"   shader settings ("life", "glow", "dense", "streak")

const FIRE := ["D9500C", "FF9A1F", "FFE97A"]
const SUN := ["E8780A", "FFC03A", "FFF6CC"]
const SPARKS := ["FF7A1A", "FFB03A", "FFF0B0"]
const STEAM := ["8FA6B8", "E6F2FA", "FFFFFF00"]
const VOID_GAS := ["3A1C7A", "8E5CE6", "D9B8FF50"]
const SMOKE := ["17151A", "4A444A", "FF9A3A60"]

const ROWS := {
	"flashpoint": {
		"hide": ["_ball", "_flames[0]", "_flames[1]"],
		"fx": [
			{"kind": "orb", "on": "_ball", "scaled": true, "size": Vector3(0.25, 0, 0), "extra": 0.9, "col": ["F0700C", "FFB02E", "FFF7D6"],
				"power": [1.0, 0.0, 0.4, 0.4, 0.2]},
			{"kind": "mote", "on": "_plasma", "n": 7, "size": Vector3(0.05, 0.5, 0.16), "up": -0.4, "col": SPARKS,
				"power": [0.6, 0.0, 0.5, 0.5, 0.8], "set": {"life": 0.9}},
			# Pilot lights in the stacks; the abilities open them up.
			{"kind": "flame", "each": ["_flames[0]", "_flames[1]"], "always": true, "at": Vector3(0, -0.06, 0), "n": 3, "ring": 0.04, "size": Vector3(0.26, 0.42, 1),
				"up": 0.55, "grow": 0.35, "col": FIRE, "power": [0.7, 0.15, 0.4, 0.2, 0.6], "keys": {"Q": 2.4, "R": 2.8}},
			{"kind": "gas", "each": ["_flames[0]", "_flames[1]"], "always": true, "at": Vector3(0, 0.12, 0), "n": 4, "size": Vector3(0.12, 0.8, 0.42),
				"up": 0.6, "col": SMOKE, "power": [0.7, 0.1, 0.0, 0.0, 0.5], "set": {"life": 1.7, "dense": 0.4}},
		],
	},
	"beepis": {
		"hide": ["_flame_l", "_flame_r"],
		"fx": [
			{"kind": "jet", "each": ["_flame_l", "_flame_r"], "at": Vector3(0, 0.19, 0), "dir": Vector3.DOWN, "size": Vector3(0.36, 0.62, 1), "grow": 0.35,
				"of": "*", "col": ["0C8FB0", "3FE0E8", "F0FFFF"]},
			{"kind": "gas", "each": ["_flame_l", "_flame_r"], "at": Vector3(0, -0.05, 0), "dir": Vector3.DOWN, "n": 4, "size": Vector3(0.1, 0.6, 0.34), "of": "*",
				"col": ["2B6F86", "A9E8F0", "E0FFFF80"], "power": [0.7], "set": {"life": 0.8, "dense": 0.28, "glow": 0.3}},
		],
	},
	"geyser": {
		"hide": ["_puffs[0]", "_puffs[1]", "_puffs[2]", "_puffs[3]", "_puffs[4]", "_puffs[5]", "_puffs[6]", "_puffs[7]", "_puffs[8]"],
		"fx": [
			{"kind": "gas", "each": ["_vents[0]", "_vents[1]", "_vents[2]"], "at": Vector3(0, 0.14, 0), "n": 9, "size": Vector3(0.18, 0.95, 0.6),
				"up": 0.7, "col": STEAM, "power": [0.8, 0.0, 0.2, 0.2, 0.7], "keys": {"R": 1.3, "W": 1.0}, "set": {"life": 2.0, "dense": 0.6}},
			{"kind": "mote", "each": ["_vents[0]", "_vents[1]", "_vents[2]"], "at": Vector3(0, 0.12, 0), "n": 4, "size": Vector3(0.035, 0.6, 0.2),
				"up": 0.7, "col": ["4FB8E8", "BFF0FF", "FFFFFF"], "power": [0.5, 0.0, 0.0, 0.3, 1.0], "set": {"life": 1.1}},
		],
	},
	"corona": {
		"hide": ["_sun"],
		"fx": [
			{"kind": "orb", "on": "_sun", "scaled": true, "size": Vector3(0.15, 0, 0), "extra": 1.3, "col": SUN, "power": [1.0, 0.0, 0.3, 0.4, 0.5]},
			{"kind": "mote", "on": "_lantern", "n": 7, "size": Vector3(0.045, 0.45, 0.14), "up": -0.5, "col": SUN,
				"power": [0.6, 0.0, 0.4, 0.4, 0.8], "set": {"life": 1.1}},
		],
	},
	"ion": {
		"hide": ["_arc"],
		"fx": [
			{"kind": "arc", "on": "hand_l", "at": Vector3(0, -0.06, 0), "to": "hand_r", "to_at": Vector3(0, -0.06, 0), "size": Vector3(0.42, 0, 0),
				"col": ["5A2BD0", "A97BFF", "F6EEFF"], "power": [0.8, 0.0, 0.5, 0.6, 0.7]},
			{"kind": "mote", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.06, 0), "n": 4, "size": Vector3(0.035, 0.22, 0.25), "up": 1.2,
				"col": ["7A4BF0", "B996FF", "FFFFFF"], "power": [0.4, 0.0, 0.4, 0.6, 1.0], "set": {"life": 0.45, "streak": 0.6}},
		],
	},
	"equinox": {
		"fx": [
			{"kind": "blade", "on": "_blade_r", "dir": Vector3(0, 0, 1), "at": Vector3(0, 0, 0.12), "size": Vector3(0.34, 1.0, 1),
				"col": ["7F6BE8", "C9B8FF", "FFFFFF"], "power": [0.8, 0.0, 0.3, 0.5, 0.5]},
		],
	},
	"zerus": {
		"hide": ["_haze[0]", "_haze[1]", "_haze[2]", "_haze[3]", "_haze[4]", "_haze[5]", "_haze[6]", "_haze[7]", "_haze[8]", "_haze[9]", "_bolt"],
		"fx": [
			# The gas he is made of: it circles him, and pours off the coat.
			{"kind": "gas", "each": ["_haze[0]", "_haze[2]", "_haze[4]", "_haze[6]", "_haze[8]"], "n": 4, "size": Vector3(0.3, 0.4, 0.6), "up": 0.6,
				"trail": 0.25, "col": VOID_GAS, "set": {"life": 1.5, "dense": 0.5, "glow": 0.6}},
			{"kind": "gas", "on": "_coat", "at": Vector3(0, -0.35, -0.06), "dir": Vector3.DOWN, "n": 9, "ring": 0.2, "size": Vector3(0.3, 1.0, 0.66),
				"trail": 0.3, "col": VOID_GAS, "set": {"life": 1.5, "dense": 0.5, "glow": 0.6}},
			{"kind": "orb", "on": "_bolt", "scaled": true, "size": Vector3(0.18, 0, 0), "extra": 1.1, "col": ["6A2BD6", "B06CFF", "FBEFFF"]},
		],
	},
}
