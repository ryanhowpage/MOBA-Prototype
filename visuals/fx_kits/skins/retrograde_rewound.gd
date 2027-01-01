extends "res://visuals/fx_kits/retrograde.gd"
## Rewound's effects play backward: shards fly in and join, cracks in the deck
## close, sparks run home and dust jumps back into the floor. Violet and gold.
## In form 1 the clock they put together has pieces missing, in form 2 it is all
## there with light in the gaps, and in form 3 it is whole and new, with a gold
## sun round it. Reach and timing are Retrograde's own. Presentation only.

const GOLD := ["8A5A12", "FFCB66", "FFF8E0"]
const GLOW := ["5B2FC4", "B38CFF", "FBF4FF"]
## How many of the clock's twelve pieces form 1 still has.
const LEFT := [0, 1, 2, 4, 5, 7, 8, 10]
## Turns what faces +Z up toward the camera.
const TOWARD := Basis(Vector3.RIGHT, -0.75)

## The form that is being drawn.
var _f := 1


func _form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


# --------------------------------------------------------------- the pieces

## Splinter `kind` of the clock's glass, about one unit long, for form `f`:
## rusted and violet, clean violet, or white with a gold edge.
static func shard(f: int, kind := 0) -> ArrayMesh:
	return PropFx.made("rewound_shard_%d_%d" % [f, kind], func(st: SurfaceTool) -> void:
		var body: Color = [PropFx.paint("6E4A8E", 0.35), PropFx.paint("9A74F0", 0.7), PropFx.paint("E6DCF8", 0.25)][f - 1]
		var rim: Color = [PropFx.paint("B98CFF", 1.0), PropFx.paint("E6D4FF", 1.0), PropFx.paint("FFCB66", 1.0)][f - 1]
		var shape: PackedVector2Array = [
			PackedVector2Array([Vector2(-0.12, -0.5), Vector2(0.22, -0.28), Vector2(0.10, 0.5), Vector2(-0.24, 0.12)]),
			PackedVector2Array([Vector2(-0.3, -0.3), Vector2(0.26, -0.42), Vector2(0.18, 0.4)]),
			PackedVector2Array([Vector2(0.02, -0.5), Vector2(0.3, 0.05), Vector2(0.05, 0.45), Vector2(-0.2, 0.2), Vector2(-0.16, -0.2)]),
		][kind % 3]
		PropFx.sheet(st, shape, 0.05, body, Vector3.ZERO, rim))


## Piece `n` of twelve of a clock's face, one unit in radius, standing and
## facing +Z: a wedge of the ring with its hour mark on it.
static func wedge(f: int, long_mark: bool) -> ArrayMesh:
	return PropFx.made("rewound_wedge_%d_%s" % [f, long_mark], func(st: SurfaceTool) -> void:
		var half: float = PI / 12.0 * [0.93, 0.93, 1.0][f - 1]
		var body: Color = [PropFx.paint("543A72", 0.4), PropFx.paint("7C58D0", 0.55), PropFx.paint("E9E0CC", 0.12)][f - 1]
		var rim: Color = [PropFx.paint("8C6C38", 0.35), PropFx.paint("CDB2FF", 0.9), PropFx.paint("DDA238", 0.35)][f - 1]
		var mark: Color = [PropFx.paint("E2CCFF", 1.0), PropFx.paint("FFF4DC", 1.0), PropFx.paint("7A48E0", 0.9)][f - 1]
		for band: Array in [[0.70, 0.93, body], [0.93, 1.03, rim]]:
			var out := PackedVector2Array()
			for i in 5:
				var a := lerpf(-half, half, i / 4.0)
				out.append(Vector2(sin(a), cos(a)) * float(band[1]))
			for i in 5:
				var a := lerpf(half, -half, i / 4.0)
				out.append(Vector2(sin(a), cos(a)) * float(band[0]))
			PropFx.sheet(st, out, 0.05 if band[1] < 1.0 else 0.09, band[2])
		PropFx.box(st, Vector3(0, 0.80, 0.03), Vector3(0.07 if long_mark else 0.035, 0.17 if long_mark else 0.11, 0.03), mark)
		if f == 3 and long_mark:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.09, 1.03), Vector2(0.09, 1.03), Vector2(0, 1.34)]), 0.05, rim)
		elif f == 3:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.05, 1.03), Vector2(0.05, 1.03), Vector2(0, 1.17)]), 0.05, rim))


## The clock putting itself together: its pieces fly in from where they had
## fallen and lock, one after another, over `join` seconds, stand turning
## backward, and shrink away at `life`. `on` is the middle, facing +Z.
static func clock(root: Node3D, on: Transform3D, r: float, join: float, life: float, f: int, turn := 0.6) -> void:
	for quarter in 2:
		var mine := range(12).filter(func(n: int) -> bool: return (n % 3 == 0) == (quarter == 0) and (f > 1 or LEFT.has(n)))
		PropFx.play(root, wedge(f, quarter == 0), mine.size(), life, r * 3.5 + on.origin.length(), func(i: int, t: float) -> Transform3D:
			var n: int = mine[i]
			if t >= life:
				return PropFx.GONE
			# It runs counterclockwise: later hours lock first.
			var late := (11 - n) / 12.0
			var u := clampf((t - 0.35 * join * late) / maxf(join * 0.65, 0.01), 0.0, 1.0)
			var away := (1.0 - u) * (1.0 - u)
			var a := -TAU * n / 12.0 + turn * t
			var out := Vector3(-sin(a), cos(a), 0)
			var wild := Vector3(RiseFx.odd(n * 3) - 0.5, RiseFx.odd(n * 7) - 0.65, RiseFx.odd(n * 5) - 0.2) * 2.2
			var spin := Basis(Vector3(0.6, RiseFx.odd(n) - 0.5, 0.5).normalized(), away * (3.0 + 2.0 * RiseFx.odd(n * 11)))
			# Form 1's pieces never quite sit where they should.
			var loose := 0.05 * RiseFx.odd(n * 13) if f == 1 else (0.02 if f == 2 else 0.0)
			var k := smoothstep(0.0, 0.08, t) * smoothstep(life, life - 0.13, t)
			return on * Transform3D(Basis(Vector3.BACK, a) * spin * Basis.from_scale(Vector3.ONE * r * k), (out * (away * 0.9 + loose) + wild * away) * r), {"glow": 1.0, "rough": 0.35}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Shards that were scattered round `at` fly in and are gone where they meet:
## a break played backward. `out` is how far they had come.
static func gather(root: Node3D, f: int, count: int, at: Vector3, out: float, size: float, life := 0.5, delay := 0.0, floor_ := true) -> void:
	for kind in 3:
		var n := (count + 2 - kind) / 3
		if n <= 0:
			continue
		PropFx.play(root, shard(f, kind), n, life + delay, out + at.length() + 1.5, func(i: int, t: float) -> Transform3D:
			t -= delay
			if t <= 0.0 or t >= life:
				return PropFx.GONE
			var u := t / life
			# The same path a thrown piece takes, from its end to its start.
			var back := 1.0 - u * u
			var id := i * 3 + kind
			var a := TAU * (id + 0.7 * RiseFx.odd(id * 3)) / count
			var far := out * (0.55 + 0.6 * RiseFx.odd(id * 5 + 2)) * back
			var p := at + Vector3(cos(a), 0, sin(a)) * far
			var foot := 0.06 if floor_ else at.y - 0.5
			p.y = maxf(lerpf(at.y, foot, back * back) + 0.75 * out * 0.4 * sin(PI * back) * (0.6 + 0.8 * RiseFx.odd(id * 7)), 0.05)
			var spin := Basis(Vector3(RiseFx.odd(id) - 0.5, 0.6, RiseFx.odd(id * 9) - 0.5).normalized(), a * 3.0 - back * (6.0 + 5.0 * RiseFx.odd(id * 11)))
			var k := smoothstep(0.0, 0.15, u) * smoothstep(1.0, 0.86, u)
			return Transform3D(spin * Basis.from_scale(Vector3.ONE * size * (0.7 + 0.6 * RiseFx.odd(id * 13)) * k), p), {"glow": 1.0, "rough": 0.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One jagged crack a unit long, lying along +Z and thin at its end.
static func crack(f: int, kind: int) -> ArrayMesh:
	return PropFx.made("rewound_crack_%d_%d" % [f, kind], func(st: SurfaceTool) -> void:
		var col := PropFx.paint(["B98CFF", "D2B4FF", "FFCB66"][f - 1], 1.2)
		var side := 1.0 if kind == 0 else -1.0
		var x := [0.0, 0.07, -0.05, 0.08, 0.0, 0.05]
		var strip := func(from: Vector2, xs: Array, long: float, wide: float) -> void:
			var n: int = xs.size() - 1
			for i in n:
				var a := from + Vector2(xs[i] * side, long * i / n)
				var b := from + Vector2(xs[i + 1] * side, long * (i + 1) / n)
				var wa := wide * (1.0 - float(i) / n)
				var wb := wide * (1.0 - float(i + 1) / n)
				PropFx.face(st, [Vector3(a.x - wa, 0, a.y), Vector3(b.x - wb, 0, b.y), Vector3(b.x + wb, 0, b.y), Vector3(a.x + wa, 0, a.y)], col)
		strip.call(Vector2.ZERO, x, 1.0, 0.035)
		strip.call(Vector2(-0.05 * side, 0.4), [0.0, -0.12, -0.16, -0.26], 0.3, 0.02))


## Cracks in the deck, `r` long, that close toward the middle over `life`.
static func close_up(root: Node3D, f: int, r: float, count: int, life: float, at := Vector3(0, 0.06, 0), delay := 0.0) -> void:
	for kind in 2:
		var n := (count + 1 - kind) / 2
		PropFx.play(root, crack(f, kind), n, life + delay, r + at.length(), func(i: int, t: float) -> Transform3D:
			t -= delay
			if t < 0.0 or t >= life:
				return PropFx.GONE
			var id := i * 2 + kind
			var a := TAU * (id + 0.35 * RiseFx.odd(id * 3)) / count
			var u := t / life
			var k := r * (0.75 + 0.4 * RiseFx.odd(id * 7)) * (1.0 - u * u) * smoothstep(0.0, 0.1, u)
			return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(maxf(k, 0.01), 1, maxf(k, 0.01))), at), {"glow": 1.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Dust and sparks run back into the spot they flew from.
static func suck(root: Node3D, r: float, high: float, count: int, life: float, gold := false) -> void:
	var rays := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count
		var way := Vector3(sin(a), 0, cos(a))
		var from := way * r * (0.8 + 0.4 * RiseFx.odd(i * 5)) + Vector3(0, high * (0.3 + 0.9 * RiseFx.odd(i * 7)), 0)
		rays.append([from, -from * 0.72 + Vector3(0, 0.05, 0), 0.1, 0.18 * life * RiseFx.odd(i * 9)])
	RayFx.light(root, GOLD if gold else GLOW, rays, life * 0.8, {"flow": -14.0, "foot": 0.6, "tip": 0.15, "taper": 0.5, "boil": 0.0})


# ------------------------------------------------------------ his own marks

func _dial(root: Node3D, r: float, secs: float, life: float) -> void:
	clock(root, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)), r, maxf(secs, 0.25), life, _f, 0.9)
	StrandFx.up(root, StrandFx.hoop(), GOLD if _f == 3 else GLOW, [
		[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(r * 0.64, 1, r * 0.64)), Vector3.ZERO), 0.04, 0.08],
	], life, {"swell": Vector2(1.4, 1.0), "taper": 0.0})
	if _f == 3:
		StrandFx.up(root, StrandFx.hoop(), GLOW, [
			[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(r * 1.12, 1, r * 1.12)), Vector3.ZERO), 0.06, 0.1],
		], life, {"swell": Vector2(1.5, 1.0), "taper": 0.0})


func _splinters(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.2) -> void:
	gather(root, _f, count + 2 * _f, at, 0.5 * out + 0.2 * up, size * 1.7, 0.45)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_f = _form(rec)
	match rec.ground:
		"thrown_ring":
			StrokeFx.sweep(root, GOLD if _f == 3 else GLOW, 3.4, 0.24, [[Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3(-1.15, 1, 1.15) * sc), Vector3(0, 1.1 * sc, 0)), 0.0]], 0.35)
			gather(root, _f, 6 + 2 * _f, Vector3(0, 1.1 * sc, 0), 1.3 * sc, 0.34 * sc, 0.32)
		"backward_dial":
			clock(root, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.1, 0)), 1.25 * sc, 0.28, 0.6, _f, 3.0)
			close_up(root, _f, 1.8 * sc, 5 + 2 * _f, 0.45)
			if _f > 1:
				suck(root, 1.7 * sc, 1.4 * sc, 6 + 3 * _f, 0.45, _f == 3)
		"old_spot":
			gather(root, _f, 8 + 3 * _f, Vector3(0, 1.0 * sc, 0), 1.3 * sc, 0.32 * sc, 0.34)
			close_up(root, _f, 1.1 * sc, 6, 0.35)
		"split_dial":
			close_up(root, _f, 1.3 * sc, 5 + _f, 0.4)
			RayFx.light(root, GOLD if _f == 3 else GLOW, [[Vector3(0, 1.9, 0) * sc, Vector3(0, -1.85, 0) * sc, 0.2 * sc, 0.0]], 0.35, {"flow": 10.0, "foot": 0.4, "tip": 0.3, "taper": 0.6})
		_:
			# The step he just read plays backward: dust drops into the print.
			gather(root, _f, 5 + _f, Vector3(0, 0.15, 0.1), 0.8 * sc, 0.2 * sc, 0.4)
			close_up(root, _f, 0.7 * sc, 4 + _f, 0.4)


## Cut Ahead: the cut is there before he is, and closes behind him. Glass flies
## in from both sides and heals it as he goes by.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "split_dial":
		return false
	_f = _form(rec)
	var f := _f
	var ride := PilotFx.dash(u, 0.95, 0.4)
	if ride == null:
		return true
	var light: Array = GOLD if f == 3 else GLOW
	StrokeFx.sweep(ride, light, 2.4, 0.26, [
		[Transform3D(Basis.from_scale(Vector3(1.05, 1, 0.85)), Vector3(0, 0.1, 0.1)), 0.0],
		[Transform3D(Basis.from_scale(Vector3(-0.8, 1, 0.65)), Vector3(0, -0.15, 0.05)), 0.03],
	], 0.5, {"draw": 0.2})
	PathFx.dash(u, 0.5, func(root: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(root, way)
		var long := way.length()
		StrandFx.up(line, StrandFx.line(), GLOW, [PilotFx.span(Vector3(0, 0.95, -long * 0.55), Vector3(0, 0.95, long * 0.55), 0.0, 0.17)], 0.55, {"taper": 0.0})
		if f > 1:
			StrandFx.up(line, StrandFx.line(), GOLD, [PilotFx.span(Vector3(0, 0.08, -long * 0.55), Vector3(0, 0.08, long * 0.55), 0.0, 0.1)], 0.55, {"taper": 0.0})
		gather(line, f, 3 + f, Vector3(0, 0.95, 0), 0.95, 0.3, 0.42, 0.03 * (n % 2))
		close_up(line, f, 0.75, 3, 0.5), 0.8)
	var from: Vector3 = u.global_position
	for i in 2:
		_leave_echo(u, from, 0.07 + 0.09 * i, 0.5 - 0.09 * i)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_f = _form(rec)
	var light: Array = GOLD if _f == 3 else GLOW
	match rec.ground:
		"thrown_ring":
			StrokeFx.sweep(root, light, 2.0, 0.24, [[StrokeFx.across(Vector3.ZERO, 0.95 * sc, 0.5, true), 0.0]], 0.32)
			gather(root, _f, 7 + 2 * _f, Vector3.ZERO, 1.25 * sc, 0.34 * sc, 0.38, 0.0, false)
		"split_dial":
			StrokeFx.sweep(root, light, 2.0, 0.2, [[StrokeFx.across(Vector3.ZERO, 1.15 * sc, 0.75), 0.0], [StrokeFx.across(Vector3.ZERO, 0.95 * sc, -0.6, true), 0.06]], 0.32)
			gather(root, _f, 8 + 3 * _f, Vector3.ZERO, 1.4 * sc, 0.36 * sc, 0.42, 0.03, false)
		"backward_dial":
			gather(root, _f, 12 + 4 * _f, Vector3.ZERO, 1.7 * sc, 0.4 * sc, 0.5, 0.0, false)
			if _f > 1:
				suck(root, 1.5 * sc, 0.6, 8 + 2 * _f, 0.4, _f == 3)
		_:
			super(root, rec, sc, u, src)


## Retraced Steps: the floor under them breaks backward, and their own print
## closes on them.
func struck(_ev: Dictionary, _u, _target, root: Node3D, rec: Dictionary) -> bool:
	_f = _form(rec)
	close_up(root, _f, 1.25, 6 + _f, 0.45)
	gather(root, _f, 7 + 2 * _f, Vector3(0, 0.9, 0), 1.1, 0.3, 0.38)
	if _f > 1:
		clock(root, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.12, 0)), 0.8, 0.2, 0.45, _f, 4.0)
	for i in 2:
		var at := Vector3(-0.2 if i == 0 else 0.2, 0.45 + 0.5 * (1 - i), 0.25)
		RiseFx.up(root, _sole(), RetrogradeFx.DEEP, Color(GLOW[1]), [[Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.42, 0.62, 0.42)), at), 0.05 * i]], 0.36, 1.6)
	return true


func _undo(ev: Dictionary, u, root: Node3D) -> void:
	super(ev, u, root)
	if not AbilityFx.viewer_sees(u):
		return
	var home := AbilityFx.spawn_root(Vector3(float(ev.get("px", root.global_position.x)), 0.0, float(ev.get("pz", root.global_position.z))), 1.3)
	if home == null:
		return
	close_up(home, _f, 1.5, 6 + 2 * _f, 0.55)
	gather(home, _f, 8 + 4 * _f, Vector3(0, 1.0, 0), 1.7, 0.36, 0.5)
	if _f == 3:
		suck(home, 1.6, 1.8, 12, 0.5, true)


func _walk(ev: Dictionary, u, target, root: Node3D) -> void:
	super(ev, u, target, root)
	var dur := maxf(float(ev.get("dur", 1.0)), 0.2)
	var on := PilotFx.held(target, dur + 0.25)
	if on == null:
		return
	var ride := Upright.new()
	on.add_child(ride)
	clock(ride, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.1, 0)), 1.25, 0.25, dur + 0.2, _f, 3.2)
	var dial := _stand(ride, Vector3(0, 1.2, -0.5))
	clock(dial, Transform3D.IDENTITY, 1.3, 0.02, dur + 0.2, _f, 2.4)
	# Glass keeps running back to them as they are pulled along.
	for n in maxi(int(dur / 0.25), 1):
		gather(ride, _f, 4 + _f, Vector3(0, 0.9, 0), 1.3, 0.28, 0.4, 0.25 * n)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	_f = _form(rec)
	match what:
		"ring_home":
			gather(root, _f, 8 + 2 * _f, Vector3(0, 0.95, 0), 1.1, 0.3, 0.34)
			StrandFx.up(root, StrandFx.hoop(), GOLD if _f == 3 else GLOW, [
				[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.9, 1, 0.9)), Vector3(0, 0.95, 0)), 0.0, 0.18],
			], 0.35, {"swell": Vector2(1.4, 0.3), "taper": 0.0})
		"ring_lost":
			TossFx.fling(root, TossFx.shard(), RetrogradeFx.DEEP, Color(GLOW[1]), 10, Vector3(0, 0.95, 0), {"size": 0.26, "out": 2.2, "up": 2.4, "heat": 1.0})
		_:
			super(what, ev, u, target, root, rec)


## The ring he throws is his halo: a snapped arc in form 1, eight pieces with
## light between them in form 2, a whole gold ring with rays in form 3. On the
## way out its pieces drift apart, on the way home they close up.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is RetrogradeKit.Ring:
		return false
	var f := _form(rec)
	var r: float = thing.radius
	var disc: Node3D = root.get_node("Disc")
	var wake: Node3D = root.get_node("Wake")
	var now := {"open": 0.0, "at": 0.0}
	for quarter in 2:
		var mine := range(12).filter(func(n: int) -> bool: return (n % 3 == 0) == (quarter == 0) and (f > 1 or LEFT.has(n)))
		PropFx.play(disc, wedge(f, quarter == 0), mine.size(), 60.0, r * 2.0, func(i: int, t: float) -> Transform3D:
			if i == 0 and quarter == 0:
				var home: bool = is_instance_valid(thing) and thing.homing()
				now.open = move_toward(now.open, 0.0 if home else 1.0, (t - float(now.at)) * (5.0 if home else 1.6))
				now.at = t
			var n: int = mine[i]
			var a := -TAU * n / 12.0
			var apart: float = now.open * [0.13, 0.10, 0.05][f - 1] * (0.5 + RiseFx.odd(n * 3))
			var tilt := Basis(Vector3(1, 0.3, 0).normalized(), float(now.open) * [0.9, 0.5, 0.0][f - 1] * (RiseFx.odd(n * 7) - 0.5))
			var lie := Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, a)
			return Transform3D(lie * tilt * Basis.from_scale(Vector3.ONE * r * 0.86), lie * Vector3(0, apart * r, 0)), {"glow": 1.0, "rough": 0.35})
	var light: Array = GOLD if f == 3 else GLOW
	StrandFx.up(disc, StrandFx.hoop(), GLOW, [[Transform3D(Basis.from_scale(Vector3(r * 0.62, 1, r * 0.62)), Vector3.ZERO), 0.0, 0.1]], 60.0, {"taper": 0.0})
	var arcs := []
	for i in 2 + f:
		var s := r * (1.0 + 0.13 * i)
		arcs.append([Transform3D(Basis.from_scale(Vector3(s, 1, s * (1.0 + 0.25 * i))), Vector3(0, 0.02 * i, 0.0)), 0.0, 0.2 - 0.03 * i])
	StrandFx.up(wake, StrandFx.arc(2.5), light, arcs, 60.0, {"taper": 1.0, "beads": 2.0, "bead_speed": -6.0})
	PathFx.behind(wake, 0.9, func(spot: Node3D, _way: Vector3, _n: int) -> void:
		gather(spot, f, 2 + f, Vector3(0, 0.95, 0), 0.8, 0.26, 0.4), 0.7)
	return true


## A blow: the cut runs from its end to its start, and its sparks run home.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	_f = _form(rec)
	var reach := clampf(gap - 0.1, 1.0, 1.8)
	var cuts := [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.15, true), 0.0]]
	if _f > 1:
		cuts.append([StrokeFx.at(Vector3(0, 0.1, 0), reach * 0.8, 0.0, -0.2, true), 0.05])
	StrokeFx.sweep(pivot, GOLD if _f == 3 else GLOW, 2.1, 0.18, cuts, 0.28)
	gather(pivot, _f, 4 + 2 * _f, Vector3(0, 0, reach), 0.8, 0.26, 0.28, 0.0, false)
	return true


## Gone home: the dial shut over him like an eye, and its last light runs in.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = _form(rec)
	suck(root, 1.5 * sc, 1.0 * sc, 10 + 3 * _f, 0.5, _f == 3)
	close_up(root, _f, 1.5 * sc, 7 + 2 * _f, 0.55)
	gather(root, _f, 10 + 4 * _f, Vector3(0, 0.12, 0), 1.6 * sc, 0.3, 0.6)
	StrandFx.up(root, StrandFx.hoop(), GOLD if _f == 3 else GLOW, [
		[Transform3D(Basis.from_scale(Vector3(1.4, 1, 1.4) * sc), Vector3(0, 0.1, 0)), 0.05, 0.16],
	], 0.55, {"swell": Vector2(1.0, 0.05), "taper": 0.0})
	return true


## He lies down, and when he is gone the floor closes over the place.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = _form(rec)
	# The fall plays backward (0.59 to 0.94): the glass runs back to him.
	gather(root, _f, 8 + 3 * _f, Vector3(0, 0.8 * sc, 0), 1.5 * sc, 0.3, 0.42, 0.53)
	close_up(root, _f, 1.5 * sc, 6 + 2 * _f, 0.45, Vector3(0, 0.06, 0), 0.49)
	# And at the end, for good.
	close_up(root, _f, 1.7 * sc, 7 + 2 * _f, 0.65, Vector3(0, 0.06, 0), 1.55)
	gather(root, _f, 12 + 4 * _f, Vector3(0, 0.2, 0), 1.7 * sc, 0.32, 0.6, 1.58)
	return true
