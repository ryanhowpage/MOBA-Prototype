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
##     "most"  the strongest it gets, whatever adds up
##     "always" keep burning while the part it follows is hidden
##     "paint" the model's material it takes its color from, instead of "col"
##     "grow"  how much bigger it gets per unit of power over 1
##     "set"   shader settings ("life", "glow", "dense", "streak"; a flame's
##             "fan", a crown of tongues over that much of a turn, and "fan_from")

const FIRE := ["D9500C", "FF9A1F", "FFE97A"]
const SUN := ["E8780A", "FFC03A", "FFF6CC"]
const SPARKS := ["FF7A1A", "FFB03A", "FFF0B0"]
const STEAM := ["8FA6B8", "E6F2FA", "FFFFFF00"]
const VOID_GAS := ["3A1C7A", "8E5CE6", "D9B8FF50"]
const SMOKE := ["17151A", "4A444A", "FF9A3A60"]
const EXHAUST := ["24262B", "7C8088", "B8BCC400"]
const FROST := ["7FB4D8", "DDF2FF", "FFFFFF00"]
const GOLD_JET := ["E8890C", "FFC24A", "FFF6D8"]
const VIOLET_JET := ["5A48D8", "A99BFF", "F6F2FF"]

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
			{"kind": "gas", "on": "_coat", "scaled": true, "at": Vector3(0, -0.35, -0.06), "dir": Vector3.DOWN, "n": 9, "ring": 0.2, "size": Vector3(0.3, 1.0, 0.66),
				"trail": 0.3, "col": VOID_GAS, "set": {"life": 1.5, "dense": 0.5, "glow": 0.6}},
			{"kind": "orb", "on": "_bolt", "scaled": true, "size": Vector3(0.18, 0, 0), "extra": 1.1, "col": ["6A2BD6", "B06CFF", "FBEFFF"]},
			# Condensed Form: the blades along his forearms.
			{"kind": "blade", "each": ["_blade_l", "_blade_r"], "scaled": true, "at": Vector3(0.03, 0.12, 0), "dir": Vector3.DOWN, "size": Vector3(0.17, 0.8, 1), "col": ["6A2BD6", "B06CFF", "FBEFFF"],
				"power": [0.7, 0.0, 0.4, 0.5, 0.5]},
		],
	},

	# --- The twelve of December 23 --------------------------------------------
	"stoker": {
		"fx": [
			# A furnace that never goes out: fire at both chimney mouths.
			{"kind": "flame", "each": ["_stack_l", "_stack_r"], "at": Vector3(0, -0.07, 0), "n": 3, "ring": 0.03, "size": Vector3(0.20, 0.40, 1), "up": 0.7,
				"grow": 0.4, "paint": "_flame_mat", "power": [0.8, 0.15, 0.2, 0.3, 0.3], "keys": {"Q": 1.3, "E": 0.5, "R": 2.4}},
			{"kind": "gas", "each": ["_stack_l", "_stack_r"], "at": Vector3(0, 0.15, 0), "n": 4, "size": Vector3(0.10, 0.75, 0.36), "up": 0.7, "col": SMOKE,
				"power": [0.6, 0.2, 0.0, 0.1, 0.4], "set": {"life": 1.7, "dense": 0.4}},
			# Full Steam: white jets from the same two mouths.
			{"kind": "gas", "each": ["_stack_l", "_stack_r"], "at": Vector3(0, 0.0, 0), "n": 9, "size": Vector3(0.12, 1.4, 0.7), "up": 0.4, "col": STEAM,
				"power": [0.0], "keys": {"E": 1.6}, "set": {"life": 0.9, "dense": 0.7}},
			# Sparks off the coal on the blade, and out of the open door.
			{"kind": "mote", "on": "_load", "at": Vector3(0, 0, 0.05), "n": 7, "size": Vector3(0.030, 0.45, 0.16), "up": -0.5, "paint": "_flame_mat",
				"power": [0.5, 0.1, 0.5, 0.8, 0.6], "keys": {"W": 1.6}, "set": {"life": 0.9}},
			{"kind": "flame", "on": "_fire", "at": Vector3(0, -0.08, 0), "dir": Vector3(0, 0.5, -1), "n": 5, "ring": 0.11, "size": Vector3(0.24, 0.5, 1), "up": 0.7,
				"grow": 0.3, "paint": "_flame_mat", "power": [0.0], "keys": {"R": 2.0}},
		],
	},

	# --- The post-Cup five ---------------------------------------------------
	"launchpad": {
		"hide": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]", "_jet"],
		"fx": [
			{"kind": "jet", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, 0.15, 0), "dir": Vector3.DOWN,
				"size": Vector3(0.42, 0.8, 1), "grow": 0.35, "of": "*", "col": GOLD_JET},
			{"kind": "gas", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, -0.2, 0), "dir": Vector3.DOWN, "n": 4,
				"size": Vector3(0.2, 0.9, 0.7), "of": "*", "col": EXHAUST, "power": [0.8], "set": {"life": 1.1, "dense": 0.4}},
			{"kind": "jet", "on": "_jet", "at": Vector3(0, 0.5, 0), "dir": Vector3.DOWN, "size": Vector3(1.0, 1.5, 1), "grow": 0.3, "of": "*", "col": FIRE},
			# Boil-off from the two propellant tanks.
			{"kind": "gas", "on": "_deck", "at": Vector3(0.56, 0.62, -0.47), "n": 4, "size": Vector3(0.06, 0.42, 0.26), "up": 0.9, "col": STEAM,
				"power": [0.6, 0.3, 0.3, 0.3, 0.6], "set": {"life": 1.8, "dense": 0.4}},
			# Flame Trench: fire out of the open grate.
			{"kind": "flame", "on": "_deck", "at": Vector3(0, -0.08, 0.72), "dir": Vector3(0, 0.1, 1), "n": 9, "ring": 0.34, "size": Vector3(0.3, 0.55, 1), "up": 0.5,
				"grow": 0.3, "col": FIRE, "power": [0.0], "keys": {"Q": 2.0}},
		],
	},
	"airlock": {
		"fx": [
			# Overpressure and Outer Door blow cold air out round the door.
			{"kind": "gas", "on": "_ring", "at": Vector3(0, 0, -0.08), "dir": Vector3(0, 0, -1), "n": 7, "ring": 0.28, "size": Vector3(0.14, 0.5, 0.42), "col": FROST,
				"power": [0.0], "keys": {"W": 1.8, "R": 1.2}, "set": {"life": 1.4, "dense": 0.35}},
		],
	},
	"matriarch": {
		"fx": [
			# The torn edges of her night-sky ears shed stars and thin dust.
			{"kind": "mote", "each": ["_ear_tip_l", "_ear_tip_r"], "at": Vector3(0, -0.1, -0.1), "dir": Vector3(0, 0.2, -1), "n": 6, "size": Vector3(0.04, 0.6, 0.6), "up": -0.25,
				"col": ["8F6BE0", "E9A0FF", "FFF2FF"], "power": [0.7, 0.4, 0.3, 0.3, 0.6], "set": {"life": 1.8}},
			{"kind": "gas", "each": ["_ear_tip_l", "_ear_tip_r"], "at": Vector3(0, -0.15, -0.1), "dir": Vector3(0, 0.1, -1), "n": 4, "ring": 0.25, "size": Vector3(0.14, 0.5, 0.42), "up": 0.2,
				"col": VOID_GAS, "power": [0.5, 0.4, 0.2, 0.2, 0.4], "set": {"life": 1.8, "dense": 0.3}},
		],
	},
	"gemini": {
		"fx": [
			# The pack's two bells puff on Rendezvous.
			{"kind": "jet", "on": "torso", "at": Vector3(0.142, 0.19, -0.3), "dir": Vector3.DOWN, "size": Vector3(0.26, 0.5, 1), "grow": 0.3,
				"col": ["3A6FD8", "9CC4FF", "FFFFFF"], "power": [0.0], "keys": {"W": 1.3}},
			{"kind": "jet", "on": "torso", "at": Vector3(-0.142, 0.19, -0.3), "dir": Vector3.DOWN, "size": Vector3(0.26, 0.5, 1), "grow": 0.3,
				"col": GOLD_JET, "power": [0.0], "keys": {"W": 1.3}},
		],
	},
	"flyby": {
		"fx": [
			# A small burn behind each thruster on the two rings.
			{"kind": "jet", "on": "_rings[0]", "at": Vector3(0.238, 0, 0.07), "dir": Vector3(0, 0, 1), "size": Vector3(0.1, 0.24, 1), "grow": 0.35, "col": VIOLET_JET,
				"power": [0.5, 0.5, 0.3, 0.4, 0.9]},
			{"kind": "jet", "on": "_rings[0]", "at": Vector3(-0.238, 0, -0.07), "dir": Vector3(0, 0, -1), "size": Vector3(0.1, 0.24, 1), "grow": 0.35, "col": VIOLET_JET,
				"power": [0.5, 0.5, 0.3, 0.4, 0.9]},
			{"kind": "jet", "on": "_rings[1]", "at": Vector3(0.238, 0, -0.07), "dir": Vector3(0, 0, -1), "size": Vector3(0.1, 0.24, 1), "grow": 0.35, "col": VIOLET_JET,
				"power": [0.5, 0.5, 0.3, 0.4, 0.9]},
			{"kind": "jet", "on": "_rings[1]", "at": Vector3(-0.238, 0, 0.07), "dir": Vector3(0, 0, 1), "size": Vector3(0.1, 0.24, 1), "grow": 0.35, "col": VIOLET_JET,
				"power": [0.5, 0.5, 0.3, 0.4, 0.9]},
		],
	},
	"wingman": {
		"fx": [
			# The fighter's two engines burn all the time, hard on Form Up and Scramble.
			{"kind": "jet", "each": ["_engine_l", "_engine_r"], "at": Vector3(0, 0, -0.27), "dir": Vector3(0, 0, -1), "size": Vector3(0.15, 0.42, 1), "grow": 0.4, "col": FIRE,
				"power": [0.55, 0.45, 0.1, 0.1, 0.5], "keys": {"W": 1.0, "E": 1.6, "R": 2.2}},
		],
	},

	# --- Suns and fire -------------------------------------------------------
	"magnetar": {
		"hide": ["_core"],
		"fx": [
			{"kind": "orb", "on": "_core", "scaled": true, "size": Vector3(0.27, 0, 0), "extra": 1.3, "col": SUN, "power": [1.0, 0.0, 0.3, 0.3, 0.5]},
			{"kind": "mote", "on": "head", "n": 8, "size": Vector3(0.04, 0.4, 0.34), "up": -0.3, "col": SUN,
				"power": [0.5, 0.0, 0.4, 0.4, 0.8], "set": {"life": 1.0}},
		],
	},
	"solstice": {
		"hide": ["_sun"],
		"fx": [
			{"kind": "orb", "on": "_sun", "scaled": true, "size": Vector3(0.26, 0, 0), "extra": 0.9, "col": SUN, "power": [1.0, 0.0, 0.3, 0.3, 0.5]},
			{"kind": "flame", "on": "_sun", "scaled": true, "n": 11, "ring": 0.1, "size": Vector3(0.13, 0.24, 1), "up": 0.12, "col": SUN,
				"power": [0.9, 0.0, 0.3, 0.3, 0.5], "set": {"fan": 1.0}},
		],
	},
	"perihelion": {
		"hide": ["_halo"],
		"fx": [
			{"kind": "flame", "on": "_halo", "scaled": true, "n": 13, "ring": 0.19, "size": Vector3(0.17, 0.36, 1), "up": 0.25, "col": FIRE,
				"power": [0.85, 0.1, 0.3, 0.3, 0.4], "set": {"fan": 0.72, "fan_from": -0.33}},
			# The heat his back plates shed.
			{"kind": "gas", "each": ["_plates[0]", "_plates[2]"], "at": Vector3(0, 0.05, -0.05), "dir": Vector3(0, 0.7, -0.5), "n": 4, "size": Vector3(0.12, 0.6, 0.32),
				"up": 0.7, "col": ["8A2E08", "FF8A2A", "FFD77A90"], "power": [0.5, 0.2, 0.0, 0.2, 0.8], "set": {"life": 1.0, "dense": 0.3, "glow": 0.8}},
			{"kind": "mote", "on": "_plates[1]", "at": Vector3(0, 0.0, -0.06), "dir": Vector3(0, 0.6, -0.6), "n": 6, "size": Vector3(0.035, 0.6, 0.35), "up": -0.5,
				"col": SPARKS, "power": [0.5, 0.2, 0.2, 0.3, 1.0], "set": {"life": 1.1}},
		],
	},
	"umbra": {
		"fx": [
			# The eclipse burns round the rim of the helmet.
			{"kind": "flame", "on": "_corona", "dir": Vector3(0, 0, -1), "scaled": true, "n": 15, "ring": 0.245, "size": Vector3(0.12, 0.17, 1), "up": 0.12, "col": SUN,
				"power": [0.8, 0.0, 0.3, 0.3, 0.6], "set": {"fan": 0.94, "fan_from": -0.47}},
		],
	},
	"cinder": {
		"hide": ["_fin[0]", "_fin[1]", "_fin[2]", "_fin[3]", "_fin[4]"],
		"fx": [
			{"kind": "flame", "each": ["_fin[0]", "_fin[1]", "_fin[2]", "_fin[3]", "_fin[4]"], "dir": Vector3(0, 0.75, -0.66), "n": 2, "ring": 0.02,
				"size": Vector3(0.17, 0.4, 1), "up": 0.1, "trail": 0.09, "col": ["C8380A", "FF7A1F", "FFE08A"], "power": [0.85, 0.25, 0.2, 0.3, 0.5]},
			{"kind": "mote", "on": "_fin[2]", "dir": Vector3(0, 0.7, -0.7), "n": 7, "size": Vector3(0.035, 0.7, 0.25), "up": -0.3, "col": SPARKS,
				"power": [0.5, 0.4, 0.2, 0.3, 0.8], "set": {"life": 0.9}},
			{"kind": "blade", "each": ["_blades[0]", "_blades[1]"], "at": Vector3(0, 0.1, 0.035), "dir": Vector3.DOWN, "size": Vector3(0.15, 0.58, 1), "col": FIRE,
				"power": [0.55, 0.0, 0.5, 0.6, 0.5]},
		],
	},
	"crucible": {
		"fx": [
			# Molten metal in the ladles and behind the grill.
			{"kind": "flame", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.12, 0.04), "n": 3, "ring": 0.07, "size": Vector3(0.2, 0.34, 1), "up": 1.0, "col": FIRE,
				"power": [0.7, 0.0, 0.5, 0.4, 0.5]},
			{"kind": "mote", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.12, 0.04), "n": 4, "ring": 0.06, "size": Vector3(0.035, 0.5, 0.2), "up": -0.5, "col": SPARKS,
				"power": [0.4, 0.1, 0.5, 0.8, 1.0], "set": {"life": 0.9}},
			{"kind": "gas", "on": "torso", "at": Vector3(0, 0.55, 0.27), "dir": Vector3(0, 0.6, 0.35), "n": 5, "ring": 0.1, "size": Vector3(0.16, 0.55, 0.3), "up": 0.9,
				"col": ["7A2606", "FF8A2A", "FFE08AB0"], "power": [0.6, 0.0, 0.1, 0.2, 0.9], "set": {"life": 1.0, "dense": 0.3, "glow": 0.85}},
		],
	},
	"drogue": {
		"fx": [
			{"kind": "gas", "each": ["leg_l", "leg_r"], "at": Vector3(0, -0.66, -0.08), "dir": Vector3(0, 0.7, -0.4), "n": 5, "size": Vector3(0.1, 0.7, 0.36), "up": 0.9,
				"col": ["3A3230", "8A7C74", "FF9A3AC0"], "power": [0.8, 0.2, 0.0, 0.0, 0.5], "set": {"life": 1.5, "dense": 0.5}},
			# Still hot from the drop.
			{"kind": "flame", "each": ["leg_l", "leg_r"], "at": Vector3(0, -0.74, -0.05), "n": 3, "ring": 0.05, "size": Vector3(0.1, 0.2, 1), "up": 0.9, "col": FIRE,
				"power": [0.6, 0.2, 0.0, 0.0, 0.8]},
			{"kind": "mote", "each": ["leg_l", "leg_r"], "at": Vector3(0, -0.74, -0.04), "n": 4, "ring": 0.05, "size": Vector3(0.032, 0.35, 0.2), "up": -0.4, "col": SPARKS,
				"power": [0.5, 0.4, 0.0, 0.0, 0.8], "set": {"life": 0.8}},
		],
	},
	"mirage": {
		"fx": [
			{"kind": "orb", "on": "_lantern", "at": Vector3(0, -0.198, -0.24), "size": Vector3(0.15, 0, 0), "extra": 1.4, "col": ["C07A3A", "FFC98A", "FFF2DC"], "power": [0.8, 0.0, 0.2, 0.2, 0.5]},
			{"kind": "mote", "on": "_lantern", "at": Vector3(0, -0.198, -0.24), "n": 6, "size": Vector3(0.04, 0.4, 0.25), "up": -0.5, "col": ["8A5AC8", "E2B8FF", "FFF2DC"],
				"power": [0.6, 0.0, 0.2, 0.3, 0.8], "set": {"life": 1.4}},
		],
	},
	"bivouac": {
		"fx": [
			{"kind": "orb", "on": "_lantern", "at": Vector3(0, -0.138, 0), "size": Vector3(0.11, 0, 0), "extra": 1.1, "col": SUN, "power": [0.7, 0.0, 0.1, 0.1, 0.4]},
		],
	},
	"meridian": {
		"fx": [
			{"kind": "orb", "on": "_lamp", "scaled": true, "size": Vector3(0.15, 0, 0), "extra": 0.9, "col": ["8FA0D8", "D4DEFF", "FFFFFF"], "power": [0.9, 0.0, 0.2, 0.3, 0.6]},
		],
	},
	"lodestar": {
		"fx": [
			{"kind": "orb", "on": "_star", "scaled": true, "size": Vector3(0.14, 0, 0), "extra": 1.3, "col": SUN, "power": [0.9, 0.0, 0.3, 0.3, 0.6]},
			{"kind": "mote", "on": "_star", "n": 7, "size": Vector3(0.04, 0.35, 0.34), "up": -0.4, "col": SUN, "power": [0.6, 0.0, 0.2, 0.3, 0.9], "set": {"life": 1.2}},
		],
	},
	"orrery": {
		"fx": [
			{"kind": "orb", "on": "torso", "at": Vector3(0, 0.38, 0.17), "size": Vector3(0.13, 0, 0), "extra": 0.8, "col": SUN, "power": [0.9, 0.0, 0.2, 0.3, 0.5]},
		],
	},
	"drone_druid": {
		"fx": [
			# Fireflies in and around the lantern, in the color of the brood.
			{"kind": "mote", "on": "_lantern", "at": Vector3(0, -0.18, 0), "n": 10, "size": Vector3(0.045, 0.22, 0.34), "up": -0.2, "paint": "_lantern_mat", "power": [0.9, 0.0, 0.1, 0.1, 0.4], "set": {"life": 2.2}},
			{"kind": "orb", "on": "_lantern", "at": Vector3(0, -0.18, 0), "size": Vector3(0.13, 0, 0), "extra": 0.7, "paint": "_lantern_mat", "power": [0.8, 0.0, 0.1, 0.2, 0.5]},
		],
	},

	# --- Jets ------------------------------------------------------------------
	"astronaut": {
		"hide": ["_vents[0]", "_vents[1]"],
		"fx": [
			# Cold nitrogen thrusters: a hard white jet that turns to mist.
			{"kind": "jet", "each": ["_vents[0]", "_vents[1]"], "at": Vector3(0, -0.09, 0), "size": Vector3(0.17, 0.32, 1), "grow": 0.5, "of": "*", "most": 2.0, "col": ["8FB0DC", "DCEBFF", "FFFFFF"], "power": [0.9]},
			{"kind": "gas", "each": ["_vents[0]", "_vents[1]"], "n": 5, "size": Vector3(0.09, 0.6, 0.32), "of": "*", "most": 1.6, "col": ["B4C6DA", "F4FAFF", "FFFFFF00"], "power": [0.8], "set": {"life": 0.8, "dense": 0.5}},
		],
	},
	"goobler": {
		"hide": ["_jets[0]", "_jets[1]", "_jets[2]", "_jets[3]"],
		"fx": [
			{"kind": "jet", "each": ["_jets[0]", "_jets[1]", "_jets[2]", "_jets[3]"], "at": Vector3(0, -0.08, 0), "size": Vector3(0.18, 0.36, 1), "grow": 0.5, "of": "*", "most": 1.9,
				"paint": "_jet_mat", "power": [0.9, 0.2, 0.0, 0.0, 0.2]},
		],
	},
	"pickler": {
		"fx": [
			{"kind": "jet", "on": "_body", "at": Vector3(0.082, -0.075, -0.386), "dir": Vector3.FORWARD, "size": Vector3(0.12, 0.3, 1), "grow": 0.5, "col": GOLD_JET, "power": [0.6, 0.6, 0.0, 0.4, 0.8]},
			{"kind": "jet", "on": "_body", "at": Vector3(-0.082, -0.075, -0.386), "dir": Vector3.FORWARD, "size": Vector3(0.12, 0.3, 1), "grow": 0.5, "col": GOLD_JET, "power": [0.6, 0.6, 0.0, 0.4, 0.8]},
			{"kind": "orb", "on": "_body", "at": Vector3(0, 0.13, 0.055), "size": Vector3(0.12, 0, 0), "extra": 1.0, "paint": "_core_mat", "power": [0.9, 0.0, 0.3, 0.3, 0.5]},
			{"kind": "mote", "on": "_body", "at": Vector3(0, 0.15, 0.055), "n": 5, "size": Vector3(0.035, 0.4, 0.15), "up": -0.4, "paint": "_core_mat", "power": [0.6, 0.0, 0.3, 0.3, 0.8]},
		],
	},
	"parsec": {
		"hide": ["_jets[0]", "_jets[1]"],
		"fx": [
			# Pilot flames; the jump drive's own burn opens them up.
			{"kind": "jet", "on": "_pack", "at": Vector3(0.2, -0.36, -0.12), "dir": Vector3.DOWN, "size": Vector3(0.24, 0.3, 1), "col": GOLD_JET, "power": [0.6, 0.35, 0.2, 0.2, 0.3]},
			{"kind": "jet", "on": "_pack", "at": Vector3(-0.2, -0.36, -0.12), "dir": Vector3.DOWN, "size": Vector3(0.24, 0.3, 1), "col": GOLD_JET, "power": [0.6, 0.35, 0.2, 0.2, 0.3]},
			{"kind": "jet", "each": ["_jets[0]", "_jets[1]"], "at": Vector3(0, 0.3, 0), "dir": Vector3.DOWN, "size": Vector3(0.24, 0.75, 1), "grow": 0.4, "of": "*", "col": GOLD_JET},
			{"kind": "orb", "on": "_pack", "at": Vector3(0, 0.085, -0.23), "size": Vector3(0.09, 0, 0), "extra": 1.0, "col": SUN, "power": [0.7, 0.0, 0.2, 0.2, 0.8]},
		],
	},
	"kite": {
		"hide": ["_streaks[0]", "_streaks[1]"],
		"fx": [
			{"kind": "jet", "each": ["_streaks[0]", "_streaks[1]"], "at": Vector3(0, -0.15, 0.05), "size": Vector3(0.18, 0.5, 1), "of": "*", "col": ["7FA81C", "D6F27A", "FFFFE8"]},
		],
	},
	"redshift": {
		"fx": [
			{"kind": "jet", "on": "torso", "at": Vector3(0.08, 0.31, -0.14), "dir": Vector3(0, -0.7, -0.6), "size": Vector3(0.16, 0.36, 1), "grow": 0.5, "col": ["C81E70", "FF6AB8", "FFEAF6"],
				"power": [0.5, 0.7, 0.0, 0.3, 0.8]},
			{"kind": "jet", "on": "torso", "at": Vector3(-0.08, 0.31, -0.14), "dir": Vector3(0, -0.7, -0.6), "size": Vector3(0.16, 0.36, 1), "grow": 0.5, "col": ["C81E70", "FF6AB8", "FFEAF6"],
				"power": [0.5, 0.7, 0.0, 0.3, 0.8]},
		],
	},
	"truss": {
		"fx": [
			# What holds the drone up.
			{"kind": "jet", "on": "_hull", "at": Vector3(0, -0.4, 0.2), "dir": Vector3.DOWN, "size": Vector3(0.2, 0.32, 1), "col": GOLD_JET, "power": [0.7, 0.3, 0.0, 0.2, 0.3]},
			{"kind": "jet", "on": "_hull", "at": Vector3(0.173, -0.4, -0.1), "dir": Vector3.DOWN, "size": Vector3(0.2, 0.32, 1), "col": GOLD_JET, "power": [0.7, 0.3, 0.0, 0.2, 0.3]},
			{"kind": "jet", "on": "_hull", "at": Vector3(-0.173, -0.4, -0.1), "dir": Vector3.DOWN, "size": Vector3(0.2, 0.32, 1), "col": GOLD_JET, "power": [0.7, 0.3, 0.0, 0.2, 0.3]},
			{"kind": "gas", "on": "_hull", "at": Vector3(0, -0.5, 0), "dir": Vector3.DOWN, "n": 5, "size": Vector3(0.14, 0.4, 0.44), "col": EXHAUST, "power": [0.6], "set": {"life": 1.0, "dense": 0.25}},
		],
	},

	# --- Smoke, steam, frost and spores ----------------------------------------
	"compactor": {
		"fx": [
			{"kind": "gas", "on": "torso", "at": Vector3(0.25, 1.42, -0.555), "n": 6, "size": Vector3(0.12, 0.85, 0.45), "up": 0.8, "col": EXHAUST, "power": [0.6, 0.3, 0.1, 0.4, 0.8], "set": {"life": 1.7, "dense": 0.45}},
			{"kind": "gas", "on": "torso", "at": Vector3(-0.25, 1.42, -0.555), "n": 6, "size": Vector3(0.12, 0.85, 0.45), "up": 0.8, "col": EXHAUST, "power": [0.6, 0.3, 0.1, 0.4, 0.8], "set": {"life": 1.7, "dense": 0.45}},
		],
	},
	"coupler": {
		"fx": [
			{"kind": "gas", "on": "_flap", "at": Vector3(0, 0.02, 0.07), "n": 9, "size": Vector3(0.14, 1.0, 0.55), "up": 0.8, "col": EXHAUST, "power": [0.8, 0.3, 0.0, 0.2, 0.7], "set": {"life": 1.9, "dense": 0.55}},
		],
	},
	"regolith": {
		"fx": [
			{"kind": "gas", "each": ["_cap_l", "_cap_r"], "at": Vector3(0, 0.02, 0.05), "n": 7, "size": Vector3(0.12, 0.9, 0.5), "up": 0.8, "col": ["2A2420", "8A7C6E", "C8B8A000"],
				"power": [0.8, 0.3, 0.0, 0.2, 0.7], "set": {"life": 1.8, "dense": 0.5}},
		],
	},
	"torque": {
		"fx": [
			{"kind": "gas", "each": ["_cap_l", "_cap_r"], "at": Vector3(0, 0.01, 0.035), "n": 6, "size": Vector3(0.1, 0.8, 0.42), "up": 0.8, "col": EXHAUST,
				"power": [0.7, 0.4, 0.2, 0.3, 0.8], "set": {"life": 1.5, "dense": 0.5}},
			{"kind": "flame", "each": ["_cap_l", "_cap_r"], "at": Vector3(0, 0.0, 0.035), "n": 2, "ring": 0.015, "size": Vector3(0.12, 0.26, 1), "up": 0.6, "col": FIRE, "power": [0.0, 0.0, 0.3, 0.5, 0.9]},
		],
	},
	"drydock": {
		"fx": [
			{"kind": "mote", "on": "hand_r", "at": Vector3(0, -0.14, 0.02), "dir": Vector3(0, -0.6, 0.5), "n": 9, "size": Vector3(0.048, 0.45, 0.35), "up": 0.7, "col": ["FF9A1F", "FFD87A", "FFFFFF"],
				"power": [0.35, 0.0, 0.4, 0.9, 1.2], "set": {"life": 0.5, "streak": 0.7}},
		],
	},
	"comet": {
		"hide": ["_coma", "_streamers[0]", "_streamers[1]", "_streamers[2]", "_streamers[3]", "_streamers[4]", "_streamers[5]", "_streamers[6]", "_streamers[7]", "_streamers[8]"],
		"fx": [
			# The gas boiling off the ice, blown back along the tail.
			{"kind": "gas", "on": "_core", "at": Vector3(0, 0.05, -0.25), "dir": Vector3(0, 0.05, -1), "n": 20, "ring": 0.24, "size": Vector3(0.34, 2.1, 0.62), "trail": 0.2,
				"col": ["2E8C96", "A8F4F6", "F2FFFF80"], "power": [0.8, 0.3, 0.1, 0.2, 0.5], "set": {"life": 1.2, "dense": 0.26, "glow": 0.75}},
			{"kind": "gas", "each": ["_tail_bits[2]", "_tail_bits[5]", "_tail_bits[8]"], "dir": Vector3(0, 0, -1), "n": 4, "size": Vector3(0.2, 0.7, 0.36), "trail": 0.2,
				"col": ["2E8C96", "A8F4F6", "F2FFFF80"], "power": [0.7, 0.3, 0.1, 0.2, 0.5], "set": {"life": 1.0, "dense": 0.3, "glow": 0.65}},
			{"kind": "mote", "on": "_core", "at": Vector3(0, 0.05, -0.25), "dir": Vector3(0, 0, -1), "n": 12, "ring": 0.2, "size": Vector3(0.035, 1.8, 0.5), "up": 0.05,
				"col": ["5AC0C8", "D8FFFF", "FFFFFF"], "power": [0.7, 0.3, 0.1, 0.3, 0.8], "set": {"life": 1.3}},
		],
	},
	"gyre": {
		"hide": ["_puffs[0]", "_puffs[1]", "_puffs[2]", "_puffs[3]", "_puffs[4]", "_puffs[5]", "_puffs[6]", "_puffs[7]", "_puffs[8]"],
		"fx": [
			# The storm he carries on his back.
			{"kind": "gas", "each": ["_puffs[0]", "_puffs[2]", "_puffs[3]", "_puffs[5]", "_puffs[7]", "_puffs[8]"], "at": Vector3(0, -0.06, 0), "n": 4, "size": Vector3(0.26, 0.16, 0.4), "up": 0.5,
				"trail": 0.15, "col": ["6E6A70", "F0EAE0", "FFFFFF00"], "power": [1.0, 0.0, 0.0, 0.1, 0.3], "set": {"life": 2.4, "dense": 0.7}},
			{"kind": "arc", "on": "_puffs[4]", "to": "_puffs[3]", "size": Vector3(0.2, 0, 0), "col": ["B8860C", "FFE17A", "FFFFF0"], "power": [0.35, 0.0, 0.3, 0.4, 0.9]},
		],
	},
	"rime": {
		"hide": ["_breath[0]", "_breath[1]", "_breath[2]"],
		"fx": [
			{"kind": "gas", "on": "head", "at": Vector3(0, -0.07, 0.17), "dir": Vector3(0, -0.15, 1), "n": 6, "size": Vector3(0.07, 0.6, 0.3), "up": 0.5, "col": FROST,
				"power": [0.8, 0.1, 0.0, 0.2, 0.8], "set": {"life": 1.6, "dense": 0.45}},
			# Cold pours down off the crystals and the open cryo tank.
			{"kind": "gas", "each": ["_crystals", "_lid"], "dir": Vector3(0, -1, 0), "n": 6, "ring": 0.08, "size": Vector3(0.14, 0.6, 0.34), "col": FROST, "power": [0.7, 0.0, 0.0, 0.2, 0.7],
				"set": {"life": 1.8, "dense": 0.38}},
		],
	},
	"oort": {
		"fx": [
			{"kind": "gas", "on": "_gauntlet", "at": Vector3(0, -0.08, 0), "dir": Vector3(0, -1, 0), "n": 7, "ring": 0.07, "size": Vector3(0.15, 0.6, 0.36), "col": FROST, "power": [0.8, 0.0, 0.2, 0.3, 0.8],
				"set": {"life": 1.7, "dense": 0.45}},
			{"kind": "mote", "on": "_gauntlet", "at": Vector3(0, -0.08, 0), "n": 6, "ring": 0.08, "size": Vector3(0.032, 0.4, 0.25), "up": 1.4, "col": ["6FB8E0", "DDF4FF", "FFFFFF"], "power": [0.6, 0.0, 0.3, 0.6, 1.0], "set": {"life": 1.2}},
		],
	},
	"bloom": {
		"fx": [
			# Spores drifting out of the dome.
			{"kind": "mote", "on": "_dome", "at": Vector3(0, 0.1, 0), "n": 12, "ring": 0.12, "size": Vector3(0.06, 0.55, 0.5), "up": -0.4, "col": ["7A9A2A", "E8E07A", "FFFFE0"], "power": [0.7, 0.0, 0.1, 0.2, 0.8],
				"set": {"life": 2.6}},
		],
	},
	"breach": {
		"fx": [
			{"kind": "gas", "each": ["leg_l", "leg_r"], "at": Vector3(0, -0.4, -0.1), "dir": Vector3(0, 0.5, -0.8), "n": 4, "size": Vector3(0.08, 0.5, 0.3), "up": 0.8, "col": STEAM,
				"power": [0.0, 0.4, 0.5, 0.6, 0.9], "set": {"life": 0.9, "dense": 0.45}},
		],
	},
	"spall": {
		"hide": ["_dust[0]", "_dust[1]", "_dust[2]", "_dust[3]", "_dust[4]"],
		"fx": [
			# Violet ore dust out of the pack's vent, and off the round in the rifle.
			{"kind": "gas", "on": "torso", "at": Vector3(0.082, 0.545, -0.222), "dir": Vector3(0.2, 0.45, -0.9), "n": 5, "size": Vector3(0.03, 0.42, 0.26), "up": 0.4, "paint": "_crystal_mat",
				"power": [0.55, 0.1, 0.1, 0.5, 0.8], "set": {"life": 1.7, "dense": 0.4, "glow": 0.35}},
			{"kind": "mote", "on": "torso", "at": Vector3(0.082, 0.545, -0.222), "dir": Vector3(0.2, 0.45, -0.9), "n": 7, "ring": 0.03, "size": Vector3(0.035, 0.45, 0.3), "up": 0.4, "paint": "_crystal_mat",
				"power": [0.6, 0.2, 0.1, 0.5, 0.8], "set": {"life": 1.8}},
			{"kind": "mote", "on": "_gun", "of": "_crystal", "at": Vector3(0, 0, 1.64), "n": 7, "ring": 0.04, "size": Vector3(0.04, 0.32, 0.22), "up": 0.5, "paint": "_crystal_mat",
				"power": [0.8, 0.0, 0.5, 0.6, 0.6], "set": {"life": 1.1}},
		],
	},
	"vigil": {
		"fx": [
			# The crystal grown down her arm sheds light.
			{"kind": "mote", "on": "hand_r", "at": Vector3(0, -0.08, 0), "n": 12, "ring": 0.16, "size": Vector3(0.065, 0.5, 0.24), "up": 0.7, "paint": "_crystal_mat",
				"power": [1.0, 0.0, 0.3, 0.6, 0.8], "set": {"life": 1.5}},
			{"kind": "mote", "on": "arm_r", "at": Vector3(0, -0.3, 0), "n": 9, "ring": 0.17, "size": Vector3(0.055, 0.45, 0.2), "up": 0.7, "paint": "_crystal_mat",
				"power": [0.9, 0.0, 0.2, 0.4, 0.6], "set": {"life": 1.7}},
			{"kind": "gas", "on": "hand_r", "at": Vector3(0, -0.02, 0), "n": 5, "size": Vector3(0.12, 0.4, 0.34), "up": 0.8, "paint": "_crystal_mat",
				"power": [0.5, 0.0, 0.1, 0.3, 0.6], "set": {"life": 1.8, "dense": 0.2, "glow": 0.5}},
			# The watch lamp on her belt burns behind its cage.
			{"kind": "flame", "on": "_lamp", "at": Vector3(-0.03, -0.142, -0.01), "n": 6, "ring": 0.04, "size": Vector3(0.058, 0.1, 1), "up": 1.0, "trail": 0.0, "col": FIRE, "power": [1.0, 0.0, 0.0, 0.1, 0.2]},
			{"kind": "orb", "on": "_lamp", "at": Vector3(-0.03, -0.105, -0.01), "size": Vector3(0.12, 0, 0), "extra": 0.6, "col": SUN, "power": [0.6, 0.0, 0.0, 0.1, 0.2]},
		],
	},

	# --- Plasma and lightning ---------------------------------------------------
	"coil": {
		"hide": ["_arc"],
		"fx": [
			{"kind": "arc", "on": "hand_l", "at": Vector3(0, -0.1, 0), "to": "hand_r", "to_at": Vector3(0, -0.1, 0), "of": "_arc", "size": Vector3(0.36, 0, 0), "col": ["A01E98", "F77AF0", "FFF0FF"],
				"power": [0.9, 0.0, 0.4, 0.5, 0.6]},
			{"kind": "mote", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.1, 0), "n": 4, "size": Vector3(0.035, 0.22, 0.25), "up": 1.0, "col": ["C030B8", "F77AF0", "FFFFFF"],
				"power": [0.4, 0.0, 0.4, 0.6, 1.0], "set": {"life": 0.45, "streak": 0.6}},
		],
	},
	"shear": {
		"hide": ["_sparks[0]", "_sparks[1]", "_sparks[2]", "_sparks[3]", "_sparks[4]"],
		"fx": [
			{"kind": "blade", "on": "_edge", "at": Vector3(0.1, 0.1, -0.024), "dir": Vector3.DOWN, "size": Vector3(0.17, 0.82, 1), "col": ["D9A80C", "FFF05A", "FFFFF0"], "power": [0.6, 0.0, 0.4, 0.5, 0.5]},
			{"kind": "mote", "on": "_edge", "at": Vector3(0.1, -0.62, -0.024), "dir": Vector3.UP, "n": 9, "size": Vector3(0.045, 0.5, 0.35), "up": 0.8, "col": SPARKS, "power": [0.45, 0.0, 0.5, 1.0, 1.2],
				"set": {"life": 0.5, "streak": 0.7}},
		],
	},
	"quasar": {
		"hide": ["_jets", "_core"],
		"fx": [
			{"kind": "orb", "on": "_core", "at": Vector3(0, 0, 0.1), "scaled": true, "size": Vector3(0.18, 0, 0), "extra": 1.0, "col": ["7A34D8", "C08CFF", "FFFFFF"], "power": [1.0, 0.0, 0.3, 0.3, 0.4]},
			{"kind": "jet", "on": "_jets", "at": Vector3(0, 0.05, 0), "size": Vector3(0.2, 0.9, 1), "of": "*", "grow": 0.3, "col": ["6A2BD6", "B98CFF", "FBF4FF"], "power": [0.85]},
			{"kind": "jet", "on": "_jets", "at": Vector3(0, -0.05, 0), "dir": Vector3.DOWN, "size": Vector3(0.18, 0.55, 1), "of": "*", "grow": 0.3, "col": ["6A2BD6", "B98CFF", "FBF4FF"], "power": [0.85]},
			{"kind": "flame", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.08, 0), "n": 2, "ring": 0.02, "size": Vector3(0.15, 0.27, 1), "up": 1.0, "col": ["5A22B8", "B07CFF", "F6EEFF"],
				"power": [0.7, 0.0, 0.5, 0.4, 0.6]},
		],
	},
	"accretor": {
		"fx": [
			# Matter glowing as it falls round the hole in his chest.
			{"kind": "flame", "on": "torso", "at": Vector3(0, 0.5, 0.46), "n": 13, "ring": 0.17, "size": Vector3(0.13, 0.14, 1), "col": ["B8740C", "FFD27A", "FFF8E0"],
				"power": [0.7, 0.0, 0.3, 0.3, 0.6], "set": {"fan": 1.0}},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.5, 0.48), "n": 7, "ring": 0.16, "size": Vector3(0.03, 0.3, 0.3), "up": 0.0, "col": SPARKS, "power": [0.5, 0.0, 0.3, 0.4, 0.9], "set": {"life": 0.9}},
		],
	},
	"ferrite": {
		"fx": [
			{"kind": "gas", "on": "torso", "at": Vector3(0, 0.36, 0.34), "dir": Vector3(0, 0.7, 0.4), "n": 5, "ring": 0.08, "size": Vector3(0.16, 0.5, 0.3), "up": 0.8, "col": ["7A3A0C", "FFA84A", "FFE8B0A0"],
				"power": [0.5, 0.0, 0.2, 0.2, 0.9], "set": {"life": 1.0, "dense": 0.3, "glow": 0.85}},
		],
	},
	"kessler": {
		"fx": [
			{"kind": "orb", "on": "hand_r", "at": Vector3(0, -0.12, 0), "size": Vector3(0.09, 0, 0), "extra": 1.2, "col": ["0C8FB0", "4FE4F0", "F0FFFF"], "power": [0.6, 0.0, 0.5, 0.5, 0.6]},
			{"kind": "mote", "on": "hand_r", "at": Vector3(0, -0.12, 0), "n": 5, "size": Vector3(0.03, 0.25, 0.25), "up": 0.0, "col": ["0C8FB0", "4FE4F0", "FFFFFF"], "power": [0.5, 0.0, 0.4, 0.6, 1.0],
				"set": {"life": 0.6, "streak": 0.4}},
		],
	},
	"epoch": {
		"hide": ["_core_mesh"],
		"fx": [
			{"kind": "orb", "on": "_core_mesh", "at": Vector3(0, 0, 0.07), "scaled": true, "size": Vector3(0.12, 0, 0), "extra": 0.9, "col": ["1FA8A0", "7FFFF4", "F4FFFF"], "power": [0.9, 0.0, 0.3, 0.3, 0.5]},
		],
	},
	"monolith": {
		"fx": [
			{"kind": "orb", "on": "_gimbal", "size": Vector3(0.2, 0, 0), "extra": 1.0, "col": ["6A34B0", "C79AF0", "FFF6FF"], "power": [0.9, 0.0, 0.3, 0.3, 0.5]},
			{"kind": "mote", "on": "_gimbal", "n": 7, "ring": 0.1, "size": Vector3(0.035, 0.5, 0.35), "up": -0.5, "col": ["6A34B0", "C79AF0", "FFF6FF"], "power": [0.6, 0.0, 0.2, 0.4, 0.9], "set": {"life": 1.4}},
		],
	},
	"wane": {
		"hide": ["_motes[0]", "_motes[1]", "_motes[2]", "_motes[3]", "_motes[4]", "_motes[5]"],
		"fx": [
			{"kind": "orb", "each": ["_motes[0]", "_motes[2]", "_motes[4]"], "size": Vector3(0.05, 0, 0), "extra": 1.2, "col": ["5A2BB8", "B08CFF", "F6F0FF"], "power": [0.9, 0.0, 0.1, 0.1, 0.4]},
			{"kind": "mote", "each": ["_motes[0]", "_motes[2]", "_motes[4]"], "n": 5, "size": Vector3(0.032, 0.1, 0.1), "trail": 0.9, "col": ["5A2BB8", "B08CFF", "F6F0FF"], "power": [0.8], "set": {"life": 0.9}},
		],
	},
	"hush": {
		"hide": ["_static[0]", "_static[1]", "_static[2]", "_static[3]", "_static[4]", "_static[5]"],
		"fx": [
			{"kind": "arc", "on": "_cups[0]", "to": "_cups[1]", "at": Vector3(0, -0.12, 0.2), "to_at": Vector3(0, -0.12, 0.2), "size": Vector3(0.2, 0, 0), "col": ["1F9CA8", "8CF6FF", "F4FFFF"], "power": [0.45, 0.0, 0.3, 0.3, 0.8]},
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.38, 0.26), "n": 9, "ring": 0.12, "size": Vector3(0.042, 0.3, 0.34), "up": 0.0, "col": ["1F9CA8", "8CF6FF", "FFFFFF"], "power": [0.8, 0.0, 0.3, 0.4, 0.9],
				"set": {"life": 0.5, "streak": 0.8}},
		],
	},
	"null": {
		"hide": ["_wisps[0]", "_wisps[1]", "_wisps[2]", "_wisps[3]", "_wisps[4]"],
		"fx": [
			{"kind": "gas", "on": "torso", "at": Vector3(0, 0.3, -0.14), "dir": Vector3(0, 0.3, -1), "n": 7, "ring": 0.16, "size": Vector3(0.2, 0.6, 0.5), "up": 0.7, "trail": 0.3,
				"col": ["1C1030", "6A3A96", "C07AE860"], "power": [0.9, 0.0, 0.0, 0.1, 0.4], "set": {"life": 1.3, "dense": 0.55, "glow": 0.35}},
			{"kind": "gas", "on": "hips", "at": Vector3(0, -0.4, -0.08), "dir": Vector3(0, -0.6, -0.5), "n": 7, "ring": 0.16, "size": Vector3(0.2, 0.6, 0.5), "up": 0.4, "trail": 0.3,
				"col": ["1C1030", "6A3A96", "C07AE860"], "power": [0.8, 0.0, 0.0, 0.1, 0.4], "set": {"life": 1.3, "dense": 0.55, "glow": 0.35}},
		],
	},
	"lumen": {
		"fx": [
			{"kind": "jet", "on": "_drone", "at": Vector3(0, -0.3, 0), "dir": Vector3.DOWN, "size": Vector3(0.36, 0.45, 1), "col": ["C8941C", "FFE9A0", "FFFFF4"], "power": [0.6, 0.3, 0.0, 0.1, 0.4]},
		],
	},
	"sharkbite": {
		"fx": [
			# Jarvis's thrusters, while the two of them ride.
			{"kind": "jet", "on": "_body", "at": Vector3(0.455, -0.235, -0.91), "dir": Vector3.FORWARD, "size": Vector3(0.3, 0.7, 1), "col": ["0C8FB0", "4FE4F0", "F0FFFF"]},
			{"kind": "jet", "on": "_body", "at": Vector3(-0.455, -0.235, -0.91), "dir": Vector3.FORWARD, "size": Vector3(0.3, 0.7, 1), "col": ["0C8FB0", "4FE4F0", "F0FFFF"]},
		],
	},
	"knell": {
		"fx": [
			# One candle in the lantern on her shoulder. It leans up when she casts.
			{"kind": "flame", "on": "_lantern", "at": Vector3(0.002, 0.092, 0), "n": 3, "ring": 0.006, "size": Vector3(0.044, 0.085, 1), "up": 1.0, "trail": 0.0, "col": SUN,
				"power": [1.0, 0.0, 0.1, 0.2, 0.5], "keys": {"R": 0.9}},
			{"kind": "orb", "on": "_lantern", "at": Vector3(0, 0.115, 0), "size": Vector3(0.1, 0, 0), "extra": 0.6, "col": SUN, "power": [0.6, 0.0, 0.1, 0.2, 0.5]},
			# Warm sparks fall out of the bell when it sounds.
			{"kind": "mote", "on": "_bell", "at": Vector3(0, -0.44, 0), "n": 8, "ring": 0.14, "size": Vector3(0.05, 0.45, 0.3), "up": -0.3, "col": SUN,
				"power": [0.0, 0.0, 0.0, 0.7, 0.4], "keys": {"Q": 1.3, "R": 1.5}, "set": {"life": 1.2}},
		],
	},
}
