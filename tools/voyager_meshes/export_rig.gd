extends Node
## Step 1 of a sculpted Voyager mesh (see README.md): writes a Voyager's
## model in its rest pose (right after setup) to JSON for the Blender build
## script: every node under the model (joint pivots and mesh parts) with its
## child-index path, model-space transform, primitive and size, and for mesh
## parts the material role it uses ("hull", "trim", "tint", "core", "team",
## or "var:<name>" for a material the model script keeps in a variable and
## animates). The Blender script models around these joints and names its
## bones by path.
##   godot --headless --path . res://tools/voyager_meshes/export_rig.tscn -- ids=astronaut,keel out=/tmp/rigs

const AnyModel := preload("res://tools/voyager_meshes/any_model.gd")


func _ready() -> void:
	var ids: Array = []
	var out := "/tmp/rigs"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ids="):
			ids = Array(arg.substr(4).split(","))
		elif arg.begins_with("out="):
			out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out.path_join("skins"))
	BlendedBody.enabled = false
	SculptedBody.enabled = false
	for id in ids:
		var m := AnyModel.create(id, Color(0.3, 0.55, 1.0))
		add_child(m)
		var nodes := []
		for n in m.find_children("*", "Node3D", true, false):
			nodes.append(describe(m, n))
		var f := FileAccess.open(out.path_join(id + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"id": id, "hip_height": m.hip_height, "nodes": nodes,
			"joints": joints(m)}, " "))
		print("rig ", id, " ", nodes.size(), " nodes")
		m.free()
	get_tree().quit()


## The humanoid joints by name ("hips", "arm_l" ...) -> path, for models
## built with humanoid().
static func joints(m: ChampionModel) -> Dictionary:
	var out := {}
	for j in ["hips", "torso", "head", "leg_l", "leg_r", "arm_l", "arm_r", "hand_l", "hand_r", "robe"]:
		var n = m.get(j)
		if n is Node3D:
			out[j] = BlendedBody.index_path(m, n)
	# Pivots the model script keeps in its own variables (_anchor, _spool...).
	for p in m.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v = m.get(p.name)
		if v is Node3D and not out.values().has(BlendedBody.index_path(m, v)):
			out[p.name] = BlendedBody.index_path(m, v)
		elif v is Array:
			for i in v.size():
				if v[i] is Node3D:
					out["%s[%d]" % [p.name, i]] = BlendedBody.index_path(m, v[i])
	if m.motion_body != null:
		out["motion_body"] = BlendedBody.index_path(m, m.motion_body)
	return out


static func describe(m: ChampionModel, n: Node3D) -> Dictionary:
	var t := BlendedBody.model_xform(m, n)
	var d := {"path": BlendedBody.index_path(m, n), "class": n.get_class(),
		"xform": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
			t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z],
		"shown": BlendedBody.shown_in_model(m, n)}
	if n is MeshInstance3D and n.mesh != null:
		var mesh: Mesh = n.mesh
		d["mesh"] = mesh.get_class()
		d["aabb"] = [mesh.get_aabb().position.x, mesh.get_aabb().position.y, mesh.get_aabb().position.z,
			mesh.get_aabb().size.x, mesh.get_aabb().size.y, mesh.get_aabb().size.z]
		d["role"] = role(m, n.material_override)
		var mat = n.material_override
		if mat is BaseMaterial3D:
			d["color"] = [mat.albedo_color.r, mat.albedo_color.g, mat.albedo_color.b, mat.albedo_color.a]
			d["glow"] = mat.emission_enabled
	return d


## Which of the model's materials `mat` is: a shared one by name, or a
## script variable ("var:_visor_mat", "var:_ring_mats[1]"); "" otherwise.
static func role(m: ChampionModel, mat) -> String:
	if mat == null:
		return ""
	for r in ["hull", "trim", "tint", "core", "team"]:
		if m.get("mat_" + r) == mat:
			return r
	for p in m.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v = m.get(p.name)
		if is_same(v, mat):
			return "var:" + p.name
		if v is Array:
			for i in v.size():
				if is_same(v[i], mat):
					return "var:%s[%d]" % [p.name, i]
	return ""
