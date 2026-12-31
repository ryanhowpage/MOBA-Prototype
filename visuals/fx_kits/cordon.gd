extends FxKit
## Cordon's effects: walls, cuffs and domes built out of hard-light tiles. What
## his kit leaves on the deck (abilities/kits/cordon_kit.gd) is drawn by
## line_look() and ring_look(); a skin overrides light() and ring_wall().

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


# ------------------------------------------------------ things on the ground

## Outer glow, body and heart of his lines.
func light() -> Array:
	return LIGHT


## Drag Line's mark: a post in the spot, a circle as wide as they may walk, and
## the line from it to whoever it holds.
func line_look(z: CordonKit.Line, rec: Dictionary, delta: float) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var pulls := AbilityData.new()
		pulls.pull_distance = 1.0
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, Color(LIGHT[1]), "drag_cuff")
		AbilityFx.mark_zone(look.floor, z.team, pulls)
		look.floor.set_shader_parameter("intensity", 0.4)
		# A post in the spot, and a low fence of light as far out as they may go.
		_posts(z, [[Transform3D(Basis.from_scale(Vector3(0.4, 0.85, 0.4)), Vector3.ZERO), 0.0]], z.total + 0.3)
		_posts(z, RiseFx.ring(9, z.radius, Vector3(0.2, 0.62, 0.2), 0.0, 0.06, 0.0), z.total + 0.1)
		StrandFx.up(z, StrandFx.hoop(), light(), [[Transform3D(Basis.from_scale(Vector3(z.radius, 1, z.radius)), Vector3(0, 0.5, 0)), 0.1, 0.14]], z.total, {"taper": 0.0, "beads": 9.0, "bead_speed": 0.7})
		look.cord = null
		look.age = 0.0
		z.set_meta("look", look)
	look.age += delta
	look.floor.set_shader_parameter("fade", clampf(z.left / 0.3, 0.0, 1.0))
	if look.cord == null and is_instance_valid(z.victim):
		look.cord = StrandFx.cord(z, z.victim, z.left + 1.5, light(), [], 0.2)
	if is_instance_valid(look.cord) and is_instance_valid(z.victim):
		# It hums tighter the closer they are to the edge.
		var pull := Game.flat_dist(z.global_position, z.victim.global_position) / z.radius
		for l in look.cord.lines:
			l.mat.set_shader_parameter("strength", 0.7 + 0.8 * clampf(pull, 0.0, 1.0))


## Bastion Protocol's ring: a low wall on the edge itself.
func ring_look(z: CordonKit.Ring, rec: Dictionary, _delta: float) -> void:
	if not z.has_meta("floor"):
		var stuns := AbilityData.new()
		stuns.stun_duration = 1.0
		var floor_ := AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, Color(LIGHT[1]), "bastion")
		AbilityFx.mark_zone(floor_, z.team, stuns)
		floor_.set_shader_parameter("intensity", 0.35)
		floor_.set_shader_parameter("edge_width", 0.03)
		z.set_meta("floor", floor_)
		ring_wall(z, z.radius, z.left)
	z.get_meta("floor").set_shader_parameter("fade", clampf(z.left / 0.4, 0.0, 1.0))


## The wall, `r` out, that stands for `life` seconds. Low enough to fight over.
func ring_wall(root: Node3D, r: float, life: float) -> void:
	const N := 36
	_tiles(root, PaneFx.ring(N, r, Vector2(TAU * r / N * 0.94, 0.75), 0.0, 0.0, 0.008, PI), life, {"glass": 0.16, "tiles": 2.0, "leave": 0.3}, PaneFx.panel())
	_posts(root, RiseFx.ring(12, r, Vector3(0.26, 0.95, 0.26), 0.0, 0.05, 0.0), life)


func moment(what: String, ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> void:
	var from := Vector3(float(ev.get("px", root.global_position.x)), 0.0, float(ev.get("pz", root.global_position.z)))
	match what:
		"yank":
			# The line goes taut, and the deck scrapes the way they are dragged.
			var way := from - root.global_position
			way.y = 0.0
			StrandFx.up(root, StrandFx.line(), light(), [[_line(Vector3(0, 0.6, 0), way + Vector3(0, 0.3, 0)), 0.0, 0.42]], 0.4, {"draw_time": 0.05, "taper": 0.0, "beads": 8.0})
			StrandFx.up(root, StrandFx.hoop(), light(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9), way + Vector3(0, 0.2, 0)), 0.0, 0.3]], 0.45, {"taper": 0.0, "swell": Vector2(1.4, 0.3)})
			PuffFx.burst(root, Color("2E6A70"), Color("BFF5EE"), PuffFx.ring(7, 0.4, 0.7, 1.4, 0.4), 0.5, 0.35)
		"snap":
			# Its two ends fly apart.
			var way := (from - root.global_position).limit_length(3.0)
			way.y = 0.0
			_tiles(root, _belt(6, 0.7, 0.8, 0.4), 0.45, {"gather": -0.8, "glass": 0.3})
			StrandFx.up(root, StrandFx.line(), light(), [[_line(Vector3(0, 0.8, 0), way + Vector3(0, 0.1, 0)), 0.0, 0.12]], 0.3, {"wriggle": 0.4})
		"crossed":
			# The stretch of wall they ran into lights up.
			var out := root.global_position - from
			out.y = 0.0
			var spot := out.normalized() * float(ev.get("r", 6.0)) - out
			var side := out.normalized().cross(Vector3.UP)
			var row := []
			for i in 5:
				row.append([Transform3D(PaneFx.facing(out.normalized()) * Basis.from_scale(Vector3(0.7, 1.9 - 0.3 * absf(i - 2), 1)), spot + side * 0.72 * (i - 2) + Vector3(0, 0.85, 0)), 0.02 * absf(i - 2)])
			_tiles(root, row, 0.7, {"glass": 0.5, "edge": 1.5, "snap": 0.08}, PaneFx.panel())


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
