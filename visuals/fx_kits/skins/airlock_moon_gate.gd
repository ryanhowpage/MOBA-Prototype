extends "res://visuals/fx_kits/airlock.gd"
## Moon Gate's effects: cuts drawn with an ink brush, plum blossoms on the
## wind, and a round moon that rises where the air is about to break. Outer
## Door is a circle of garden wall whose floor holds the moon's light, and the
## moon wanes as its time runs out. Reach and timing are Airlock's own.
## Presentation only.

const Ring := preload("res://visuals/fx_kits/skins/ring_wall.gd")
## Moonlight: its edge, its body, its heart.
const MOON := ["8C7A58", "F6E7C4", "FFFDF4"]
const INK := "15121C"
const PAPER := "F4ECDC"
const GILT := "D9A848"
## The wall's places round the ring, and its lanterns.
const STONES := 18


# --------------------------------------------------------------- the pieces

## A brush stroke 1 m long along +Z and about 1 m wide, lying on the deck: wet
## and full where it starts, split into dry bristles where it ends.
static func brush(kind := 0) -> ArrayMesh:
	return PropFx.made("moon_brush_%d" % kind, func(st: SurfaceTool) -> void:
		var ink := PropFx.paint(INK, 0.0)
		var wet := PropFx.paint("3A3348", 0.1)
		var light := PropFx.paint("FFF3D6", 0.55)
		const HAIRS := 11
		for i in HAIRS:
			var x := (i + 0.5) / HAIRS - 0.5
			var mid := 1.0 - absf(x) * 2.0
			var start := 0.02 + 0.10 * (1.0 - sqrt(mid)) + 0.02 * RiseFx.odd(i * 3 + kind)
			var end := 0.66 + 0.34 * RiseFx.odd(i * 7 + kind * 5) * (0.5 + 0.5 * mid)
			var w := 0.62 / HAIRS
			var lift := 0.008 * (i % 2)
			var bend := 0.05 * sin(i + kind)
			var col := wet if i % 4 == 1 else ink
			var at := func(z: float) -> float: return x * (0.75 + 0.45 * sin(PI * clampf(z * 1.1, 0.0, 1.0))) + bend * z * z
			const N := 6
			for k in N:
				var a := lerpf(start, end, float(k) / N)
				var b := lerpf(start, end, float(k + 1) / N)
				var wa := w * (1.0 if k > 0 else 0.35) * (1.0 - 0.75 * smoothstep(0.5, 1.0, float(k) / N))
				var wb := w * (1.0 - 0.95 * smoothstep(0.5, 1.0, float(k + 1) / N))
				PropFx.face(st, [Vector3(at.call(a) - wa, lift, a), Vector3(at.call(b) - wb, lift, b), Vector3(at.call(b) + wb, lift, b), Vector3(at.call(a) + wa, lift, a)], col)
		# The light that runs along its two edges.
		for s: float in [-1.0, 1.0]:
			for k in 8:
				var a := 0.08 + 0.80 * k / 8.0
				var b := 0.08 + 0.80 * (k + 1) / 8.0
				var xa := s * 0.5 * (0.80 + 0.45 * sin(PI * clampf(a * 1.1, 0.0, 1.0)))
				var xb := s * 0.5 * (0.80 + 0.45 * sin(PI * clampf(b * 1.1, 0.0, 1.0)))
				var t := 0.02 * sin(PI * (k + 0.5) / 8.0)
				PropFx.face(st, [Vector3(xa - t, 0.012, a), Vector3(xb - t, 0.012, b), Vector3(xb + t, 0.012, b), Vector3(xa + t, 0.012, a)], light))


## A piece of a brushed circle: an arc `1 / SHARE` of the way round at one unit
## from the middle, facing +Z, `n` of SHARE from its wet start to its dry end.
const SHARE := 30


static func arc(n: int, big := false) -> ArrayMesh:
	return PropFx.made("moon_arc_%d_%s" % [n, big], func(st: SurfaceTool) -> void:
		var u := (n + 0.5) / SHARE
		var full := smoothstep(0.0, 0.06, u) * (1.0 - 0.55 * smoothstep(0.55, 1.0, u))
		var wide := (0.034 if big else 0.075) * full + 0.008
		var ink := PropFx.paint(INK, 0.0)
		var half := PI / SHARE * 1.03
		# It opens inward, so its outer edge stays on the circle.
		if u < 0.62:
			Ring.band(st, 1.0 - wide * 2.0, 0.985, ink, 3, 0.0, -half, half)
		else:
			for k in 4:
				if RiseFx.odd(n * 4 + k) > 0.22 + 0.5 * (u - 0.62):
					var a := 1.0 - wide * 2.0 + wide * 0.5 * k
					Ring.band(st, a, a + wide * 0.36, ink, 3, 0.0, -half, half)
		Ring.band(st, 0.99 if big else 0.985, 1.0, PropFx.paint("FFF3D6", 0.7), 3, 0.004, -half, half))


## A plum blossom one unit wide, facing +Z: five round petals and a gold heart.
static func blossom() -> ArrayMesh:
	return PropFx.made("moon_blossom", func(st: SurfaceTool) -> void:
		var pale := PropFx.paint("FFE9F2", 0.35)
		var pink := PropFx.paint("E9AECB", 0.3)
		for i in 5:
			var a := TAU * i / 5.0
			var way := Vector2(sin(a), cos(a))
			PropFx.sheet(st, PropFx.round_(0.20, 9, way * 0.27), 0.03, pale, Vector3(0, 0, 0.012 * (i % 2)), pink)
			PropFx.sheet(st, PropFx.round_(0.075, 6, way * 0.14), 0.05, pink)
		PropFx.sheet(st, PropFx.round_(0.075, 8), 0.08, PropFx.paint("FFCF6A", 0.7)))


## One rib of a fan with its paper, 1 m long along +Y from the pivot.
static func rib() -> ArrayMesh:
	return PropFx.made("moon_rib", func(st: SurfaceTool) -> void:
		var paper := PropFx.paint(PAPER, 0.3)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.05, 0.34), Vector2(0.05, 0.34), Vector2(0.13, 0.98), Vector2(-0.13, 0.98)]), 0.012, paper)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.105, 0.78), Vector2(0.105, 0.78), Vector2(0.115, 0.86), Vector2(-0.115, 0.86)]), 0.022, PropFx.paint(INK))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.018, 0.0), Vector2(0.018, 0.0), Vector2(0.03, 1.03), Vector2(-0.03, 1.03)]), 0.035, PropFx.paint(GILT, 0.35)))


## A fan at `at` that snaps open and folds again. `turn` stands it up.
static func fan(root: Node3D, at: Vector3, turn: Basis, size: float, life: float, wide := 2.2) -> void:
	const RIBS := 9
	PropFx.play(root, rib(), RIBS, life, at.length() + size * 1.2, func(i: int, t: float) -> Transform3D:
		if t >= life:
			return PropFx.GONE
		var open := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(life - 0.12, life - 0.02, t))
		var a := (float(i) / (RIBS - 1) - 0.5) * wide * open
		var k := size * smoothstep(0.0, 0.04, t) * smoothstep(life, life - 0.05, t)
		return Transform3D(turn * Basis(Vector3.BACK, a) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), at + turn * Vector3(0, 0, 0.012 * i)), {"rough": 0.8}).cast_shadow = Ring.NO_SHADOW


## The moon as a coin one unit in radius that faces +Z, `k` of 8 on its way
## from full (0) to nothing (8). The shade comes in from its right.
static func moon(k: int) -> ArrayMesh:
	return PropFx.made("moon_disc_%d" % k, func(st: SurfaceTool) -> void:
		var lit := PropFx.paint("FFF1CC", 0.75)
		var sea := PropFx.paint("DCC898", 0.6)
		var dark := PropFx.paint("3B3448", 0.25)
		var term := cos(PI * k / 8.0)
		const N := 20
		for i in N:
			var y0 := cos(PI * i / N)
			var y1 := cos(PI * (i + 1) / N)
			var w0 := sin(PI * i / N)
			var w1 := sin(PI * (i + 1) / N)
			for part: Array in [[-1.0, term, lit], [term, 1.0, dark]]:
				if absf(part[1] - part[0]) > 0.01:
					PropFx.face(st, [Vector3(part[0] * w0, y0, 0), Vector3(part[1] * w0, y0, 0), Vector3(part[1] * w1, y1, 0), Vector3(part[0] * w1, y1, 0)], part[2])
		Ring.band(st, 0.985, 1.05, PropFx.paint("FFF8E4", 0.9), 40)
		for s: Array in [[-0.42, 0.30, 0.20], [-0.20, 0.05, 0.13], [0.22, -0.30, 0.22], [-0.38, -0.42, 0.12], [0.36, 0.34, 0.10]]:
			if s[0] + s[2] < term * 0.9:
				PropFx.sheet(st, PropFx.round_(s[2], 10, Vector2(s[0], s[1]), 0.8), 0.02, sea))


## A stroke of the brush from `from` along `way`, `far` long and `wide` across,
## drawn in `draw` seconds and dried up at `life`. `roll` tips it over.
static func stroke(root: Node3D, from: Vector3, way: Vector3, far: float, wide: float, life: float, draw := 0.08, roll := 0.0, delay := 0.0, kind := 0) -> void:
	var lie := Basis.looking_at(-way, Vector3.UP) * Basis(Vector3.BACK, roll)
	PropFx.play(root, brush(kind), 1, life + delay, from.length() + far + 1.0, func(_i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var u := clampf(t / draw, 0.0, 1.0)
		var go := 1.0 - (1.0 - u) * (1.0 - u)
		var dry := 1.0 - smoothstep(life * 0.45, life, t)
		# It dries toward its end.
		var foot := from + way * far * 0.35 * (1.0 - dry)
		return Transform3D(lie * Basis.from_scale(Vector3(maxf(wide * dry, 0.001), 1.0, maxf(far * (go - 0.35 * (1.0 - dry)), 0.001))), foot), {"glow": 1.0, "rough": 0.35}).cast_shadow = Ring.NO_SHADOW


## A circle drawn on the deck with one sweep of the brush, `r` at its edge.
static func circle(root: Node3D, r: float, life: float, draw := 0.22, delay := 0.0, start := 0.6) -> void:
	for n in SHARE:
		PropFx.play(root, arc(n, r > 2.0), 1, life + delay, r + 0.5, func(_i: int, t: float) -> Transform3D:
			t -= delay
			var late := draw * n / SHARE
			if t < late or t >= life:
				return PropFx.GONE
			# It dries from its end back to its start.
			var gone := smoothstep(life - 0.05 - 0.25 * (1.0 - float(n) / SHARE), life, t)
			if gone >= 1.0:
				return PropFx.GONE
			return Transform3D(Basis(Vector3.UP, start - TAU * n / SHARE) * Ring.FLAT * Basis.from_scale(Vector3(r, r, 1.0)), Vector3(0, 0.06 - 0.08 * gone, 0)), {"glow": 1.0}).cast_shadow = Ring.NO_SHADOW


## `count` blossoms blown from `at` along `way` (or all around without one),
## that turn over as they come down.
static func petals(root: Node3D, count: int, at: Vector3, out: float, size: float, life := 0.9, way := Vector3.ZERO, spread := 0.5, delay := 0.0) -> void:
	PropFx.play(root, blossom(), count, life + delay, at.length() + out * life + 2.0, func(i: int, t: float) -> Transform3D:
		t -= delay * RiseFx.odd(i * 17)
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count
		var side := Vector3(cos(a), 0, sin(a))
		var v := (side if way == Vector3.ZERO else way + side * spread) * out * (0.45 + 0.75 * RiseFx.odd(i * 5 + 1))
		var slow := (1.0 - exp(-2.4 * t)) / 2.4
		var p := at + side * spread * 0.4 + v * slow
		p.y = maxf(at.y + 1.3 * RiseFx.odd(i * 7) * slow * 2.0 - 1.1 * t * t + 0.08 * sin(t * 7.0 + i), 0.05)
		var spin := Basis(Vector3(RiseFx.odd(i) - 0.5, 0.5, RiseFx.odd(i * 9) - 0.5).normalized(), a * 2.0 + t * (3.0 + 4.0 * RiseFx.odd(i * 11)))
		var k := smoothstep(0.0, 0.08, t) * smoothstep(life, life - 0.2, t) * size * (0.7 + 0.6 * RiseFx.odd(i * 13))
		return Transform3D(spin * Ring.TOWARD * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), p), {"glow": 1.0}).cast_shadow = Ring.NO_SHADOW


## The moon coming up behind whoever stands at `root`: from the deck to `high`
## in `rise` seconds.
static func moonrise(root: Node3D, r: float, high: float, rise: float, life: float, back := 0.7) -> void:
	PropFx.play(root, moon(0), 1, life, high + r * 2.0 + back, func(_i: int, t: float) -> Transform3D:
		if t >= life:
			return PropFx.GONE
		var u := clampf(t / rise, 0.0, 1.0)
		var k := r * (0.55 + 0.45 * u) * smoothstep(life, life - 0.08, t)
		return Transform3D(Ring.TOWARD * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), Vector3(0, lerpf(-0.3, high, 1.0 - (1.0 - u) * (1.0 - u)), -back)), {"glow": 1.0}).cast_shadow = Ring.NO_SHADOW


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"pressure_slit":
			petals(root, 4, Vector3(0, 1.0, 0) * sc, 1.6, 0.2 * sc, 0.8)
		"sealed_off":
			circle(root, 0.95 * sc, 0.65, 0.16)
			petals(root, 5, Vector3(0, 1.1, 0) * sc, 1.4, 0.2 * sc, 0.9)
		"vacuum_lane":
			circle(root, 0.9 * sc, 0.5, 0.12)
			petals(root, 6, Vector3(0, 0.6, 0) * sc, 1.8, 0.2 * sc, 0.8)
		_:
			petals(root, 6, Vector3(0, 0.9, 0) * sc, 2.0, 0.2 * sc, 0.9)


## Both fans snap open on his back in place of the dumped air, and the slam
## throws blossoms.
func cycle(root: Node3D, way: Vector3, sc: float, slam: bool) -> void:
	var back := _along(root, way)
	for s: float in [-1.0, 1.0]:
		fan(back, Vector3(0.35 * s, 1.15, -0.35) * sc, Basis(Vector3.UP, 0.35 * s) * Basis(Vector3.BACK, -0.75 * s), 0.95 * sc, 0.5, 1.7)
	if slam:
		stroke(back, Vector3(-1.1, 0.10, 0.7) * sc, Vector3(1, 0, 0.05).normalized(), 2.3 * sc, 0.5 * sc, 0.55, 0.08, 0.0, 0.18)
		petals(back, 8, Vector3(0, 0.3, 0.7) * sc, 3.4, 0.22 * sc, 0.9, Vector3(0, 0, 0.6), 1.0, 0.2)


## Pressure Cut: one stroke of the brush as long as the cut, with a second,
## finer one across it. The light under them keeps the real width.
func cut(root: Node3D, way: Vector3, far: float, wide := 1.0) -> void:
	var lane := _along(root, way)
	var blade := Blade.new()
	blade.far = far
	blade.wide = wide
	lane.add_child(blade)
	for m in blade._mats:
		m.set_shader_parameter("mid", Color("F6E7C4"))
	stroke(lane, Vector3(0, 0.80, 0.25), Vector3(0, 0, 1), far - 0.25, wide * 0.62, 0.5, 0.09, -0.35)
	stroke(lane, Vector3(-0.35, 0.98, 0.35), Vector3(0.7, -0.1, far - 0.9).normalized(), far - 0.8, wide * 0.24, 0.42, 0.08, 0.5, 0.05, 1)
	petals(lane, 9, Vector3(0, 0.8, far * 0.45), 4.5, 0.21, 0.85, Vector3(0, 0, 1), 0.5, 0.12)


## Overpressure's fuse: a moon rises behind its target and a circle closes.
func pressurize(root: Node3D, sc: float, secs: float) -> void:
	moonrise(root, 0.95 * sc, 1.25 * sc, secs, secs + 0.1)
	circle(root, 1.25 * sc, secs + 0.2, secs * 0.8)


## The breach: the moon breaks into light, one great brushed circle runs round
## the real edge and every blossom is blown out to it.
func breach(root: Node3D, r: float, rec: Dictionary) -> void:
	AbilityFx.flash(root, Vector3(0, 1.0, 0), Color("FFF6E0"), 1.0, 0.14)
	AbilityFx.ground_flash(root, rec, r, rec.accent).set_shader_parameter("edge_width", 0.018)
	circle(root, r, 0.85, 0.20)
	StrandFx.up(root, StrandFx.hoop(), MOON, [
		[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.5, 0)), 0.0, 0.16],
		[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.62), Vector3(0, 0.9, 0)), 0.03, 0.12],
	], 0.45, {"swell": Vector2(0.15, 1.0)})
	for i in 7:
		var a := TAU * (i + 0.35 * RiseFx.odd(i * 3)) / 7.0
		var way := Vector3(sin(a), 0, cos(a))
		stroke(root, way * r * 0.24 + Vector3(0, 0.12, 0), way, r * (0.46 + 0.14 * RiseFx.odd(i * 5)), 0.34, 0.5, 0.10, 0.0, 0.02 * (i % 3), i % 2)
	petals(root, 26, Vector3(0, 0.7, 0), r * 2.3, 0.26, 1.05)
	_air(root, PuffFx.ring(9, 0.9, 0.9, r * 1.8, 0.4), 0.5, 0.18, {"dense": 0.1})


## Vent Drag: a long stroke the way the target is pulled, with the blossoms
## drawn after it.
func vacuum(root: Node3D, way: Vector3, pull: float, sc: float) -> void:
	var lane := _along(root, way)
	var far := pull + 1.7
	stroke(lane, Vector3(0, 0.12, -1.7), Vector3(0, 0, 1), far, 0.85 * sc, 0.6, 0.16)
	for s: float in [-1.0, 1.0]:
		stroke(lane, Vector3(0.55 * s * sc, 0.95 * sc, -1.5), Vector3(-0.12 * s, 0, 1).normalized(), far, 0.26 * sc, 0.45, 0.14, 0.9 * s, 0.03, 1)
	petals(lane, 14, Vector3(0, 0.8 * sc, -1.4), 6.5, 0.22 * sc, 0.75, Vector3(0, 0, 1), 0.35, 0.08)
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(lie * Basis.from_scale(Vector3.ONE * (1.0 - 0.18 * i) * sc), Vector3(0, 0.85 * sc, -0.6 + pull * 0.45 * i)), 0.05 * i, 0.16])
	StrandFx.up(lane, StrandFx.hoop(), MOON, hoops, 0.32, {"swell": Vector2(1.25, 0.35)})
	var end := Node3D.new()
	end.position = Vector3(0, 0, pull)
	lane.add_child(end)
	circle(end, 0.95 * sc, 0.6, 0.14, 0.16)


func rush(u) -> void:
	WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.4 if n % 2 == 0 else -0.4)
		stroke(root, side + Vector3(0, 0.8, 0) - way * 0.4, way, 1.2, 0.3, 0.35, 0.06, 0.6 if n % 2 == 0 else -0.6, 0.0, n % 2)
		petals(root, 2, side + Vector3(0, 0.8, 0), 2.0, 0.2, 0.6, way, 0.6))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(1, 0, 0)
	if AbilityFx._ok(src) and Game.flat_dist(src.global_position, u.global_position) > 0.1:
		way = ((u.global_position - src.global_position) * Vector3(1, 0, 1)).normalized()
	var seals = u.get_node_or_null("AirlockIsolation")
	if seals != null and seals.visible:
		seals.clamp_down()
	_slash(root, sc, 0.55 if rec.ground != "door_track" else -0.5)
	petals(root, 6 if rec.ground != "vacuum_lane" else 3, Vector3.ZERO, 2.6, 0.2 * sc, 0.75, way, 0.8)


## Two strokes of ink across the target, toward the camera.
func _slash(root: Node3D, sc: float, roll: float) -> void:
	var face := Node3D.new()
	face.basis = Ring.TOWARD * Basis(Vector3.BACK, roll)
	face.position = face.basis.z * 0.45 * sc
	root.add_child(face)
	for i in 2:
		# Along the face's X, its flat side toward the camera.
		var lie := Basis(Vector3.BACK, 0.9 * i) * Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, PI / 2.0)
		PropFx.play(face, brush(i), 1, 0.38, 2.0 * sc, func(_n: int, t: float) -> Transform3D:
			t -= 0.05 * i
			if t <= 0.0:
				return PropFx.GONE
			var go := clampf(t / 0.06, 0.0, 1.0)
			var dry := 1.0 - smoothstep(0.14, 0.32, t)
			return Transform3D(lie * Basis.from_scale(Vector3(maxf(0.42 * sc * dry, 0.001), 1.0, maxf(1.5 * sc * go, 0.001))), -lie.z * 0.75 * sc), {"glow": 1.0, "rough": 0.35}).cast_shadow = Ring.NO_SHADOW


## A basic attack: the fan's edge leaves one stroke.
func shot_landed(root: Node3D, _rec: Dictionary, _u) -> bool:
	_slash(root, 0.7, 0.35)
	petals(root, 3, Vector3.ZERO, 1.8, 0.18, 0.6, Vector3(0, 0, 1), 0.7)
	return true


func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := maxf(gap, 0.9)
	StrokeFx.sweep(pivot, MOON, 1.9, 0.22, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.35), 0.0]], 0.26, {"cover": 0.5})
	fan(pivot, Vector3(0, 0, reach * 0.35), Basis(Vector3.RIGHT, PI / 2.0), reach * 0.6, 0.26, 1.8)
	petals(pivot, 2, Vector3(0, 0, reach * 0.8), 1.6, 0.17, 0.55, Vector3(0, 0, 1), 0.6)
	return true


func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	if target.team == u.team:
		return true
	circle(root, 0.95, 0.6, 0.14)
	petals(root, 6, Vector3(0, 0.9, 0), 1.6, 0.2, 0.8)
	return true


# ------------------------------------------------------------- Outer Door

## One stretch of the garden wall, its middle at the origin and +Z outward, a
## unit tall (its tiles keep their own height, see _tiles()).
static func plaster(r: float) -> ArrayMesh:
	return PropFx.made("moon_plaster_%.2f" % r, func(st: SurfaceTool) -> void:
		var white := PropFx.paint("E9E1D0", 0.10)
		var shade := PropFx.paint("C9BFAE", 0.05)
		var half := PI / STONES
		var t := AirlockFx.DoorWall.THICK * 0.86
		PropFx.lathe(st, [[r + t, 0.0, white], [r + t, 1.0, white], [r - t, 1.0, white], [r - t, 0.0, white]], 5, PI / 2.0 - half, PI / 2.0 + half, Vector3(0, 0, -r))
		# A window of crossed laths in the middle.
		for s: float in [-1.0, 1.0]:
			var z := s * (t + 0.012)
			PropFx.box(st, Vector3(0, 0.56, z), Vector3(0.52, 0.42, 0.03), PropFx.paint("FFE7B4", 0.55))
			for x: float in [-0.26, -0.09, 0.09, 0.26]:
				PropFx.box(st, Vector3(x, 0.56, z + 0.012 * s), Vector3(0.045, 0.46, 0.04), PropFx.paint("2A2430"))
			for y: float in [0.35, 0.56, 0.77]:
				PropFx.box(st, Vector3(0, y, z + 0.012 * s), Vector3(0.58, 0.045, 0.04), PropFx.paint("2A2430"))
		PropFx.box(st, Vector3(0, 0.5, 0), Vector3(0.02, 0.98, t * 2.06), shade))


## The dark tiles along the top of that stretch, from its top up.
static func tiles(r: float) -> ArrayMesh:
	return PropFx.made("moon_tiles_%.2f" % r, func(st: SurfaceTool) -> void:
		var dark := PropFx.paint("332E40", 0.05)
		var pale := PropFx.paint("5B546C", 0.08)
		var half := PI / STONES
		var t := AirlockFx.DoorWall.THICK
		const ROLLS := 7
		for i in ROLLS:
			var a := PI / 2.0 - half + half * 2.0 * i / ROLLS
			var b := a + half * 2.0 / ROLLS
			for s: float in [-1.0, 1.0]:
				PropFx.lathe(st, [[r + s * t * 1.4, 0.0, pale], [r + s * t * 1.4, 0.05, dark], [r + s * t * 0.3, 0.20, dark]], 1, a, b, Vector3(0, 0, -r))
				var m := (a + b) * 0.5
				var on := Vector3(cos(m), 0, sin(m))
				PropFx.face(st, [on * (r + s * t * 1.45) + Vector3(0, 0.07, -r) + on.cross(Vector3.UP) * 0.035, on * (r + s * t * 0.3) + Vector3(0, 0.225, -r) + on.cross(Vector3.UP) * 0.035,
					on * (r + s * t * 0.3) + Vector3(0, 0.225, -r) - on.cross(Vector3.UP) * 0.035, on * (r + s * t * 1.45) + Vector3(0, 0.07, -r) - on.cross(Vector3.UP) * 0.035], pale)
		PropFx.lathe(st, [[r + t * 0.42, 0.19, dark], [r + t * 0.42, 0.26, pale], [r - t * 0.42, 0.26, pale], [r - t * 0.42, 0.19, dark]], 5, PI / 2.0 - half, PI / 2.0 + half, Vector3(0, 0, -r)))


## A round paper lantern on the wall's ridge, 1 unit wide.
static func lantern(hex: String, lit: float) -> ArrayMesh:
	return PropFx.made("moon_lantern_" + hex, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(hex, lit)
		var wood := PropFx.paint("2A2430")
		PropFx.lathe(st, [[0.22, 0.0, wood], [0.22, 0.10, wood], [0.36, 0.18, c], [0.48, 0.42, c], [0.48, 0.62, c], [0.36, 0.86, c], [0.22, 0.92, wood], [0.22, 1.0, wood], [0.0, 1.0, wood]], 12))


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is AirlockFx.DoorWall:
		return super(thing, root, rec)
	var r: float = thing.radius
	var stone := PropFx.paint("8E8798", 0.05)
	var pale := PropFx.paint("B9B2BE", 0.08)
	Ring.foot(thing, "moon_foot", [[1.0, 0.0, stone], [1.0, 0.24, pale], [-1.0, 0.24, pale], [-1.0, 0.0, stone]], 0.07, 0.19)
	var tall := func(i: float) -> float: return lerpf(1.28, 0.30, Ring.near(i, STONES))
	Ring.stand(thing, plaster(r), STONES, 0.010, func(i: int) -> Transform3D:
		var at := Ring.spot(i, STONES, r)
		return Transform3D(at.basis * Basis.from_scale(Vector3(1, tall.call(i), 1)), at.origin))
	Ring.stand(thing, tiles(r), STONES, 0.010, func(i: int) -> Transform3D:
		var at := Ring.spot(i, STONES, r)
		return Transform3D(at.basis, at.origin + Vector3.UP * tall.call(i)))
	Ring.lamps(thing, lantern("FFE3A8", 0.95), lantern("FF9A1F", 1.2), STONES / 2, 0.02, func(i: int) -> Transform3D:
		var n := i * 2 + 0.5
		var at := Ring.spot(n, STONES, r)
		return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * 0.26), at.origin + Vector3.UP * (lerpf(tall.call(floorf(n)), tall.call(ceilf(n)), 0.5) + 0.22)))
	# The moon stands behind the far side, and its light lies on the floor.
	Ring.stand(thing, moon(0), 1, 0.0, func(_i: int) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3.ONE * 1.15), Vector3(0, 1.55, -r - 0.55)), {"glow": 0.8}).cast_shadow = Ring.NO_SHADOW
	var pool := Pool.new()
	pool.door = thing
	root.add_child(pool)
	return true


## The moon's light on the floor inside the wall. It wanes as the time runs
## out, so it shows how long the door still stands.
class Pool extends MeshInstance3D:
	const N := 40
	var door: AirlockFx.DoorWall
	var _im := ImmediateMesh.new()

	func _ready() -> void:
		mesh = _im
		cast_shadow = Ring.NO_SHADOW
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		material_override = m
		position.y = 0.035
		_process(0.0)

	func _process(_delta: float) -> void:
		var r := door.radius * 0.80
		var light := Color(1.0, 0.93, 0.76, 0.20 * clampf(door._t / 0.3, 0.0, 1.0) * (1.0 - clampf(door._opening / 0.25, 0.0, 1.0)))
		# Full when it shuts, a thin line at the end.
		var term := lerpf(-0.97, 1.0, clampf(door.left() / maxf(door.life, 0.05), 0.0, 1.0))
		_im.clear_surfaces()
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_im.surface_set_color(light)
		for i in N:
			var a := PI * i / N
			var b := PI * (i + 1) / N
			var p := [Vector3(-sin(a), 0, -cos(a)) * r, Vector3(term * sin(a), 0, -cos(a)) * r, Vector3(term * sin(b), 0, -cos(b)) * r, Vector3(-sin(b), 0, -cos(b)) * r]
			for k: int in [0, 1, 2, 0, 2, 3]:
				_im.surface_add_vertex(p[k])
		_im.surface_end()


func door_shut(root: Node3D, r: float) -> void:
	_air(root, PuffFx.ring(26, r * 1.03, 0.85, 1.5, 0.7, 0.05), 0.75, 0.4)
	petals(root, 16, Vector3(0, 1.2, -r * 0.5), 3.0, 0.24, 1.15)


func door_opened(root: Node3D, r: float) -> void:
	_air(root, PuffFx.ring(22, r * 0.9, 1.0, 4.6, 0.5, 0.03), 0.7, 0.35)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		petals(root, 4, Vector3(cos(a) * r * 0.9, 0.6, sin(a) * r * 0.9), 5.5, 0.24, 1.1, Vector3(cos(a), 0, sin(a)), 0.7)


# ------------------------------------------------------------ recall, death

## The moon has shut the gate behind it and both are gone: the last of its
## light draws in to a line, and three blossoms come down where it stood.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	StrandFx.up(root, StrandFx.hoop(), MOON, [
		[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 1.0 * sc, 0)), 0.0, 0.14],
	], 0.55, {"swell": Vector2(1.0, 0.04), "taper": 0.0})
	circle(root, 1.05 * sc, 0.9, 0.24)
	petals(root, 9, Vector3(0, 1.1, 0) * sc, 1.5, 0.22 * sc, 1.4)
	return true


## It has bowed to the floor (1.46 s after it fell). Three blossoms land on
## it, and as it goes the brush closes a circle round the place.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	PropFx.play(root, blossom(), 3, 2.6, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var land := 1.36 + 0.09 * i
		var u := (t - 0.45 - 0.08 * i) / (land - 0.45 - 0.08 * i)
		if u <= 0.0 or t >= 2.6:
			return PropFx.GONE
		u = minf(u, 1.0)
		var to: Vector3 = [Vector3(0.55, 0.06, 0.62), Vector3(-0.62, 0.06, 0.40), Vector3(0.10, 0.06, 0.95)][i] * sc
		var sway := Vector3(sin(u * 9.0 + i * 2.0), 0, cos(u * 7.0 + i)) * 0.28 * (1.0 - u)
		var lie := Ring.FLAT.slerp(Basis(Vector3(0.6, 0.4, 0.7).normalized(), 5.0 * (1.0 - u)) * Ring.FLAT, 1.0 - u).orthonormalized()
		var k := 0.30 * sc * smoothstep(0.0, 0.1, u) * smoothstep(2.6, 2.4, t)
		return Transform3D(lie * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), to + sway + Vector3.UP * 2.3 * sc * (1.0 - u)), {"glow": 1.0}).cast_shadow = Ring.NO_SHADOW
	circle(root, 1.15 * sc, 1.0, 0.35, 1.5)
	_last_petals(root, sc)
	return true


func _last_petals(root: Node3D, sc: float) -> void:
	PropFx.play(root, blossom(), 12, 2.7, 4.0, func(i: int, t: float) -> Transform3D:
		t -= 1.58
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / 12.0
		var out := 1.5 * sc * (1.0 - exp(-2.2 * t)) * (0.5 + 0.6 * RiseFx.odd(i * 5))
		var k := 0.2 * sc * smoothstep(0.0, 0.1, t) * smoothstep(1.1, 0.8, t)
		return Transform3D(Basis(Vector3.UP, a + 3.0 * t) * Ring.TOWARD * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), Vector3(cos(a) * out, 0.35 + 0.9 * t * RiseFx.odd(i * 7) + 0.1 * sin(t * 6.0 + i), sin(a) * out)), {"glow": 1.0}).cast_shadow = Ring.NO_SHADOW


func warm_extra(target: Node3D, rec: Dictionary) -> void:
	super(target, rec)
	moonrise(target, 0.9, 1.2, 0.25, 0.4)
	_slash(target, 1.0, 0.5)
	fan(target, Vector3.UP, Basis.IDENTITY, 0.9, 0.4)
