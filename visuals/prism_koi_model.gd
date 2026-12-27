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
	anim._always = true
	rig.add_child(anim)
	return rig


func _pose(_c: float, _k: float, w: float) -> void:
	if _t <= 0.0:
		return
	var m = _rig.get_parent()
	var dart: bool = m != null and Game.match_time < m.koi_flee_until
	# Online the flee timer is just on/off. Ease the fins and crossfade two
	# continuous waves, even when a hit interrupts a full-speed swim.
	var dt := maxf(0.0, _t - float(get_meta(&"last_pose", _t)))
	set_meta(&"last_pose", _t)
	var fold := move_toward(float(get_meta(&"fold", 0.0)), 1.0 if dart else 0.0, dt * (7.0 if dart else 4.0))
	set_meta(&"fold", fold)
	var burst := smoothstep(0.0, 1.0, fold)
	var swim := _gait + _t * 1.6
	var rush := _t * 18.0
	var breath := 0.5 - 0.5 * cos(_t * 3.6)
	var lead := lerpf(sin(swim) * (0.06 + 0.08 * w), sin(rush) * 0.17, burst)
	var bank := lerpf(sin(swim - 0.65) * (0.045 + 0.075 * w), sin(rush - 0.65) * 0.21, burst)
	_parts.head.rotation.y = lead
	_parts.body.rotation = Vector3(0.045 * sin(_t * 2.3) * (1.0 - w), -lead * 0.55, bank)
	_parts.tail.rotation.y = lerpf((0.16 + 0.19 * w) * sin(swim - 1.35), 0.45 * sin(rush - 1.35), burst)
	_parts.tail_fin.rotation.y = lerpf((0.13 + 0.18 * w) * sin(swim - 2.3), 0.41 * sin(rush - 2.3), burst)

	# Cup the paired fans to tread water, then sweep them tight against the hull.
	var paddle := (0.15 + 0.12 * sin(swim - 0.9)) * (1.0 - burst)
	var sweep := paddle + 0.73 * burst
	_parts.fin_l.rotation = Vector3(0.0, -sweep, paddle - bank * 0.4)
	_parts.fin_r.rotation = Vector3(0.0, sweep, -paddle - bank * 0.4)
	_parts.dorsal.rotation.x = -0.45 * burst - 0.10 * breath * (1.0 - burst)
	_parts.jaw.rotation.x = 0.25 * breath * (1.0 - burst)
	_parts.barbel_l.rotation.y = -0.12 * breath - bank
	_parts.barbel_r.rotation.y = 0.12 * breath - bank


func _death_pose(e: float, p: float) -> void:
	# Keep the interrupted stroke, even mid-dart. Rebuild the collapse from
	# that pose so the last flick dies away at the same time at any frame rate.
	for key in _parts:
		var part: Node3D = _parts[key]
		if not part.has_meta(&"last_stroke"):
			part.set_meta(&"last_stroke", part.rotation)
		var start: Vector3 = part.get_meta(&"last_stroke")
		part.rotation = start * (1.0 - e)
	var kick := sin(TAU * p) * (1.0 - p)
	var roll := smoothstep(0.0, 0.8, p)
	_parts.body.rotation.z += 1.57 * roll + 0.14 * sin(PI * roll)
	_parts.body.rotation.x -= 0.17 * kick
	_parts.body.position.y = 0.7 + 0.10 * kick - 0.29 * smoothstep(0.18, 0.91, p)
	_parts.head.rotation.y -= 0.12 * kick
	_parts.tail.rotation.y += 0.42 * kick
	_parts.tail_fin.rotation.y += 0.38 * sin(TAU * p * 0.85) * (1.0 - p)
	_parts.dorsal.rotation.x -= 0.40 * e
	_parts.fin_l.rotation.y -= 0.71 * e
	_parts.fin_r.rotation.y += 0.52 * e
	_parts.jaw.rotation.x += 0.30 * sin(PI * p) + 0.05 * e
