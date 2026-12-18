extends Node
## Headless test: every baked blended body (art/bodies/<id>.res) still fits
## its Voyager's model. Each body names the parts it replaces by child-index
## path; if a model script adds, removes or reorders parts, those paths point
## at the wrong nodes and the body must be rebaked (tools/blended_bodies).
## Also checks that the body is attached, its parts are hidden from cameras,
## and its bones follow the parts through a walk.
##   godot --headless --path . res://tests/blended_body_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	var ids: Array = []
	for f in DirAccess.get_files_at(BlendedBody.DIR):
		if f.ends_with(".res"):
			ids.append(f.get_basename())
	_check(not ids.is_empty(), "found %d blended bodies" % ids.size())
	for id in ids:
		_check(ResourceLoader.exists("res://data/%s.tres" % id), "%s has Voyager data" % id)
		var mesh: ArrayMesh = load(BlendedBody.DIR + id + ".res")
		var paths: PackedStringArray = mesh.get_meta("parts", PackedStringArray())
		var binds: Array = mesh.get_meta("binds", [])
		_check(paths.size() > 0 and paths.size() == binds.size(), "%s body lists its parts and binds" % id)
		var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
		add_child(m)
		_check(m.blended != null, "%s attaches its blended body" % id)
		if m.blended == null:
			m.free()
			continue
		var fits := true
		for i in paths.size():
			var n := BlendedBody.find_by_path(m, paths[i])
			if not (n is MeshInstance3D) or n.layers != 0:
				fits = false
				continue
			# Rest pose: the part sits where it sat at bake time.
			var t := BlendedBody.model_xform(m, n)
			if not t.origin.is_equal_approx(binds[i].origin) and t.origin.distance_to(binds[i].origin) > 0.002:
				fits = false
		_check(fits, "%s body parts resolve, are hidden and match the bake pose" % id)
		for k in 20:
			m.update_state(1.0 / 60.0, 3.8, 3.75, false, false)
		var follows := true
		for i in paths.size():
			var n := BlendedBody.find_by_path(m, paths[i])
			var t := BlendedBody.model_xform(m, n)
			var bt := m.blended.skeleton.get_bone_global_pose(i)
			if bt.origin.distance_to(t.origin) > 0.001:
				follows = false
		_check(follows, "%s bones follow their parts while walking" % id)
		m.free()
	BlendedBody.enabled = false
	var plain := ChampionModel.create(load("res://data/%s.tres" % ids[0]), Color(0.3, 0.55, 1.0))
	BlendedBody.enabled = true
	_check(plain.blended == null, "turning blended bodies off draws the parts")
	plain.free()
	print("RESULT: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1
