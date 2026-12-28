extends Node
## Headless test: every sculpted Voyager mesh (art/voyager_meshes/<id>.res,
## built in Blender by tools/voyager_meshes) still fits its Voyager's model
## and moves with it. Checks that the mesh attaches in place of the parts,
## every surface has a material, the parts it
## replaces stop drawing while kept effect parts still draw, each bone
## follows its node, knees bend in the walk, a deep crouch folds the knee
## instead of pushing the foot through the floor, no triangle tears through
## idle, walk, attack, every cast and death, and a change to the model
## script marks the mesh stale.
##   godot --headless --path . res://tests/sculpted_body_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const AnyModel := preload("res://tools/voyager_meshes/any_model.gd")
var _failures := 0


func _ready() -> void:
	var ids: Array = []
	for f in DirAccess.get_files_at(SculptedBody.DIR):
		if f.ends_with(".res"):
			ids.append(f.get_basename())
	_check(not ids.is_empty(), "found %d sculpted meshes" % ids.size())
	_check(_tiny(Basis.from_scale(Vector3.ONE * 0.001), 0.002) and not _tiny(Basis.from_scale(Vector3(0.001, 1, 1)), 0.002),
		"only pieces tiny on every side count as hidden")
	for id in ids:
		_check(ResourceLoader.exists("res://data/%s.tres" % AnyModel.PETS.get(id, id)), "%s has Voyager data" % id)
		var data: ChampionData = AnyModel.data(id)
		var m := AnyModel.create(id, Color(0.3, 0.55, 1.0))
		add_child(m)
		_check(m.sculpted != null, "%s attaches its sculpted mesh" % id)
		if m.sculpted == null:
			m.free()
			continue
		var sb := m.sculpted
		var mesh: ArrayMesh = sb.body.mesh
		var roles: PackedStringArray = mesh.get_meta("roles")
		var all_mats := true
		for s in mesh.get_surface_count():
			all_mats = all_mats and sb.body.get_surface_override_material(s) != null
		_check(all_mats, "%s: all %d surfaces have a material" % [id, roles.size()])
		var shared_ink := 0
		var solid_ghost_ink := 0
		var hull_ink: Material = m.mat_hull.next_pass if m.mat_hull != null else null
		for s in mesh.get_surface_count():
			var sm := sb.body.get_surface_override_material(s) as BaseMaterial3D
			if sm == null or sm.next_pass == null:
				continue
			if sm != m.mat_hull and sm.next_pass == hull_ink:
				shared_ink += 1
			var ghost := Decoy._ghostly(sm)
			if (ghost.next_pass as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				solid_ghost_ink += 1
		_check(shared_ink == 0, "%s: painted surfaces own their ink outline (%d shared)" % [id, shared_ink])
		_check(solid_ghost_ink == 0, "%s: a see-through decoy's ink outline fades too (%d solid)" % [id, solid_ghost_ink])
		var keep: PackedStringArray = mesh.get_meta("keep")
		var drawn_wrong := 0
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if mi == sb.body or _on_prop(m, mi):
				continue
			var kept := BlendedBody.index_path(m, mi) in keep
			if kept != (mi.layers != 0):
				drawn_wrong += 1
		_check(drawn_wrong == 0, "%s: replaced parts hidden, kept effect parts drawn (%d wrong)" % [id, drawn_wrong])
		_follow_check(id, m)
		if m.hips != null:
			_knee_check(id, m)
			_smooth_check(id, m)
		var worst := _worst_stretch(m, data)
		_check(worst < 0.12, "%s: no edge tears through every pose (worst growth %.3f m)" % [id, worst])
		m.free()
		_stale_check(id)
	print("RESULT: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## True for a part of a model carried along with its own NpcSculpt set (Sharkbite's
## Jarvis, javelin and warning fin); npc_sculpt_smoke checks those.
func _on_prop(m: Node, part: Node) -> bool:
	while part != m:
		if part.has_meta("npc_sculpt"):
			return true
		part = part.get_parent()
	return false


## Plain bones sit exactly on the nodes they follow through a walk.
func _follow_check(id: String, m: ChampionModel) -> void:
	for t in 40:
		m.update_state(1.0 / 60.0, 3.8, 3.8, false, false)
	var worst := 0.0
	var ride := 0.0
	var riders := 0
	var sb := m.sculpted
	# Read the tree as the model script left it: kept parts on bent limbs
	# back where the script put them, then moved again after.
	var written: Array[Transform3D] = []
	for k in sb.kept_parts.size():
		written.append(sb.kept_parts[k].transform)
		sb.kept_parts[k].transform = sb.kept_base[k]
	var wants: Array[Transform3D] = []
	for i in sb.drivers.size():
		wants.append(BlendedBody.model_xform(m, sb.drivers[i]))
	var kept_wants: Array[Transform3D] = []
	for k in sb.kept_parts.size():
		kept_wants.append(BlendedBody.model_xform(m, sb.kept_parts[k]))
	for k in sb.kept_parts.size():
		sb.kept_parts[k].transform = written[k]
	var split := 0
	for i in sb.drivers.size():
		if sb.kinds[i] != "":
			continue
		var want := wants[i]
		var got := sb.skeleton.get_bone_global_pose(i)
		if _parked(m, sb, i):
			continue
		var j := sb.limb_of[i]
		if j < 0:
			worst = maxf(worst, want.origin.distance_to(got.origin))
			continue
		# A bone hanging off a bent limb keeps its place on that limb: what
		# it holds stays in the sculpted hand or on the sculpted calf.
		riders += 1
		var limb := BlendedBody.model_xform(m, sb.drivers[j])
		var on: int = j if sb.limb_below[i] == 1 else sb.parent_bone[j]
		var bent := sb.skeleton.get_bone_global_pose(on) if on >= 0 else limb
		var expect := bent * limb.affine_inverse() * want
		ride = maxf(ride, expect.origin.distance_to(got.origin))
		# Everything under one hand or calf rides the same side of the joint,
		# so a long weapon's head stays on its shaft.
		for k in sb.drivers.size():
			if k != i and sb.limb_of[k] == j and sb.drivers[k].is_ancestor_of(sb.drivers[i]) \
					and sb.limb_below[k] != sb.limb_below[i]:
				split += 1
	# Kept parts (drawn by the model) on a bent limb move with it too.
	var kept_off := 0.0
	for k in sb.kept_parts.size():
		var j := sb.kept_limb[k]
		var limb := wants[j]
		var on: int = j if sb.kept_below[k] == 1 else sb.parent_bone[j]
		var bent := sb.skeleton.get_bone_global_pose(on) if on >= 0 else limb
		var expect := bent * limb.affine_inverse() * kept_wants[k]
		var got := BlendedBody.model_xform(m, sb.kept_parts[k])
		kept_off = maxf(kept_off, expect.origin.distance_to(got.origin))
	_check(worst < 0.002, "%s: bones follow their nodes in a walk (off by %.4f m)" % [id, worst])
	_check(ride < 0.002, "%s: what hangs off a bent knee or elbow rides the bend (%d bones, off by %.4f m)" % [id, riders, ride])
	_check(split == 0, "%s: a held prop's bones all ride the same side of the joint (%d split)" % [id, split])
	_check(kept_off < 0.002, "%s: kept parts on a bent limb ride the bend (%d parts, off by %.4f m)" % [id, sb.kept_parts.size(), kept_off])
	# Through a walk and every cast, a plain bone keeps its place against the
	# nearest plain bone above it (a lantern stays on its staff's tip).
	var torn := 0.0
	var plays: Array = [["", 3.8]]
	for kind in ["q", "w", "e", "r"]:
		plays.append([kind, 0.0])
	for play in plays:
		if play[0] != "":
			m.on_cast(play[0])
		for t in 30:
			m.update_state(1.0 / 60.0, play[1], 3.8, false, false)
			torn = maxf(torn, _chain_gap(m, sb))
	_check(torn < 0.002, "%s: props on props stay together on a bent limb (off by %.4f m)" % [id, torn])


## True for a hidden or shrunk piece: it waits inside the body, drawn as nothing.
static func _parked(m: ChampionModel, sb: SculptedBody, i: int) -> bool:
	return _tiny(sb.skeleton.get_bone_global_pose(i).basis, 0.002) \
		and (not sb.drivers[i].is_visible_in_tree() or _tiny(BlendedBody.model_xform(m, sb.drivers[i]).basis, 0.021))


## Small along every axis: a thin plate still shows and has to stay in place.
static func _tiny(b: Basis, size: float) -> bool:
	return maxf(b.x.length(), maxf(b.y.length(), b.z.length())) < size


## Worst gap between where a plain bone sits against the nearest plain bone
## above it on the same bent limb, and where its node sits against that node.
static func _chain_gap(m: ChampionModel, sb: SculptedBody) -> float:
	var worst := 0.0
	for i in sb.drivers.size():
		if sb.kinds[i] != "" or sb.limb_of[i] < 0 or _parked(m, sb, i):
			continue
		var p := -1
		var a := sb.drivers[i].get_parent()
		while a != null and a != m and p < 0:
			for k in sb.drivers.size():
				if sb.kinds[k] == "" and sb.drivers[k] == a and sb.limb_of[k] == sb.limb_of[i]:
					p = k
			a = a.get_parent()
		if p < 0 or _parked(m, sb, p):
			continue
		var want := BlendedBody.model_xform(m, sb.drivers[p]).affine_inverse() * BlendedBody.model_xform(m, sb.drivers[i])
		var got := sb.skeleton.get_bone_global_pose(p).affine_inverse() * sb.skeleton.get_bone_global_pose(i)
		worst = maxf(worst, want.origin.distance_to(got.origin))
	return worst


## Walking bends the knees; sinking the hips folds them so the ankle stays
## above the floor.
func _knee_check(id: String, m: ChampionModel) -> void:
	var sb := m.sculpted
	var shin := sb.kinds.find("shin")
	if shin < 0:
		return
	var most := 0.0
	for t in 90:
		m.update_state(1.0 / 60.0, 3.8, 3.8, false, false)
		var leg := BlendedBody.model_xform(m, sb.drivers[shin])
		var got := sb.skeleton.get_bone_global_pose(shin)
		most = maxf(most, leg.basis.get_rotation_quaternion().angle_to(got.basis.get_rotation_quaternion()))
	_check(most > 0.3, "%s: the knee bends as the foot lifts (%.2f rad)" % [id, most])
	for t in 60:
		m.update_state(1.0 / 60.0, 0.0, 3.8, false, false)
	m.hips.position.y -= 0.3
	sb.sync()
	var ankle := sb.skeleton.get_bone_global_pose(shin) * sb.foot_at[shin]
	_check(ankle.y >= sb.foot_rest_y[shin] - SculptedBody.SINK_FREE - SculptedBody.SINK_GIVE - 0.002, "%s: a deep crouch keeps the ankle above the floor (%.3f)" % [id, ankle.y])
	m.update_state(1.0 / 60.0, 0.0, 3.8, false, false)


## Knees never pop: at 60 frames a second through idle breathing, a walk
## and casts, no knee turns more in one frame than the step lift alone turns
## it (the lift follows the foot node smoothly) plus what the crouch fold may
## change in a frame (SculptedBody.TIP_RATE), and standing still leaves the
## knees straight.
func _smooth_check(id: String, m: ChampionModel) -> void:
	var sb := m.sculpted
	var shins: Array[int] = []
	for i in sb.kinds.size():
		if sb.kinds[i] == "shin":
			shins.append(i)
	if shins.is_empty():
		return
	var last: Array[float] = []
	last.resize(sb.drivers.size())
	var last_step: Array[float] = []
	last_step.resize(sb.drivers.size())
	var worst := 0.0
	var idle_most := 0.0
	# 4 s idle, 4 s walk, then each cast while standing.
	var plan: Array = []
	for t in 240:
		plan.append(["idle", ""])
	for t in 240:
		plan.append(["walk", ""])
	for kind in ["q", "w", "e", "r"]:
		for t in 60:
			plan.append(["idle", kind if t == 0 else ""])
	# The idle window checks breathing alone: a motion style's idle
	# flourish (MotionStyle) may bend the knees on purpose (settle, hunch),
	# so it is off until the walk starts; pops are still checked after.
	var fidget := ""
	if m.motion != null:
		fidget = m.motion.fidget
		m.motion.fidget = ""
	for f in plan.size():
		var step: Array = plan[f]
		if f == 240 and m.motion != null:
			m.motion.fidget = fidget
		if step[1] != "":
			m.on_cast(step[1])
		var speed := 3.8 if step[0] == "walk" else 0.0
		m.update_state(1.0 / 60.0, speed, 3.8, false, false)
		for i in shins:
			var bend := _knee_angle(sb, i)
			var step_bend := _step_bend(m, sb, i)
			# The first half second settles the crouch left by _knee_check.
			if f > 30 and not (f == 240 or f == 480):
				worst = maxf(worst, absf(bend - last[i]) - absf(step_bend - last_step[i]))
			if f >= 60 and f < 240:
				idle_most = maxf(idle_most, bend - step_bend)
			last[i] = bend
			last_step[i] = step_bend
	var cap := SculptedBody.TIP_RATE / 60.0 + 0.005
	_check(worst < cap, "%s: knees never pop in one frame (worst %.3f rad, cap %.3f)" % [id, worst, cap])
	_check(idle_most < 0.05, "%s: idle breathing keeps the knees straight (%.3f rad)" % [id, idle_most])


## The knee bend that the foot's step lift alone gives shin bone `i`.
static func _step_bend(m: ChampionModel, sb: SculptedBody, i: int) -> float:
	if m.foot_lift <= 0.001:
		return 0.0
	return SculptedBody.KNEE_STEP * clampf(sb.drivers[i].position.y / maxf(m.foot_lift, 0.05), 0.0, 1.0)


## How far shin bone `i` is turned from the leg node it follows (radians).
static func _knee_angle(sb: SculptedBody, i: int) -> float:
	var leg := BlendedBody.model_xform(sb.model, sb.drivers[i])
	var got := sb.skeleton.get_bone_global_pose(i)
	return leg.basis.get_rotation_quaternion().angle_to(got.basis.get_rotation_quaternion())


## Plays the pose script and returns the worst growth (m) of any triangle
## edge that also grew past 3x its rest length. Skin on a bone whose node
## the model scales on purpose (vent flames, a swelling ring) may stretch.
func _worst_stretch(m: ChampionModel, data: ChampionData) -> float:
	var sb := m.sculpted
	# A private copy: reading arrays back from the drawn mesh upsets the
	# headless renderer's materials.
	var mesh: ArrayMesh = ResourceLoader.load(SculptedBody.DIR + m.voyager_id + ".res", "", ResourceLoader.CACHE_MODE_IGNORE)
	var inv: Array = []
	for i in sb.body.skin.get_bind_count():
		inv.append(sb.body.skin.get_bind_pose(i))
	var surfs := []
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		surfs.append([arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_BONES], arr[Mesh.ARRAY_WEIGHTS], arr[Mesh.ARRAY_INDEX]])
	var worst := 0.0
	var n := 0
	var scaled := {}
	# Per surface, the edges off scaled bones: vertex a, vertex b and rest
	# length. Listed again whenever another bone turns out scaled.
	var edges := []
	var listed := -1
	for step in _pose_script():
		_play(m, step, data)
		for i in sb.drivers.size():
			var sc := BlendedBody.model_xform(m, sb.drivers[i]).basis.get_scale()
			if BlendedBody.shown_in_model(m, sb.drivers[i]) and (sc - Vector3.ONE).length() > 0.05:
				scaled[i] = true
		n += 1
		if n % 3:
			continue
		if listed != scaled.size():
			listed = scaled.size()
			edges = surfs.map(func(sf: Array) -> Array: return _edges(sf[0], sf[1], sf[2], sf[3], scaled))
		var M: Array = []
		for i in inv.size():
			M.append(sb.skeleton.get_bone_global_pose(i) * inv[i])
		for s in surfs.size():
			var V: PackedVector3Array = surfs[s][0]
			var B: PackedInt32Array = surfs[s][1]
			var W: PackedFloat32Array = surfs[s][2]
			var P := PackedVector3Array()
			P.resize(V.size())
			for v in V.size():
				var p := Vector3.ZERO
				for k in 4:
					var w := W[v * 4 + k]
					if w > 0.0:
						p += (M[B[v * 4 + k]] * V[v]) * w
				P[v] = p
			var from: PackedInt32Array = edges[s][0]
			var to: PackedInt32Array = edges[s][1]
			var rest: PackedFloat32Array = edges[s][2]
			for e in from.size():
				var l := P[from[e]].distance_to(P[to[e]])
				if l > rest[e] * 3.0:
					worst = maxf(worst, l - rest[e])
	return worst


## Every triangle edge (once each) with no weight on a scaled bone at either
## end, as [first vertices, second vertices, rest lengths].
static func _edges(V: PackedVector3Array, B: PackedInt32Array, W: PackedFloat32Array, I: PackedInt32Array, scaled: Dictionary) -> Array:
	var off := PackedByteArray()
	off.resize(V.size())
	for v in V.size():
		for k in 4:
			if W[v * 4 + k] > 0.0 and scaled.has(B[v * 4 + k]):
				off[v] = 1
	var seen := {}
	var from := PackedInt32Array()
	var to := PackedInt32Array()
	var rest := PackedFloat32Array()
	for t in range(0, I.size(), 3):
		for k in 3:
			var a := I[t + k]
			var b := I[t + (k + 1) % 3]
			var key := Vector2i(mini(a, b), maxi(a, b))
			if off[a] or off[b] or seen.has(key):
				continue
			seen[key] = true
			from.append(a)
			to.append(b)
			rest.append(V[a].distance_to(V[b]))
	return [from, to, rest]


## Adding a part to the model marks the mesh stale, and a stale mesh is
## skipped (the parts draw).
func _stale_check(id: String) -> void:
	SculptedBody.enabled = false
	var plain := AnyModel.create(id, Color(0.3, 0.55, 1.0))
	SculptedBody.enabled = true
	var mesh: ArrayMesh = load(SculptedBody.DIR + id + ".res")
	var bones: PackedStringArray = SculptedBody.followed_paths(mesh.get_meta("bones"))
	var before := SculptedBody.signature(plain, bones)
	_check(SculptedBody.matches(mesh.get_meta("signature"), plain, bones), "%s: the model still matches its mesh" % id)
	# Windows and Linux disagree on 0 or minus 0 (Spall drew without his mesh).
	_check(before == SculptedBody._no_minus_zero(SculptedBody._described(plain, bones).replace(" 0.000,", " -0.000,")).md5_text(),
		"%s: a minus zero does not make the mesh stale" % id)
	var extra := MeshInstance3D.new()
	extra.mesh = BoxMesh.new()
	plain.add_child(extra)
	_check(SculptedBody.signature(plain, bones) != before, "%s: adding a part marks the mesh stale" % id)
	_check(SculptedBody.attach(plain, id) == null, "%s: a stale mesh is not attached" % id)
	plain.free()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


## The poses: each entry is [event, frames, speed, winding]. Each entry is
## one sample, taken after its frames at 30 fps. Long idle catches props that
## spin; casts and death catch weapons that swing loose or drop.
static func _pose_script() -> Array:
	var steps: Array = []
	for i in 30:
		steps.append(["", 10, 0.0, false])
	for i in 8:
		steps.append(["", 4, 3.8, false])
	# CQ..CR: second-form casts (Zerus condensed, Sharkbite's Jarvis).
	for ev in ["attack", "Q", "W", "E", "R", "CQ", "CW", "CE", "CR"]:
		steps.append(["", 6, 0.0, true])
		steps.append([ev, 1, 0.0, false])
		for i in 14:
			steps.append(["", 3, 0.0, false])
	steps.append(["death", 1, 0.0, false])
	for i in 12:
		steps.append(["", 5, 0.0, false])
	return steps


static func _play(m: ChampionModel, step: Array, data: ChampionData) -> void:
	match step[0]:
		"attack": m.on_attack()
		"death": m.on_death()
		"": pass
		_:
			# Cast the way Champion does: the key picks the model's pose, the
			# ability's kind sets how long it plays.
			var key: String = step[0]
			var slot := "QWER".find(key.right(1))
			var a = data.abilities[slot] if slot < data.abilities.size() else null
			m.cast_key = key
			m.on_cast(a.kind if a is AbilityData else "")
	for f in step[1]:
		m.update_state(1.0 / 30.0, step[2], 3.75, step[3], false)
