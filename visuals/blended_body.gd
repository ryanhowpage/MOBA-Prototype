class_name BlendedBody
extends RefCounted
## Blended Voyager bodies (visual overhaul pilot, Dec 2026): instead of a
## stack of separate boxes, a Voyager's main body parts are one smooth,
## skinned mesh baked offline (tools/blended_bodies). Each baked part becomes
## a bone that follows the part it replaced, so the model's own procedural
## animation still drives everything; thin trims, props and glow parts stay
## as they are, on top. Presentation only.
##
## A body lives in res://art/bodies/<voyager id>.res: an ArrayMesh with bone
## indices and weights, its vertex colors carrying the paint, and metadata
## "parts" (child-index paths of the parts it replaces, one bone each) and
## "binds" (each part's model-space transform at bake time).

const DIR := "res://art/bodies/"
## Off draws every Voyager from its separate parts again (comparisons, tests).
static var enabled := true

var model: Node3D
var parts: Array[Node3D] = []
var skeleton: Skeleton3D
var body: MeshInstance3D


## Child indices from `root` down to `n`, e.g. "0/3/1". Stable between two
## builds of the same model, unlike auto-generated node names.
static func index_path(root: Node, n: Node) -> String:
	var bits: PackedStringArray = []
	while n != root and n != null:
		bits.insert(0, str(n.get_index()))
		n = n.get_parent()
	return "/".join(bits)


static func find_by_path(root: Node, path: String) -> Node:
	var n := root
	if path == "":
		return n
	for bit in path.split("/"):
		var i := int(bit)
		if n == null or i >= n.get_child_count():
			return null
		n = n.get_child(i)
	return n


## `n`'s transform relative to `root` (its model), without touching globals.
static func model_xform(root: Node3D, n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != root and n is Node3D:
		t = n.transform * t
		n = n.get_parent()
	return t


static func has_body(id: String) -> bool:
	return enabled and id != "" and ResourceLoader.exists(DIR + id + ".res")


## Swaps the model's baked parts for the blended body. Returns null (and
## changes nothing) when there is no body or the model no longer matches it.
static func attach(m: Node3D, id: String, paint_mat: StandardMaterial3D) -> BlendedBody:
	if not has_body(id):
		return null
	var mesh: ArrayMesh = load(DIR + id + ".res")
	var paths: PackedStringArray = mesh.get_meta("parts", PackedStringArray())
	var binds: Array = mesh.get_meta("binds", [])
	if paths.is_empty() or paths.size() != binds.size():
		return null
	var bb := BlendedBody.new()
	bb.model = m
	for p in paths:
		var n := find_by_path(m, p)
		if not (n is MeshInstance3D):
			push_warning("BlendedBody: %s no longer matches its model; rebake it" % id)
			return null
		bb.parts.append(n)
	bb.skeleton = Skeleton3D.new()
	bb.skeleton.name = "BlendedSkeleton"
	var skin := Skin.new()
	for i in paths.size():
		bb.skeleton.add_bone("p%d" % i)
		skin.add_bind(i, (binds[i] as Transform3D).affine_inverse())
	m.add_child(bb.skeleton)
	bb.body = MeshInstance3D.new()
	bb.body.name = "BlendedBody"
	bb.body.mesh = mesh
	bb.body.skin = skin
	var mat: StandardMaterial3D = paint_mat.duplicate()
	# The baked vertex colors are the parts' own colors, detail lift included.
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	if paint_mat.next_pass != null:
		mat.next_pass = paint_mat.next_pass
	bb.body.material_override = mat
	bb.skeleton.add_child(bb.body)
	bb.body.skeleton = NodePath("..")
	for n in bb.parts:
		# Keep the node (it is the bone's driver) but stop drawing it.
		(n as MeshInstance3D).set_layer_mask(0)
	bb.sync()
	return bb


## Moves every bone onto the part it stands for. A hidden part shrinks its
## bone to nothing so its share of the body disappears with it.
func sync() -> void:
	for i in parts.size():
		var n := parts[i]
		var t := model_xform(model, n)
		var s := t.basis.get_scale()
		if not n.is_visible_in_tree():
			s = Vector3.ONE * 0.001
		skeleton.set_bone_pose_position(i, t.origin)
		skeleton.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_scale(i, s)
