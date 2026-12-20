extends Node
## Step 1 of a sculpted NPC mesh set (see README.md): writes a model (lane
## minion, jungle monster, objective or structure; ids in catalog.gd) in its
## rest pose to JSON for the Blender build script: every node with its
## child-index path, name, model-space transform, primitive and size, and
## for mesh parts the material role a sculpted piece can use for the same
## look ("paint", "paint2", "trim" for NpcLook's painted bodies,
## "part:<name or path>" for glow and effect materials). Joints lists the
## nodes by name (Rig.parts keys such as "leg_fl", and named nodes such as
## "Body", "Head", "Eye").
##   godot --headless --path . res://tools/npc_meshes/export_rig.tscn -- ids=minion_melee,tower out=/tmp/npc_rigs

const Catalog := preload("res://tools/npc_meshes/catalog.gd")


func _ready() -> void:
	var ids: Array = Catalog.IDS
	var out := "/tmp/npc_rigs"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ids="):
			ids = Array(arg.substr(4).split(","))
		elif arg.begins_with("out="):
			out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	for id in ids:
		var built := Catalog.build(id)
		var m: Node3D = built[0]
		add_child(m)
		var roles := material_roles(m, built[1])
		var nodes := []
		for n in m.find_children("*", "Node3D", true, false):
			if n is CPUParticles3D or n is GPUParticles3D:
				continue
			nodes.append(describe(m, n, roles))
		var f := FileAccess.open(out.path_join(id + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"id": id, "nodes": nodes, "joints": joints(m),
			"look": [built[1][0].to_html(false), built[1][1].to_html(false)]}, " "))
		print("rig ", id, " ", nodes.size(), " nodes")
		m.free()
	get_tree().quit()


## Named nodes by name and Rig pose keys -> path ("Body" -> "0").
static func joints(m: Node3D) -> Dictionary:
	var out := {}
	if m is NpcModels.Rig:
		for k in m.parts:
			out[k] = BlendedBody.index_path(m, m.parts[k])
	for n in m.find_children("*", "Node3D", true, false):
		var nm := String(n.name)
		if nm.begins_with("@"):
			continue
		var path := BlendedBody.index_path(m, n)
		if out.has(nm):
			var i := 2
			while out.has("%s#%d" % [nm, i]):
				i += 1
			nm = "%s#%d" % [nm, i]
		out[nm] = path
	return out


## Material -> the role a sculpted piece names it by.
static func material_roles(m: Node3D, _look: Array) -> Dictionary:
	var out := {}
	var names := {}
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		names[String(mi.name)] = names.get(String(mi.name), 0) + 1
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mat = mi.material_override
		if mat == null or out.has(mat):
			continue
		var role := NpcSculpt.painted_role(m, mat)
		if role == "part":
			role = ""
		if role == "":
			var nm := String(mi.name)
			role = "part:" + (nm if not nm.begins_with("@") and names[nm] == 1 else BlendedBody.index_path(m, mi))
		out[mat] = role
	return out


static func describe(m: Node3D, n: Node3D, roles: Dictionary) -> Dictionary:
	var t := BlendedBody.model_xform(m, n)
	var d := {"path": BlendedBody.index_path(m, n), "class": n.get_class(), "name": String(n.name),
		"xform": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
			t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z],
		"shown": BlendedBody.shown_in_model(m, n)}
	if n is MeshInstance3D and n.mesh != null:
		var mesh: Mesh = n.mesh
		d["mesh"] = mesh.get_class()
		d["aabb"] = [mesh.get_aabb().position.x, mesh.get_aabb().position.y, mesh.get_aabb().position.z,
			mesh.get_aabb().size.x, mesh.get_aabb().size.y, mesh.get_aabb().size.z]
		var mat = n.material_override
		d["role"] = roles.get(mat, "")
		if mat is BaseMaterial3D:
			d["color"] = [mat.albedo_color.r, mat.albedo_color.g, mat.albedo_color.b, mat.albedo_color.a]
			d["glow"] = mat.emission_enabled
	return d
