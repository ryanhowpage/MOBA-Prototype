extends Node

const FIXTURE := "res://tests/fixtures/fight_policy/inference.json"
const EXPECTED := [0.11255518, 0.16449092, 0.13747521, 0.13447587, 0.19826809, 0.10080112, 0.15193360]


func _ready() -> void:
	var policy := LearnedPolicy.load_from(FIXTURE)
	if policy == null:
		_fail("fixture did not load")
		return
	var features := PackedFloat32Array()
	for i in 34:
		features.append(float(i) / 34)
	var p := policy.probs(features)
	var total := 0.0
	for i in EXPECTED.size():
		if absf(p[i] - EXPECTED[i]) > 0.0001:
			_fail("probability %d differs from NumPy" % i)
			return
		total += p[i]
	if absf(total - 1.0) > 0.0001 or BotTuning.get_rules().learned_weight != 0.0:
		_fail("invalid distribution or nonzero default")
		return
	var bad = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	bad.feature_names.reverse()
	var path := "user://wrong_policy_schema.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(bad))
	file.close()
	if LearnedPolicy.load_from(path) != null:
		_fail("accepted reordered features")
		return
	print("PASS learned policy reference, schema and default")
	get_tree().quit()


func _fail(reason: String) -> void:
	push_error(reason)
	get_tree().quit(1)
