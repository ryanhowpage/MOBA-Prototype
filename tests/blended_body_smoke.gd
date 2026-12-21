extends Node
## Headless test: every baked blended body (art/bodies/<id>.res) still fits
## its Voyager's model. Each body names the parts it replaces by child-index
## path; if a model script adds, removes or reorders parts, those paths point
## at the wrong nodes and the body must be rebaked (tools/blended_bodies).
## Also checks that the body is attached, its parts are hidden from cameras,
## its bones follow the parts (position, turn and scale) through a walk, the
## model still matches the bake fingerprint, a hidden Voyager keeps its body,
## and a part color change recolors the body.
##   godot --headless --path . res://tests/blended_body_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const POSES := preload("res://tools/blended_bodies/export_parts.gd")

var _failures := 0


func _ready() -> void:
	# Sculpted meshes (SculptedBody) win over blended bodies; test the bodies alone.
	SculptedBody.enabled = false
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
		BlendedBody.enabled = false
		var plain := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
		BlendedBody.enabled = true
		# Every drawn part (added, moved, turned or resized) is in the
		# fingerprint, so a model change without a rebake shows up here.
		_check(BlendedBody.signature(plain, paths) == mesh.get_meta("signature", ""), "%s model is unchanged since its bake" % id)
		plain.free()
		var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
		add_child(m)
		_check(m.blended != null, "%s attaches its blended body" % id)
		if m.blended == null:
			m.free()
			continue
		_check(m.blended.body.mesh == mesh, "%s baked colors match its parts today (no recolor)" % id)
		var fits := true
		for i in paths.size():
			var n := BlendedBody.find_by_path(m, paths[i])
			if not (n is MeshInstance3D) or n.layers != 0:
				fits = false
				continue
			# Rest pose: the part sits where it sat at bake time.
			var t := BlendedBody.model_xform(m, n)
			if not _same(t, binds[i]):
				fits = false
		_check(fits, "%s body parts resolve, are hidden and match the bake pose" % id)
		for k in 20:
			m.update_state(1.0 / 60.0, 3.8, 3.75, false, false)
		var follows := true
		for i in paths.size():
			var n := BlendedBody.find_by_path(m, paths[i])
			var t := BlendedBody.model_xform(m, n)
			var bt := m.blended.skeleton.get_bone_global_pose(i)
			# A part hidden mid-walk shrinks its bone to nothing on purpose.
			var hid := not BlendedBody.shown_in_model(m, n)
			if not (_same(bt, t) or (hid and bt.origin.distance_to(t.origin) <= 0.002)):
				follows = false
		_check(follows, "%s bones follow their parts while walking" % id)
		m.free()
		var posed := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
		add_child(posed)
		var grow := _worst_stretch(posed, load("res://data/%s.tres" % id))
		_check(grow < 0.25, "%s skin never tears in any pose (worst edge growth %.2f m)" % [id, grow])
		posed.free()
	_recolor_check(ids[0])
	_hidden_check(ids[0])
	_stale_check(ids[0])
	BlendedBody.enabled = false
	var plain := ChampionModel.create(load("res://data/%s.tres" % ids[0]), Color(0.3, 0.55, 1.0))
	BlendedBody.enabled = true
	_check(plain.blended == null, "turning blended bodies off draws the parts")
	plain.free()
	print("RESULT: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## A part whose color changed after the bake (a new card color) pulls the
## body's vertex colors with it.
func _recolor_check(id: String) -> void:
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
	add_child(m)
	var mesh: ArrayMesh = load(BlendedBody.DIR + id + ".res")
	var n: MeshInstance3D = m.blended.parts[0]
	var mat: BaseMaterial3D = n.material_override.duplicate()
	mat.albedo_color = Color(1.0, 0.0, 0.0)
	n.material_override = mat
	var out := BlendedBody._recolored(mesh, id, m.blended.parts)
	var before: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var after: PackedColorArray = out.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
	var moved := 0
	var owned := 0
	var others_same := true
	for v in before.size():
		var w0 := 0.0
		for k in 4:
			if bones[v * 4 + k] == 0:
				w0 += weights[v * 4 + k]
		if w0 > 0.99:
			owned += 1
			if after[v].r > 0.9 and after[v].g < 0.1:
				moved += 1
		elif w0 == 0.0 and not after[v].is_equal_approx(before[v]):
			others_same = false
	_check(out != mesh and owned > 0 and moved == owned, "%s recolors its body when a part's color changes (%d/%d)" % [id, moved, owned])
	_check(others_same, "%s leaves the other parts' colors alone" % id)
	m.free()


## Hiding the whole Voyager (fog, death, stow) keeps the body's shape, so
## it shows whole again even if no pose update runs before (stasis).
func _hidden_check(id: String) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
	holder.add_child(m)
	holder.visible = false
	m.visible = false
	m.update_state(1.0 / 60.0, 0.0, 3.75, false, false)
	var whole := true
	for i in m.blended.parts.size():
		if m.blended.skeleton.get_bone_pose_scale(i).x < 0.01:
			whole = false
	_check(whole, "%s body keeps its shape while the Voyager is hidden" % id)
	holder.free()


## Skins the body the way the GPU does through every pose the bake tool
## plays (idle, walk, attack, each cast, death) and returns the worst growth
## of any triangle edge (m) that also grew past 3x. Weapons, spinning props
## and parts that fly off must not drag the skin with them.
func _worst_stretch(m: ChampionModel, data: ChampionData) -> float:
	var bb: BlendedBody = m.blended
	var arr := (bb.body.mesh as ArrayMesh).surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var B: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var W: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var inv: Array = []
	for i in bb.body.skin.get_bind_count():
		inv.append(bb.body.skin.get_bind_pose(i))
	var L0 := PackedFloat32Array()
	for t in range(0, I.size(), 3):
		for k in 3:
			L0.append(V[I[t + k]].distance_to(V[I[t + (k + 1) % 3]]))
	var worst := 0.0
	var n := 0
	for step in POSES.pose_script():
		POSES._play(m, step, data)
		n += 1
		if n % 2:
			continue
		var M: Array = []
		for i in inv.size():
			M.append(bb.skeleton.get_bone_global_pose(i) * inv[i])
		var P := PackedVector3Array()
		P.resize(V.size())
		for v in V.size():
			var p := Vector3.ZERO
			for k in 4:
				var w := W[v * 4 + k]
				if w > 0.0:
					p += (M[B[v * 4 + k]] * V[v]) * w
			P[v] = p
		var e := 0
		for t in range(0, I.size(), 3):
			for k in 3:
				var l := P[I[t + k]].distance_to(P[I[t + (k + 1) % 3]])
				var g := l - L0[e]
				if l > L0[e] * 3.0 and g > worst:
					worst = g
				e += 1
	return worst


## Same transform: origin, rotation and scale (the basis columns).
func _same(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) <= 0.002 and a.basis.x.distance_to(b.basis.x) <= 0.002 \
		and a.basis.y.distance_to(b.basis.y) <= 0.002 and a.basis.z.distance_to(b.basis.z) <= 0.002


## Turning one part in place changes the fingerprint, so the stale body is
## skipped instead of drawing over the changed part.
func _stale_check(id: String) -> void:
	BlendedBody.enabled = false
	var plain := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
	BlendedBody.enabled = true
	var mesh: ArrayMesh = load(BlendedBody.DIR + id + ".res")
	var paths: PackedStringArray = mesh.get_meta("parts", PackedStringArray())
	var before := BlendedBody.signature(plain, paths)
	var part: MeshInstance3D = BlendedBody.find_by_path(plain, paths[0])
	part.rotate_y(0.3)
	_check(BlendedBody.signature(plain, paths) != before, "%s: turning a replaced part in place marks the body stale" % id)
	var extra := MeshInstance3D.new()
	extra.mesh = BoxMesh.new()
	plain.add_child(extra)
	part.rotate_y(-0.3)
	_check(BlendedBody.signature(plain, paths) != before, "%s: adding a part marks the body stale" % id)
	plain.free()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1
