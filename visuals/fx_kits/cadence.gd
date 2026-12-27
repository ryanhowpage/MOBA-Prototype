extends FxKit
## Cadence's effects: signals you can see. Carrier is a tuned pulse shedding
## arcs, Uptempo a ring of level bars keeping the beat, Static a wall of torn
## signal, and Open Channel a mast of light calling the whole crew.

## Harmony's second voice.
const VIOLET := Color("C9B4FF")
const STATIC := preload("res://visuals/fx_kits/cadence_static.gdshader")

static var _wall: ArrayMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/cadence.gdshader")
	grounds = ["carrier_wave", "level_bars", "torn_rows", "mast_arcs", "accord"]
	shapes = ["pulse", "static_wall"]
	fronts = ["static_wall"]
	hop_size = 0.7
	hop_trail = true


## Two spirals that wind up a body half a turn apart.
static func _winds(root: Node3D, a: Color, b: Color, r: float, tall: float, life: float, turns := 1.6) -> void:
	for i in 2:
		StrandFx.up(root, StrandFx.helix(turns, 0.7), StrandFx.tint([a, b][i]),
			[[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.05, 0)), 0.0, 0.24]],
			life, {"spin": 5.0, "draw_time": life * 0.45, "beads": 3.0, "bead_speed": -2.0})


## Lyre strings that spring up round her feet and ring.
static func _strings(root: Node3D, col: Color, r: float, tall: float, life: float) -> void:
	var out := []
	for p in RiseFx.ring(7, r, Vector3(1, tall, 1), 0.0, 0.0, 0.5):
		out.append([Transform3D(Basis.from_scale(Vector3(1, p[0].basis.y.length(), 1)), p[0].origin), p[1], 0.13])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(col), out, life, {"wriggle": 0.05, "wriggle_size": 3.0})


## Arcs of a signal leaving `root` along +Z, one after the other.
static func _waves(root: Node3D, col: Color, at: Vector3, r: float, life: float, count := 3, wide := 1.5) -> void:
	var out := []
	for i in count:
		# Tipped up to the camera, so they read as standing waves.
		out.append([Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3.ONE * r * (0.45 + 0.4 * i)), at), 0.07 * i, 0.16 + 0.05 * i])
	StrandFx.up(root, StrandFx.arc(wide), StrandFx.tint(col), out, life, {"swell": Vector2(0.45, 1.25)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"carrier_wave":
			_strings(root, rec.color, 0.62 * sc, 1.15 * sc, 0.5)
		"level_bars":
			_winds(root, rec.color, Color.WHITE, 0.6 * sc, 1.7 * sc, 0.6)
		"torn_rows":
			_strings(root, VIOLET, 0.7 * sc, 0.9 * sc, 0.4)
		"mast_arcs":
			_mast(root, rec, sc)
		_:
			_strings(root, rec.color, 0.55 * sc, 0.8 * sc, 0.55)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not rec.ground in ["carrier_wave", "torn_rows"]:
		return
	var d := AbilityFx.aim_dir(ev, u)
	var out := Node3D.new()
	root.add_child(out)
	out.rotation.y = atan2(d.x, d.z)
	_waves(out, rec.color, Vector3(0, 1.0, 0.25), 1.5, 0.45)


## Open Channel: a mast of light over her head, calling to both sides, while
## hoops roll down it.
func _mast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var life := 1.1
	RayFx.light(root, StrandFx.tint(rec.color), [RayFx.column(Vector3.ZERO, 0.6 * sc, 3.6 * sc)], life * 0.8, {"flow": 9.0, "floor": 0.9 * sc})
	var hoops := []
	for i in 4:
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * (1.5 - 0.22 * i) * sc), Vector3(0, (0.35 + 0.72 * i) * sc, 0)), 0.06 * i, 0.2])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), hoops, life * 0.8, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	# The antenna sign: arcs on both sides of the top, facing the camera.
	var arcs := []
	for side in [-1.0, 1.0]:
		for i in 3:
			var face := Basis(Vector3.RIGHT, PI / 2.0 - 0.6) * Basis(Vector3.UP, side * PI / 2.0)
			arcs.append([Transform3D(face * Basis.from_scale(Vector3.ONE * (0.55 + 0.42 * i) * sc), Vector3(0, 2.75 * sc, 0)), 0.1 + 0.1 * i, 0.24])
	StrandFx.up(root, StrandFx.arc(1.35), StrandFx.tint(rec.accent.lerp(rec.color, 0.5)), arcs, life - 0.2, {"swell": Vector2(0.7, 1.1)})


## Uptempo lands: level bars jump up round the circle, the beat running round.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var r: float = area.radius
	# It only speeds her crew up, so the rim isn't the orange of a hit.
	mat.set_shader_parameter("edge_color", rec.accent)
	var n := clampi(int(r * 8.0), 18, 38)
	var bars := []
	for i in n:
		var a := TAU * i / n
		var way := Vector3(sin(a), 0, cos(a))
		var beat := 0.55 + 0.45 * sin(i * 2.4)
		var tall := (0.55 + 1.0 * beat) * (1.0 - 0.5 * maxf(way.z, 0.0))
		bars.append([Transform3D(Basis.from_scale(Vector3(1, tall, 1)), way * r * 0.84), 0.16 * fposmod(float(i) / n * 2.0, 1.0), 0.5])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(rec.color), bars, 0.7, {"draw_time": 0.12, "climb": 0.25})
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), [
		[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.84), Vector3(0, 0.12, 0)), 0.0, 0.3],
		[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.6), Vector3(0, 0.12, 0)), 0.1, 0.2]],
		0.75, {"swell": Vector2(0.3, 1.0), "climb": 0.5, "taper": 0.0})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"carrier_wave":
			# The pulse settles in: soft hoops sink round the ally.
			var hoops := []
			for i in 3:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * (0.85 - 0.12 * i) * sc), Vector3(0, (0.3 + 0.55 * i) * sc, 0)), 0.07 * i, 0.2])
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.accent), hoops, 0.7, {"swell": Vector2(1.5, 0.9), "taper": 0.0})
		"level_bars":
			_winds(root, rec.color, Color.WHITE, 0.75 * sc, 1.5 * sc, 0.8, 2.2)
		"mast_arcs":
			if AbilityFx._ok(src) and src != u:
				StrandFx.cord(src, u, 0.8, StrandFx.tint(rec.color), [], 0.4)
				_winds(root, rec.color, rec.accent, 0.7 * sc, 1.7 * sc, 0.8)
	return true


## Harmony: two voices wind up the ally and close in one bright chord.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	_winds(root, rec.color, VIOLET, 0.85 * sc, 1.9 * sc, 1.0, 1.25)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), [
		[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.15, 0)), 0.0, 0.22],
		[Transform3D(Basis.from_scale(Vector3.ONE * 0.75 * sc), Vector3(0, 1.95 * sc, 0)), 0.35, 0.26]],
		0.7, {"swell": Vector2(0.5, 1.0), "taper": 0.0})
	AbilityFx.particles(root, {"tex": "spark", "col": rec.color, "pos": Vector3(0, 1.9 * sc, 0), "amount": 14, "life": 0.6,
		"speed": 2.0, "spread": 180.0, "size": 0.1, "once": true})
	return true


## Static on an enemy: their signal tears, in broken rings and snow.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "torn_rows":
		var arcs := []
		for i in 6:
			var way := Basis(Vector3.UP, TAU * i / 3.0 + 0.5 * RiseFx.odd(i))
			arcs.append([Transform3D(way * Basis.from_scale(Vector3.ONE * 0.75 * sc), Vector3(0, (0.75 - 0.42 * (i / 3)) * sc, 0)), 0.05 * i, 0.2])
		StrandFx.up(root, StrandFx.arc(1.3), StrandFx.tint(VIOLET), arcs, 0.6, {"wriggle": 0.22, "wriggle_size": 6.0, "spin": 3.0})
		AbilityFx.particles(root, {"tex": "square", "col": Color.WHITE, "amount": 22, "life": 0.4, "box": Vector3(0.5, 0.8, 0.4) * sc,
			"speed": 0.3, "spread": 180.0, "size": 0.09, "once": true})
		return
	var hoops := []
	for i in 2:
		hoops.append([Transform3D(Basis(Vector3.RIGHT, 0.9 - 1.8 * i) * Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3.ZERO), 0.05 * i, 0.2])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), hoops, 0.45, {"swell": Vector2(0.3, 1.1), "taper": 0.0})


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "static_wall":
		_static(node, rec, w)
		return
	# A pulse of light inside three tilted rings.
	node.add_child(AbilityFx.sprite(rec.color, w * 1.7, "dot", Vector3.ZERO))
	node.add_child(AbilityFx.sprite(Color(2, 2, 2), w * 0.75, "dot", Vector3.ZERO))
	var rings := []
	for i in 3:
		var tilt := Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, 1.05)
		rings.append([Transform3D(tilt * Basis.from_scale(Vector3.ONE * w * 0.62), Vector3.ZERO), 0.0, 0.1])
	StrandFx.up(node, StrandFx.hoop(), StrandFx.tint(rec.color), rings, 60.0, {"taper": 0.0})
	var wake := Wake.new()
	wake.color = rec.color
	node.add_child(wake)


## A wall `w` wide that bows forward in the middle, made of torn signal.
func _static(node: Node3D, rec: Dictionary, w: float) -> void:
	if _wall == null:
		_wall = _bowed_wall()
	var mat := ShaderMaterial.new()
	mat.shader = STATIC
	var tint := StrandFx.tint(rec.color)
	mat.set_shader_parameter("deep", tint[0])
	mat.set_shader_parameter("mid", tint[1])
	mat.set_shader_parameter("hot", rec.accent.lerp(Color.WHITE, 0.4))
	# Thick enough to read when it is seen along its edge.
	for i in 4:
		var m := AbilityFx._mesh(node, _wall, mat, Vector3(0, -0.95, -0.26 * i), Vector3.ZERO)
		m.scale = Vector3(w * (1.0 - 0.1 * i), 2.1 - 0.4 * i, w * 0.5)
	# Loose signal streaming back off it.
	var tails := []
	for i in 7:
		var at := Vector3((i / 6.0 - 0.5) * w * 0.9, -0.6 + 0.85 * RiseFx.odd(i * 3), 0.0)
		tails.append([Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1, 1.3 + 0.9 * RiseFx.odd(i), 1)), at), 0.0, 0.16])
	StrandFx.up(node, StrandFx.line(), StrandFx.tint(rec.color), tails, 60.0, {"wriggle": 0.16, "wriggle_size": 6.0, "wisp": 0.6})
	# The live edge at its foot, as wide as what it hits.
	StrandFx.up(node, StrandFx.arc(1.4), StrandFx.tint(rec.accent), [
		[Transform3D(Basis.from_scale(Vector3(w * 0.78, 1, w * 0.78)), Vector3(0, -0.85, -w * 0.62)), 0.0, 0.2]], 60.0,
		{"wriggle": 0.1, "wriggle_size": 5.0})


static func _bowed_wall() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var x := i / 16.0
		var t := x * 2.0 - 1.0
		for y in [1.0, 0.0]:
			st.set_uv(Vector2(x, 1.0 - y))
			st.add_vertex(Vector3(t * 0.5, y, (1.0 - t * t) * 0.3))
	return st.commit()


## Basic attack: a plucked beat, its strings still shaking behind it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var glow := StrandFx.tint(rec.color)
	# A bow of light in front, bent the way it flies.
	StrandFx.up(node, StrandFx.arc(2.2), glow, [[Transform3D(Basis.from_scale(Vector3(0.3, 1, 0.22)), Vector3(0, 0, 0.08)), 0.0, 0.17], [Transform3D(Basis.from_scale(Vector3(0.22, 1, 0.16)), Vector3(0, 0, -0.12)), 0.0, 0.12]], HandShots.FLIGHT, {"taper": 0.4})
	var strings := []
	for i in 4:
		strings.append([Transform3D(HandShots.BACK * Basis.from_scale(Vector3(1, 1.0 - 0.12 * absf(i - 1.5), 1)), Vector3(0.12 * (i - 1.5), 0, 0.2)), 0.0, 0.09])
	StrandFx.up(node, StrandFx.line(), glow, strings, HandShots.FLIGHT, {"wriggle": 0.07, "wriggle_size": 6.0})
	HandShots.streak(node, StrandFx.tint(VIOLET), 0.8, 0.24, Vector3(0, 0, 0.15))


func loose(f: Node3D, rec: Dictionary, _u) -> void:
	HandShots.hoop(f, StrandFx.tint(rec.color), 0.3, 0.26)
	HandShots.hoop(f, StrandFx.tint(VIOLET), 0.44, 0.3, 0.12, 0.1, 0.04)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	_waves(root, rec.color, Vector3.ZERO, 0.5, 0.35, 3, 1.6)
	var back := Node3D.new()
	back.rotation.y = PI
	root.add_child(back)
	_waves(back, VIOLET, Vector3.ZERO, 0.4, 0.35, 2, 1.6)
	HandShots.burst(root, StrandFx.tint(rec.color), 5, 0.45, 0.1, 0.26, -0.6)



## Arcs left hanging behind a pulse, wherever the viewer can see: an enemy's
## path through the fog stays hidden.
class Wake extends Node3D:
	const STEP := 1.0
	var color := Color.WHITE
	var _last := Vector3.INF
	var _team := -1

	func _ready() -> void:
		var n := get_parent()
		while n != null and not "team" in n:
			n = n.get_parent()
		if n != null:
			_team = n.team

	func _process(_delta: float) -> void:
		var here := global_position
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		_last = here
		if not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, Vector3(here.x, 0, here.z))):
			return
		var root := AbilityFx.spawn_root(here - way * 0.4, 0.6)
		if root == null:
			return
		root.rotation.y = atan2(way.x, way.z)
		StrandFx.up(root, StrandFx.arc(1.7), StrandFx.tint(color), [
			[Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3.ONE * 0.55), Vector3(0, 0, -0.5)), 0.0, 0.15]],
			0.45, {"swell": Vector2(0.6, 1.5)})
