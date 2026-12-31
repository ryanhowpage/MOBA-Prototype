extends "res://visuals/fx_kits/ion.gd"
## Plasma Peacock (Ion): plumage and plasma. A fan snaps open behind every
## cast, Arc Pulse is one great eye flying with its feathers swept back, Static
## Field stands a ring of plumes with the charge jumping between their eyes,
## Static Fan is the fan itself thrown open over the cone, and Ion Storm is a
## whole display that struts across the field.

const PLASMA := ["0E7C9A", "58E4F0", "F2FFFF"]
const SILK := ["3A1AB0", "9A6CFF", "F2EAFF"]
const HAZE := [Color("2A1A66"), Color("8E78E0")]


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


# ---------------------------------------------------------------- pieces

## A tail feather one meter long, quill at the origin, tip toward +Y, facing
## +Z, with a lit eye near its tip. `kind` 0 is blue, 1 is violet.
static func _feather(kind := 0) -> ArrayMesh:
	return PropFx.made("plasma_feather_%d" % kind, func(st: SurfaceTool) -> void:
		var low := Color("1C2C86") if kind == 0 else Color("4A1C96")
		var high := Color("1C9AB4") if kind == 0 else Color("6E48E0")
		var n := 9
		var wide := func(t: float) -> float:
			return 0.155 * pow(maxf(sin(PI * clampf(0.06 + 0.90 * t, 0.001, 0.999)), 0.001), 0.75) * (0.42 + 0.78 * t)
		for i in n:
			var a := float(i) / n
			var b := float(i + 1) / n
			var col := Color(low.lerp(high, a), 0.25 + 0.2 * a)
			for s: float in [-1.0, 1.0]:
				# Each barb ends in a notch, so the edge is frayed.
				var wa: float = wide.call(a) * s
				var wb: float = wide.call(b) * s
				var bow := func(x: float, t: float) -> Vector3: return Vector3(x, t, 0.12 * t * t - absf(x) * 0.25)
				PropFx.face(st, [bow.call(0.0, a), bow.call(wa, a - 0.02), bow.call(wb * 1.08, b - 0.035), bow.call(0.0, b)], col)
		var at := Vector3(0, 0.80, 0.12 * 0.64 + 0.012)
		for ring: Array in [[0.150, "D8A23A", 0.12], [0.122, "1FB8BC", 0.22], [0.086, "3A1FC8", 0.35], [0.050, "C8FFF8", 0.8]]:
			PropFx.sheet(st, PropFx.round_(ring[0], 16, Vector2.ZERO, 1.2), 0.012, PropFx.paint(ring[1], ring[2]), at)
			at.z += 0.010
		PropFx.box(st, Vector3(0, 0.36, 0.02), Vector3(0.014, 0.72, 0.014), PropFx.paint("D8A848", 0.3)))


## Where feather `i` of `n` stands in a fan `spread` radians wide on `at`.
static func _spoke(i: int, n: int, spread: float) -> float:
	return spread * (float(i) / maxi(n - 1, 1) - 0.5)


## A fan of `n` feathers `size` long that snaps open on `at` (its foot, facing
## +Z) and folds shut again.
func _fan(root: Node3D, at: Transform3D, n: int, size: float, spread: float, life: float, delay := 0.0) -> void:
	_own()
	for kind in 2:
		var count := (n + 1) / 2 if kind == 0 else n / 2
		PropFx.play(root, _feather(kind), count, life + delay, at.origin.length() + size * 1.4, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var s := t - delay
			if s <= 0.0 or s >= life:
				return PropFx.GONE
			var open := 1.0 - pow(1.0 - clampf(s / 0.16, 0.0, 1.0), 3.0)
			open *= 1.0 - smoothstep(life - 0.18, life, s)
			var shiver := 0.02 * sin(s * 42.0 + i)
			var size_now := size * clampf(s / 0.08, 0.05, 1.0) * lerpf(0.35, 1.0, open)
			return at * Transform3D(Basis(Vector3.BACK, -_spoke(i, n, spread) * open + shiver) * Basis.from_scale(Vector3(0.6 + 0.4 * open, 1, 1) * size_now), Vector3(0, 0, 0.02 * (i % 2))))


## Loose small feathers drifting down round `at`.
func _molt(root: Node3D, count: int, at: Vector3, out: float, size: float, life := 1.0, up := 1.6) -> void:
	_own()
	PropFx.play(root, _feather(count % 2), count, life, at.length() + out * life + 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count
		var way := Vector3(cos(a), 0, sin(a))
		var far := out * (1.0 - exp(-3.0 * t)) * (0.6 + 0.6 * RiseFx.odd(i))
		var y := at.y + up * (1.0 - exp(-4.0 * t)) * (0.6 + 0.6 * RiseFx.odd(i * 5)) - 1.5 * t * t
		var sway := sin(t * 5.0 + i * 1.9)
		return Transform3D(Basis(Vector3.UP, a + 1.2 * t) * Basis(Vector3.RIGHT, 1.1 + 0.6 * sway) * Basis(Vector3.BACK, 0.5 * sway) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.06, 0.3)),
				Vector3(at.x, 0, at.z) + way * far + Vector3(0, y, 0)))


## An open eye drawn in light: three rings and a white heart.
func _eye(root: Node3D, at: Transform3D, life: float, delay := 0.0) -> void:
	_own()
	var ring := func(k: float, late: float, width: float) -> Array:
		return [at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(k, 1, k * 1.15)), Vector3.ZERO), delay + late, width]
	StrandFx.up(root, StrandFx.hoop(), PLASMA, [ring.call(1.0, 0.0, 0.16), ring.call(0.34, 0.06, 0.24)], life, {"taper": 0.0, "swell": Vector2(0.3, 1.0)})
	StrandFx.up(root, StrandFx.hoop(), SILK, [ring.call(0.68, 0.03, 0.24)], life, {"taper": 0.0, "swell": Vector2(0.3, 1.0)})


## All of Ion's lightning, in plasma teal.
func _zap(root: Node3D, bolts: Array, life: float, dark := 0.2, rate := 15.0) -> void:
	_own()
	ArcFx.strike(root, PLASMA, bolts, life, dark, {"strikes": rate, "power": 1.25})


# ---------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	var hand := Vector3(0, 1.15 * sc, 0)
	var back := Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.75, -0.55) * sc)
	match rec.ground:
		"arc_pulse":
			_fan(root, back, 9, 1.75 * sc, 3.2, 0.5)
			_zap(root, _leap(5, hand, 0.95 * sc, 0.9 * sc, 0.45 * sc), 0.3)
		"static_field":
			_fan(root, back, 9, 1.75 * sc, 3.6, 0.5)
			_zap(root, _leap(6, hand, 1.2 * sc, 0.08, 0.5 * sc), 0.35)
		"static_fan":
			_zap(root, _leap(4, hand, 0.8 * sc, 1.9 * sc, 0.42 * sc), 0.3)
		"ion_storm":
			# The full display, two fans deep, and every eye flashes.
			_fan(root, back, 13, 2.7 * sc, 4.0, 0.95)
			_fan(root, Transform3D(back.basis, back.origin + Vector3(0, 0, 0.12)), 10, 1.8 * sc, 3.6, 0.85, 0.06)
			_zap(root, _leap(7, hand, 1.7 * sc, 0.5, 0.5 * sc, 0.05), 0.5)
			PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(9, 0.9 * sc, 0.9 * sc, 2.6, 0.4), 0.8, 0.4, {"glow": 0.3})
			_molt(root, 9, hand, 1.6 * sc, 0.5 * sc, 1.1)
		_:
			_zap(root, _leap(4, hand, 0.7 * sc, 1.2 * sc, 0.34 * sc), 0.3)


## Static Field: plumes stand round the rim, swaying, and the charge jumps from
## eye to eye. Low toward the camera, so whoever stands in it can be seen.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	_own()
	var r: float = field.ability.radius * 0.88
	var from: float = field.ability.delay
	var on := maxf(field.ability.duration, 0.3)
	var n := 14
	for kind in 2:
		PropFx.play(zone, _feather(kind), n / 2, from + on, r + 2.0, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var a := TAU * i / n
			var out := Vector3(cos(a), 0, sin(a))
			var near := maxf(sin(a), 0.0)
			var up := PropFx.pop(t - from * (0.3 + 0.5 * i / n), from * (0.7 - 0.5 * i / n) + on, 0.18, 0.25)
			var sway := 0.10 * sin(2.6 * t + i * 0.9)
			var yaw := atan2(cos(a) * 0.55, 1.0)
			return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.BACK, sway - 0.22 * cos(a)) * Basis.from_scale(Vector3(1.15, 1, 1) * 1.45 * (1.0 - 0.45 * near) * maxf(up, 0.001)), out * r))
	var storm := on * 1.15
	var leaps := []
	var tip := func(i: int) -> Vector3:
		var a := TAU * i / n
		return Vector3(cos(a) * (r + 0.15), 1.12 * (1.0 - 0.45 * maxf(sin(a), 0.0)), sin(a) * r - 0.25)
	for i in range(0, n, 2):
		leaps.append([tip.call(i), tip.call((i + 1) % n), 0.42, from])
		leaps.append([tip.call(i + 1), Vector3(cos(i * 1.7) * r * 0.4, 0.08, sin(i * 1.7) * r * 0.4), 0.45, from])
	_zap(zone, leaps, storm, 0.6, 10.0)
	# Violet silk turns slowly over the deck.
	var ribbons := []
	for i in 4:
		ribbons.append([Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis.from_scale(Vector3.ONE * r * (0.45 + 0.13 * i)), Vector3(0, 0.12, 0)), from, 0.4])
	StrandFx.up(zone, StrandFx.arc(2.2), SILK, ribbons, on, {"spin": 1.1, "wisp": 0.5, "strength": 0.6})


## Static Fan: the fan is thrown open over the whole cone, eyes at its edge.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	_own()
	var far: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	var hand := Vector3(0, 1.0, 0.35)
	var n := 9
	var life := 0.62
	for kind in 2:
		PropFx.play(root, _feather(kind), 5 if kind == 0 else 4, life, far + 1.0, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var open := 1.0 - pow(1.0 - clampf(t / 0.15, 0.0, 1.0), 3.0)
			var gone := 1.0 - smoothstep(life - 0.22, life, t)
			var a := lerpf(-half, half, float(i) / (n - 1)) * 0.92 * open
			# The feather's face looks up, its tip out along the cone.
			var lie := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0 + 0.10) * Basis(Vector3.UP, PI)
			var long := far * (0.98 if kind == 0 else 0.84) * lerpf(0.3, 1.0, open)
			return Transform3D(lie * Basis.from_scale(Vector3(minf(1.0, 3.6 / far) * gone, 1, 0.5) * long), Vector3(0, 0.30 + 0.03 * kind, 0.1)))
	var bolts := []
	for i in n:
		var a := lerpf(-half, half, float(i) / (n - 1)) * 0.94
		var reach := far * (0.97 if i % 2 == 0 else 0.8)
		bolts.append([hand, Vector3(sin(a) * reach, 0.2, cos(a) * reach), 0.45, 0.05 + 0.012 * absi(i - 4)])
	_zap(root, bolts, 0.36, 0.05)
	# The charge runs along the edge from eye to eye.
	var edge := []
	for i in n - 1:
		var a := lerpf(-half, half, float(i) / (n - 1)) * 0.92
		var b := lerpf(-half, half, float(i + 1) / (n - 1)) * 0.92
		edge.append([Vector3(sin(a), 0.0, cos(a)) * far * 0.82 + Vector3(0, 0.4, 0), Vector3(sin(b), 0.0, cos(b)) * far * 0.82 + Vector3(0, 0.35, 0), 0.4, 0.12 + 0.02 * i])
	_zap(root, edge, 0.4, 0.2)
	return true


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_own()
	if rec.shape == "squall":
		_squall(node, w)
		return
	# One great eye, with its feathers swept back round it.
	for kind in 2:
		PropFx.play(node, _feather(kind), 3, 60.0, w * 4.0, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var a := TAU * i / 6.0 + 2.2 * t
			var out := Vector3(cos(a), sin(a), 0)
			var y := (out * 0.42 + Vector3(0, 0, -1)).normalized()
			var x := y.cross(out).normalized()
			return Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3.ONE * w * 1.7), out * w * 0.16))
	_eye(node, Transform3D(Basis(Vector3.RIGHT, -0.95) * Basis.from_scale(Vector3.ONE * w * 0.52), Vector3(0, w * 0.15, w * 0.1)), 60.0)
	node.add_child(AbilityFx.sprite(Color(1.1, 1.5, 1.6), w * 0.42, "dot", Vector3(0, w * 0.15, w * 0.1)))
	var arcs := []
	for i in 6:
		var a := Vector3(RiseFx.odd(i) - 0.5, RiseFx.odd(i * 3 + 1) - 0.5, RiseFx.odd(i * 5 + 2) - 0.5).normalized()
		arcs.append([a * w * 0.55, (a.cross(Vector3.UP) + a * 0.3).normalized() * w * 0.6, w * 0.3])
	for s in [-1.0, 1.0]:
		arcs.append([Vector3(s * w * 0.2, 0, -w * 0.3), Vector3(s * w * 0.5, 0, -w * 2.1), w * 0.4])
	_zap(node, arcs, 60.0, 0.3, 22.0)


## Ion Storm: a display `w` wide in two rows that bows forward, eyes blazing,
## with the charge jumping along it and silk round its feet.
func _squall(node: Node3D, w: float) -> void:
	_own()
	var n := clampi(int(w * 2.0), 9, 19)
	for kind in 2:
		var count := (n + 1) / 2 if kind == 0 else n / 2
		PropFx.play(node, _feather(kind), count, 90.0, w + 3.0, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var u := (i + 0.5) / n * 2.0 - 1.0
			var tall := (2.3 if kind == 0 else 1.75) * (1.0 - 0.18 * u * u) * PropFx.pop(t, 90.0, 0.2)
			var strut := 0.09 * sin(t * 7.0 - absf(u) * 4.0)
			return Transform3D(Basis(Vector3.BACK, -0.55 * u) * Basis(Vector3.RIGHT, 0.12 + strut) * Basis.from_scale(Vector3(1.25, 1, 1) * tall),
					Vector3(u * w * 0.42, -0.6, (1.0 - u * u) * w * 0.08 + (0.16 if kind == 1 else 0.0) - 0.1)))
	var along := []
	var strikes := []
	for i in n - 1:
		var u := (i + 0.5) / n * 2.0 - 1.0
		var v := (i + 1.5) / n * 2.0 - 1.0
		var eye := func(x: float) -> Vector3: return Vector3(x * w * 0.5, 1.15 - 0.45 * x * x, (1.0 - x * x) * w * 0.08 + 0.35)
		along.append([eye.call(u), eye.call(v), 0.42, 0.0])
		if i % 2 == 0:
			strikes.append([eye.call(u), Vector3(u * w * 0.46, -0.55, (1.0 - u * u) * w * 0.08 + 0.7), 0.5, 0.0])
	_zap(node, along, 90.0, 0.45, 11.0)
	_zap(node, strikes, 90.0, 0.5, 13.0)
	var fog := []
	for i in n:
		var u := (i + 0.5) / n * 2.0 - 1.0
		fog.append([Vector3(u * w * 0.48, -0.45, (1.0 - u * u) * w * 0.08 - 0.5), Vector3.ZERO, 1.7 + 0.7 * RiseFx.odd(i * 7), 0.0])
	PuffFx.burst(node, HAZE[0], HAZE[1], fog, 90.0, 0.4, {"glow": 0.4, "rise": 0.0, "dense": 0.2})


## Static Charge: an eye opens over them and feathers close in all round.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	_own()
	var sc := AbilityFx._scale(target)
	PropFx.play(root, _feather(0), 7, 0.75, 4.0 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		var shut := smoothstep(0.0, 0.14, t)
		return Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)) * Basis(Vector3.RIGHT, lerpf(-0.8, 0.28, shut)) * Basis.from_scale(Vector3.ONE * (1.7 - 0.7 * maxf(sin(a), 0.0)) * sc * PropFx.pop(t, 0.74, 0.08, 0.2)), out * 0.85 * sc))
	_eye(root, Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(0, 2.45, 0) * sc), 0.6)
	var cage := []
	for i in 6:
		var a := TAU * i / 6.0
		cage.append([Vector3(cos(a) * 0.8, 0.05, sin(a) * 0.8) * sc, Vector3(0, 1.8, 0) * sc, 0.4 * sc, 0.03 * i])
	_zap(root, cage, 0.5, 0.1)
	if AbilityFx.viewer_sees(u):
		var from: Vector3 = u.global_position - target.global_position
		_zap(root, [[from + Vector3(0, 1.2, 0), Vector3(0, 1.1 * sc, 0), 0.6, 0.0]], 0.28)
	return true


## A full load opens an eye over them; a spark that jumps sheds a feather.
func _climb(root: Node3D, sc: float) -> void:
	super(root, sc)
	_eye(root, Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * 0.42 * sc), Vector3(0, 2.6, 0) * sc), 0.5)


func _jump(root: Node3D, from: Vector3, to: Vector3, big: float) -> void:
	super(root, from, to, big)
	_molt(root, 3, to, 0.7 * big, 0.4 * big, 0.6, 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	if rec.ground == "static_field":
		return
	var big := 1.4 if rec.ground == "arc_pulse" else 1.0
	_zap(root, _leap(6, Vector3.ZERO, big * sc, 0.5 * sc, 0.42 * sc), 0.32)
	if rec.ground == "arc_pulse":
		_eye(root, Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * 1.05 * sc), Vector3(0, 0.1, 0.3)), 0.4)
		_molt(root, 8, Vector3(0, 0, 0), 1.5 * sc, 0.55 * sc, 0.8)
	else:
		_molt(root, 4, Vector3(0, 0, 0), 1.0 * sc, 0.4 * sc, 0.6)


## Basic attack: a small feather thrown like a dart, eye first.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	PropFx.play(node, _feather(0), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 7.0 * t) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.75), Vector3(0, 0, -0.55)))
	_zap(node, [[Vector3(0, 0, 0.1), Vector3(0, 0, -1.2), 0.26], [Vector3(0, 0, 0.1), Vector3(0.05, 0.05, -0.8), 0.18]], HandShots.FLIGHT, 0.1, 24.0)
	node.add_child(AbilityFx.sprite(Color(1.0, 1.5, 1.6), 0.2, "dot", Vector3(0, 0, 0.1)))


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	_zap(root, _leap(5, Vector3.ZERO, 0.5, 0.35, 0.22), 0.28)
	_eye(root, Transform3D(Basis.from_scale(Vector3.ONE * 0.36), Vector3(0, 0, -0.1)), 0.28)
	_molt(root, 2, Vector3.ZERO, 0.6, 0.28, 0.5, 0.8)


# ---------------------------------------------------------------- moments

## The shut fan has gone up: a line of plasma after it, and a few feathers
## come down where nobody stands.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	RayFx.light(root, PLASMA, [[Vector3(0, 0.4, 0), Vector3(0, 9, 0), 0.55 * sc, 0.0]], 0.45, {"flow": 14.0, "tip": 0.7})
	_eye(root, Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3(0, 1.3, 0) * sc), 0.55)
	_molt(root, 3, Vector3(0, 1.6, 0) * sc, 0.7 * sc, 0.6 * sc, 1.35, 0.7)
	return true


## Every eye has fallen by now. Their light lifts off the deck in small teal
## sparks, and one last ring closes like a lid.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 0.5, 0.2, 0.2), 1.2, 0.28, {"glow": 0.3, "rise": 0.3})
		MomentKit.later(root, 0.2, func() -> void:
			for c in 2:
				AbilityFx.particles(root, {"tex": "dot", "col": Color([PLASMA, SILK][c][1]), "size": 0.10, "amount": 12, "life": 1.1, "ring": [0.2 * sc, 1.1 * sc], "pos": Vector3(0, 0.1, 0),
					"dir": Vector3.UP, "spread": 12.0, "speed": 1.1, "gravity": Vector3.ZERO, "once": true})
		)
		StrandFx.up(root, StrandFx.hoop(), PLASMA, [[Transform3D(Basis.from_scale(Vector3(1.2, 1, 1.2) * sc), Vector3(0, 0.12, 0)), 0.35, 0.16]], 0.7, {"taper": 0.0, "swell": Vector2(1.0, 0.05)}))
	return true
