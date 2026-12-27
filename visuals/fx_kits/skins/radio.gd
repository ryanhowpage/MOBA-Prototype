extends RefCounted
## What Wiretap's skins draw their effects with: dots and dashes on a wire,
## webs of lines, plugs, brass feathers, a clockwork parrot and a small ship
## made of static. Presentation only.

const Finds := preload("res://visuals/fx_kits/skins/finds.gd")
const Sig := preload("res://visuals/fx_kits/skins/signals.gd")
const Fx := preload("res://visuals/fx_kits/wiretap.gd")
## How long each mark on a wire is, in steps. It spells nothing.
const MARKS := [1, 3, 1, 1, 3, 3, 1, 3, 1, 1, 1, 3]
const BRASS := ["8A5A18", "FFCB70", "FFF6DC"]


# ----------------------------------------------------------- dots and dashes

## Marks along the line from `a` to `b`, for StrandFx.up with its line(): they
## light up one after the other over `run` seconds. `step` is a dot's length.
static func code(a: Vector3, b: Vector3, width := 0.1, delay := 0.0, run := 0.25, step := 0.15, first := 0) -> Array:
	var out := []
	var far := a.distance_to(b)
	var at := 0.0
	var i := first
	while at < far - step * 0.5:
		var long: float = minf(step * MARKS[i % MARKS.size()], far - at)
		out.append([Sig.span(a.lerp(b, at / far), a.lerp(b, (at + long) / far)), delay + run * at / far, width])
		at += long + step
		i += 1
	return out


## The same round a circle `r` wide.
static func code_ring(r: float, y: float, width := 0.1, delay := 0.0, run := 0.3, step := 0.16, first := 0) -> Array:
	var out := []
	var at := 0.0
	var i := first
	while at < TAU * r - step * 1.5:
		var end: float = minf(at + step * MARKS[i % MARKS.size()], TAU * r - step)
		var p := Vector3(sin(at / r), 0, cos(at / r)) * r + Vector3(0, y, 0)
		var q := Vector3(sin(end / r), 0, cos(end / r)) * r + Vector3(0, y, 0)
		out.append([Sig.span(p, q), delay + run * at / (TAU * r), width])
		at = end + step
		i += 1
	return out


static func marks(root: Node3D, colors: Array, rows: Array, life: float, look := {}) -> StrandFx.Strands:
	return StrandFx.up(root, StrandFx.line(), colors, rows, life, {"taper": 0.0}.merged(look, true))


## A web lying `y` over the deck: `spokes` lines out to `r`, and a line round
## them at each of `rounds` (shares of `r`). It is drawn from the middle out.
static func web(r: float, spokes: int, rounds: Array, y := 0.1, width := 0.08, delay := 0.0, run := 0.25, turn := 0.0) -> Array:
	var out := []
	for i in spokes:
		var way := Vector3(sin(turn + TAU * i / spokes), 0, cos(turn + TAU * i / spokes))
		var next := Vector3(sin(turn + TAU * (i + 1) / spokes), 0, cos(turn + TAU * (i + 1) / spokes))
		out.append([Sig.span(way * r * 0.12 + Vector3(0, y, 0), way * r + Vector3(0, y, 0)), delay + 0.01 * i, width])
		for k: float in rounds:
			out.append([Sig.span(way * r * k + Vector3(0, y, 0), next * r * k + Vector3(0, y, 0)), delay + run * k + 0.012 * i, width * 0.85])
	return out


## Glass knobs with a light in each, at `at`: dots on the ends of a web.
static func knobs(root: Node3D, places: Array, size: float, col: Color, life: float) -> void:
	for p: Vector3 in places:
		var s := AbilityFx.sprite(Color(col, 0.9), size, "dot", p)
		root.add_child(s)
		var go := s.create_tween()
		go.tween_interval(life * 0.6)
		go.tween_property(s.material_override, "albedo_color:a", 0.0, life * 0.4)


# ------------------------------------------------------------------- props

## A switchboard plug one unit long along +Z: brass tip first, cloth cord last.
static func plug() -> ArrayMesh:
	return PropFx.made("radio_plug", func(st: SurfaceTool) -> void:
		var brass := func(_t: float) -> Color: return PropFx.paint("F0B848", 0.35)
		var dark := func(_t: float) -> Color: return PropFx.paint("5A3A6A", 0.2)
		var rope := func(_t: float) -> Color: return PropFx.paint("F0B878", 0.3)
		Finds.tube(st, [Vector3(0, 0, 0.5), Vector3(0, 0, 0.42), Vector3(0, 0, 0.36), Vector3(0, 0, 0.31), Vector3(0, 0, 0.05)], [0.02, 0.085, 0.05, 0.075, 0.075], brass, 8)
		Finds.tube(st, [Vector3(0, 0, 0.06), Vector3(0, 0, 0.02), Vector3(0, 0, -0.28), Vector3(0, 0, -0.34)], [0.11, 0.15, 0.13, 0.07], dark, 8)
		Finds.tube(st, [Vector3(0, 0, -0.33), Vector3(0, 0, -0.5)], [0.055, 0.045], rope, 6))


## A telegraph pole one unit tall with two arms and glass knobs.
static func pole() -> ArrayMesh:
	return PropFx.made("radio_pole", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("8A6248", 0.18)
		PropFx.box(st, Vector3(0, 0.5, 0), Vector3(0.075, 1.0, 0.075), wood, 0.75)
		for i in 2:
			var y := 0.90 - 0.18 * i
			var w := 0.27 - 0.06 * i
			PropFx.box(st, Vector3(0, y, 0), Vector3(w * 2.0, 0.045, 0.05), wood)
			for s: float in [-1.0, 1.0]:
				PropFx.lathe(st, [[0.034, 0.0, PropFx.paint("9ADCC8", 0.6)], [0.040, 0.03, PropFx.paint("9ADCC8", 0.6)], [0.026, 0.075, PropFx.paint("E8FFF4", 0.7)], [0.0, 0.08, PropFx.paint("E8FFF4", 0.7)]], 7, 0.0, TAU, Vector3(w * 0.88 * s, y + 0.02, 0)))


## A brass feather one unit long, standing on its quill, flat to +Z.
static func feather() -> ArrayMesh:
	return PropFx.made("radio_feather", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("E8AC48", 0.30)
		var warm := PropFx.paint("C07830", 0.25)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.02, 0.0), Vector2(0.02, 0.0), Vector2(0.15, 0.30), Vector2(0.17, 0.62), Vector2(0.10, 0.88), Vector2(0.0, 1.0), Vector2(-0.10, 0.88), Vector2(-0.17, 0.62), Vector2(-0.15, 0.30)]), 0.03, gold)
		PropFx.box(st, Vector3(0, 0.45, 0), Vector3(0.03, 0.92, 0.05), PropFx.paint("FFF0C8", 0.5))
		for i in 3:
			for s: float in [-1.0, 1.0]:
				PropFx.box(st, Vector3(0.08 * s, 0.38 + 0.17 * i, 0), Vector3(0.12, 0.018, 0.04), warm))


## Feathers thrown up from `at`: they turn as they fall and never hurry.
static func feathers(root: Node3D, at: Vector3, count: int, out_v := 1.5, up_v := 1.6, size := 0.34, life := 0.95) -> void:
	PropFx.play(root, feather(), count, life, out_v * life + at.length() + 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 7)) / count
		var far := out_v * (0.6 + 0.6 * RiseFx.odd(i * 3 + 1)) * (1.0 - exp(-2.6 * t)) / 2.6 * 1.7
		var high := at.y + up_v * t * (0.7 + 0.5 * RiseFx.odd(i + 11)) - 1.35 * t * t
		var s := PropFx.pop(t - 0.012 * i, life - 0.012 * i, 0.08, 0.3) * size * (0.8 + 0.4 * RiseFx.odd(i * 5 + 2))
		if s <= 0.0:
			return PropFx.GONE
		var lie := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.9 + 0.6 * sin(t * 6.0 + i)) * Basis(Vector3.BACK, 0.7 * sin(t * 4.5 + i * 2.0))
		return Transform3D(lie * Basis.from_scale(Vector3.ONE * s), Vector3(at.x + sin(a) * far, maxf(high, 0.06), at.z + cos(a) * far)), {"metal": 0.35, "rough": 0.4})


## The clockwork parrot, one unit tall from its feet, looking +Z.
static func parrot() -> ArrayMesh:
	return PropFx.made("radio_parrot", func(st: SurfaceTool) -> void:
		var gold := Finds._blend("C07A2C", "F4C468", 0.22)
		var plum := PropFx.paint("9A6AC0", 0.25)
		var teal := PropFx.paint("5AB0A0", 0.25)
		var pale := PropFx.paint("FFF0CC", 0.4)
		Finds.tube(st, [Vector3(0, 0.08, -0.06), Vector3(0, 0.26, -0.02), Vector3(0, 0.46, 0.02), Vector3(0, 0.62, 0.04), Vector3(0, 0.70, 0.05)], [0.06, 0.17, 0.19, 0.13, 0.11], gold, 9)
		Finds.tube(st, [Vector3(0, 0.66, 0.04), Vector3(0, 0.76, 0.05), Vector3(0, 0.88, 0.06), Vector3(0, 0.95, 0.05)], [0.11, 0.155, 0.13, 0.04], gold, 9)
		# The beak hooks down.
		Finds.tube(st, [Vector3(0, 0.80, 0.18), Vector3(0, 0.79, 0.27), Vector3(0, 0.71, 0.31)], [0.075, 0.055, 0.012], func(_t: float) -> Color: return pale, 7)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.125 * s, 0.83, 0.12), Vector3(0.05, 0.06, 0.06), PropFx.paint("2A1C18", 0.0))
			PropFx.box(st, Vector3(0.150 * s, 0.84, 0.13), Vector3(0.012, 0.025, 0.025), pale)
			PropFx.box(st, Vector3(0.06 * s, 0.03, 0.02), Vector3(0.05, 0.06, 0.12), pale)
			# Wings a little open, three feathers each.
			for i in 3:
				var col: Color = [gold.call(0.9), teal, plum][i]
				var tip := Vector3((0.50 - 0.09 * i) * s, 0.42 - 0.13 * i, -0.18)
				var q := [Vector3(0.15 * s, 0.58 - 0.08 * i, 0.02), Vector3(0.36 * s, 0.60 - 0.10 * i, -0.08), tip, Vector3(0.18 * s, 0.40 - 0.08 * i, -0.02)]
				PropFx.face(st, q, col)
				q.reverse()
				PropFx.face(st, q, col)
		for i in 3:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.05, -0.30), Vector2(0.05, -0.30), Vector2(0.06, 0.20), Vector2(-0.06, 0.20)]), 0.03, [plum, gold.call(0.8), teal][i], Vector3(0.09 * (i - 1), 0.10, -0.12 - 0.02 * i))
		# A crest.
		for i in 3:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.025, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.17 - 0.03 * i)]), 0.04, [teal, plum, teal][i], Vector3(0, 0.92 - 0.02 * i, 0.04 - 0.07 * i)))


## The parrot at `at`, `size` tall, looking along `way`. It bobs, and leans in
## when `eager`.
static func perch(root: Node3D, at: Vector3, way: Vector3, size: float, life: float, eager := false) -> void:
	var turn := Basis.looking_at(-way, Vector3.UP) if way.length() > 0.05 else Basis.IDENTITY
	PropFx.play(root, parrot(), 1, life, at.length() + size * 2.0, func(_i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t, life, 0.18, 0.16) * size
		if s <= 0.0:
			return PropFx.GONE
		var nod := 0.10 * sin(t * 7.0) + (0.35 * exp(-5.0 * t) if eager else 0.0)
		return Transform3D(turn * Basis(Vector3.RIGHT, nod) * Basis(Vector3.BACK, 0.08 * sin(t * 4.3)) * Basis.from_scale(Vector3(1, 1.0 + 0.04 * sin(t * 14.0), 1) * s), at + Vector3(0, 0.05 * size * absf(sin(t * 7.0)), 0)), {"metal": 0.3, "rough": 0.4})


## A ship's wheel one unit across, flat to +Z.
static func wheel() -> ArrayMesh:
	return PropFx.made("radio_wheel", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("B0703C", 0.22)
		var brass := PropFx.paint("F2BC58", 0.35)
		for i in 16:
			var a := TAU * i / 16.0
			var b := TAU * (i + 1) / 16.0
			var out := PackedVector2Array([Vector2(cos(a), sin(a)) * 0.33, Vector2(cos(a), sin(a)) * 0.40, Vector2(cos(b), sin(b)) * 0.40, Vector2(cos(b), sin(b)) * 0.33])
			PropFx.sheet(st, out, 0.07, wood if i % 4 else brass)
		for i in 8:
			var a := TAU * i / 8.0
			var x := Vector2(cos(a), sin(a))
			var y := Vector2(-x.y, x.x)
			PropFx.sheet(st, PackedVector2Array([x * 0.08 - y * 0.02, x * 0.50 - y * 0.03, x * 0.50 + y * 0.03, x * 0.08 + y * 0.02]), 0.05, wood)
		PropFx.sheet(st, PropFx.round_(0.11, 12), 0.10, brass))


## A small ship made of blocks of static, `size` long, that rocks at `at` and
## sails toward `way`.
static func ship(root: Node3D, at: Vector3, way: Vector3, size: float, life: float, colors: Array) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	node.position = at
	node.rotation.y = atan2(way.x, way.z)
	var c := 0.10
	var all := []
	for z in range(-4, 5):
		# The hull: higher at both ends, narrow at the bow.
		var high: float = [3.0, 2.4, 1.6, 1.4, 1.4, 1.4, 1.6, 2.0, 2.6][z + 4]
		var wide: float = [1.6, 2.0, 2.2, 2.2, 2.2, 2.0, 1.8, 1.2, 0.6][z + 4]
		all.append([Vector3(0, 0, z * c), Vector3(wide * c, high * c, c * 0.88), 0.03 * (z + 4)])
	for m in 2:
		var mz: float = [-0.13, 0.19][m]
		all.append([Vector3(0, 0.12, mz), Vector3(0.025, [0.95, 0.75][m], 0.025), 0.18])
		for row in 3:
			# Set along the hull, so they show from the side.
			var w: float = [0.42, 0.34, 0.22][row] * [1.0, 0.75][m]
			all.append([Vector3(0, 0.32 + 0.23 * row * [1.0, 0.8][m], mz + 0.02), Vector3(0.05, 0.18, w), 0.22 + 0.05 * row])
	Fx.blocks(node, all, life, 0.0, colors)
	node.scale = Vector3.ONE * size
	var rock := node.create_tween().set_loops(8)
	rock.tween_property(node, "rotation:z", 0.16, 0.32).set_trans(Tween.TRANS_SINE)
	rock.tween_property(node, "rotation:z", -0.16, 0.32).set_trans(Tween.TRANS_SINE)
	node.create_tween().tween_property(node, "position", at + way * 0.8 * size, life)
	return node
