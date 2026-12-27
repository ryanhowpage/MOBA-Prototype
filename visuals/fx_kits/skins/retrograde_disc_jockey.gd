extends "res://visuals/fx_kits/retrograde.gd"
## Disc Jockey's effects: his ring is a record, his dials are turntables that
## spin the wrong way, the needle scratches where he strikes, and small bars of
## light jump with every hit. Reach and timing are Retrograde's own.
## Presentation only.

const GOLD := ["8A5A12", "FFC65A", "FFF6DC"]
const PINK := ["5A1E78", "D37BFF", "FBEBFF"]
## Turns something lying flat so its top faces the camera.
const FACE := Basis(Vector3.RIGHT, 1.12)


## A record one unit in radius, lying flat: black, with lit grooves, a gold
## label and two bright streaks that show it turn.
static func record() -> ArrayMesh:
	return PropFx.made("dj_record", func(st: SurfaceTool) -> void:
		var black := PropFx.paint("1E1330", 0.15)
		var sheen := PropFx.paint("6A4C9A", 0.45)
		var groove := PropFx.paint("C77BFF", 0.9)
		var gold := PropFx.paint("E8AE3E", 0.45)
		for side: float in [1.0, -1.0]:
			for i in 48:
				var a := TAU * i / 48.0
				var b := TAU * (i + 1) / 48.0
				var far := minf(absf(wrapf(a - 0.5, -PI, PI)), absf(wrapf(a - 0.5 - PI, -PI, PI)))
				var body := black.lerp(sheen, smoothstep(0.5, 0.05, far))
				for band: Array in [[0.0, 0.07, black], [0.07, 0.31, gold], [0.31, 0.50, body], [0.50, 0.53, groove], [0.53, 0.68, body], [0.68, 0.71, groove], [0.71, 0.88, body], [0.88, 0.92, groove], [0.92, 1.0, body]]:
					var q := []
					for c: Array in [[a, band[0]], [a, band[1]], [b, band[1]], [b, band[0]]]:
						q.append(Vector3(sin(c[0]) * c[1], 0.02 * side, cos(c[0]) * c[1]))
					if side < 0.0:
						q.reverse()
					PropFx.face(st, q, band[2]))


## A tone arm one unit long up from its pivot, the needle at its tip.
static func arm() -> ArrayMesh:
	return PropFx.made("dj_arm", func(st: SurfaceTool) -> void:
		var silver := PropFx.paint("E6E0F0", 0.3)
		var gold := PropFx.paint("E8AE3E", 0.45)
		PropFx.sheet(st, PropFx.round_(0.11, 12), 0.12, gold)
		PropFx.box(st, Vector3(0, 0.42, 0.02), Vector3(0.05, 0.84, 0.05), silver)
		PropFx.box(st, Vector3(0.0, 0.92, 0.02), Vector3(0.13, 0.2, 0.08), gold))


## One bar of a level meter, one unit tall on its foot.
static func bar() -> ArrayMesh:
	return PropFx.made("dj_bar", func(st: SurfaceTool) -> void:
		for i in 6:
			var col := PropFx.paint("FFC65A" if i >= 4 else "D37BFF", 0.9)
			PropFx.box(st, Vector3(0, (i + 0.5) / 6.0, 0), Vector3(1, 0.125, 0.5), col))


## A row of `count` bars, `wide` across and up to `tall` high, that jump to the
## beat and drop away. `on` stands where the row does, facing +Z.
static func meter(root: Node3D, on: Transform3D, count: int, wide: float, tall: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, bar(), count, life + delay, wide + tall + on.origin.length(), func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var beat := absf(sin(t * 11.0 + i * 1.7)) * 0.5 + absf(sin(t * 7.0 + i * 2.9)) * 0.5
		var high := tall * (0.3 + 0.7 * beat) * smoothstep(0.0, 0.07, t) * smoothstep(life, life - 0.16, t)
		return on * Transform3D(Basis.from_scale(Vector3(wide / count * 0.62, maxf(high, 0.01), wide / count * 0.62)), Vector3((i - (count - 1) * 0.5) * wide / count, 0, 0)), {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bars standing in a ring `r` wide on the deck.
static func meters_round(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	PropFx.play(root, bar(), count, life, r + tall, func(i: int, t: float) -> Transform3D:
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var a := TAU * i / count
		var high := tall * (0.35 + 0.65 * absf(sin(t * 12.0 + i * 2.1))) * smoothstep(0.0, 0.07, t) * smoothstep(life, life - 0.16, t)
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.13, maxf(high, 0.01), 0.13)), Vector3(sin(a) * r, 0.03, cos(a) * r)), {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A record `r` wide lying as `on` says, turning `spin` radians a second.
static func platter(root: Node3D, on: Transform3D, r: float, spin: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, record(), 1, life + delay, r + on.origin.length(), func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - delay, life, 0.12, 0.14)
		return on * Transform3D(Basis(Vector3.UP, spin * t) * Basis.from_scale(Vector3(r * k, r, r * k)), Vector3.ZERO) if k > 0.0 else PropFx.GONE, {"glow": 1.1, "rough": 0.25}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Grooves on the floor: thin rings that light up from the middle out.
static func grooves(root: Node3D, r: float, count: int, life: float, at := Vector3(0, 0.07, 0)) -> void:
	var rings := []
	for i in count:
		var k := r * (0.45 + 0.55 * (i + 1.0) / count)
		rings.append([Transform3D(Basis.from_scale(Vector3(k, 1, k)), at), 0.035 * i, 0.07 if i < count - 1 else 0.12])
	StrandFx.up(root, StrandFx.hoop(), PINK, rings, life, {"taper": 0.0, "beads": 5.0, "bead_speed": -5.0, "bead_power": 0.8})


## The needle dragged there and back: short crossed strokes at `at`.
static func scratch(root: Node3D, at: Vector3, r: float, life := 0.32) -> void:
	StrokeFx.sweep(root, GOLD, 1.5, 0.16, [
		[StrokeFx.across(at, r, 0.5), 0.0],
		[StrokeFx.across(at + Vector3(0, 0.12, 0), r * 0.86, 0.42, true), 0.07],
		[StrokeFx.across(at + Vector3(0, -0.12, 0), r * 0.72, 0.58), 0.14],
	], life)


## His dial is a turntable: a record standing behind them with a level meter at
## its foot.
func _dial(root: Node3D, r: float, _secs: float, life: float) -> void:
	platter(root, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -0.06)), r * 0.92, -9.0, life)
	StrandFx.up(root, StrandFx.hoop(), PINK, [
		[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(r, 1, r)), Vector3.ZERO), 0.0, 0.16],
	], life, {"swell": Vector2(0.8, 1.0), "taper": 0.0})


## The hand is the tone arm: it stands beside the record and pulls the needle
## back across the grooves instead of going round.
func _hand(root: Node3D, long: float, _turns: float, secs: float, _from := 0.0) -> void:
	PropFx.play(root, arm(), 1, secs + 0.14, long * 2.5, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, secs + 0.14, 0.1, 0.14)
		if k <= 0.0:
			return PropFx.GONE
		var u := clampf(t / secs, 0.0, 1.0)
		# Drags outward, with the jerks of a scratch.
		var turn := lerpf(1.15, 0.55, u) + 0.12 * sin(t * 30.0) * (1.0 - u)
		return Transform3D(Basis(Vector3.BACK, turn) * Basis.from_scale(Vector3.ONE * long * k), Vector3(long * 0.98, -long * 0.55, 0.1)), {"glow": 1.2})


func _splinters(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.2) -> void:
	PropFx.play(root, record(), maxi(count / 2, 2), 0.7, out + up, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, maxi(count / 2, 2), t, at, out, up, size * 0.8, 0.7), {"glow": 1.1})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"thrown_ring":
			grooves(root, 1.1 * sc, 3, 0.4)
			scratch(root, Vector3(0, 1.1 * sc, 0.4), 0.8 * sc)
		"backward_dial":
			grooves(root, 1.25 * sc, 4, 0.5)
			meters_round(root, 12, 1.05 * sc, 0.6 * sc, 0.5)
		"old_spot":
			grooves(root, 1.0 * sc, 3, 0.35)
		"split_dial":
			scratch(root, Vector3(0, 1.0 * sc, 0.2), 0.95 * sc)
		_:
			meters_round(root, 8, 0.75 * sc, 0.35 * sc, 0.4)


## Cut Ahead: one long scratch along the floor of the air. Bars jump up on both
## sides of it as he goes by, and two after-images stay back.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "split_dial":
		return false
	var f := PilotFx.dash(u, 0.95, 0.4)
	if f == null:
		return true
	StrokeFx.sweep(f, PINK, 2.4, 0.26, [
		[Transform3D(Basis.from_scale(Vector3(1.05, 1, 0.85)), Vector3(0, 0.1, 0.1)), 0.0],
		[Transform3D(Basis.from_scale(Vector3(-0.8, 1, 0.65)), Vector3(0, -0.15, 0.05)), 0.03],
	], 0.5, {"draw": 0.2})
	PathFx.dash(u, 0.5, func(root: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(root, way)
		var long := way.length()
		# The scratch runs from side to side like a needle that lost its groove.
		var a := 0.13 if n % 2 == 0 else -0.13
		StrandFx.up(line, StrandFx.line(), GOLD, [PilotFx.span(Vector3(a, 0.95, -long * 0.55), Vector3(-a, 0.95, long * 0.55), 0.0, 0.13)], 0.5, {"taper": 0.0})
		StrandFx.up(line, StrandFx.line(), PINK, [
			PilotFx.span(Vector3(0.3, 0.08, -long * 0.55), Vector3(0.3, 0.08, long * 0.55), 0.0, 0.07),
			PilotFx.span(Vector3(-0.3, 0.08, -long * 0.55), Vector3(-0.3, 0.08, long * 0.55), 0.0, 0.07),
		], 0.5, {"taper": 0.0})
		for s: float in [-1.0, 1.0]:
			meter(line, Transform3D(Basis.IDENTITY, Vector3(0.62 * s, 0, 0)), 2, 0.3, 0.75 if n % 2 == 0 else 0.45, 0.45), 0.7)
	var from: Vector3 = u.global_position
	for i in 2:
		_leave_echo(u, from, 0.07 + 0.09 * i, 0.5 - 0.09 * i)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var foot := Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0.1 * sc, -0.6))
	match rec.ground:
		"thrown_ring":
			scratch(root, Vector3.ZERO, 0.85 * sc)
			meter(root, foot, 5, 1.2 * sc, 0.75 * sc, 0.5)
		"split_dial":
			scratch(root, Vector3.ZERO, 1.05 * sc, 0.36)
			meter(root, foot, 7, 1.5 * sc, 0.9 * sc, 0.55)
		"backward_dial":
			meter(root, foot, 7, 1.6 * sc, 1.0 * sc, 0.6)
			_splinters(root, 8, Vector3.ZERO, 2.6, 2.8, 0.26)


## Retraced Steps: the floor under the target lights up like a dance floor, and
## two soles stamp on it.
func struck(_ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> bool:
	grooves(root, 0.95, 3, 0.42)
	meters_round(root, 9, 0.8, 0.5, 0.42)
	for i in 2:
		var at := Vector3(-0.2 if i % 2 == 0 else 0.2, 0.5 + 0.55 * i, 0.25)
		RiseFx.up(root, _sole(), Color(PINK[0]), Color(PINK[1]), [[Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.42, 0.62, 0.42)), at), 0.06 * i]], 0.4, 1.6)
	return true


func _undo(ev: Dictionary, u, root: Node3D) -> void:
	super(ev, u, root)
	if not AbilityFx.viewer_sees(u):
		return
	var home := AbilityFx.spawn_root(Vector3(float(ev.get("px", root.global_position.x)), 0.0, float(ev.get("pz", root.global_position.z))), 1.2)
	if home != null:
		platter(home, Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), 1.0, 10.0, 0.7)
		meters_round(home, 12, 1.15, 0.45, 0.7)


## Walk It Back spins a record under them the wrong way until they stop.
func _walk(ev: Dictionary, u, target, root: Node3D) -> void:
	super(ev, u, target, root)
	var dur := maxf(float(ev.get("dur", 1.0)), 0.2)
	var on := PilotFx.held(target, dur + 0.25)
	if on == null:
		return
	var ride := Upright.new()
	on.add_child(ride)
	platter(ride, Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), 1.2, 12.0, dur + 0.2)
	meters_round(ride, 14, 1.32, 0.5, dur + 0.2)


## The ring he throws is the record off his back.
func dress(thing, root: Node3D, _rec: Dictionary) -> bool:
	if not thing is RetrogradeKit.Ring:
		return false
	var r: float = thing.radius
	var disc: Node3D = root.get_node("Disc")
	var wake: Node3D = root.get_node("Wake")
	platter(disc, Transform3D.IDENTITY, r * 0.86, 0.0, 60.0)
	var arcs := []
	for i in 5:
		var s := r * (0.55 + 0.17 * i)
		arcs.append([Transform3D(Basis.from_scale(Vector3(s, 1, s * (1.1 + 0.28 * i))), Vector3(0, 0.02 * i, 0.1 * i)), 0.0, 0.12])
	StrandFx.up(wake, StrandFx.arc(2.5), PINK, arcs, 60.0, {"taper": 1.0, "beads": 3.0, "bead_speed": 8.0})
	PathFx.behind(wake, 0.8, func(spot: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(spot, way)
		for s: float in [-1.0, 1.0]:
			meter(line, Transform3D(Basis.IDENTITY, Vector3(r * 0.8 * s, 0, 0)), 2, 0.26, 0.55 if n % 2 == 0 else 0.35, 0.4), 0.7)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"ring_home":
			grooves(root, 0.95, 3, 0.35, Vector3(0, 0.95, 0))
			meters_round(root, 8, 0.75, 0.4, 0.35)
		"ring_lost":
			_splinters(root, 8, Vector3(0, 0.95, 0), 2.2, 2.4, 0.3)
		_:
			super(what, ev, u, target, root, rec)


## A blow: the needle dragged across them, and three bars.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap - 0.1, 1.0, 1.8)
	StrokeFx.sweep(pivot, PINK, 2.2, 0.2, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.15), 0.0]], 0.28)
	StrokeFx.sweep(pivot, GOLD, 1.5, 0.09, [[StrokeFx.at(Vector3(0, 0.06, 0), reach * 0.8, 0.0, 0.15, true), 0.05]], 0.28)
	meter(pivot, Transform3D(Basis.IDENTITY, Vector3(0, -0.2, reach)), 3, 0.5, 0.45, 0.32)
	return true
