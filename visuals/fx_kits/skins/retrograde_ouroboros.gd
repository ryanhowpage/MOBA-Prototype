extends "res://visuals/fx_kits/retrograde.gd"
## Ouroboros's effects: every circle he draws is a snake of light that chases
## its own tail, scales scatter where it strikes, and two fangs close on
## whatever stands in the way of Cut Ahead. The ring of Return Path is the
## snake itself: it flies out as a hoop, lets go of its tail and bites its way
## home. Reach and timing are Retrograde's own. Presentation only.

const Ice := preload("res://visuals/fx_kits/skins/ice.gd")
const AMBER := ["8A5A12", "FFBE55", "FFF4D8"]
const DUSK := ["4A2E96", "B48CFF", "F6EEFF"]
## The snake's own paint: amber back, violet diamonds, cream belly.
const BACK := "E09A34"
const MARK := "7A48E0"
const BELLY := "FFE9BC"
## Turns what faces +Z up toward the camera.
const TOWARD := Basis(Vector3.RIGHT, -0.75)


# ---------------------------------------------------------------- the snake

## One length of its body, 1 m along Z, with a violet diamond on its back.
static func link() -> ArrayMesh:
	return PropFx.made("ouro_link", func(st: SurfaceTool) -> void:
		Ice._hull(st, [[-0.6, 0.34, 0.34, 0], [-0.05, 0.44, 0.42, 0], [0.45, 0.38, 0.37, 0]], 8, PropFx.paint(BACK, 0.55), PropFx.paint(BELLY, 0.5))
		var mark := PropFx.paint(MARK, 0.9)
		var top := [Vector3(0, 0.45, -0.52), Vector3(-0.3, 0.38, 0), Vector3(0, 0.47, 0.46), Vector3(0.3, 0.38, 0)]
		PropFx.face(st, [top[0], top[1], top[2], top[3]], mark))


## Its head, 1 m long, nose at +Z, jaws open round what it bites.
static func head_mesh() -> ArrayMesh:
	return PropFx.made("ouro_head", func(st: SurfaceTool) -> void:
		var back := PropFx.paint(BACK, 0.55)
		var pale := PropFx.paint(BELLY, 0.55)
		var ivory := PropFx.paint("FFF8E8", 0.6)
		Ice._hull(st, [[-0.5, 0.20, 0.18, 0.0], [-0.22, 0.34, 0.20, 0.03], [0.05, 0.28, 0.17, 0.08], [0.34, 0.19, 0.12, 0.13], [0.5, 0.06, 0.05, 0.13]], 8, back, pale)
		Ice._hull(st, [[-0.25, 0.24, 0.07, -0.13], [0.08, 0.19, 0.06, -0.21], [0.38, 0.07, 0.03, -0.30]], 6, back, pale)
		PropFx.face(st, [Vector3(0, 0.23, -0.35), Vector3(-0.16, 0.22, -0.1), Vector3(0, 0.27, 0.2), Vector3(0.16, 0.22, -0.1)], PropFx.paint(MARK, 0.9))
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.22 * s, 0.17, 0.08), Vector3(0.09, 0.09, 0.14), PropFx.paint("C9A2FF", 1.4))
			var root_ := Vector3(0.12 * s, 0.03, 0.34)
			var tip := Vector3(0.10 * s, -0.24, 0.26)
			for c in 3:
				var a := TAU * c / 3.0
				var b := TAU * (c + 1) / 3.0
				PropFx.face(st, [root_ + Vector3(cos(a), 0, sin(a)) * 0.05, root_ + Vector3(cos(b), 0, sin(b)) * 0.05, tip], ivory))


## A curved fang one unit long: its root at the origin, its point at +Y, bent
## toward +Z.
static func fang() -> ArrayMesh:
	return PropFx.made("ouro_fang", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(BACK, 0.6)
		var ivory := PropFx.paint("FFF3D6", 0.5)
		var tip := PropFx.paint("FFFBF0", 0.9)
		const ROWS := 7
		for k in ROWS:
			for i in 7:
				var v := []
				for c: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
					var u: float = float(c[0]) / ROWS
					var a: float = TAU * c[1] / 7.0
					var r := 0.15 * (1.0 - u) + 0.004
					v.append(Vector3(cos(a) * r, u, sin(a) * r * 1.3 + 0.3 * u * u))
				PropFx.face(st, v, gold if k == 0 else (tip if k >= ROWS - 2 else ivory)))


static func scale_mesh() -> ArrayMesh:
	return PropFx.made("ouro_scale", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.5), Vector2(0.34, -0.16), Vector2(0.38, 0.2), Vector2(0.2, 0.45), Vector2(-0.2, 0.45), Vector2(-0.38, 0.2), Vector2(-0.34, -0.16)]), 0.1, PropFx.paint(BACK, 0.45), Vector3.ZERO, PropFx.paint(BELLY, 0.8)))


## Where a length of snake lies: `path`(s, t) is the point `s` meters behind the
## nose at `t` seconds and `up` its back.
static func _lie(path: Callable, s: float, t: float, size: Vector3, up: Vector3) -> Transform3D:
	var here: Vector3 = path.call(s, t)
	var way: Vector3 = (path.call(s - 0.05, t) as Vector3) - (path.call(s + 0.05, t) as Vector3)
	if way.length_squared() < 0.0000001 or size.x <= 0.0:
		return PropFx.GONE
	way = way.normalized()
	if absf(way.dot(up)) > 0.97:
		up = Vector3.BACK if absf(way.z) < 0.9 else Vector3.UP
	return Transform3D(Basis.looking_at(way, up, true) * Basis.from_scale(size), here)


## A snake `long` meters and `thick` wide that swims `path` for `life` seconds.
static func snake(root: Node3D, path: Callable, long: float, thick: float, life: float, reach: float, up := Vector3.UP, count := 22, rise := 0.12, sink := 0.2, delay := 0.0) -> void:
	thick *= 1.5
	var step := long / count
	PropFx.play(root, link(), count, life + delay, reach, func(i: int, t: float) -> Transform3D:
		t -= delay
		var u := (i + 0.5) / count
		var wide := thick * (0.8 + 0.3 * sin(PI * minf(u * 1.6, 1.0))) * (1.0 - 0.72 * u * u)
		var on := PropFx.pop(t - u * rise, life - u * rise, 0.08, sink)
		return _lie(path, step * (i + 1.0), t, Vector3(wide * on, wide * on, step * 1.35 * minf(on, 1.0)), up), {"glow": 1.0, "rough": 0.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PropFx.play(root, head_mesh(), 1, life + delay, reach, func(_i: int, t: float) -> Transform3D:
		t -= delay
		return _lie(path, 0.0, t, Vector3.ONE * thick * 1.9 * PropFx.pop(t, life, 0.08, sink), up), {"glow": 1.0, "rough": 0.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The snake in a circle `r` wide, its jaws a hand from its own tail, running
## `speed` radians a second. `lie` is the circle's place: it lies in its X and Z
## plane. Over the last `eat` seconds it eats itself smaller, to nothing.
static func loop(root: Node3D, lie: Transform3D, r: float, thick: float, speed: float, life: float, eat := 0.25, delay := 0.0) -> void:
	var way := signf(speed)
	snake(root, func(s: float, t: float) -> Vector3:
		var a := speed * t - way * s / r
		var k := r * (1.0 - 0.75 * smoothstep(life - eat, life, t)) * lerpf(0.8, 1.0, smoothstep(0.0, 0.12, t))
		return lie * Vector3(sin(a) * k, 0, cos(a) * k),
		TAU * r * 0.9, thick, life, r * 2.0 + lie.origin.length(), lie.basis.y.normalized(), clampi(int(r * 26.0), 16, 40), 0.1, minf(eat, 0.2), delay)


## The track of light such a circle leaves.
static func trace(root: Node3D, lie: Transform3D, r: float, life: float, colors := AMBER, width := 0.16) -> void:
	StrandFx.up(root, StrandFx.hoop(), colors, [
		[lie * Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3.ZERO), 0.0, width],
	], life, {"taper": 0.0, "beads": 9.0, "bead_speed": -3.0, "bead_power": 0.7})


static func scales(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.17, life := 0.7) -> void:
	PropFx.play(root, scale_mesh(), count, life, at.length() + out + up, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, life), {"glow": 0.9, "rough": 0.25})


## Two fangs above and two below that snap shut on `at` and draw back.
static func bite(root: Node3D, at: Vector3, size: float, life := 0.42, delay := 0.0) -> void:
	PropFx.play(root, fang(), 4, life + delay, at.length() + size * 3.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var side := 1.0 if i % 2 == 0 else -1.0
		var top := i < 2
		var shut := smoothstep(0.0, 0.10, t)
		var k := smoothstep(0.0, 0.05, t) * smoothstep(life, life - 0.14, t)
		var gap := lerpf(1.45, 0.72, shut) + 0.5 * smoothstep(life - 0.14, life, t)
		var turn := Basis(Vector3.BACK, PI if top else 0.0) * Basis(Vector3.RIGHT, lerpf(-0.5, 0.0, shut))
		return Transform3D(TOWARD * turn * Basis.from_scale(Vector3.ONE * size * (1.0 if top else 0.7) * k), at + TOWARD * Vector3(0.34 * side * size, (gap if top else -gap * 0.8) * size, 0)), {"glow": 0.9, "rough": 0.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------ his own marks

## His dial is the snake standing in a circle behind them, running backward.
func _dial(root: Node3D, r: float, _secs: float, life: float) -> void:
	var stand := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	loop(root, stand, r * 0.96, 0.17 * r, 7.0, life)
	StrandFx.up(root, StrandFx.hoop(), DUSK, [
		[stand * Transform3D(Basis.from_scale(Vector3(r * 0.74, 1, r * 0.74)), Vector3.ZERO), 0.04, 0.09],
	], life, {"swell": Vector2(0.75, 1.0), "taper": 0.0, "beads": 12.0, "bead_speed": 0.0})


## The hand on it is a fang, turned backward.
func _hand(root: Node3D, long: float, turns: float, secs: float, from := 0.0) -> void:
	PropFx.play(root, fang(), 1, secs + 0.14, long * 1.5, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, secs + 0.14, 0.1, 0.14)
		var u := clampf(t / secs, 0.0, 1.0)
		var way := from + TAU * turns * u * u * (3.0 - 2.0 * u)
		return Transform3D(Basis(Vector3.BACK, way) * Basis.from_scale(Vector3.ONE * long * k), Vector3(0, 0, 0.05)) if k > 0.0 else PropFx.GONE, {"glow": 0.9})


func _splinters(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.2) -> void:
	scales(root, count + 3, at, out, up, size * 0.9)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"thrown_ring":
			# It uncoils from his back in one turn round him.
			loop(root, Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.1 * sc, 0)), 0.95 * sc, 0.17 * sc, 15.0, 0.34)
			scales(root, 6, Vector3(0, 1.1 * sc, 0), 1.8, 1.6)
		"backward_dial":
			loop(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.16, 0)), 1.15 * sc, 0.19 * sc, 11.0, 0.55)
			trace(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), 1.15 * sc, 0.5)
			scales(root, 8, Vector3(0, 0.6, 0), 2.0, 2.2)
		"old_spot":
			trace(root, Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0, 1.0 * sc, 0)), 0.95 * sc, 0.3)
			scales(root, 7, Vector3(0, 1.0 * sc, 0), 1.6, 1.8)
		"split_dial":
			bite(root, Vector3(0, 1.0 * sc, 0), 0.75 * sc, 0.36)
		_:
			# The step he just read: a small snake runs round his feet.
			loop(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), 0.72 * sc, 0.12 * sc, 9.0, 0.42)


## Cut Ahead: he strikes like a snake does. Two fangs lead, the long body of
## light streams after him, and two after-images stay back.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "split_dial":
		return false
	var f := PilotFx.dash(u, 0.95, 0.4)
	if f == null:
		return true
	PropFx.play(f, fang(), 4, 0.6, 2.5, func(i: int, t: float) -> Transform3D:
		var side := 1.0 if i % 2 == 0 else -1.0
		var top := i < 2
		var open := 0.34 - 0.16 * smoothstep(0.05, 0.22, t)
		var turn := Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, 0.0 if top else PI)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * 0.62 * smoothstep(0.0, 0.06, t)), Vector3(0.24 * side, open if top else -open, 0.45)), {"glow": 1.0}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snake(f, func(s: float, t: float) -> Vector3:
		return Vector3(sin(s * 3.2 - t * 20.0) * 0.3 * minf(s, 1.0), -0.35 + 0.05 * cos(s * 2.0), 0.35 - s), 2.6, 0.2, 0.6, 4.0, Vector3.UP, 18, 0.05)
	PathFx.dash(u, 0.5, func(root: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(root, way)
		var long := way.length()
		var a := 0.2 if n % 2 == 0 else -0.2
		StrandFx.up(line, StrandFx.line(), AMBER, [PilotFx.span(Vector3(-a, 0.6, -long * 0.55), Vector3(a, 0.6, long * 0.55), 0.0, 0.16)], 0.5, {"taper": 0.0})
		scales(line, 3, Vector3(0, 0.6, 0), 1.0, 1.6, 0.15, 0.6), 0.7)
	var from: Vector3 = u.global_position
	for i in 2:
		_leave_echo(u, from, 0.07 + 0.09 * i, 0.5 - 0.09 * i)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"thrown_ring":
			bite(root, Vector3.ZERO, 0.62 * sc, 0.34)
			scales(root, 9, Vector3.ZERO, 2.6, 2.6)
		"split_dial":
			bite(root, Vector3.ZERO, 0.8 * sc, 0.45)
			scales(root, 8, Vector3.ZERO, 2.4, 2.4)
		"backward_dial":
			bite(root, Vector3.ZERO, 0.75 * sc, 0.4)
			scales(root, 14, Vector3.ZERO, 3.0, 3.0, 0.2)


## Retraced Steps: the snake was waiting in their own prints. It comes up round
## their legs and bites.
func struck(_ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> bool:
	snake(root, func(s: float, t: float) -> Vector3:
		var up := clampf(t * 5.0 - s * 0.45, 0.0, 1.4)
		var a := 7.0 * t - s * 1.7
		return Vector3(sin(a) * (0.72 - 0.12 * up), 0.06 + 0.75 * up, cos(a) * (0.72 - 0.12 * up)), 2.6, 0.15, 0.55, 3.0, Vector3.UP, 18)
	trace(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), 0.85, 0.42, DUSK)
	bite(root, Vector3(0, 0.9, 0.2), 0.5, 0.36, 0.1)
	return true


## Take It Back: over the old spot the snake closes its circle and swallows
## itself.
func _undo(ev: Dictionary, u, root: Node3D) -> void:
	SkinKit.painting = _amber()
	super(ev, u, root)
	SkinKit.painting = null
	if not AbilityFx.viewer_sees(u):
		return
	var home := AbilityFx.spawn_root(Vector3(float(ev.get("px", root.global_position.x)), 0.0, float(ev.get("pz", root.global_position.z))), 1.2)
	if home != null:
		loop(home, Transform3D(Basis.IDENTITY, Vector3(0, 0.14, 0)), 1.0, 0.17, 9.0, 0.7, 0.35)
		scales(home, 7, Vector3(0, 0.5, 0), 1.6, 2.0)


func _aim(target, dur: float) -> void:
	SkinKit.painting = _amber()
	super(target, dur)
	SkinKit.painting = null


## Walk It Back: the snake lies round them and runs them back.
func _walk(ev: Dictionary, u, target, root: Node3D) -> void:
	SkinKit.painting = _amber()
	super(ev, u, target, root)
	SkinKit.painting = null
	var dur := maxf(float(ev.get("dur", 1.0)), 0.2)
	var on := PilotFx.held(target, dur + 0.25)
	if on == null:
		return
	var ride := Upright.new()
	on.add_child(ride)
	loop(ride, Transform3D(Basis.IDENTITY, Vector3(0, 0.16, 0)), 1.2, 0.2, 10.0, dur + 0.2)
	var dial := _stand(ride, Vector3(0, 1.2, -0.5))
	loop(dial, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 1.3, 0.2, 8.0, dur + 0.2)


## His lines in the snake's amber.
static func _amber() -> SkinKit:
	return SkinKit.of("retrograde_ouroboros")


## The ring he throws is the snake with its tail in its mouth. At the far end it
## lets go, turns, and swims home with its jaws open; the team line keeps
## showing how wide it is.
func dress(thing, root: Node3D, _rec: Dictionary) -> bool:
	if not thing is RetrogradeKit.Ring:
		return false
	var r: float = thing.radius
	var disc: Node3D = root.get_node("Disc")
	var wake: Node3D = root.get_node("Wake")
	# How far it has let go, 0 to 1.
	var now := {"free": 0.0, "at": 0.0}
	var thick := r * 0.34
	var hoop := func(s: float, _t: float) -> Vector3:
		var a := -s / (r * 0.74)
		return Vector3(sin(a), 0, cos(a)) * r * 0.74
	var count := 24
	var step := TAU * r * 0.74 * 0.93 / count
	PropFx.play(disc, link(), count, 60.0, r * 2.0, func(i: int, t: float) -> Transform3D:
		if i == 0:
			var home: bool = is_instance_valid(thing) and thing.homing()
			now.free = move_toward(now.free, 1.0 if home else 0.0, (t - float(now.at)) * 6.0)
			now.at = t
		var u := (i + 0.5) / count
		var wide: float = thick * (0.8 + 0.3 * sin(PI * minf(u * 1.6, 1.0))) * (1.0 - 0.72 * u * u) * (1.0 - float(now.free))
		return _lie(hoop, step * (i + 1.0), t, Vector3(wide, wide, step * 1.35), Vector3.UP), {"glow": 1.0, "rough": 0.3})
	PropFx.play(disc, head_mesh(), 1, 60.0, r * 2.0, func(_i: int, t: float) -> Transform3D:
		return _lie(hoop, 0.0, t, Vector3.ONE * thick * 1.9 * (1.0 - float(now.free)), Vector3.UP), {"glow": 1.0, "rough": 0.3})
	# Swimming home. The wake's forward is -Z.
	var swim := func(s: float, t: float) -> Vector3:
		return Vector3(sin(s / r * 2.6 - t * 15.0) * r * 0.62 * smoothstep(0.0, 0.9, s / r), 0.0, s - r * 0.75)
	var far := r * 4.2
	PropFx.play(wake, link(), 26, 60.0, far + r, func(i: int, t: float) -> Transform3D:
		var u := (i + 0.5) / 26.0
		var wide: float = thick * (0.85 + 0.3 * sin(PI * minf(u * 1.6, 1.0))) * (1.0 - 0.75 * u * u) * float(now.free)
		return _lie(swim, far / 26.0 * (i + 1.0), t, Vector3(wide, wide, far / 26.0 * 1.5), Vector3.UP), {"glow": 1.0, "rough": 0.3})
	PropFx.play(wake, head_mesh(), 1, 60.0, far + r, func(_i: int, t: float) -> Transform3D:
		return _lie(swim, 0.0, t, Vector3.ONE * thick * 2.1 * float(now.free), Vector3.UP), {"glow": 1.0, "rough": 0.3})
	var arcs := []
	for i in 3:
		var s := r * (1.0 + 0.13 * i)
		arcs.append([Transform3D(Basis.from_scale(Vector3(s, 1, s * (1.0 + 0.25 * i))), Vector3(0, 0.02 * i, 0.0)), 0.0, 0.18 - 0.03 * i])
	StrandFx.up(wake, StrandFx.arc(2.5), AMBER, arcs, 60.0, {"taper": 1.0, "beads": 2.0, "bead_speed": 6.0})
	PathFx.behind(wake, 1.0, func(spot: Node3D, _way: Vector3, _n: int) -> void:
		scales(spot, 3, Vector3(0, 0.9, 0), 0.8, 1.0, 0.15, 0.7), 0.8)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"ring_home":
			loop(root, Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 1.0, 0)), 0.8, 0.16, 12.0, 0.36)
			scales(root, 4, Vector3(0, 1.0, 0), 1.4, 1.4)
		"ring_lost":
			scales(root, 16, Vector3(0, 0.95, 0), 2.4, 2.4, 0.2)
		_:
			super(what, ev, u, target, root, rec)


## A blow: the snake's head flicks out along the swing, and leaves two marks.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap - 0.1, 1.0, 1.8)
	StrokeFx.sweep(pivot, AMBER, 2.0, 0.16, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.15), 0.0]], 0.26)
	snake(pivot, func(s: float, t: float) -> Vector3:
		var a := 1.1 - 9.0 * t + s / reach
		return Vector3(sin(a) * reach, 0.05 + 0.15 * sin(a), cos(a) * reach), 1.5, 0.15, 0.3, 3.0, Vector3.UP, 12, 0.03, 0.1)
	bite(pivot, Vector3(0, 0, reach), 0.42, 0.28, 0.06)
	return true


## Gone home: the last of the snake is a spark where the circle closed.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	trace(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), 0.5 * sc, 0.4)
	StrandFx.up(root, StrandFx.hoop(), AMBER, [
		[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.12, 0)), 0.02, 0.2],
		[Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), Vector3(0, 0.5 * sc, 0)), 0.08, 0.12],
	], 0.5, {"swell": Vector2(0.2, 1.1), "taper": 0.0, "beads": 7.0})
	scales(root, 14, Vector3(0, 0.2, 0), 1.4, 3.0, 0.17, 0.9)
	return true


## The snake winds once round him and rests; when he is gone its scales are what
## is left, and they slide down to the deck.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	StrandFx.up(root, StrandFx.hoop(), AMBER, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.08, 0)), 1.0, 0.13]], 0.75, {"taper": 0.0, "beads": 9.0, "bead_speed": -2.0, "swell": Vector2(1.15, 1.0)})
	var late := Node3D.new()
	root.add_child(late)
	var tw := late.create_tween()
	tw.tween_interval(1.58)
	tw.tween_callback(func() -> void:
		scales(late, 18, Vector3(0, 0.25, 0), 1.3, 2.2, 0.18, 0.9)
		loop(late, Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)), 0.9 * sc, 0.14, 5.0, 0.65, 0.5))
	return true
