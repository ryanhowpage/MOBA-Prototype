class_name LearnedPolicy
extends RefCounted
## Feed-forward fight policy with standardized inputs and seven decision probabilities.
## The loader caches invalid paths too, so a missing optional model warns only once.

const CLASSES := ["fight", "farm", "push", "hold", "retreat", "recall", "objective"]
const WIDTHS := [34, 64, 32, 7]
static var _models := {}

var _mean := PackedFloat32Array()
var _std := PackedFloat32Array()
var _weights: Array[PackedFloat32Array] = []
var _biases: Array[PackedFloat32Array] = []
var _first := PackedFloat32Array()
var _second := PackedFloat32Array()
var _result := PackedFloat32Array()
var _visible := {}
var _fronts := {}
var _powers := {}
var _three_teams_of_three := false
var _context_frame := -1
var _world_id := 0


static func load_from(path: String) -> LearnedPolicy:
	if not _models.has(path):
		var model := LearnedPolicy.new()
		var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not data is Dictionary or not model._configure(data):
			push_warning("LearnedPolicy: missing or incompatible model at " + path)
			model = null
		_models[path] = model
	return _models[path]


static func _valid_vector(value, width: int) -> bool:
	if not value is Array or value.size() != width:
		return false
	for v in value:
		if not (v is float or v is int) or not is_finite(v) or absf(v) > 3.4e38:
			return false
	return true


func _configure(data: Dictionary) -> bool:
	if data.get("format") != 1 or data.get("feature_names") != DecisionLog.FEATURE_NAMES or data.get("classes") != CLASSES:
		return false
	if not _valid_vector(data.get("mean"), WIDTHS[0]) or not _valid_vector(data.get("std"), WIDTHS[0]):
		return false
	_mean = PackedFloat32Array(data.mean)
	_std = PackedFloat32Array(data.std)
	for v in _std:
		if v <= 0:
			return false
	var layers = data.get("layers")
	if not layers is Array or layers.size() != 3:
		return false
	for i in layers.size():
		var layer = layers[i]
		if not layer is Dictionary or not _valid_vector(layer.get("b"), WIDTHS[i+1]):
			return false
		if not layer.get("w") is Array or layer.w.size() != WIDTHS[i]:
			return false
		# Store each output neuron's incoming weights contiguously.
		var weights := PackedFloat32Array()
		weights.resize(WIDTHS[i] * WIDTHS[i+1])
		for j in WIDTHS[i]:
			if not _valid_vector(layer.w[j], WIDTHS[i+1]):
				return false
			for k in WIDTHS[i+1]:
				weights[k*WIDTHS[i] + j] = layer.w[j][k]
		_weights.append(weights)
		_biases.append(PackedFloat32Array(layer.b))
	_first.resize(64)
	_second.resize(34)
	_result.resize(7)
	return true


func _dense(index: int, inputs: PackedFloat32Array, outputs: PackedFloat32Array) -> void:
	var width: int = WIDTHS[index]
	var weights := _weights[index]
	var bias := _biases[index]
	for i in bias.size():
		var value := bias[i]
		var offset := i * width
		for j in width:
			value += weights[offset+j] * inputs[j]
		outputs[i] = maxf(value, 0) if index < 2 else value


## Returns a borrowed result buffer, overwritten by the next inference.
func probs(features: PackedFloat32Array) -> PackedFloat32Array:
	if features.size() != WIDTHS[0]:
		return PackedFloat32Array()
	for i in features.size():
		_second[i] = (features[i] - _mean[i]) / _std[i]
	_dense(0, _second, _first)
	_dense(1, _first, _second)
	_dense(2, _second, _result)
	var peak := _result[0]
	for v in _result:
		peak = maxf(peak, v)
	var total := 0.0
	for i in _result.size():
		_result[i] = exp(_result[i] - peak)
		total += _result[i]
	for i in _result.size():
		_result[i] /= total
	return _result


func for_champion(c: Champion) -> PackedFloat32Array:
	var frame := Engine.get_physics_frames()
	var world_id := Game.world.get_instance_id()
	if _context_frame != frame or _world_id != world_id:
		_context_frame = frame
		_world_id = world_id
		_powers.clear()
		DecisionFeatures.collect(_visible, _fronts)
		_three_teams_of_three = Game.team_count == 3 and Game.world.get("_map_size") == 3
	return probs(DecisionFeatures.build(c, _visible[c.team], _fronts[c.team], _powers, _three_teams_of_three))
