class_name HaulerAnim
extends MonsterAnim
## The Salvage Hauler war drone's moves (NpcModels.salvage_hauler), for the
## neutral Hauler and a captured one pushing a lane. Glide: it tips forward
## into its flight. Wind-up: it climbs and rears back, clamp arms swinging
## open and its eye flaring. Strike: it drops hard, nose down, and the clamps
## crash forward into the ground. Death: it lists to one side and sinks, the
## clamps going slack. Presentation only.
##
## The neutral Hauler's wind-up is its telegraphed slam (SalvageHauler
## .is_winding_up, sent online as the snapshot's wind-up flag); the strike
## comes from the slam's "npc_impact" event (visuals/npc_move_fx.gd).


var _eye: Node3D


func _init() -> void:
	super()
	model_id = "salvage_hauler"


func _pose(c: float, k: float, w: float) -> void:
	_rig.bob_offset = Vector3(0, 0.45 * k - 0.4 * c, -0.15 * k + 0.35 * c)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.12 * w - 0.32 * k + 0.35 * c, 0.0, sin(_t * 1.7) * 0.03)
	for key in ["arm_l", "arm_r"]:
		var arm = _parts.get(key)
		if arm == null:
			continue
		var s := -1.0 if key == "arm_l" else 1.0
		# Rig sways rotation.x a little; open outward on z, swing forward on x.
		arm.rotation.z = s * (0.55 * k - 0.15 * c)
		arm.rotation.x += -0.5 * k + 1.1 * c
	if not is_instance_valid(_eye):
		_eye = _rig.find_child("Eye", true, false) as Node3D
	if _eye != null:
		_eye.scale *= 1.0 + 0.3 * k


func _death_pose(e: float, _p: float) -> void:
	_rig.bob_offset = Vector3(0, -0.9 * e, 0)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.35 * e, 0.0, 0.7 * e)
	for key in ["arm_l", "arm_r"]:
		var arm = _parts.get(key)
		if arm != null:
			arm.rotation.x = 0.6 * e
