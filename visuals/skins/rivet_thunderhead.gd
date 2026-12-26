extends SkinKit
## Thunderhead (Deep Space).

## Rain on his plate, heard while he stands still (core/body_sounds.gd).
var hum_at_rest := true


func _init() -> void:
	glow = "7FE4FF"
	tones = ["6FC0FF", "F2F6FF"]
	moments = ["rain", "pillar", "detonate"]
	stuff = ["volt", "bolt"]
	# Live sparks: across the hammer's head and through the beard.
	var bolt := ["2F7BE6", "8FDCFF", "F4FCFF"]
	body_fx = {"fx": [
		{"kind": "arc", "on": "_driver", "at": Vector3(-0.27, -0.42, 0.14), "to": "_driver", "to_at": Vector3(0.27, -0.6, 0.14), "size": Vector3(0.22, 0, 0),
			"col": bolt, "power": [0.7, 0.1, 0.6, 0.6, 0.9]},
		{"kind": "arc", "on": "_driver", "at": Vector3(0.27, -0.4, -0.14), "to": "_driver", "to_at": Vector3(-0.27, -0.58, -0.14), "size": Vector3(0.22, 0, 0),
			"col": bolt, "power": [0.7, 0.1, 0.6, 0.6, 0.9]},
		{"kind": "arc", "on": "_beard", "at": Vector3(-0.09, -0.02, 0.1), "to": "_beard", "to_at": Vector3(0.05, -0.32, 0.12), "size": Vector3(0.14, 0, 0),
			"col": bolt, "power": [0.45, 0.0, 0.3, 0.3, 0.8]},
		{"kind": "mote", "on": "_driver", "at": Vector3(0, -0.5, 0), "n": 6, "ring": 0.2, "size": Vector3(0.03, 0.3, 0.3), "up": -0.6,
			"col": bolt, "power": [0.5, 0.1, 0.5, 0.9, 1.0], "set": {"life": 0.45, "streak": 0.7}},
	]}
