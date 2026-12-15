extends Node
## Headless test for ShaderKeep (visuals/shader_keep.gd): one material is kept
## per built-in shader feature set, colors and numbers don't split a set,
## next passes are kept, and geometry added to the tree is picked up a frame
## later even when its material is set after add_child.
var failures := 0


func _ready() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1


func _run() -> void:
	var base := ShaderKeep.held_count()
	var a := DarkRelay.glow_mat(Color.RED, 2.0)
	var b := DarkRelay.glow_mat(Color.BLUE, 4.0)
	_check(ShaderKeep.feature_key(a) == ShaderKeep.feature_key(b), "Color and energy don't change the feature set")
	var c := StandardMaterial3D.new()
	c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_check(ShaderKeep.feature_key(a) != ShaderKeep.feature_key(c), "Transparency and shading change the feature set")
	var t := c.duplicate()
	t.albedo_texture = GradientTexture2D.new()
	_check(ShaderKeep.feature_key(c) != ShaderKeep.feature_key(t), "A filled texture slot changes the feature set")
	ShaderKeep.hold(a)
	ShaderKeep.hold(b)
	ShaderKeep.hold(a)
	_check(ShaderKeep.held_count() <= base + 1, "Two materials of one feature set keep one")
	var rim := StandardMaterial3D.new()
	rim.cull_mode = BaseMaterial3D.CULL_FRONT
	rim.grow = true
	var body := StandardMaterial3D.new()
	body.next_pass = rim
	var before := ShaderKeep.held_count()
	ShaderKeep.hold(body)
	_check(ShaderKeep.held_count() >= before + 1 and ShaderKeep._held.has(ShaderKeep.feature_key(rim)), "Next passes are kept")

	var links := get_tree().node_added.get_connections().size()
	ShaderKeep.watch(get_tree())
	ShaderKeep.watch(get_tree())
	_check(get_tree().node_added.get_connections().size() == links + 1, "Watching twice connects once")
	var mi := MeshInstance3D.new()
	add_child(mi)
	mi.mesh = BoxMesh.new()
	var late := StandardMaterial3D.new()
	late.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	late.no_depth_test = true
	mi.material_override = late
	var parts := CPUParticles3D.new()
	add_child(parts)
	var quad := QuadMesh.new()
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = pm
	parts.mesh = quad
	var gone := MeshInstance3D.new()
	add_child(gone)
	gone.free()
	var errors_before := failures
	await get_tree().process_frame
	await get_tree().process_frame
	_check(failures == errors_before and ShaderKeep._queue.is_empty(), "Geometry freed before the flush is skipped")
	_check(ShaderKeep._held.has(ShaderKeep.feature_key(late)), "Material set after add_child is kept next frame")
	_check(ShaderKeep._held.has(ShaderKeep.feature_key(pm)), "Particle mesh material is kept")
	var held := ShaderKeep.held_count()
	for i in 50:
		var fx := MeshInstance3D.new()
		fx.mesh = BoxMesh.new()
		fx.material_override = DarkRelay.glow_mat(Color(randf(), randf(), randf()), randf() * 4.0)
		add_child(fx)
		fx.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(ShaderKeep.held_count() == held, "Fifty recolored effects keep nothing new")
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures else 0)
