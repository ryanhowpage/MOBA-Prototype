class_name StaticBatch
extends RefCounted
## Cuts draw calls by merging meshes that never move relative to each other
## into one mesh per material. Presentation only.
##
## merge(root) walks root's subtree. Each "anchor" (the root itself and every
## node in `moving`, such as a model's animated pivots) gets its own merged
## meshes, so animated parts still move: only the unnamed, script-free
## MeshInstance3D nodes that sit rigidly under the same anchor are merged.
## With `cell` > 0, meshes are also grouped by ground tile of that size so a
## large map keeps frustum culling.
##
## A mesh is left alone when merging could change how it looks or behaves:
## it has a name (gameplay may look it up, e.g. a model's "Eye"), a script,
## children, no material_override, a transparent or billboard material, a
## mirrored transform, an instance-level transparency or overlay, a scaled
## mesh with object-space triplanar texture, or a
## ShaderMaterial not listed in `world_space_shaders` (shaders that read local
## VERTEX would draw differently once merged). A material with a next_pass
## (the style's rim outline grows along normals in object space) is merged
## only when the mesh is not scaled, so the outline keeps its width.
## Named subtrees that are not anchors are skipped entirely.
## Returns how many MeshInstance3D nodes were replaced.

static func merge(root: Node3D, moving: Array = [], cell := 0.0, world_space_shaders: Array = []) -> int:
	var groups := {}
	_collect(root, root, Transform3D.IDENTITY, moving, cell, world_space_shaders, groups)
	var replaced := 0
	for key in groups:
		var items: Array = groups[key]
		if items.size() < 2:
			continue
		var mesh := _merged_mesh(items)
		if mesh == null:
			continue
		var first: MeshInstance3D = items[0][0]
		var anchor: Node3D = items[0][2]
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = first.material_override
		mi.cast_shadow = first.cast_shadow
		mi.layers = first.layers
		mi.lod_bias = first.lod_bias
		anchor.add_child(mi)
		for it in items:
			var old: MeshInstance3D = it[0]
			old.get_parent().remove_child(old)
			old.free()
			replaced += 1
	return replaced


static func _collect(node: Node, anchor: Node3D, xf: Transform3D, moving: Array, cell: float,
		shaders: Array, groups: Dictionary) -> void:
	for ch in node.get_children():
		if not ch is Node3D:
			continue
		var n: Node3D = ch
		if moving.has(n):
			# An animated part: it is the anchor for everything rigid under it.
			_collect(n, n, Transform3D.IDENTITY, moving, cell, shaders, groups)
			continue
		if not String(n.name).begins_with("@") or n.get_script() != null:
			continue
		var cxf := xf * n.transform
		if n is MeshInstance3D:
			if _mergeable(n, cxf, shaders):
				var key := [anchor.get_instance_id(), _signature(n.material_override), n.cast_shadow, n.layers, n.lod_bias]
				if cell > 0.0:
					key.append(floori(cxf.origin.x / cell))
					key.append(floori(cxf.origin.z / cell))
				var k := str(key)
				if not groups.has(k):
					groups[k] = []
				groups[k].append([n, cxf, anchor])
			continue
		_collect(n, anchor, cxf, moving, cell, shaders, groups)


static func _mergeable(mi: MeshInstance3D, xf: Transform3D, shaders: Array) -> bool:
	if mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or mi.material_override == null:
		return false
	if mi.transparency > 0.0 or mi.material_overlay != null or mi.skin != null:
		return false
	if xf.basis.determinant() <= 0.0:
		return false
	if mi.mesh is ArrayMesh:
		for s in mi.mesh.get_surface_count():
			if (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				return false
	elif not mi.mesh is PrimitiveMesh:
		return false
	var mat := mi.material_override
	if mat is ShaderMaterial:
		return shaders.has(mat) and mat.next_pass == null
	if not mat is StandardMaterial3D:
		return false
	var sm: StandardMaterial3D = mat
	if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
		return false
	# Object-space triplanar texture (the Lit Hull surface detail,
	# ArtDirection.add_detail) is a tiling pattern with no fixed place, so it
	# may merge: it is then laid out in the anchor's space instead of each
	# part's, which looks the same. World-space triplanar is left alone.
	if sm.uv2_triplanar or sm.grow or sm.uv1_world_triplanar:
		return false
	if sm.uv1_triplanar and not xf.basis.get_scale().is_equal_approx(Vector3.ONE):
		# A scaled part would change the pattern's size once merged.
		return false
	if sm.next_pass != null:
		var scl := xf.basis.get_scale()
		if not scl.is_equal_approx(Vector3.ONE):
			return false
	return true


## Materials that draw the same share a key, even as separate instances (the
## model builders make a new material per part). Anything not listed here
## counts as different, so unknown materials only merge with themselves.
static func _signature(m: Material) -> String:
	if not m is StandardMaterial3D:
		return "id:%d" % m.get_instance_id()
	var sm: StandardMaterial3D = m
	var parts := [sm.albedo_color, sm.albedo_texture, sm.roughness, sm.metallic, sm.emission_enabled,
		sm.emission, sm.emission_energy_multiplier, sm.emission_texture, sm.cull_mode, sm.shading_mode,
		sm.transparency, sm.grow, sm.grow_amount, sm.no_depth_test, sm.disable_receive_shadows,
		sm.vertex_color_use_as_albedo, sm.vertex_color_is_srgb, sm.normal_enabled, sm.rim_enabled, sm.render_priority,
		sm.uv1_triplanar, sm.uv1_scale, sm.uv1_offset, sm.uv1_triplanar_sharpness]
	var sig := "std:" + str(parts)
	if sm.next_pass != null:
		sig += "|" + _signature(sm.next_pass)
	return sig


## One triangle surface holding every item's mesh moved into anchor space.
static func _merged_mesh(items: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var with_tangents := true
	# Vertex colors (sculpted pieces carry baked shading in them) are kept
	# when any part has them; parts without get white, which draws unchanged.
	var with_colors := false
	for it in items:
		var mesh: Mesh = it[0].mesh
		for s in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_NORMAL] == null or (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).is_empty():
				return null
			if a[Mesh.ARRAY_TANGENT] == null or (a[Mesh.ARRAY_TANGENT] as PackedFloat32Array).is_empty():
				with_tangents = false
			if a[Mesh.ARRAY_COLOR] != null and not (a[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty():
				with_colors = true
	for it in items:
		var mesh: Mesh = it[0].mesh
		var xf: Transform3D = it[1]
		var nb := xf.basis.inverse().transposed()
		for s in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var base := verts.size()
			for i in v.size():
				verts.append(xf * v[i])
				normals.append((nb * nrm[i]).normalized())
			var uv = a[Mesh.ARRAY_TEX_UV]
			if uv != null and (uv as PackedVector2Array).size() == v.size():
				uvs.append_array(uv)
			else:
				for i in v.size():
					uvs.append(Vector2.ZERO)
			if with_colors:
				var c = a[Mesh.ARRAY_COLOR]
				if c != null and (c as PackedColorArray).size() == v.size():
					colors.append_array(c)
				else:
					for i in v.size():
						colors.append(Color.WHITE)
			if with_tangents:
				var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
				for i in v.size():
					var tv := (xf.basis * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])).normalized()
					tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
			var idx = a[Mesh.ARRAY_INDEX]
			if idx != null and (idx as PackedInt32Array).size() > 0:
				for i in idx:
					indices.append(base + i)
			else:
				for i in v.size():
					indices.append(base + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if with_tangents:
		arrays[Mesh.ARRAY_TANGENT] = tangents
	if with_colors:
		arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	# With distance LODs: merged models are mostly seen from far above.
	return ArtDirection.lod_mesh(arrays)
