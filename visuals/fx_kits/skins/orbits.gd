extends RefCounted
## What the Orbits skins' effects share (Chain Reaction, Still Point, Galaxy
## Eater, Black Heart, One Giant Leap): turning galaxies, small planets that
## slow down and stop, bright scrap, iron bars and stars. The meshes are PropFx
## ones in paint of their own, about one unit across round their middle.

const DISC := preload("res://visuals/skins/quasar_galaxy_eater_disc.gdshader")
const BEND := preload("res://visuals/skins/magnetar_black_heart_bend.gdshader")
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## Leaning back to face the camera.
const FACING := Basis(Vector3(1, 0, 0), Vector3(0, 0.71, -0.70), Vector3(0, 0.70, 0.71))
## Galaxy colors from the middle out: Galaxy Eater's own, and One Giant Leap's.
const FEAST := [Vector3(1.0, 0.74, 0.30), Vector3(0.95, 0.30, 0.62), Vector3(0.16, 0.62, 0.74)]
const LEAP := [Vector3(1.0, 0.86, 0.56), Vector3(0.62, 0.48, 1.0), Vector3(0.30, 0.38, 1.0)]
const EMBER := [Vector3(1.0, 0.80, 0.42), Vector3(1.0, 0.62, 0.20), Vector3(0.75, 0.45, 0.16)]
## Paint of the small planets: the band at the pole, the body, the belt.
const WORLDS := [["B8743A", "E8A868", "F6D2A0"], ["F4F8FF", "3F7FD0", "E2C894"], ["C89A60", "F1DFB8", "D8B480"], ["DCEEFF", "8FC7E8", "B8DCF4"], ["6A4AB8", "9C7BE0", "D0BCFF"]]
const SCRAP := ["F6F1E4", "FFC24A", "7FDCF0", "E8A04A", "C9D2DE"]

static var _quad: QuadMesh


# --------------------------------------------------------------- galaxies

## A disc of stars that turns on its own plane and winds up as it shuts.
class Disc extends MeshInstance3D:
	var mat: ShaderMaterial
	var life := 1.0
	var opens := 0.2
	var shuts := 0.25
	var rate := 3.0
	var power := 1.6
	var age := 0.0

	func close(secs: float) -> void:
		if life - age > secs:
			life = age + secs
			shuts = secs

	func _process(delta: float) -> void:
		age += delta
		if age >= life:
			queue_free()
			return
		var shut := clampf((life - age) / maxf(shuts, 0.01), 0.0, 1.0)
		var k := (1.0 - pow(1.0 - clampf(age / maxf(opens, 0.01), 0.0, 1.0), 3.0)) * shut
		mat.set_shader_parameter("open", maxf(k, 0.02))
		mat.set_shader_parameter("power", power * minf(k * 3.0, 1.0))
		rotate_object_local(Vector3.BACK, delta * rate * (1.0 + 3.0 * (1.0 - shut)))


## A galaxy `r` in radius at `at`, lying in the plane of `turned`'s X and Y.
static func disc(root: Node3D, at: Vector3, r: float, life: float, turned: Basis, colors := FEAST, look := {}) -> Disc:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	var g := Disc.new()
	g.mesh = _quad
	g.mat = ShaderMaterial.new()
	g.mat.shader = DISC
	for i in 3:
		g.mat.set_shader_parameter(["inner", "between", "outer"][i], colors[i])
	g.mat.set_shader_parameter("open", 0.02)
	g.mat.set_shader_parameter("power", 0.0)
	g.material_override = g.mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.life = life
	for k: String in look:
		g.set(k, look[k])
	g.transform = Transform3D(turned * Basis.from_scale(Vector3.ONE * r), at)
	root.add_child(g)
	return g


# ------------------------------------------------------------------- lines

static func hoop_at(r: float, y: float, tip := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(tip) * Basis.from_scale(Vector3.ONE * r), Vector3(0, y, 0))


## Flat rings, each [how wide, how high, delay, tip (euler)], from the first to
## the second share of their size in `swell`.
static func hoops(root: Node3D, colors: Array, rows: Array, life: float, swell := Vector2.ONE, width := 0.14, look := {}) -> StrandFx.Strands:
	var out := []
	for h: Array in rows:
		out.append([hoop_at(h[0], h[1], h[3] if h.size() > 3 else Vector3.ZERO), h[2], width])
	return StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0}.merged(look, true))


## Short rays from `at` in all directions of the upper half.
static func rays(root: Node3D, colors: Array, at: Vector3, count: int, long: float, wide: float, life := 0.35, delay := 0.0) -> void:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3 + count)) / count
		out.append([at, Vector3(sin(a), 0.15 + 0.7 * RiseFx.odd(i * 5), cos(a)) * long * (0.65 + 0.4 * RiseFx.odd(i * 7)), wide, delay + 0.02 * RiseFx.odd(i)])
	RayFx.light(root, colors, out, life, {"foot": 0.02, "tip": 0.8, "taper": 0.7})


## Star-shaped sparks thrown from `at`.
static func stars(root: Node3D, at: Vector3, col: Color, count: int, out: float, size := 0.16, life := 0.6) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": Color(col.r * 1.6, col.g * 1.6, col.b * 1.6), "pos": at, "once": true, "amount": count, "life": life, "speed": out, "spread": 180.0, "gravity": Vector3.ZERO, "damping": out * 1.2, "size": size})


## Bright stars that spiral in to `at` and are gone: `r` is where they start.
static func swallowed(root: Node3D, at: Vector3, r: float, count: int, size: float, life: float, spread := 0.5, turns := 0.7) -> void:
	for k in 3:
		var mine := range(k, count, 3)
		PropFx.play(root, star(k), mine.size(), life, r + at.y + 1.0, func(i: int, t: float) -> Transform3D:
			var n: int = mine[i]
			var u := clampf((t - life * 0.35 * RiseFx.odd(n * 5)) / (life * 0.62), 0.0, 1.0)
			if u >= 1.0 or u <= 0.0:
				return PropFx.GONE
			var fall := 1.0 - u * u
			var a := TAU * n / count + TAU * turns * u * u
			var here := Vector3(cos(a) * r * fall, (RiseFx.odd(n * 7) - 0.5) * 2.0 * spread * fall, sin(a) * r * fall)
			# Drawn out along its way as it nears the mouth.
			var big := size * minf(u * 6.0, 1.0) * (0.35 + 0.65 * fall)
			return Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(big * (1.0 + 2.2 * u * u), big, big)), at + here), {"glow": 1.8})


## The light bent round a crushed star: a card that always faces the camera.
static func bend(root: Node3D, at: Vector3, r: float, life: float) -> Node3D:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = _quad
	var mat := ShaderMaterial.new()
	mat.shader = BEND
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	# The shader draws within 0.39 of the card.
	mi.scale = Vector3.ONE * r * 0.39
	mi.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	root.add_child(mi)
	mat.set_shader_parameter("power", 0.0)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("power", minf(v * 3.0, 1.0) * minf((1.0 - v) * 5.0, 1.0))
		mat.set_shader_parameter("reach", 0.35 + 0.65 * minf(v * 5.0, 1.0)), 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)
	return mi


# ----------------------------------------------------------------- planets

## Planets on thin rings that glide more and more slowly and then stand still.
## Each of `rows` is [which world, ring (m), start (radians), size (m), height
## (m), tip of its ring (euler)]. They stop after `halt` of their life, `turns`
## round the ring from where they began.
static func worlds(root: Node3D, rows: Array, life: float, colors: Array, halt := 0.55, turns := 0.6, rings := 0.07) -> void:
	var lines := []
	var tall := 0.0
	for p: Array in rows:
		tall = maxf(tall, p[1] + p[4] + p[3])
		lines.append([hoop_at(p[1], p[4], p[5]), 0.0, rings])
	if rings > 0.0:
		StrandFx.up(root, StrandFx.hoop(), colors, lines, life, {"taper": 0.0, "swell": Vector2(0.9, 1.0), "strength": 0.9})
	for k in WORLDS.size():
		var mine := rows.filter(func(p: Array) -> bool: return int(p[0]) == k)
		if mine.is_empty():
			continue
		PropFx.play(root, world(k), mine.size(), life, tall + 1.0, func(i: int, t: float) -> Transform3D:
			var p: Array = mine[i]
			var left := 1.0 - clampf(t / maxf(life * halt, 0.01), 0.0, 1.0)
			var a: float = p[2] + TAU * turns * (1.0 - left * left * left)
			var way := Basis.from_euler(p[5]) * Vector3(cos(a), 0, sin(a))
			return Transform3D(Basis(Vector3.BACK, 0.4) * Basis(Vector3.UP, a * 2.0) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life, 0.18, 0.22) * p[3], 0.0001)), way * p[1] + Vector3(0, p[4], 0)), {"glow": 1.0, "rough": 0.7})


## A small planet; the second has a cap of ice, the third a flat ring.
static func world(k: int) -> ArrayMesh:
	return PropFx.made("orbits_world_%d" % k, func(st: SurfaceTool) -> void:
		var c: Array = WORLDS[k]
		var rows := []
		for i in 9:
			var e := PI * (i / 8.0 - 0.5)
			var hex: String = c[0] if i < 1 or i > 6 else (c[2] if i in [3, 5] else c[1])
			rows.append([maxf(cos(e), 0.001) * 0.5, sin(e) * 0.5, PropFx.paint(hex, 0.16)])
		PropFx.lathe(st, rows, 14)
		if k == 2:
			PropFx.lathe(st, [[0.62, 0.0, PropFx.paint("FFE9C0", 0.4)], [0.86, 0.012, PropFx.paint("FFE9C0", 0.4)], [0.86, -0.012, PropFx.paint("D8B480", 0.3)], [0.62, 0.0, PropFx.paint("D8B480", 0.3)]], 22))


## A bead of polished amber.
static func bead() -> ArrayMesh:
	return PropFx.made("orbits_bead", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.001, -0.5, PropFx.paint("B87A2A", 0.2)], [0.36, -0.36, PropFx.paint("E8A03A", 0.3)], [0.5, 0.0, PropFx.paint("FFC860", 0.4)], [0.36, 0.36, PropFx.paint("FFE2A0", 0.5)], [0.001, 0.5, PropFx.paint("FFE2A0", 0.5)]], 12))


## A four-pointed star, flat, in one of three warm and cool whites.
static func star(k := 0) -> ArrayMesh:
	return PropFx.made("orbits_star_%d" % k, func(st: SurfaceTool) -> void:
		var hex: String = ["FFE2A0", "FFB4DC", "FFFFFF"][k]
		for turn in 2:
			var out := PackedVector2Array()
			for i in 8:
				var a := TAU * i / 8.0
				var r := 0.5 if i % 2 == 0 else 0.13
				out.append(Vector2(cos(a), sin(a)) * r)
			if turn == 0:
				PropFx.sheet(st, out, 0.12, PropFx.paint(hex, 1.6))
			else:
				# The same standing across it, so it shows from every side.
				for i in 8:
					var a := out[i]
					var b := out[(i + 1) % 8]
					for s in [1.0, -1.0]:
						PropFx.face(st, [Vector3(0, 0.07 * s, 0), Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)] if s < 0.0 else [Vector3(0, 0.07, 0), Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y)], PropFx.paint(hex, 1.6)))


# ------------------------------------------------------------------- scrap

## The one loose bolt, head up, 1 m long.
static func bolt() -> ArrayMesh:
	return PropFx.made("orbits_bolt", func(st: SurfaceTool) -> void:
		var steel := PropFx.paint("F2DFB0", 0.25)
		var dark := PropFx.paint("A88A54", 0.1)
		PropFx.lathe(st, [[0.001, 0.5, steel], [0.27, 0.5, steel], [0.36, 0.42, steel], [0.36, 0.2, dark], [0.001, 0.2, dark]], 6)
		var rows := []
		for i in 9:
			rows.append([0.17 if i % 2 == 0 else 0.13, 0.2 - 0.085 * i, PropFx.paint("FFD98A", 0.5) if i % 2 == 0 else dark])
		rows.append([0.001, -0.5, dark])
		PropFx.lathe(st, rows, 10))


## A bright bent scrap of hull in one of five colors.
static func scrap(k: int) -> ArrayMesh:
	return PropFx.made("orbits_scrap_%d" % k, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(SCRAP[k], 0.35)
		var e := PropFx.paint("FFE9B0", 1.0)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.2), Vector2(-0.05, -0.38), Vector2(0.12, 0.28), Vector2(-0.34, 0.34)]), 0.1, c, Vector3.ZERO, e)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.05, -0.34), Vector2(0.46, -0.12), Vector2(0.4, 0.2), Vector2(0.1, 0.26)]), 0.08, c, Vector3(0, 0, 0.09), e))


## A block of the ring city: towers of different heights with lit windows,
## standing on a piece of its hull.
static func block(k: int) -> ArrayMesh:
	return PropFx.made("orbits_block_%d" % k, func(st: SurfaceTool) -> void:
		var hull := PropFx.paint("2C4668", 0.12)
		var gold := PropFx.paint("B9925A", 0.2)
		var lit := PropFx.paint("FFD98A", 1.6)
		PropFx.box(st, Vector3(0, -0.34, 0), Vector3(1.0, 0.16, 0.5), gold)
		for i in 4:
			var tall := 0.25 + 0.6 * RiseFx.odd(i * 5 + k * 11)
			var x := -0.36 + 0.24 * i
			PropFx.box(st, Vector3(x, -0.26 + tall * 0.5, 0), Vector3(0.19, tall, 0.3), hull, 0.8)
			PropFx.box(st, Vector3(x, -0.24 + tall * 0.6, 0), Vector3(0.06, tall * 0.55, 0.32), lit, 0.8))


## Scrap thrown from `at` in all five colors, in waves: each piece of a wave
## that lands sets off the next one (`waves`, `gap` seconds apart).
static func throw(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8, delay := 0.0, city := false) -> void:
	for k in 5:
		var n := maxi((count + k) / 5, 0)
		if n == 0:
			continue
		var mesh := block(k % 3) if city and k in [2, 4] else scrap(k)
		PropFx.play(root, mesh, n, life + delay, out * life + up + 1.0, func(i: int, t: float) -> Transform3D:
			if t < delay:
				return PropFx.GONE
			return PropFx.thrown(i * 5 + k, count, t - delay, at, out, up, size, life))


## Pieces that circle at `r`, swinging in from `from` times as far; `kind` is
## "scrap", "bolt" or "city".
static func ring(root: Node3D, kind: String, count: int, r: float, y: float, size: float, life: float, speed: float, look := {}) -> void:
	var from: float = look.get("from", 2.0)
	var to: float = look.get("to", 1.0)
	var rough: float = look.get("rough", 0.12)
	var tip := Basis.from_euler(look.get("tip", Vector3.ZERO))
	var kinds := 1 if kind == "bolt" else (3 if kind == "city" else 5)
	for k in kinds:
		var mine := range(k, count, kinds)
		if mine.is_empty():
			continue
		var mesh := bolt() if kind == "bolt" else (block(k) if kind == "city" else scrap(k))
		PropFx.play(root, mesh, mine.size(), life, r * maxf(from, to) + y + 1.0, func(i: int, t: float) -> Transform3D:
			var n: int = mine[i]
			var u := clampf(t / life, 0.0, 1.0)
			var a := TAU * n / count + speed * t
			var far := r * lerpf(from, 1.0, smoothstep(0.0, 0.28, u)) * lerpf(1.0, to, smoothstep(0.7, 1.0, u)) * (1.0 + rough * (RiseFx.odd(n * 7) - 0.5) * 2.0)
			var turn := Basis(Vector3.UP, PI / 2.0 - a)
			if kind != "city":
				turn = Basis(Vector3(RiseFx.odd(n) - 0.5, 0.5, RiseFx.odd(n * 9) - 0.5).normalized(), n + t * (3.0 + 4.0 * RiseFx.odd(n * 3)))
			var here := tip * Vector3(cos(a) * far, 0, sin(a) * far) + Vector3(0, y + rough * 1.5 * size * (RiseFx.odd(n * 11) - 0.5), 0)
			return Transform3D((tip * turn if kind == "city" else turn) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life, 0.12, 0.2) * size * (1.0 if kind == "city" else 0.7 + 0.6 * RiseFx.odd(n * 13)), 0.0001)), here))


# -------------------------------------------------------------------- iron

## A forged bar one unit tall, square and pointed, standing on y = 0.
static func bar() -> ArrayMesh:
	return PropFx.made("orbits_bar", func(st: SurfaceTool) -> void:
		var iron := PropFx.paint("4A5062", 0.05)
		var edge := PropFx.paint("8E98B0", 0.1)
		PropFx.lathe(st, [[0.055, 0.0, iron], [0.04, 0.06, iron], [0.04, 0.3, edge], [0.055, 0.32, edge], [0.055, 0.36, edge], [0.04, 0.38, iron], [0.036, 0.82, iron], [0.05, 0.85, edge], [0.001, 1.0, edge]], 6))


## Bars in a ring that shoot up and then lean by `lean` radians, inward when
## it is negative. `bent` is when the pull takes them (share of life).
static func cage(root: Node3D, count: int, r: float, tall: float, life: float, lean := 0.0, bent := 0.35, delay := 0.0, wide := 1.0, mesh: ArrayMesh = null) -> void:
	PropFx.play(root, mesh if mesh != null else bar(), count, life + delay, r + tall + 1.0, func(i: int, t: float) -> Transform3D:
		var at := t - delay - 0.012 * i
		var s := PropFx.pop(at, life - 0.012 * i, 0.1, 0.18)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count
		# The ones nearest the camera stay short, so they never hide anyone.
		var low := 1.0 - 0.35 * maxf(sin(a), 0.0)
		var pull := smoothstep(life * bent, life * minf(bent + 0.3, 0.95), at) * lean
		return Transform3D(Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, pull) * Basis.from_scale(Vector3(tall * wide, tall * s * low, tall * wide)), Vector3(cos(a) * r, 0, sin(a) * r)), {"metal": 0.5, "rough": 0.4})


## Bars and rivets of the cage dragged in to `at` from `r` away.
static func dragged(root: Node3D, count: int, at: Vector3, r: float, size: float, life: float, out := false) -> void:
	PropFx.play(root, bar(), count, life, r + at.y + 1.5, func(i: int, t: float) -> Transform3D:
		var u := clampf((t - 0.25 * life * RiseFx.odd(i * 3)) / (life * 0.72), 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			return PropFx.GONE
		var go := 1.0 - pow(1.0 - u, 2.0) if out else 1.0 - u * u
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 7)) / count + 0.6 * u
		var way := Vector3(cos(a), 0.1 + 0.5 * RiseFx.odd(i * 5) * (1.0 if out else -0.4), sin(a))
		return Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1.5, 1.0, 1.5) * size * minf(u * 8.0, 1.0) * minf((1.0 - u) * 5.0, 1.0)), at + way * r * go), {"metal": 0.5, "rough": 0.4})


# --------------------------------------------------------------- footprints

## A running shoe's print, toe toward +Z, one unit long, flat on the deck.
static func sole() -> ArrayMesh:
	return PropFx.made("orbits_sole", func(st: SurfaceTool) -> void:
		var c := PropFx.paint("FFC46A", 1.2)
		for part in [[0.24, 0.2, 0.17], [0.0, -0.33, 0.12]]:
			for i in 12:
				var a := TAU * i / 12.0
				var b := TAU * (i + 1) / 12.0
				var mid := Vector3(0, 0, part[0] if part[0] > 0.0 else part[1])
				PropFx.face(st, [mid, mid + Vector3(cos(b) * part[2], 0, sin(b) * part[2] * 1.45), mid + Vector3(cos(a) * part[2], 0, sin(a) * part[2] * 1.45)], c)
		for i in 3:
			PropFx.box(st, Vector3(0, 0, -0.14 + 0.07 * i), Vector3(0.2, 0.01, 0.035), c))


## A sheet of folded space: a kite with a lit crease, one unit tall round its
## middle, facing +Z.
static func fold(k := 0) -> ArrayMesh:
	return PropFx.made("orbits_fold_%d" % k, func(st: SurfaceTool) -> void:
		var cols: Array = [["7C6CF0", "4A3AC8", "CFCBF4", "9C8CFF"], ["B9A8FF", "3A2F9A", "F0EAFF", "6A58E8"], ["FF9A2E", "1F7F96", "FFF0D0", "FFC46A"]][k]
		var tip := [Vector3(0, -0.5, 0), Vector3(0.34, 0.06, 0), Vector3(0, 0.5, 0), Vector3(-0.34, 0.06, 0)]
		var ridge := Vector3(0, 0.02, 0.16)
		for i in 4:
			PropFx.face(st, [tip[i], tip[(i + 1) % 4], ridge], PropFx.paint(cols[i], 0.45))
			PropFx.face(st, [tip[(i + 1) % 4], tip[i], Vector3(0, 0.02, -0.03)], PropFx.paint(cols[(i + 1) % 4], 0.3))
		PropFx.box(st, Vector3(0, 0, 0.09), Vector3(0.025, 0.86, 0.12), PropFx.paint("F4F0FF", 1.6), 0.4))


## Folds standing in a ring that open out like a paper flower and shut again.
static func flower(root: Node3D, k: int, count: int, r: float, size: float, life: float, lean := 0.5, delay := 0.0, y := 0.0) -> void:
	PropFx.play(root, fold(k), count, life + delay, r + size + y + 1.0, func(i: int, t: float) -> Transform3D:
		var at := t - delay - 0.015 * i
		var s := PropFx.pop(at, life - 0.015 * i, 0.14, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count
		var way := Vector3(sin(a), 0, cos(a))
		var low := size * (1.0 - 0.3 * maxf(way.z, 0.0))
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean * smoothstep(0.0, 0.3, at)) * Basis.from_scale(Vector3(low, low * s, low)), way * r * smoothstep(0.0, 0.16, at) + Vector3(0, y + 0.42 * low, 0)))


## One footprint of form `f` (0 to 2) on the deck at `at`, toe along `way`: a
## shoe's print, a folded star, or a small spiral galaxy.
static func print_at(root: Node3D, at: Vector3, way: Vector3, f: int, size: float, life: float, delay := 0.0) -> void:
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	if f == 2:
		var step := func() -> void:
			disc(root, at + Vector3(0, 0.07, 0), size * 0.62, life, turn * FLAT, LEAP, {"opens": 0.12, "shuts": life * 0.5, "rate": 3.5, "power": 2.6})
			stars(root, at + Vector3(0, 0.1, 0), Color("D9CCFF"), 3, 0.7, 0.05, 0.35)
		if delay > 0.0:
			MomentKit.later(root, delay, step)
		else:
			step.call()
		return
	PropFx.play(root, sole() if f == 0 else fold(1), 1, life + delay, 40.0, func(_i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - delay, life, 0.08, life * 0.4)
		if s <= 0.0:
			return PropFx.GONE
		return Transform3D(turn * (Basis(Vector3.RIGHT, -PI / 2.0) if f == 1 else Basis.IDENTITY) * Basis.from_scale(Vector3.ONE * size * s), at + Vector3(0, 0.07, 0)))


## Steps in a line from `from` along `way`, left and right in turn.
static func steps(root: Node3D, from: Vector3, way: Vector3, count: int, gap: float, f: int, size: float, life: float, wait: float) -> void:
	var side := way.cross(Vector3.UP).normalized() * 0.17
	for i in count:
		print_at(root, from + way * gap * i + side * (1.0 if i % 2 == 0 else -1.0), way, f, size, life, wait * i)
