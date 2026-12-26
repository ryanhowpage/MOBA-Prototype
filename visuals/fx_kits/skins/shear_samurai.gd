extends "res://visuals/fx_kits/shear.gd"
## Samurai (Shear): one long gold cut, and maple leaves that fall after it.
## Spin Cut is a single stroke all the way round, Finishing Cut falls from
## over the head, Cutting Torch Dash draws a line and walks through it, and
## Molten Rush leaves the ground split by one gold seam under fallen leaves.
## Nothing burns: where the saw threw fire, the leaves lift.

const GOLD := ["8E5A08", "FFCB4A", "FFFBE6"]
const PALE := ["9A8A5A", "FFF0BE", "FFFFFF"]
const DUST := [Color("5A4A40"), Color("D9C8A8")]
## Orange, amber and plum: clear of the red team's color.
const LEAVES := ["E07C22", "F0A83A", "7E2248"]


func _init() -> void:
	# Leaves circle the ready blade instead of the recipe's motes.
	motes = false


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


# ---------------------------------------------------------------- pieces

## A maple leaf one meter across, facing +Z, gently cupped.
static func _leaf(kind: int) -> ArrayMesh:
	return PropFx.made("samurai_leaf_%d" % kind, func(st: SurfaceTool) -> void:
		var tips := [0.34, 0.44, 0.50, 0.56, 0.50, 0.44, 0.34]
		var rim := []
		for i in 7:
			var a := deg_to_rad(-90.0 + 360.0 * (i + 0.5) / 7.0)
			rim.append(Vector3(cos(a), sin(a), 0.16 * tips[i]) * Vector3(tips[i], tips[i], 1.0))
			var b := deg_to_rad(-90.0 + 360.0 * (i + 1.0) / 7.0)
			rim.append(Vector3(cos(b) * 0.25, sin(b) * 0.25, 0.02))
		var col := PropFx.paint(LEAVES[kind], 0.16)
		var vein := PropFx.paint("FFDCA0", 0.35)
		for i in rim.size():
			PropFx.face(st, [Vector3.ZERO, rim[i], rim[(i + 1) % rim.size()]], col if i % 2 == 0 else Color(Color(col).darkened(0.12), 0.14))
		for i in range(0, rim.size(), 2):
			var way: Vector3 = rim[i]
			var side := Vector3(-way.y, way.x, 0).normalized() * 0.014
			PropFx.face(st, [side + Vector3(0, 0, 0.012), way * 0.8 + Vector3(0, 0, 0.012), -side + Vector3(0, 0, 0.012)], vein)
		PropFx.box(st, Vector3(0, -0.36, 0.0), Vector3(0.025, 0.34, 0.025), PropFx.paint("6A3A1E")))


## Leaves thrown out of `at`, that hang in the air and rock down to the deck.
## `out` and `up` are how far they get (m), `turn` winds them round the middle.
func _fall(root: Node3D, count: int, at: Vector3, r: float, out: float, up: float, life := 1.2, size := 0.30, turn := 0.0, floor_y := 0.05) -> void:
	_own()
	for kind in 3:
		var n := (count + 2 - kind) / 3
		if n <= 0:
			continue
		PropFx.play(root, _leaf(kind), n, life, at.length() + r + out + up + 1.0, func(k: int, t: float) -> Transform3D:
			var i := k * 3 + kind
			var a := TAU * (i + 0.7 * RiseFx.odd(i * 3 + count)) / count + turn * (1.0 - exp(-2.5 * t))
			var far := r + out * (0.5 + 0.6 * RiseFx.odd(i * 5)) * (1.0 - exp(-3.2 * t))
			var y := at.y + up * (0.5 + 0.7 * RiseFx.odd(i * 7)) * (1.0 - exp(-4.5 * t)) - 1.15 * t * t
			var rock := sin(4.4 * t + i * 1.7)
			var down := y <= floor_y
			var lie := Basis(Vector3.UP, a * 2.0 + 0.6 * t) * Basis(Vector3.RIGHT, -PI / 2.0 + (0.12 if down else 0.75 * rock)) * Basis(Vector3.BACK, 0.4 * rock)
			return Transform3D(lie * Basis.from_scale(Vector3.ONE * size * (0.75 + 0.5 * RiseFx.odd(i * 11)) * PropFx.pop(t, life, 0.06, 0.3)),
					Vector3(at.x + cos(a) * far + (0.0 if down else 0.12 * rock), maxf(y, floor_y), at.z + sin(a) * far)))


## One cut: a gold crescent drawn in a single sweep, thin and bright.
func _cut(root: Node3D, at: Transform3D, wide := 2.4, life := 0.5, delay := 0.0, thick := 0.12, draw := 0.2) -> void:
	_own()
	StrokeFx.sweep(root, GOLD, wide, thick, [[at, delay]], life, {"draw": draw, "cover": 0.3, "power": 1.4})


## The line that shows where the cut went, after it: hair thin, and it glints.
func _line(root: Node3D, a: Vector3, b: Vector3, delay := 0.0, life := 0.4, width := 0.16) -> void:
	_own()
	StrandFx.up(root, StrandFx.line(), PALE, [PilotFx.span(a, b, delay, width)], life, {"taper": 0.7, "draw_time": 0.06, "swell": Vector2(1, 1)})


func _dust(root: Node3D, count: int, r: float, size: float, out: float, life := 0.6) -> void:
	_own()
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(count, r, size, out, 0.3), life, 0.3)


# ---------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"cut_line":
			# Stillness before the cut: one ring of light, and the leaves lift.
			StrandFx.up(root, StrandFx.hoop(), PALE, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.1, 0)), 0.0, 0.16]], 0.5, {"swell": Vector2(1.3, 0.35), "taper": 0.0})
			_fall(root, 9, Vector3(0, 0.1, 0), 0.7 * sc, 0.2, 1.3 * sc, 1.0, 0.26, 0.8)
		"saw_ring":
			_dust(root, 6, 0.4 * sc, 0.5 * sc, 1.6, 0.4)
		"torch_scar", "molten_run":
			_dust(root, 7, 0.5 * sc, 0.6 * sc, 2.4)
			_fall(root, 7, Vector3(0, 0.2, 0), 0.4 * sc, 0.9, 0.9 * sc, 0.9, 0.26)
		_:
			_line(root, Vector3(-0.5, 1.5, 0.3) * sc, Vector3(0.5, 0.8, 0.3) * sc, 0.0, 0.35)
			_fall(root, 5, Vector3(0, 1.0, 0) * sc, 0.2, 0.8, 0.3, 0.8, 0.22)


## Finishing Cut: the raised blade catches the light from guard to tip.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "cut_line":
		return
	_own()
	var sc := AbilityFx._scale(u)
	var ahead := AbilityFx.aim_dir(ev, u)
	var hand := ahead * 0.25 * sc + ahead.cross(Vector3.UP) * 0.4 * sc + Vector3(0, 1.3 * sc, 0)
	var up := (Vector3.UP + ahead * 0.15).normalized()
	StrandFx.up(root, StrandFx.line(), GOLD, [PilotFx.span(hand, hand + up * 2.0 * sc, 0.0, 0.34)], 0.6, {"taper": 0.4, "draw_time": 0.25, "swell": Vector2(1, 1)})
	var tip := hand + up * 2.0 * sc
	RayFx.light(root, PALE, [[tip, Vector3(0.6, 0, 0) * sc, 0.2 * sc, 0.22], [tip, Vector3(-0.6, 0, 0) * sc, 0.2 * sc, 0.22], [tip, Vector3(0, 0.8, 0) * sc, 0.2 * sc, 0.22], [tip, Vector3(0, -0.6, 0) * sc, 0.2 * sc, 0.22]], 0.3, {"tip": 0.1, "taper": 0.9})


## Spin Cut: one stroke all the way round, and every leaf it touched goes
## round with it.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	_own()
	var r: float = area.radius
	for i in 2:
		_cut(root, StrokeFx.at(Vector3(0, 0.62, 0), r * 0.97, PI * i, 0.06), 3.5, 0.5, 0.05 * i, 0.20, 0.3)
	_cut(root, StrokeFx.at(Vector3(0, 0.9, 0), r * 0.7, 0.6, -0.12), 4.4, 0.42, 0.05, 0.10, 0.35)
	StrandFx.up(root, StrandFx.hoop(), PALE, [[Transform3D(Basis.from_scale(Vector3(r * 0.97, 1, r * 0.97)), Vector3(0, 0.5, 0)), 0.1, 0.1]], 0.45, {"taper": 0.0, "swell": Vector2(0.98, 1.0)})
	_fall(root, 20, Vector3(0, 0.5, 0), r * 0.55, r * 0.35, 0.7, 1.15, 0.30, 2.6)
	_dust(root, 9, r * 0.6, 0.7, 1.8)


## A cut goes through: a gold crescent across the body, then the thin line it
## left. Finishing Cut comes down from over the head to the deck.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	if rec.ground == "cut_line":
		_cut(root, StrokeFx.across(Vector3(0, 0.35, 0.25) * sc, 2.7 * sc, 1.42), 2.3, 0.55, 0.0, 0.16, 0.16)
		_line(root, Vector3(0.12, 2.3, 0.4) * sc, Vector3(-0.12, -0.95, 0.4) * sc, 0.16, 0.5, 0.24)
		_fall(root, 14, Vector3(0, 0.4, 0) * sc, 0.2, 1.7 * sc, 0.7, 1.2, 0.32, 0.0, -0.93 * sc)
		return
	_cut(root, StrokeFx.across(Vector3(0, 0, 0.25) * sc, 1.5 * sc, 0.62), 2.0, 0.4, 0.0, 0.13)
	_line(root, Vector3(-0.85, -0.6, 0.35) * sc, Vector3(0.85, 0.65, 0.35) * sc, 0.1, 0.35)
	_fall(root, 5, Vector3.ZERO, 0.15, 1.0 * sc, 0.4, 0.8, 0.24, 0.0, -0.93 * sc)


## The next cut is ready: leaves circle at the hip until it is spent.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_own()
	for kind in 3:
		PropFx.play(root, _leaf(kind), 2, life, 2.0 * sc, func(k: int, t: float) -> Transform3D:
			var i := k * 3 + kind
			var a := TAU * i / 6.0 + 2.0 * t
			var bob := 0.12 * sin(3.0 * t + i * 1.3)
			return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -1.0 + 0.5 * sin(2.6 * t + i)) * Basis.from_scale(Vector3.ONE * 0.24 * sc * PropFx.pop(t, life, 0.15, 0.25)),
					Vector3(cos(a) * 0.88, 0.75 + bob + 0.08 * (i % 3), sin(a) * 0.88) * sc))
	StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.88, 1, 0.88) * sc), Vector3(0, 0.1, 0)), 0.0, 0.13]], life, {"taper": 0.0, "beads": 3.0, "bead_speed": 1.6, "strength": 0.7})


func dash(u, rec: Dictionary) -> bool:
	_own()
	var sc := AbilityFx._scale(u)
	var ram: bool = rec.ground == "molten_run"
	var lead := WakeFx.lead(u, 0.25 if ram else 0.9 * sc)
	if lead != null:
		if ram:
			# The blade is held low ahead: the air parts along both its sides.
			for s: float in [-1.0, 1.0]:
				StrandFx.up(lead, StrandFx.line(), GOLD, [PilotFx.span(Vector3(0, 0.55, 1.7) * sc, Vector3(1.05 * s, 0.25, -1.5) * sc, 0.0, 0.32), PilotFx.span(Vector3(0, 0.95, 1.4) * sc, Vector3(0.8 * s, 1.0, -1.3) * sc, 0.0, 0.18)], 60.0, {"taper": 0.5, "beads": 2.0, "bead_speed": 6.0})
		else:
			StrandFx.up(lead, StrandFx.line(), GOLD, [PilotFx.span(Vector3(-0.35, 0, 1.2) * sc, Vector3(-0.35, 0.1, -2.6) * sc, 0.0, 0.34)], 60.0, {"taper": 0.5})
			StrandFx.up(lead, StrandFx.line(), PALE, [PilotFx.span(Vector3(-0.3, 0.25, 0.6) * sc, Vector3(-0.2, 0.5, -1.9) * sc, 0.0, 0.12)], 60.0, {"taper": 0.7})
	WakeFx.behind(u, 1.1 if ram else 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		var side := way.cross(Vector3.UP)
		var s := 1.0 if n % 2 == 0 else -1.0
		if ram:
			_fall(root, 5, Vector3(0, 0.3, 0), 0.5, 0.7, 1.0, 1.1, 0.28)
			_dust(root, 3, 0.4, 0.6, 1.4, 0.5)
			return
		_line(root, -way * 0.42 + Vector3(0, 0.06, 0), way * 0.42 + Vector3(0, 0.06, 0), 0.0, 0.7, 0.2)
		_fall(root, 3, side * 0.35 * s + Vector3(0, 0.4, 0), 0.1, 0.5, 0.5, 0.95, 0.25))
	return true


## Molten Rush's seam: the deck is split by one gold line, brightest where it
## was cut last, with leaves lying along both its lips until it closes.
func trail(zone, root: Node3D, _rec: Dictionary) -> bool:
	_own()
	var far: float = zone.a.distance_to(zone.b)
	var half: float = zone.width * 0.5
	var seam := Node3D.new()
	root.add_child(seam)
	var way := []
	var n := maxi(int(far / 0.9), 2)
	for i in n + 1:
		way.append(Vector3(half * 0.10 * (1.0 if i % 2 == 0 else -1.0), 0.07, far * (float(i) / n - 0.5)))
	var strands := StrandFx.up(seam, StrandFx.strip(way), GOLD, [[Transform3D.IDENTITY, 0.0, 0.46]], 60.0, {"taper": 0.0, "beads": far * 0.8, "bead_speed": 1.5, "swell": Vector2(1, 1)})
	var rims := []
	for s: float in [-1.0, 1.0]:
		rims.append(PilotFx.span(Vector3(half * 0.62 * s, 0.06, -far * 0.5), Vector3(half * 0.62 * s, 0.06, far * 0.5), 0.0, 0.10))
	StrandFx.up(seam, StrandFx.line(), PALE, rims, 60.0, {"taper": 0.0, "swell": Vector2(1, 1), "strength": 0.5})
	var glints := []
	for i in n:
		var z := far * ((i + 0.5) / n - 0.5)
		glints.append([Vector3(0, 0.03, z), Vector3(0.12 * (RiseFx.odd(i) - 0.5), 0.30 + 0.25 * RiseFx.odd(i * 3), 0), 0.5, 0.0])
	var light := RayFx.light(seam, GOLD, glints, 60.0, {"flow": 2.0, "tip": 0.1, "taper": 0.4})
	var count := clampi(int(far * 2.6), 8, 34)
	for kind in 3:
		PropFx.play(root, _leaf(kind), (count + 2 - kind) / 3, 60.0, far + 2.0, func(k: int, t: float) -> Transform3D:
			var i := k * 3 + kind
			var s := 1.0 if i % 2 == 0 else -1.0
			var z := far * ((i + RiseFx.odd(i * 3)) / count - 0.5)
			var x := half * (0.30 + 0.62 * RiseFx.odd(i * 7)) * s
			var left: float = zone.time_left() if is_instance_valid(zone) else 0.0
			var stir := 0.5 + 0.5 * sin(2.4 * t + i * 2.1)
			return Transform3D(Basis(Vector3.UP, i * 2.4 + 0.3 * t) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.35 * stir) * Basis.from_scale(Vector3.ONE * 0.29 * (0.8 + 0.4 * RiseFx.odd(i * 5)) * smoothstep(0.0, 0.2, t) * smoothstep(0.0, 0.5, left)),
					Vector3(x, 0.07 + 0.05 * stir, z)))
	var cool := Seam.new()
	cool.zone = zone
	cool.line = strands
	cool.light = light
	root.add_child(cool)
	return true


## Lets the seam open, flare and close with the trail itself.
class Seam extends Node:
	var zone
	var line: StrandFx.Strands
	var light: RayFx.Rays
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(zone):
			return
		var on := clampf(_t / 0.12, 0.05, 1.0) * smoothstep(0.0, 0.8, zone.time_left())
		light.power = 0.55 * on * (1.0 + 0.9 * zone.flare()) + 0.001
		line.mat.set_shader_parameter("strength", on * (1.0 + 0.5 * zone.flare()))


# ---------------------------------------------------------------- moments

## The screen has been lifted away: only leaves are left, falling where it
## stood, and one last line of light closes.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	_line(root, Vector3(-0.85, 0.08, 0.72) * sc, Vector3(0.85, 0.08, 0.72) * sc, 0.0, 0.6, 0.3)
	_line(root, Vector3(0, 0.1, 0.3) * sc, Vector3(0, 7.0, 0.3) * sc, 0.05, 0.45, 0.26)
	_fall(root, 22, Vector3(0, 1.7, 0.3) * sc, 0.35 * sc, 1.1 * sc, 0.6, 1.5, 0.32, 0.8)
	_dust(root, 8, 0.6 * sc, 0.6 * sc, 1.6, 0.7)
	return true


## A wind takes the leaves off the place they knelt.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		_line(root, Vector3(-0.9, 0.3, 0.2) * sc, Vector3(0.9, 1.1, 0.2) * sc, 0.0, 0.5, 0.24)
		_fall(root, 24, Vector3(0, 0.2, 0), 0.4 * sc, 1.4 * sc, 1.4 * sc, 1.5, 0.32, 2.2))
	return true
