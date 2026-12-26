extends SkinKit
## Castle Gate (Deep Space).


func _init() -> void:
	glow = "FFC070"
	tones = ["FFB04A", "C8D0DA"]
	moments = ["cage", "fold", "crater"]
	stuff = ["metal", "slab"]
	# Two torches on the gate's towers.
	var fire := ["E07E12", "FFB02E", "FFF0A8"]
	var fx := []
	for x in [-0.272, 0.272]:
		var at := Vector3(x, 0.235, 0.16)
		fx.append({"kind": "flame", "on": "_shield", "at": at, "n": 3, "ring": 0.014, "size": Vector3(0.11, 0.22, 1), "up": 0.8,
			"grow": 0.3, "col": fire, "power": [0.9, 0.1, 0.1, 0.4, 0.5]})
		fx.append({"kind": "mote", "on": "_shield", "at": at + Vector3(0, 0.08, 0), "n": 3, "size": Vector3(0.022, 0.42, 0.05), "up": -0.5,
			"col": fire, "power": [0.6, 0.1, 0.0, 0.3, 0.6], "set": {"life": 0.9}})
	body_fx = {"fx": fx}
