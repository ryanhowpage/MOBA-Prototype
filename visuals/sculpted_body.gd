class_name SculptedBody
extends RefCounted
## Sculpted Voyager meshes (visual overhaul Phase 3, Dec 2026): a Voyager
## modeled as real meshes in Blender (tools/voyager_meshes) instead of a
## stack of primitive parts. The mesh is skinned to the model's own joints,
## so the model script keeps animating it exactly as before: every bone
## follows a node of the model (a joint pivot such as `arm_l`, or a part such
## as a spinning spool), and the original parts stop drawing. On top of that
## it adds the joints the parts never had: knees that bend as a foot lifts
## and when the hips sink below the legs, and elbows that relax when the arm
## hangs. Glowing parts use the model's own materials, so its glow animation,
## team light and death fade carry over. Presentation only.
##
## A mesh lives in res://art/voyager_meshes/<voyager id>.res: an ArrayMesh
## with bone indices and weights, one surface per material role, and
## metadata:
##   "bones":  one Dictionary per bone: "path" (the node it follows),
##             "bind" (that node's model-space rest transform), "kind" (""
##             for a plain follower, "thigh", "shin", "upper", "fore") and
##             for joints "at" (the knee or elbow, model space at rest) and
##             "foot" (the ankle, for shins), and optionally "floor" (the
##             ankle's standing height, for a model whose rest pose kneels or
##             sits so its rest ankle is off the floor; default foot.y).
##   "roles":  each surface's material: "hull", "trim", "tint", "core",
##             "team", "paint2", "accent", "var:<name>" or "var:<name>[i]" (a
##             material the model keeps in a variable), "rgb:RRGGBB" (a matte
##             color), "glow:RRGGBB" (a light of its own), "ghost:RRGGBB" (one
##             you can see through), "glass:RRGGBB" (clear glass); "+ink" adds
##             the ink outline, "+metal" a metal finish, "+bright" lifts a
##             color that has to stay clear on a dark map (toy yellow).
##   "keep":   paths of the model's mesh parts that keep drawing (effects
##             such as Chorus's sound rings); every other part is hidden.
##   "signature": SculptedBody.signature() of the model it was built for.

const DIR := "res://art/voyager_meshes/"
## Bodies of higher tier skins are in DIR/skins, named by skin id.
## Off draws every Voyager from its parts again (comparisons, tests).
static var enabled := true

## Knee bend (radians) with a foot at the top of its step.
const KNEE_STEP := 0.85
## How far (m) the ankle may sink below its rest height before a crouch bends
## the knee (covers the idle breathing bob), and how much more it gives as the
## crouch eases in.
const SINK_FREE := 0.014
const SINK_GIVE := 0.01
## How fast (radians a second) the crouch fold may change, so a one-frame dip
## of the hips in a gait doesn't twitch the knees.
const TIP_RATE := 3.0
## Elbow bend (radians) with the arm hanging, and the extra on a forward swing.
const ELBOW_REST := 0.22
const ELBOW_SWING := 0.3

var model: ChampionModel
var skeleton: Skeleton3D
var body: MeshInstance3D
## Per bone: the node it follows, its kind and joint points in that node's
## rest space.
var drivers: Array[Node3D] = []
var kinds: PackedStringArray = []
var joint_at: Array[Vector3] = []
var foot_at: Array[Vector3] = []
## Index of each shin's thigh (and each forearm's upper arm), -1 otherwise.
var parent_bone: PackedInt32Array = []
## For a plain bone on a node under a leg or arm with a knee or elbow (a
## held weapon, a hand, a calf piston): that limb's shin or forearm bone,
## else -1. `limb_below` says whether it sits past the joint (rides the
## shin or forearm) or above it (rides the thigh or upper arm).
var limb_of: PackedInt32Array = []
var limb_below: PackedByteArray = []
## Kept mesh parts (drawn by the model, not the mesh) under a bending limb:
## sync() moves them by the same bend so they stay on the sculpted hand or
## calf. `kept_base` is the part's own transform before that move (what the
## model script last set), `kept_written` what sync() wrote over it.
var kept_parts: Array[Node3D] = []
var kept_limb: PackedInt32Array = []
var kept_below: PackedByteArray = []
var kept_base: Array[Transform3D] = []
var kept_written: Array[Transform3D] = []
var hidden_parts: Array[MeshInstance3D] = []
## Draws the surfaces in one go (matches only), or null: body.mesh and its
## materials are then the joined ones. Use painted_mesh() and paint() for those
## of each role.
var merged: MergedBody
## Every mesh part the model itself is made of, hidden or kept.
var _own_parts: Array[MeshInstance3D] = []
## The mesh's own lights ("glow:" and "ghost:"), which go out with the model.
var lights: Array[StandardMaterial3D] = []
## How straight (0..1) an arm is held whatever its angle: node -> share. GunAim
## sets it for an arm that aims, so the gun doesn't dip with the elbow.
var stiff: Dictionary = {}
## Rest ankle height (model space) per shin bone: the floor the crouch fit
## keeps it above.
var foot_rest_y: PackedFloat32Array = []
## The crouch fold each shin bone has now, and the model time it was set.
var _tip: PackedFloat32Array = []
var _tip_time := -1.0
## Node -> its _limb_for(), for drawn_xform().
var _limb_cache := {}
## Bones whose share of the mesh is not drawn (stop_drawing).
var _off := {}
## Every pivot is hidden or shrunk to a point, and the mesh with them.
var _gone := false
## The nodes the bones follow and everything between them and the model, each
## after its parent, so one pass places them all (bones share most of the way
## up). `_chain_up` is each node's parent in the list (-1: the model itself),
## `_driver_at` each bone's node.
var _chain: Array[Node3D] = []
var _chain_up: PackedInt32Array = []
var _driver_at: PackedInt32Array = []
## The shin and the forearm bones.
var _shins: PackedInt32Array = []
var _fores: PackedInt32Array = []
## What _sync_bones works out each time: every node of the chain placed and
## shown, every bone, and the bend of each limb.
var _placed: Array[Transform3D] = []
var _shown: PackedByteArray = []
var _xf: Array[Transform3D] = []
var _bends := {}


## A fingerprint of the model: every node's path and class, every mesh
## part's mesh type and size, and the rest transform of every node a bone
## follows. A model script that adds, removes or moves parts changes it, and
## the stale mesh is skipped (the parts draw) until it is rebuilt.
static func signature(m: Node3D, followed: PackedStringArray) -> String:
	return _no_minus_zero(_described(m, followed)).md5_text()


## True when `stored`, a mesh's own fingerprint, is this model's. Meshes built
## before December 21, 2026 stored it with minus zeros left in.
static func matches(stored: String, m: Node3D, followed: PackedStringArray) -> bool:
	var text := _described(m, followed)
	return stored == _no_minus_zero(text).md5_text() or stored == text.md5_text()


## A turn that comes out as nothing can be 0 or minus 0, and Windows and Linux
## don't agree on which, so a mesh built on one was refused on the other.
static func _no_minus_zero(text: String) -> String:
	return text.replace("-0.000", "0.000")


static func _described(m: Node3D, followed: PackedStringArray) -> String:
	var lines := PackedStringArray()
	for n in m.find_children("*", "Node3D", true, false):
		if n.name == "SculptedSkeleton" or n.name == "SculptedBody" or n.is_in_group(AfterImages.GROUP):
			continue
		# Particle emitters come and go with the effects setting (none on a
		# headless run), and are not part of the body.
		if n is CPUParticles3D or n is GPUParticles3D or n is ModelFx or n.get_parent() is ModelFx:
			continue
		# What a skin brings out for its recall (SkinProps) hangs on the model
		# only after its mesh does.
		if str(m.get_path_to(n)).begins_with("Prop_"):
			continue
		var path := BlendedBody.index_path(m, n)
		var line := "%s %s" % [path, n.get_class()]
		if n is MeshInstance3D and n.mesh != null:
			line += " %s %s" % [n.mesh.get_class(), BlendedBody._r(n.mesh.get_aabb().size)]
		if path in followed:
			var t := BlendedBody.model_xform(m, n)
			line += " %s %s %s %s" % [BlendedBody._r(t.basis.x), BlendedBody._r(t.basis.y), BlendedBody._r(t.basis.z), BlendedBody._r(t.origin)]
		lines.append(line)
	return "\n".join(lines)


static func has_mesh(id: String) -> bool:
	return enabled and id != "" and ResourceLoader.exists(DIR + id + ".res")


static func followed_paths(bones: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for b in bones:
		if not out.has(str(b["path"])):
			out.append(str(b["path"]))
	return out


## Swaps the model's parts for its sculpted mesh. Returns null (and changes
## nothing) when there is no mesh or the model no longer matches it. `was` is
## the body it takes over from (a skin changing form): the model is in the
## middle of a pose then, and has more on it than its own parts.
static func attach(m: ChampionModel, id: String, was: SculptedBody = null) -> SculptedBody:
	if not has_mesh(id):
		return null
	var mesh: ArrayMesh = load(DIR + id + ".res")
	var bones: Array = mesh.get_meta("bones", [])
	var roles: PackedStringArray = mesh.get_meta("roles", PackedStringArray())
	if bones.is_empty() or roles.size() != mesh.get_surface_count():
		return null
	if was == null and not matches(mesh.get_meta("signature", ""), m, followed_paths(bones)):
		push_warning("SculptedBody: %s model changed since its mesh was built; rebuild it" % id)
		return null
	var sb := SculptedBody.new()
	sb.model = m
	var skin := Skin.new()
	sb.skeleton = Skeleton3D.new()
	sb.skeleton.name = "SculptedSkeleton"
	for i in bones.size():
		var b: Dictionary = bones[i]
		var n := BlendedBody.find_by_path(m, str(b["path"]))
		if not (n is Node3D):
			push_warning("SculptedBody: %s no longer matches its model; rebuild it" % id)
			return null
		var bind: Transform3D = b["bind"]
		sb.drivers.append(n)
		sb.kinds.append(str(b.get("kind", "")))
		var inv := bind.affine_inverse()
		sb.joint_at.append(inv * (b.get("at", Vector3.ZERO) as Vector3))
		sb.foot_at.append(inv * (b.get("foot", Vector3.ZERO) as Vector3))
		sb.foot_rest_y.append(float(b.get("floor", (b.get("foot", Vector3.ZERO) as Vector3).y)))
		sb.skeleton.add_bone("b%d" % i)
		skin.add_bind(i, inv)
	# Each shin's thigh and each forearm's upper arm: the bone before it on
	# the same node.
	for i in bones.size():
		var p := -1
		if sb.kinds[i] == "shin" or sb.kinds[i] == "fore":
			var want := "thigh" if sb.kinds[i] == "shin" else "upper"
			for j in bones.size():
				if sb.kinds[j] == want and sb.drivers[j] == sb.drivers[i]:
					p = j
		sb.parent_bone.append(p)
	# Plain bones on nodes under a bending limb ride the bend, so props held
	# in a hand or strapped to a calf stay on the sculpted limb.
	for i in bones.size():
		var lb := [-1, 0]
		if sb.kinds[i] == "":
			lb = sb._limb_for(sb.drivers[i])
		sb.limb_of.append(lb[0])
		sb.limb_below.append(lb[1])
	m.add_child(sb.skeleton)
	sb.body = MeshInstance3D.new()
	sb.body.name = "SculptedBody"
	sb.body.mesh = mesh
	sb.body.skin = skin
	for s in roles.size():
		sb.body.set_surface_override_material(s, material(m, roles[s]))
		if roles[s].begins_with("glow:") or roles[s].begins_with("ghost:"):
			sb.lights.append(sb.body.get_surface_override_material(s))
	sb.skeleton.add_child(sb.body)
	sb.body.skeleton = NodePath("..")
	var keep: PackedStringArray = mesh.get_meta("keep", PackedStringArray())
	var kept: Array[Node] = []
	if was != null:
		was.unbend()
		sb._own_parts = was._own_parts
	else:
		sb._own_parts.assign(m.find_children("*", "MeshInstance3D", true, false))
		sb._own_parts.erase(sb.body)
	for mi in sb._own_parts:
		if BlendedBody.index_path(m, mi) in keep:
			show_part(mi)
			ArtDirection.add_lods(mi.mesh)
			kept.append(mi)
			continue
		# Keep the node (it may drive a bone) but stop drawing it.
		(mi as MeshInstance3D).set_layer_mask(0)
		mi.set_notify_transform(false)
		sb.hidden_parts.append(mi)
	# Kept parts under a bending limb ride the bend like the bones do. A part
	# under another such part already moves with it.
	for mi in kept:
		var lb := sb._limb_for(mi)
		if lb[0] < 0:
			continue
		var nested := false
		var a: Node = mi.get_parent()
		while a != null and a != sb.drivers[lb[0]] and not nested:
			nested = a in kept
			a = a.get_parent()
		if nested:
			continue
		sb.kept_parts.append(mi)
		sb.kept_limb.append(lb[0])
		sb.kept_below.append(lb[1])
		sb.kept_base.append((mi as Node3D).transform)
		sb.kept_written.append((mi as Node3D).transform)
	sb.sync()
	return sb


## The mesh with one surface per role, joined or not.
func painted_mesh() -> ArrayMesh:
	return merged.mesh if merged != null else body.mesh as ArrayMesh


## The material of role surface `s`, which the model may animate.
func paint(s: int) -> Material:
	return merged.paints[s] if merged != null else body.get_surface_override_material(s)


## Shows colors a script has just changed on the body's own paint.
func repaint() -> void:
	if merged != null:
		merged.repaint()


## Draws a part attach() hid again. Hidden, the renderer isn't told where it
## moves.
static func show_part(mi: MeshInstance3D) -> void:
	mi.set_layer_mask(1)
	if not mi.is_transform_notification_enabled():
		mi.set_notify_transform(true)
		if mi.is_inside_tree():
			mi.notification(Node3D.NOTIFICATION_TRANSFORM_CHANGED)


## [shin or forearm bone, 1 if past the joint else 0] for node `n` under a
## bending limb, or [-1, 0]. Which side of the joint is decided by the node
## hanging straight off the limb's own node (a hand, a calf piston) so that
## everything held in that hand moves together, however long the weapon.
func _limb_for(n: Node) -> Array:
	var prev := n
	var a := n.get_parent()
	while a != null and a != model:
		for k in drivers.size():
			if (kinds[k] == "shin" or kinds[k] == "fore") and drivers[k] == a:
				var rel := BlendedBody.model_xform(a as Node3D, prev)
				return [k, 1 if rel.origin.y < joint_at[k].y else 0]
		prev = a
		a = a.get_parent()
	return [-1, 0]


## The material for surface role `role` on model `m`.
static func material(m: ChampionModel, role: String) -> Material:
	var bits := role.split("+")
	var base := bits[0]
	var mat: Material = null
	var shared := false
	if base in ["hull", "trim", "tint", "core", "team"]:
		mat = m.get("mat_" + base)
		shared = true
	elif base == "paint2":
		mat = m.paint2()
	elif base == "accent":
		mat = m.accent_mat()
	elif base.begins_with("var:"):
		var name := base.substr(4)
		var idx := -1
		if name.ends_with("]"):
			idx = int(name.get_slice("[", 1).trim_suffix("]"))
			name = name.get_slice("[", 0)
		var v = m.get(name)
		if idx < 0:
			mat = v as Material
		elif v is Array and idx < v.size():
			mat = v[idx] as Material
		shared = true
	elif base.begins_with("glow:"):
		mat = DarkRelay.glow_mat(Color(base.substr(5)), ArtDirection.CORE_ENERGY)
	elif base.begins_with("ghost:"):
		mat = DarkRelay.glow_mat(Color(Color(base.substr(6)), 0.4), 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif base.begins_with("glass:"):
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(Color(base.substr(6)), 0.2)
		mat.roughness = 0.15
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return mat
	elif base.begins_with("rgb:"):
		mat = ArtDirection.trim_mat(Color(base.substr(4)))
		(mat as StandardMaterial3D).metallic = 0.05
		(mat as StandardMaterial3D).roughness = 0.6
	if not (mat is StandardMaterial3D):
		return mat
	var sm: StandardMaterial3D = mat
	# Glowing and animated materials are shared as they are (their energy is
	# driven by the model). Painted ones get a copy that shades by the baked
	# ambient occlusion in the vertex colors; so does a model's own unlit paint
	# material given as `var:<name>+ao` (one the script never changes).
	if not sm.emission_enabled and (not base.begins_with("var:") or "ao" in bits):
		if shared:
			sm = sm.duplicate()
			if sm.next_pass != null:
				sm.next_pass = sm.next_pass.duplicate()
		sm.vertex_color_use_as_albedo = true
		sm.vertex_color_is_srgb = true
		if "metal" in bits:
			sm.metallic = 0.3
			sm.roughness = 0.38
		if "bright" in bits:
			sm.albedo_color = Color(sm.albedo_color * 1.25, 1.0)
		if "ink" in bits and sm.next_pass == null:
			ArtDirection.add_ink(sm)
	return sm


## Moves every bone onto the node it follows, then bends the knees and
## elbows (and carries what hangs off the bent limbs along). A hidden node
## shrinks its bone so its share of the mesh hides too.
func sync() -> void:
	# Kept parts go back to where the model script put them before anything
	# reads the tree (a changed transform means the script moved it).
	for k in kept_parts.size():
		var part := kept_parts[k]
		if not is_instance_valid(part):
			continue
		if not part.transform.is_equal_approx(kept_written[k]):
			kept_base[k] = part.transform
		part.transform = kept_base[k]
	_sync_bones()
	if merged != null:
		merged.update()


## Puts kept parts back where the model script left them (undoing the bend
## sync() gave them), so a script that nudges a part (rotation.y += ...)
## builds on its own pose. ChampionModel calls this before it poses.
func unbend() -> void:
	for k in kept_parts.size():
		var part := kept_parts[k]
		if is_instance_valid(part) and part.transform.is_equal_approx(kept_written[k]):
			part.transform = kept_base[k]
			kept_written[k] = kept_base[k]


## Where the mesh draws node `n` (a hand, or what it holds) for the pose set
## right now, in model space: past a bent elbow that isn't the node's own place.
func drawn(n: Node3D) -> Transform3D:
	var at := BlendedBody.model_xform(model, n)
	var lb := _limb_for(n)
	if lb[0] < 0 or lb[1] == 0 or kinds[lb[0]] != "fore":
		return at
	var arm := BlendedBody.model_xform(model, drivers[lb[0]])
	return arm * _bend_local(lb[0], _elbow(drivers[lb[0]])) * arm.affine_inverse() * at


## Lists the nodes the bones hang from (_chain).
func _build_chain() -> void:
	var at := {}
	for d in drivers:
		var way: Array[Node3D] = []
		var n: Node = d
		while n != model and n is Node3D and not at.has(n):
			way.push_front(n)
			n = n.get_parent()
		for w in way:
			at[w] = _chain.size()
			_chain.append(w)
			_chain_up.append(at.get(w.get_parent(), -1))
		_driver_at.append(at[d])
	_placed.resize(_chain.size())
	_shown.resize(_chain.size())
	_xf.resize(drivers.size())
	for i in kinds.size():
		if kinds[i] == "shin":
			_shins.append(i)
		elif kinds[i] == "fore":
			_fores.append(i)


func _sync_bones() -> void:
	if _driver_at.size() != drivers.size():
		_build_chain()
	for c in _chain.size():
		var n := _chain[c]
		var up := _chain_up[c]
		if up < 0:
			_placed[c] = n.transform
			_shown[c] = 1 if n.visible else 0
		else:
			_placed[c] = _placed[up] * n.transform
			_shown[c] = 1 if _shown[up] and n.visible else 0
	var xf := _xf
	for i in drivers.size():
		xf[i] = _placed[_driver_at[i]]
	var straight := xf.duplicate()
	# Joints: shins (with their thighs) first, then forearms off their arms.
	for i in _shins:
		var leg := xf[i]
		var bend := _knee(i, leg)
		if parent_bone[i] >= 0:
			xf[parent_bone[i]] = leg * bend[0]
		xf[i] = leg * bend[0] * _bend_local(i, bend[1])
	_tip_time = model.time
	for i in _fores:
		var up: Transform3D = xf[parent_bone[i]] if parent_bone[i] >= 0 else xf[i]
		xf[i] = up * _bend_local(i, _elbow(drivers[i]))
	# What hangs from a limb takes the limb's whole bend, worked out once for
	# each side of its joint.
	_bends.clear()
	for i in limb_of.size():
		var j := limb_of[i]
		if j < 0:
			continue
		var side := j * 2 + limb_below[i]
		if not _bends.has(side):
			var ride: Transform3D = xf[j]
			if limb_below[i] == 0:
				ride = xf[parent_bone[j]] if parent_bone[j] >= 0 else straight[j]
			_bends[side] = ride * straight[j].affine_inverse()
		xf[i] = _bends[side] * xf[i]
	for k in kept_parts.size():
		var part := kept_parts[k]
		if not is_instance_valid(part):
			continue
		var j := kept_limb[k]
		var ride: Transform3D = xf[j]
		if kept_below[k] == 0:
			ride = xf[parent_bone[j]] if parent_bone[j] >= 0 else straight[j]
		var up := BlendedBody.model_xform(model, part.get_parent())
		part.transform = up.affine_inverse() * ride * straight[j].affine_inverse() * up * kept_base[k]
		kept_written[k] = part.transform
	var any := false
	var all_enabled := _off.is_empty()
	var parked := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO)
	var anchor_set := false
	for i in xf.size():
		var t := xf[i]
		var drawn := _shown[_driver_at[i]] == 1 and (all_enabled or not _off.has(i))
		# Only inspect individual axes for nearly collapsed transforms.
		if drawn and absf(t.basis.determinant()) >= 0.000008:
			skeleton.set_bone_pose(i, t)
			any = true
			continue
		# Ink has a fixed width. Hide tiny pieces inside the body while
		# preserving thin parts that still extend along another axis.
		if not drawn or (t.basis.x.length_squared() < 0.0004 and t.basis.y.length_squared() < 0.0004 \
				and t.basis.z.length_squared() < 0.0004):
			if not anchor_set:
				parked.origin = model.hips.position if model.hips != null else xf[0].origin
				anchor_set = true
			skeleton.set_bone_pose(i, parked)
			continue
		any = true
		if t.basis.determinant() != 0.0:
			skeleton.set_bone_pose(i, t)
			continue
		var s := t.basis.get_scale()
		skeleton.set_bone_pose_position(i, t.origin)
		# A part shrunk to nothing has no rotation left to read.
		if s != Vector3.ZERO:
			skeleton.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_scale(i, s)
	# With every pivot hidden, or shrunk to a point, nothing may be left: the
	# outline doesn't shrink with the mesh and would show as a black dot.
	if any == _gone:
		_gone = not any
		body.visible = any


## Hides the share of the mesh that follows node `n`, or a node under it, for
## good: ModelFx draws something real in its place.
func stop_drawing(n: Node3D) -> void:
	for i in drivers.size():
		if drivers[i] == n or n.is_ancestor_of(drivers[i]):
			_off[i] = true


## Where node `n` is drawn, in the model's space: its own transform, carried
## along by the bend of the arm or leg it hangs from. sync() has already bent a
## kept part, and so whatever hangs from one.
func drawn_xform(n: Node3D) -> Transform3D:
	var t := BlendedBody.model_xform(model, n)
	if not _limb_cache.has(n):
		var bent := kept_parts.any(func(p: Node3D) -> bool: return p == n or p.is_ancestor_of(n))
		_limb_cache[n] = [-1, 0] if bent else _limb_for(n)
	var j: int = _limb_cache[n][0]
	if j < 0:
		return t
	if _limb_cache[n][1] == 0:
		if parent_bone[j] < 0:
			return t
		j = parent_bone[j]
	var ride := Transform3D(Basis(skeleton.get_bone_pose_rotation(j)), skeleton.get_bone_pose_position(j))
	return ride * BlendedBody.model_xform(model, drivers[j]).orthonormalized().affine_inverse() * t


## A turn of `angle` about the joint of bone `i` (around the node's X axis),
## in the node's rest space. Positive swings the lower limb back.
func _bend_local(i: int, angle: float) -> Transform3D:
	if angle == 0.0:
		return Transform3D.IDENTITY
	var k := joint_at[i]
	return Transform3D(Basis.IDENTITY, k) * Transform3D(Basis(Vector3.RIGHT, angle), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -k)


## [thigh tip, knee bend] for shin bone `i` on a leg posed at `leg`: the knee
## bends as the foot lifts in its step, and if the hips sink so low that the
## foot would go through the floor, the thigh tips forward and the knee folds
## twice as far until the ankle clears it again (a two-joint crouch). The
## ankle may sink a little first (SINK_FREE, enough for the idle bob), then
## gives way smoothly (SINK_GIVE), so the bend starts from zero with no pop.
func _knee(i: int, leg: Transform3D) -> Array:
	var n := drivers[i]
	var lift := 0.0
	if model.foot_lift > 0.001:
		lift = clampf(n.position.y / maxf(model.foot_lift, 0.05), 0.0, 1.0)
	var knee := KNEE_STEP * lift
	var tip := 0.0
	if not model.dying:
		var floor_y := foot_rest_y[i]
		# The ankle sits above the sole. As a planted boot rolls, that
		# offset rotates with the leg instead of staying vertical.
		floor_y *= lerpf(1.0, leg.basis.y.y, minf(1.0, model.stride_scale))
		var sink := floor_y - (leg * _bend_local(i, knee) * foot_at[i]).y
		if sink > SINK_FREE:
			var target := floor_y - SINK_FREE - SINK_GIVE * tanh((sink - SINK_FREE) / SINK_GIVE)
			var lo := 0.0
			var hi := 1.2
			for it in 14:
				var mid := (lo + hi) * 0.5
				var t := leg * Transform3D(Basis(Vector3.RIGHT, -mid), Vector3.ZERO) * _bend_local(i, knee + 2.0 * mid)
				if (t * foot_at[i]).y < target:
					lo = mid
				else:
					hi = mid
			tip = (lo + hi) * 0.5
			# On a rolling boot a tiny sink must not call for a full fold.
			tip *= lerpf(1.0, smoothstep(SINK_FREE, 0.09, sink), minf(1.0, model.stride_scale))
	# Ease toward the fold at TIP_RATE as model time runs; a re-sync in the
	# same frame (or a jump in time) takes it at once.
	if _tip.size() != drivers.size():
		_tip.resize(drivers.size())
		_tip.fill(0.0)
	var dt := model.time - _tip_time
	if dt > 0.0 and dt < 0.1:
		tip = move_toward(_tip[i], tip, TIP_RATE * dt)
	_tip[i] = tip
	return [Transform3D(Basis(Vector3.RIGHT, -tip), Vector3.ZERO), knee + 2.0 * tip]


## Elbow bend from how the upper arm hangs: relaxed when hanging or swinging
## forward, straight once the arm is raised to aim, throw or lift.
func _elbow(arm: Node3D) -> float:
	var x := arm.rotation.x
	# Let the arm straighten a little on the backswing. Use the same slope
	# through zero in both directions, with less room before full extension.
	var swing := tanh(-x / 0.55) if x <= 0.0 else -0.6 * tanh(x / 0.33)
	var raised := smoothstep(0.75, 1.35, absf(x))
	return -(ELBOW_REST + ELBOW_SWING * swing) * (1.0 - raised) * (1.0 - float(stiff.get(arm, 0.0)))
