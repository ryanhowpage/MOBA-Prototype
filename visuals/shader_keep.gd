class_name ShaderKeep
extends RefCounted
## Keeps one material alive for every built-in material shader a match has
## drawn, so its compiled pipelines stay ready.
##
## Godot builds one shared shader per StandardMaterial3D feature set and frees
## it with the last material that uses it. Ability effects make fresh
## materials and free them when they end, so the same shader was rebuilt and
## its pipelines recompiled every time an effect came back (about 40 compiles
## a minute in an offline 5v5, Dec 14), and the loading-screen warm-up's own
## materials were freed right after it ran. Holding one material per feature
## set keeps those shaders (and their pipelines) for the session. It holds at
## most one material per distinct feature set (a hundred or so), not one per
## effect.
##
## MatchLoading.warm starts it (rendered clients only; headless servers and
## tests never draw).

## Feature-set key -> the one material kept for it.
static var _held := {}
## Material instance ids already looked at (cleared when it grows large).
static var _checked := {}
## Geometry added this frame; read next frame once its materials are set.
static var _queue: Array = []
## Class name -> the property names that make up its feature-set key.
static var _key_props := {}
static var _watching := false


## Holds the materials of every geometry node added to `tree` from now on.
static func watch(tree: SceneTree) -> void:
	if _watching or tree == null:
		return
	_watching = true
	tree.node_added.connect(_on_node_added)
	tree.process_frame.connect(_flush)


## Keeps `m` (and its next passes) if no kept material has its feature set.
static func hold(m: Material) -> void:
	while m != null:
		if m is BaseMaterial3D:
			var id := m.get_instance_id()
			if not _checked.has(id):
				if _checked.size() > 4096:
					_checked.clear()
				_checked[id] = true
				var key := feature_key(m)
				if not _held.has(key):
					_held[key] = m
		m = m.next_pass


## Holds every material drawn by geometry node `n`.
static func hold_node(n: Node) -> void:
	if not (n is GeometryInstance3D):
		return
	hold(n.material_override)
	hold(n.material_overlay)
	var mesh: Mesh = null
	if n is MeshInstance3D:
		mesh = n.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				hold(n.get_surface_override_material(i))
	elif n is CPUParticles3D:
		mesh = n.mesh
	if mesh != null:
		for i in mesh.get_surface_count():
			hold(mesh.surface_get_material(i))


## The settings Godot builds a BaseMaterial3D's shader from: every stored
## flag and mode, and which texture slots are filled. Colors and numbers
## are uniforms, so materials that differ only in those share a key.
static func feature_key(m: BaseMaterial3D) -> String:
	var cls := m.get_class()
	if not _key_props.has(cls):
		var names := PackedStringArray()
		for p in m.get_property_list():
			if not (p.usage & PROPERTY_USAGE_STORAGE) or p.name in ["render_priority", "resource_local_to_scene"]:
				continue
			if p.type == TYPE_BOOL or p.type == TYPE_INT or (p.type == TYPE_OBJECT and String(p.name).ends_with("_texture")):
				names.append(p.name)
		_key_props[cls] = names
	var parts := PackedStringArray([cls])
	for prop in _key_props[cls]:
		var v = m.get(prop)
		parts.append(str(v != null) if typeof(v) == TYPE_OBJECT or v == null else str(v))
	return ",".join(parts)


## How many feature sets are being kept (for tests and diagnostics).
static func held_count() -> int:
	return _held.size()


static func _on_node_added(n: Node) -> void:
	if n is GeometryInstance3D:
		_queue.append(n)


static func _flush() -> void:
	if _queue.is_empty():
		return
	var nodes := _queue
	_queue = []
	for n in nodes:
		if is_instance_valid(n):
			hold_node(n)
