class_name ObjectiveAnim
extends StructureAnim
## Poses the Relay Gate (NpcModels.relay_gate): Body/Ring/Dial (the toothed
## dial, turns on Z), Body/SpireL and Body/SpireR (hover over the pylons).


static func attach(model: Node3D, called: String) -> ObjectiveAnim:
	var a := ObjectiveAnim.new()
	a.join(model, called)
	return a


func _pose() -> void:
	if kind == "relay_gate":
		_relay_gate()


func _relay_gate() -> void:
	var phase := t * 1.1
	var drift := 0.12 * sin(phase) + 0.025 * sin(phase * 2.0)
	var sway := 0.19 * sin(phase * 0.5)
	pose("Body/Ring/Dial", Vector3(0, 0, turn("dial", 0.24) + 0.055 * sin(phase)))
	pose("Body/SpireL", Vector3(0, sway, 0), Vector3.UP * drift)
	pose("Body/SpireR", Vector3(0, -sway, 0), Vector3.UP * (0.12 * sin(phase + 1.4) - 0.045 * sin(phase)))
