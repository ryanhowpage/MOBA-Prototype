extends FxKit
## Cordon's effects: walls, cuffs and domes built out of hard-light tiles.

const LIGHT := ["0C8F86", "40F0DC", "F2FFFD"]
const POST_LOW := Color("128C90")
const POST_TOP := Color("5CF5E2")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/cordon.gdshader")
	grounds = ["sworn", "drag_cuff", "barrier", "stand_firm", "bastion"]
	shapes = ["cuff"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"drag_cuff":
			# The cuff is forged around the fist before it flies.
			_tiles(root, _belt(9, 0.85 * sc, 1.05 * sc, 0.5 * sc), 0.5, {"gather": 0.7, "glass": 0.34})
		"barrier":
			_wall(root, 8, 0.95 * sc, Vector2(0.72, 1.35) * sc, 0.75)
		"stand_firm":
			_posts(root, RiseFx.ring(6, 0.75 * sc, Vector3(0.34, 0.6, 0.34) * sc, 0.25), 0.7)
		"bastion":
			_shell(root, 1.15 * sc, 0.95)
			RayFx.light(root, LIGHT, [RayFx.column(Vector3.ZERO, 1.5 * sc, 7.0)], 0.7, {"floor": 1.8 * sc, "boil": 0.5})
			# The order goes out as far as it reaches.
			StrandFx.up(root, StrandFx.hoop(), LIGHT, [[Transform3D(Basis.from_scale(Vector3(7, 1, 7)), Vector3(0, 0.35, 0)), 0.05, 0.34]], 0.75,
				{"swell": Vector2(0.12, 1.0), "taper": 0.0, "beads": 12.0})
		_:
			_guard(root, sc)


## Sworn Guard: a small arc of tiles locks in front of Cordon, and a shell
## closes over every ally in reach.
func _guard(root: Node3D, sc: float) -> void:
	_tiles(root, _belt(8, 0.85 * sc, 0.85 * sc, 0.56 * sc) + _belt(8, 0.88 * sc, 1.32 * sc, 0.5 * sc, 0.06, 0.5), 0.7, {"gather": 0.8, "glass": 0.24})
	var me = root.get_parent()
	if not me is Champion or not AbilityFx.viewer_sees(me):
		return
	var reach: float = me.data.passive.radius if me.data != null and me.data.passive != null else 6.0
	for u in Game.units:
		if is_instance_valid(u) and u != me and u.is_champion and u.alive and u.team == me.team \
				and Game.flat_dist(u.global_position, me.global_position) <= reach and AbilityFx.viewer_sees(u):
			var over := AbilityFx.attach_root(u, 1.2)
			if over != null:
				_shell(over, 0.9 * AbilityFx._scale(u), 0.8, 0.1, 0.08)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground == "bastion":
		_shell(root, 1.12 * sc, 1.2)
		PaneFx.pool(root, Color(LIGHT[1]), 1.5 * sc, 0.8, 0.35)
	else:
		# Tall panels slide in from every side and lock into one wall.
		_wall(root, 9, 1.0 * sc, Vector2(0.72, 1.55) * sc, 1.1)
		PaneFx.pool(root, Color(LIGHT[1]), 1.4 * sc, 0.7, 0.35)
	if AbilityFx._ok(src) and src != u:
		StrandFx.cord(src, u, 0.7, LIGHT, [], 0.26)
	return true


## The rim closes panel by panel while the warning runs.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var n := _count(r)
	var size := Vector2(TAU * r * 0.92 / n * 0.94, 0.42)
	_tiles(tel, PaneFx.ring(n, r * 0.92, size, 0.0, 0.0, area.delay * 0.75 / n, PI), area.delay + 0.25, {"glass": 0.2, "leave": 0.12}, PaneFx.panel())


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var n := _count(r)
	# The full wall slams up, with posts of light driven through the deck.
	var wall := PaneFx.ring(n, r * 0.92, Vector2(TAU * r * 0.92 / n * 0.96, 1.45), 0.0, 0.0, 0.0, PI)
	_tiles(root, wall, 1.1, {"snap": 0.12, "glass": 0.26, "tiles": 2.6}, PaneFx.panel())
	_posts(root, RiseFx.ring(11, r * 0.66, Vector3(0.42, 0.95, 0.42), 0.28, 0.02, 0.3), 1.0)
	_posts(root, RiseFx.ring(7, r * 0.36, Vector3(0.3, 0.5, 0.3), 0.3, 0.05, 0.3), 0.85)
	PuffFx.burst(root, Color("2E6A70"), Color("BFF5EE"), PuffFx.ring(12, r * 0.8, 0.8, 1.2, 0.8), 0.7, 0.35)
	PaneFx.pool(root, Color(LIGHT[1]), r, 0.8, 0.5)


## Drag Line's cuff: six tiles round a ring, spinning as it flies.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var cuff := _tiles(node, _belt(6, w * 0.52, 0.0, w * 0.56), 60.0, {"glass": 0.5, "spin": 7.0, "edge": 1.3})
	cuff.rotation.x = PI / 2.0
	var bands := []
	for z in [-0.26, 0.26]:
		bands.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * w * 0.56), Vector3(0, 0, z * w)), 0.0, 0.16])
	StrandFx.up(node, StrandFx.hoop(), LIGHT, bands, 60.0, {"taper": 0.0, "beads": 6.0})


func tether(shot, rec: Dictionary) -> bool:
	if rec.ground != "drag_cuff" or not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, 2.0, LIGHT, [], 0.24)
	if line != null:
		line.to_up = 0.0
		line.pay_out = 0.01
	return line != null


## The cuff snaps shut on the shins and pins itself to the deck.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, src) -> void:
	if rec.ground != "drag_cuff":
		root.add_child(AbilityFx.sprite(Color(LIGHT[1], 0.5), 0.8 * sc, "dot", Vector3.ZERO))
		return
	_tiles(root, _belt(7, 0.62 * sc, -0.66 * sc, 0.6 * sc), 0.95, {"gather": 1.3, "glass": 0.42, "edge": 1.2})
	var pins := []
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var way := Vector3(sin(a), 0, cos(a))
		pins.append([_line(way * 0.6 * sc + Vector3(0, -0.45 * sc, 0), way * 1.25 * sc + Vector3(0, -0.97 * sc, 0)), 0.1, 0.16])
	StrandFx.up(root, StrandFx.line(), LIGHT, pins, 0.8, {"draw_time": 0.08, "taper": 0.0})
	if AbilityFx._ok(src):
		StrandFx.cord(src, _u, 0.45, LIGHT, [], 0.24)


# ---------------------------------------------------------------- pieces

func _tiles(root: Node3D, pieces: Array, life: float, look := {}, mesh: Mesh = null) -> PaneFx.Panes:
	if mesh == null:
		mesh = PaneFx.hex()
		look = look.merged({"unfold": 1.0})
	return PaneFx.up(root, mesh, LIGHT, pieces, life, look)


## `n` tiles in a belt `r` wide at height `y`, facing out.
func _belt(n: int, r: float, y: float, size: float, delay := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in n:
		var a := TAU * (i + turn) / n
		var way := Vector3(sin(a), 0, cos(a))
		out.append([Transform3D(PaneFx.facing(way) * Basis.from_scale(Vector3(size, size, 1)), way * r + Vector3(0, y, 0)), delay + 0.012 * i])
	return out


## A closed shell of tiles as tall as a Voyager.
func _shell(root: Node3D, r: float, life: float, delay := 0.0, glass := 0.16) -> void:
	_tiles(root, PaneFx.dome(r, r * 0.74, Vector3(0, 0.12, 0), 0.24, delay, 1.7), life, {"gather": 0.5, "glass": glass})


func _wall(root: Node3D, n: int, r: float, size: Vector2, life: float) -> void:
	_tiles(root, PaneFx.ring(n, r, size, 0.0, 0.0, 0.015), life, {"gather": 0.9, "glass": 0.22, "tiles": 3.2}, PaneFx.panel())


func _posts(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, _post(), POST_LOW, POST_TOP, pieces, life, 1.3, 0.8)


func _count(r: float) -> int:
	return clampi(roundi(r * 5.5), 10, 22)


## The transform that runs a one-unit line from `a` to `b`.
static func _line(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var far := maxf(way.length(), 0.01)
	return Transform3D(Basis(Quaternion(Vector3.UP, way / far)) * Basis.from_scale(Vector3(1, far, 1)), a)


## A six-sided post with a flat, beveled top.
static func _post() -> ArrayMesh:
	return RiseFx._made("hexpost", func(st: SurfaceTool) -> void:
		var top := []
		for i in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			var p := Vector3(cos(a), 0, sin(a)) * 0.5
			var q := Vector3(cos(b), 0, sin(b)) * 0.5
			var up := Vector3(0, 0.9, 0)
			var cap := Vector3(0, 1.0, 0)
			RiseFx._face(st, [p, p + up, q + up, q])
			RiseFx._face(st, [p + up, p * 0.74 + cap, q * 0.74 + cap, q + up])
			top.append(p * 0.74 + cap)
		top.reverse()
		RiseFx._face(st, top))
