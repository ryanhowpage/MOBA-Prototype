extends Node
## Headless test for The Delta's look (map/looks/delta.gd): the art never
## gets in the way of play. Run from the project folder:
##   godot --headless --path . res://tests/delta_look_smoke.tscn
## Checks: the machinery on the jungle blocks, the turning fans included, stays
## on its block and hides no more ground behind it than the block itself does
## from the game camera; the fans stop with Map Atmosphere off; the
## steam vents are drawn exactly on the brush outlines, low to the ground;
## everything past the rim stays below the deck; and a server
## (Game.presentation off) builds none of it. Prints PASS/FAIL lines; exits 1
## on any failure.

const LAYOUT: TriangleLayout = preload("res://data/map/triangle.tres")

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _start() -> void:
	var was: bool = Game.presentation
	Game.presentation = true
	var abyss: String = DeltaLook.abyss_material().shader.code
	var world := _build()
	_roofs(world)
	_fans(world)
	_brush(world)
	_apron(world)
	world.free()
	Game.presentation = false
	world = _build()
	var left := []
	for n in world.find_children("*", "MeshInstance3D", true, false):
		for part in ["Block", "Roof", "Fan", "StaticCloud", "SteamBank", "Apron", "DeltaDeck", "DeckRim", "LaneStrip"]:
			if n.name.begins_with(part):
				left.append(n.name)
		var mat := (n as MeshInstance3D).material_override as ShaderMaterial
		if mat != null and mat.shader != null and mat.shader.code == abyss:
			left.append("abyss")
	_check(left.is_empty(), "a server builds none of the scenery (%s)" % [left])
	world.free()
	Game.presentation = was
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _build() -> Node3D:
	Game.reset()
	Game.team_count = 3
	Game.map_id = MatchSetup.MAP_DELTA
	var world := Node3D.new()
	get_tree().root.add_child(world)
	Game.world = world
	TriangleMap.build(world, LAYOUT)
	return world


func _verts(mi: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in mi.mesh.get_surface_count():
		for v in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			out.append(mi.global_transform * v)
	return out


func _roofs(world: Node3D) -> void:
	var drawn: Array[PackedVector2Array] = Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half)
	var roofs := world.find_child("BlockProps", true, false)
	_check(roofs != null and roofs.get_child_count() == drawn.size(), "every block has its machinery")
	if roofs == null:
		return
	# A point `y` high hides the ground this far behind it, per meter of height.
	var slope: float = CameraRig.BASE_OFFSET.z / CameraRig.BASE_OFFSET.y
	var off := 0
	var hiding := 0
	var fans := world.find_child("RoofFans", true, false)
	for mi in roofs.get_children() + (fans.get_children() if fans != null else []):
		var verts := _verts(mi)
		if mi.get_parent() == fans:
			verts = _swept(mi, verts)
		for v in verts:
			var p := Vector2(v.x, v.z)
			var home := -1
			for i in drawn.size():
				if Geometry2D.is_point_in_polygon(p, drawn[i]):
					home = i
					break
			if home < 0:
				off += 1
				continue
			# From the block's far edge straight up the screen, how much more
			# ground is hidden than the block's own top edge hides?
			var hidden := p + Vector2(0.0, -v.y * slope)
			var shade := Transform2D(0.0, Vector2(0.0, -LAYOUT.block_height * slope)) * drawn[home]
			if not Geometry2D.is_point_in_polygon(hidden, drawn[home]) and not Geometry2D.is_point_in_polygon(hidden, shade):
				hiding += 1
	_check(off == 0, "no machinery hangs over a block's edge (%d vertices)" % off)
	_check(hiding == 0, "machinery hides no more ground than its block (%d vertices)" % hiding)


## `verts` of a fan at every 5 degrees of a full turn.
func _swept(fan: MeshInstance3D, verts: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 72:
		var turn := Basis(Vector3.UP, TAU * i / 72.0)
		for v in verts:
			out.append(fan.global_position + turn * (v - fan.global_position))
	return out


func _fans(world: Node3D) -> void:
	var fans := world.find_child("RoofFans", true, false)
	_check(fans != null and fans.get_child_count() == 6, "all six turbines have a fan")
	if fans == null:
		return
	var spins := func() -> Array:
		return fans.get_children().map(func(f: MeshInstance3D) -> float: return f.material_override.get_shader_parameter("spin"))
	# Straight to the signal: set_map_atmosphere() would save the setting.
	Display.map_atmosphere_changed.emit(true)
	var on: Array = spins.call()
	_check(on.count(DeltaLook.RoofFans.SPIN) == 3 and on.count(-DeltaLook.RoofFans.SPIN) == 3, "the fans turn, mirrored ones the other way (%s)" % [on])
	_check(is_zero_approx(fposmod(3600.0 * DeltaLook.RoofFans.SPIN, 1.0)), "a whole number of turns fits the shader clock's hour")
	Display.map_atmosphere_changed.emit(false)
	_check(spins.call().count(0.0) == 6, "the fans stand still with Map Atmosphere off")
	Display.map_atmosphere_changed.emit(Display.map_atmosphere)


func _brush(world: Node3D) -> void:
	var vents := world.find_children("StaticCloud*", "MeshInstance3D", true, false)
	_check(vents.size() == Game.clouds.size(), "one vent per brush patch (%d of %d)" % [vents.size(), Game.clouds.size()])
	var bank := world.find_child("SteamBank", true, false) as MeshInstance3D
	_check(bank != null, "the steam is drawn")
	if bank == null:
		return
	var tall := 0.0
	var loose := 0
	for v in _verts(bank):
		tall = maxf(tall, v.y)
		var inside := false
		for poly in Game.clouds:
			for i in poly.size():
				if Vector2(v.x, v.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(v.x, v.z), poly[i], poly[(i + 1) % poly.size()])) < 0.01:
					inside = true
			if inside or Geometry2D.is_point_in_polygon(Vector2(v.x, v.z), poly):
				inside = true
				break
		if not inside:
			loose += 1
	_check(loose == 0, "no steam drifts past the brush outline (%d vertices)" % loose)
	_check(tall < 1.0, "steam stays below a Voyager's head (%.2f m)" % tall)


func _apron(world: Node3D) -> void:
	var top := -INF
	var sides := world.find_children("Apron*", "MeshInstance3D", true, false)
	for mi in sides:
		for v in _verts(mi):
			top = maxf(top, v.y)
	_check(sides.size() == TriangleMap.deck_outline(LAYOUT).size(), "the apron runs round the whole deck")
	_check(top <= 0.001, "nothing past the rim rises above the deck (highest %.2f m)" % top)
