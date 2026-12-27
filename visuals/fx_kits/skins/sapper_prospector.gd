extends FxKit
## Prospector (Sapper): his usual blasts in gold dust, and out of every one of
## them pop nuggets and the splinters of a mine's timber.

const GOLD := [Color("9A6A1E"), Color("FFE09A")]
## The events that are blasts, and how rich each one is.
const RICH := {"cone_blow": 11, "mat_blow": 9, "demo_blow": 16, "blast_jump_land": 7, "charge_blow": 5, "hammer": 5}


## A gold nugget about one unit wide.
static func nugget() -> ArrayMesh:
	return PropFx.made("pr_nugget", func(st: SurfaceTool) -> void:
		var points: PackedVector3Array = OrbitFx.rock(1).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, points.size(), 3):
			PropFx.face(st, [points[i], points[i + 1], points[i + 2]], Color(Color("F0A81E").lerp(Color("FFE27A"), RiseFx.odd(i)), 0.25)))


## A torn splinter of a pit prop, one unit long.
static func splinter() -> ArrayMesh:
	return PropFx.made("pr_splinter", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.05), Vector2(-0.3, -0.11), Vector2(0.28, -0.08), Vector2(0.5, 0.02), Vector2(0.2, 0.07), Vector2(-0.38, 0.1)]), 0.1, PropFx.paint("B07A44"), Vector3.ZERO, PropFx.paint("7A4E28")))


## Adds the gold to what the usual picture shows.
func own(ev: Dictionary, u, _rec: Dictionary) -> bool:
	var pe := str(ev.get("pe", ""))
	if str(ev.get("st", "")) != "passive:sapper" or not RICH.has(pe):
		return false
	var t = ev.get("tgt")
	var at := SapperFx._ground(ev, t if AbilityFx._ok(t) else u)
	if pe == "hammer" and AbilityFx._ok(t):
		at = SapperFx._ground({}, t)
	var root := AbilityFx.spawn_root(at, 1.6)
	if root == null:
		return false
	var was := SkinKit.painting
	SkinKit.painting = null
	var way := SapperFx._blast_way(ev, u, at) * 2.6 if pe in ["cone_blow", "mat_blow"] else Vector3.ZERO
	var n: int = RICH[pe]
	_thrown(root, nugget(), n, 1.6, 4.2, 0.17, 1.25, way, 0.05, {"rough": 0.25, "metal": 0.7, "glow": 1.2})
	_thrown(root, splinter(), n, 2.4, 3.4, 0.42, 0.9, way, 0.0, {"rough": 0.9})
	PuffFx.burst(root, GOLD[0], GOLD[1], PuffFx.ring(6, 0.35, 0.5, 1.4, 1.1, 0.05).map(func(p: Array) -> Array: return [p[0], p[1] + way * 0.7, p[2], p[3]]), 0.9, 0.35, {"glow": 0.25})
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.8, 1.35, 0.5), "size": 0.06, "amount": 8 + 2 * n, "life": 1.0, "speed": 3.4, "dir": (Vector3.UP * 2.6 + way).normalized(), "spread": 50.0,
		"gravity": Vector3(0, -4, 0), "pos": Vector3(0, 0.3, 0), "once": true})
	SkinKit.painting = was
	return false


static func _thrown(root: Node3D, mesh: Mesh, n: int, out: float, up: float, size: float, life: float, way: Vector3, delay: float, look: Dictionary) -> void:
	PropFx.play(root, mesh, n, life, 8.0, func(i: int, t: float) -> Transform3D:
		if t <= delay:
			return PropFx.GONE
		var pose := PropFx.thrown(i, n, t - delay, Vector3(0, 0.25, 0), out, up, size, life - delay)
		pose.origin += way * (t - delay) * (0.5 + 0.7 * RiseFx.odd(i * 5 + 3))
		return pose, look)
