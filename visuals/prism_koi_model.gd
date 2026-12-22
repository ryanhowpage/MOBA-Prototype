class_name PrismKoiModel
extends MonsterAnim

static func build() -> Node3D:
	var rig := NpcModels.Rig.new()
	var chrome := NpcModels._hull(Color("aeb8c9"), Color("b48cff"), 0.1, 2.0)
	chrome.metallic = 0.85
	var body := NpcModels._pivot(rig, "Body", Vector3.UP * 0.7)
	rig.pose_part("body", body)
	NpcModels._mi(body, NpcModels._sph(0.6), chrome, Vector3.ZERO, Vector3.ZERO, Vector3(0.7, 0.65, 1.8))
	var tail := NpcModels._pivot(body, "Tail", Vector3(0, 0, -0.75))
	rig.pose_part("tail", tail)
	for side in [-1, 1]:
		NpcModels._mi(body, NpcModels._sph(0.35), chrome, Vector3(side * 0.44, 0, 0), Vector3(0, side * 28, 0), Vector3(1.0, 0.12, 0.6))
		NpcModels._mi(tail, NpcModels._sph(0.38), chrome, Vector3(0, side * 0.16, -0.22), Vector3(side * 35, 0, 0), Vector3(0.12, 0.6, 1.25))
	NpcModels._mi(body, NpcModels._sph(0.35), DarkRelay.glow_mat(Color("bb75ff"), 3.0), Vector3(0, 0.08, 0.64), Vector3.ZERO, Vector3(1.05, 0.22, 1.0))
	# Pivots of the sculpted model (tools/npc_meshes/npcs/prism_koi.py), always
	# last so the parts above keep their places. "_r" is +X, as on the camps.
	var head := NpcModels._pivot(body, "", Vector3(0, 0, 0.42))
	rig.pose_part("head", head)
	rig.pose_part("jaw", NpcModels._pivot(head, "", Vector3(0, -0.15, 0.3)))
	for side in [-1, 1]:
		var key := "r" if side > 0 else "l"
		rig.pose_part("barbel_" + key, NpcModels._pivot(head, "", Vector3(side * 0.115, -0.1, 0.5)))
		rig.pose_part("fin_" + key, NpcModels._pivot(body, "", Vector3(side * 0.35, -0.14, 0.24)))
	rig.pose_part("dorsal", NpcModels._pivot(body, "", Vector3(0, 0.36, 0.2)))
	rig.pose_part("tail_fin", NpcModels._pivot(tail, "", Vector3(0, 0, -0.3)))
	var anim := PrismKoiModel.new()
	anim.model_id = "prism_koi"
	rig.add_child(anim)
	return rig


func _pose(_c: float, _k: float, _w: float) -> void:
	var m = _rig.get_parent()
	var dart: bool = m != null and Game.match_time < m.koi_flee_until
	_parts.tail.rotation.y = sin(_t * (18.0 if dart else 6.0)) * 0.45
	_parts.body.rotation.z = sin(_t * 8.0) * (0.22 if dart else 0.05)


func _death_pose(e: float, p: float) -> void:
	super(e, p)
	_rig.bob_offset.y -= e * 0.7
