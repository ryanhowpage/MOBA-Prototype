class_name BlendedBody
extends RefCounted
## Finds and places the parts of a code-built model: the child-index paths that
## the sculpted meshes (SculptedBody, NpcSculpt) name parts by, and where a part
## stands in its model.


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


## True unless the part or a node between it and the model is hidden. Only
## the model's own nodes count: fog, death and stow hide the Voyager or the
## whole model, and the body must keep its shape for when it shows again.
static func shown_in_model(root: Node3D, n: Node) -> bool:
	while n != root and n is Node3D:
		if not (n as Node3D).visible:
			return false
		n = n.get_parent()
	return true


static func _r(v: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [v.x, v.y, v.z]
