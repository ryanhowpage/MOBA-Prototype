extends Node

const Agent := preload("res://core/rl_lane_controller.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var model = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var fixture = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	if model.format != 2 or model.actions != Agent.ACTIONS or model.obs_names != Agent.OBS_NAMES:
		get_tree().quit(1)
		return
	var x := PackedFloat32Array(fixture.obs)
	if x.size() != Agent.OBS_NAMES.size() or model.mean.size() != x.size() or model.std.size() != x.size():
		get_tree().quit(1)
		return
	for i in x.size():
		x[i] = (x[i] - model.mean[i]) / model.std[i]
	for i in model.layers.size():
		var layer: Dictionary = model.layers[i]
		var y := PackedFloat32Array(layer.b)
		for j in y.size():
			for k in x.size():
				y[j] += x[k] * layer.w[k][j]
			if i < model.layers.size() - 1:
				y[j] = maxf(y[j], 0)
		x = y
	var peak := x[0]
	for value in x:
		peak = maxf(peak, value)
	var total := 0.0
	for i in x.size():
		x[i] = exp(x[i] - peak)
		total += x[i]
	var error := 0.0
	for i in x.size():
		error = maxf(error, absf(x[i] / total - fixture.probs[i]))
	print("RL_PARITY ", error)
	get_tree().quit(int(not is_finite(error) or error > 0.0001 or x.size() != Agent.ACTIONS.size()))
