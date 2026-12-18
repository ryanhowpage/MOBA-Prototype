extends RefCounted
## Filled outlines on a ten-unit grid. Chips, scoreboards and world-space
## health plates use the same silhouettes, independent of the display font.
const RIVAL := 1
const SQUAD := 2
const SHAPES := {
	"setup": [
		[Vector2(-5, 0), Vector2(0, -5), Vector2(5, 0), Vector2(0, 5)],
	],
	"callout": [
		[Vector2(-5, -2), Vector2(-2, -2), Vector2(4, -5), Vector2(4, 3), Vector2(-2, 1), Vector2(-5, 1)],
		[Vector2(-3, 2), Vector2(-1, 2), Vector2(0, 5), Vector2(-2, 5)],
	],
	"rescue": [
		[Vector2(-2, -5), Vector2(2, -5), Vector2(2, -2), Vector2(5, -2), Vector2(5, 2), Vector2(2, 2), Vector2(2, 5), Vector2(-2, 5), Vector2(-2, 2), Vector2(-5, 2), Vector2(-5, -2), Vector2(-2, -2)],
	],
	"relay": [
		[Vector2(-5, -1), Vector2(0, -1), Vector2(0, -5), Vector2(5, 0), Vector2(0, 5), Vector2(0, 1), Vector2(-5, 1)],
	],
	"crew": [
		[Vector2(-5, -1), Vector2(-3, -4), Vector2(-1, -1), Vector2(-3, 2)],
		[Vector2(0, -1), Vector2(2, -4), Vector2(4, -1), Vector2(2, 2)],
		[Vector2(-4, 3), Vector2(3, 3), Vector2(2, 5), Vector2(-3, 5)],
	],
	"echo": [
		[Vector2(-5, -2), Vector2(-2, -5), Vector2(2, -2), Vector2(5, -4), Vector2(5, -2), Vector2(2, 0), Vector2(-2, -3), Vector2(-5, 0)],
		[Vector2(-5, 3), Vector2(-2, 0), Vector2(2, 3), Vector2(5, 1), Vector2(5, 3), Vector2(2, 5), Vector2(-2, 2), Vector2(-5, 5)],
	],
	"rival": [
		[Vector2(-5, -5), Vector2(-2, -4), Vector2(3, 2), Vector2(2, 3), Vector2(-4, -2)],
		[Vector2(5, -5), Vector2(4, -2), Vector2(-2, 3), Vector2(-3, 2), Vector2(2, -4)],
		[Vector2(-5, 2), Vector2(-4, 1), Vector2(-1, 4), Vector2(-2, 5)],
		[Vector2(1, 4), Vector2(4, 1), Vector2(5, 2), Vector2(2, 5)],
	],
	"squad": [
		[Vector2(0, -5), Vector2(1.5, -1.7), Vector2(5, -1.5), Vector2(2.3, 1), Vector2(3.2, 5), Vector2(0, 2.9), Vector2(-3.2, 5), Vector2(-2.3, 1), Vector2(-5, -1.5), Vector2(-1.5, -1.7)],
	],
}

const COLORS := {"setup": Color("#ffb547"), "callout": Color("#5aa2ff"), "rescue": Color("#ff6b62"),
	"relay": Color("#4fd6d0"), "crew": Color("#c58cff"), "echo": DarkRelay.GOLD, "rival": DarkRelay.KINETIC_TEXT, "squad": Color("#5fe08a")}

static var meshes := {}


static func draw(canvas: CanvasItem, kind: String, center: Vector2, radius: float, color: Color) -> void:
	var transform := Transform2D(0, Vector2.ONE * radius / 5.0, 0, center)
	for polygon in SHAPES[kind]:
		canvas.draw_colored_polygon(transform * PackedVector2Array(polygon), color)


static func draw_badges(canvas: CanvasItem, flags: int, left: Vector2) -> float:
	var x := left.x
	for kind in ["rival", "squad"]:
		var flag := RIVAL if kind == "rival" else SQUAD
		if flags & flag:
			draw(canvas, kind, Vector2(x + 6, left.y), 5.5, COLORS[kind])
			x += 14
	return x


static func sync_plates(unit, nodes: Dictionary, flags: int) -> void:
	if unit._bar_root == null:
		return
	for kind in ["rival", "squad"]:
		var rival: bool = kind == "rival"
		var active := bool(flags & (RIVAL if rival else SQUAD))
		var plate: MeshInstance3D = nodes.get(kind)
		if active and plate == null:
			plate = MeshInstance3D.new()
			plate.mesh = plate_mesh(kind)
			var mat: StandardMaterial3D = unit.make_overlay_mat(COLORS[kind], unit.bar_priority + 3)
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			plate.material_override = mat
			plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plate.position.x = (unit.bar_width * 0.5 + 0.22) * (1 if rival else -1)
			plate.scale = Vector3.ONE * 0.16
			unit._bar_root.add_child(plate)
			nodes[kind] = plate
		if plate != null:
			plate.visible = active


static func plate_mesh(kind: String) -> Mesh:
	if meshes.has(kind):
		return meshes[kind]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shape in SHAPES[kind]:
		var polygon := PackedVector2Array(shape)
		for index in Geometry2D.triangulate_polygon(polygon):
			var p := polygon[index]
			surface.add_vertex(Vector3(p.x, -p.y, 0) / 5.0)
	var mesh := surface.commit()
	meshes[kind] = mesh
	return mesh
