extends RefCounted
## Solid pieces for the Stone And Snow skins' effects (Mountain Yak, Mammoth,
## Balancing Stones, Shattered Moon, Grave Guard): snowballs and flags, cave
## stones and a running herd, river stones, moon rock, headstones and candles.
## They are PropFx meshes in paint of their own, about one unit across, and
## stand on y = 0 unless it says they turn around their middle. Greens stay
## yellow and ocher stays orange, clear of the team colors.

const SNOW := [Color("B9D4E6"), Color("FAFDFF")]
const FLAGS := ["FFB84A", "F6F0E2", "4A92DC", "E88A3A", "9A78D8"]


# -------------------------------------------------------------- building

## A round body turned around Y with bumps: `at(e, a)` gives [radius, color] at
## height angle `e` (-90 to 90 degrees, in radians) and `a` around. `soft`
## blends the colors and rounds the light from point to point.
static func _ball(st: SurfaceTool, at: Callable, squash := 1.0, mid := Vector3.ZERO, sides := 14, rows := 8, soft := false) -> void:
	for k in rows:
		for i in sides:
			var v := []
			var cols := []
			for c in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
				var e: float = PI * (float(c[0]) / rows - 0.5)
				# Every point of a pole is the same one.
				var a: float = TAU * (c[1] % sides) / sides if c[0] > 0 and c[0] < rows else 0.0
				var got: Array = at.call(e, a)
				cols.append(got[1])
				v.append(mid + Vector3(cos(e) * cos(a), sin(e) * squash, cos(e) * sin(a)) * float(got[0]))
			if k == 0:
				v.remove_at(3)
				cols.remove_at(3)
			elif k == rows - 1:
				v.remove_at(2)
				cols.remove_at(2)
			if not soft:
				PropFx.face(st, v, cols[-1])
				continue
			for j in range(1, v.size() - 1):
				for q: int in [0, j, j + 1]:
					st.set_color(cols[q])
					st.set_normal(((v[q] - mid) as Vector3).normalized())
					st.add_vertex(v[q])


## A round tube along `path`, `thick` at each point.
static func _tube(st: SurfaceTool, path: Array, thick: Array, col: Color, sides := 7) -> void:
	var rings := []
	for i in path.size():
		var way: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.BACK if absf(way.z) < 0.9 else Vector3.UP).normalized()
		var up := side.cross(way)
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(path[i] + (side * cos(a) + up * sin(a)) * float(thick[i]))
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			PropFx.face(st, [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]], col)


static func _odd2(e: float, a: float, seed_: float) -> float:
	return sin(a * 3.0 + seed_) * cos(e * 2.0 + seed_ * 1.7) + 0.6 * sin(a * 5.0 - seed_ * 2.0 + e * 3.0)


# ------------------------------------------------------------------ snow

## A packed snowball around its middle.
static func snowball() -> ArrayMesh:
	return PropFx.made("ss_snowball", func(st: SurfaceTool) -> void:
		_ball(st, func(e: float, a: float) -> Array:
			var bump := _odd2(e, a, 1.3)
			return [0.5 + 0.02 * bump, PropFx.paint("DCEBF6" if bump < -0.3 else "FAFDFF", 0.12)]))


## Snowballs (or anything round) rolling along +Z from `from` to `to` m, spread
## `wide`, each growing as it gathers snow.
static func roll(root: Node3D, mesh: Mesh, count: int, from: float, to: float, wide: float, size: float, secs: float, life: float) -> void:
	PropFx.play(root, mesh, count, life, to + size, func(i: int, t: float) -> Transform3D:
		var late := 0.05 * i
		var u := clampf((t - late) / secs, 0.0, 1.0)
		if t < late:
			return PropFx.GONE
		var stop := lerpf(0.45, 1.0, RiseFx.odd(i * 7 + 1))
		var gone := lerpf(from, to, stop * (1.0 - (1.0 - u) * (1.0 - u)))
		var big := size * lerpf(0.45, 1.0, u) * (0.7 + 0.5 * RiseFx.odd(i * 3)) * clampf((life - t) / 0.3, 0.0, 1.0)
		var x := (RiseFx.odd(i * 5 + 2) - 0.5) * wide * 0.8
		return Transform3D(Basis(Vector3.RIGHT, gone / maxf(big * 0.5, 0.1)) * Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3.ONE * big), Vector3(x, big * 0.46, gone)))


static func puffs(root: Node3D, list: Array, life: float, thick := 0.65, look := {}) -> void:
	PuffFx.burst(root, SNOW[0], SNOW[1], list, life, thick, {"glow": 0.12}.merged(look, true))


static func spray(root: Node3D, count: int, r: float, size: float, out: float, up := 0.6, delay := 0.0, life := 0.75) -> void:
	puffs(root, PuffFx.ring(count, r, size, out, up, delay), life)


## Flakes that hang in the air and settle.
static func flakes(root: Node3D, count: int, r: float, high: float, life: float) -> void:
	AbilityFx.particles(root, {"tex": "flake", "col": Color(0.96, 0.99, 1.0, 0.95), "amount": count, "life": life, "once": true, "explosive": 0.35,
		"pos": Vector3(0, high, 0), "sphere": r, "dir": Vector3.DOWN, "spread": 60.0, "speed": 0.5, "size": 0.13, "gravity": Vector3(0, -0.9, 0)})


# ----------------------------------------------------------------- flags

## One woven flag in color `k`, hanging from y = 0: 0.8 wide and 1 long.
static func flag(k: int) -> ArrayMesh:
	k = posmod(k, FLAGS.size())
	return PropFx.made("ss_flag%d" % k, func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.4, 0), Vector2(0.4, 0), Vector2(0.4, -1), Vector2(0.2, -0.86), Vector2(0, -1), Vector2(-0.2, -0.86), Vector2(-0.4, -1)]), 0.05, PropFx.paint(FLAGS[k], 0.22))
		var trim := PropFx.paint("7A3F22" if k != 3 else "FFE2A8", 0.1)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.4, 0.05), Vector2(0.4, 0.05), Vector2(0.4, -0.1), Vector2(-0.4, -0.1)]), 0.08, trim)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.26), Vector2(0.18, -0.46), Vector2(0, -0.66), Vector2(-0.18, -0.46)]), 0.09, trim))


## Lines of flags. Each of `lines` is [from, to, sag, how many, delay]: they
## unfurl along the line, wave, and drop away at the end of `life`.
static func bunting(root: Node3D, lines: Array, size: float, life: float) -> void:
	var spots := []
	var ropes := []
	var far := 1.0
	for l: Array in lines:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		far = maxf(far, maxf(a.length(), b.length()))
		var pts := []
		for i in 9:
			var u := i / 8.0
			pts.append(a.lerp(b, u) - Vector3(0, 4.0 * u * (1.0 - u) * float(l[2]), 0))
		ropes.append([pts, l[4]])
		for i in int(l[3]):
			var u := (i + 0.5) / float(l[3])
			var yaw := atan2(-(b.z - a.z), b.x - a.x)
			spots.append([a.lerp(b, u) - Vector3(0, 4.0 * u * (1.0 - u) * float(l[2]), 0), yaw, float(l[4]) + 0.18 * u])
	for k in FLAGS.size():
		var mine := range(k, spots.size(), FLAGS.size())
		if mine.is_empty():
			continue
		PropFx.play(root, flag(k), mine.size(), life, far + size * 2.0, func(i: int, t: float) -> Transform3D:
			var s: Array = spots[mine[i]]
			var big: float = PropFx.pop(t - float(s[2]), life - float(s[2]), 0.14, 0.22) * size
			var wave := 0.32 * sin(t * 7.0 + mine[i] * 0.9)
			return Transform3D(Basis(Vector3.UP, s[1]) * Basis(Vector3.RIGHT, wave) * Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), s[0]))
	for r: Array in ropes:
		var links: Array = r[0]
		PropFx.play(root, PropFx.made("ss_rope", func(st: SurfaceTool) -> void: PropFx.box(st, Vector3(0, 0.5, 0), Vector3(0.03, 1, 0.03), PropFx.paint("7A5632"))), links.size() - 1, life, far + 1.0, func(i: int, t: float) -> Transform3D:
			var way: Vector3 = links[i + 1] - links[i]
			var on: float = clampf((t - float(r[1]) - 0.02 * i) / 0.05, 0.0, 1.0) * clampf((life - t) / 0.2, 0.0, 1.0)
			return Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(maxf(on, 0.001), way.length(), maxf(on, 0.001))), links[i]))


## A ring of flags `r` wide, `high` up.
static func flag_ring(root: Node3D, r: float, high: float, count: int, size: float, life: float, delay := 0.0) -> void:
	var lines := []
	for i in 5:
		var a := TAU * i / 5.0
		var b := TAU * (i + 1) / 5.0
		lines.append([Vector3(cos(a) * r, high, sin(a) * r), Vector3(cos(b) * r, high, sin(b) * r), 0.14 * r, maxi(count / 5, 1), delay + 0.04 * i])
	bunting(root, lines, size, life)


## A brass bell, hanging from y = 0.
static func bell() -> ArrayMesh:
	return PropFx.made("ss_bell", func(st: SurfaceTool) -> void:
		var brass := PropFx.paint("E8B040", 0.12)
		var dark := PropFx.paint("9A6A20")
		PropFx.lathe(st, [[0.0, 0.0, brass], [0.16, -0.04, brass], [0.24, -0.2, brass], [0.3, -0.52, dark], [0.31, -0.6, brass], [0.42, -0.8, brass], [0.34, -0.8, dark], [0.0, -0.3, dark]], 16)
		_ball(st, func(_e: float, _a: float) -> Array: return [0.1, dark], 1.0, Vector3(0, -0.82, 0), 8, 5))


## The yak's round kettle, its spout toward +Z.
static func kettle() -> ArrayMesh:
	return PropFx.made("ss_kettle", func(st: SurfaceTool) -> void:
		var pot := PropFx.paint("B87838", 0.05)
		var rim := PropFx.paint("F0C060", 0.15)
		PropFx.lathe(st, [[0.0, 0.0, pot], [0.3, 0.0, pot], [0.42, 0.18, pot], [0.4, 0.36, rim], [0.38, 0.42, pot], [0.2, 0.56, rim], [0.06, 0.6, rim], [0.08, 0.68, rim], [0.0, 0.72, rim]], 16)
		_tube(st, [Vector3(0, 0.2, 0.34), Vector3(0, 0.3, 0.56), Vector3(0, 0.48, 0.66)], [0.11, 0.07, 0.05], pot)
		var hoop := []
		for i in 9:
			var a := PI * i / 8.0
			hoop.append(Vector3(cos(a) * 0.34, 0.42 + sin(a) * 0.42, 0))
		_tube(st, hoop, [0.03, 0.03, 0.04, 0.05, 0.05, 0.05, 0.04, 0.03, 0.03], PropFx.paint("4A3626"), 6))


# ------------------------------------------------------------------ cave

const HERD := [[-0.27, 0.0], [-0.2, 0.0], [-0.17, 0.13], [-0.03, 0.12], [-0.02, 0.0], [0.05, 0.0], [0.08, 0.14], [0.13, 0.17], [0.15, 0.03], [0.2, -0.01], [0.24, 0.03], [0.21, 0.06], [0.22, 0.2], [0.21, 0.34], [0.14, 0.41], [0.07, 0.35], [-0.02, 0.39], [-0.12, 0.34], [-0.24, 0.27], [-0.29, 0.15]]
const TUSK := [[0.17, 0.13], [0.26, 0.05], [0.34, 0.08], [0.36, 0.16], [0.32, 0.12], [0.27, 0.1], [0.19, 0.17]]
const OCHER := "8E561E"
const OCHER_DARK := "7E4A1E"


static func _drawn(points: Array, k: float, at := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(Vector2(p[0], p[1]) * k + at)
	return out


## A mammoth out of the cave painting, running toward +X. One unit tall.
static func beast() -> ArrayMesh:
	return PropFx.made("ss_beast", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, _drawn(HERD, 2.4), 0.1, PropFx.paint(OCHER), Vector3.ZERO, PropFx.paint(OCHER_DARK, 0.1))
		PropFx.sheet(st, _drawn(TUSK, 2.4), 0.2, PropFx.paint("FFF4DC", 0.35)))


## The herd running round `root`, `r` out, for `life` seconds.
static func herd(root: Node3D, count: int, r: float, size: float, life: float, turn := 1.6) -> void:
	PropFx.play(root, beast(), count, life, r + size * 2.0, func(i: int, t: float) -> Transform3D:
		var a := -TAU * i / count - t * turn
		var step := absf(sin(t * 9.0 + i * 1.3))
		var big := maxf(PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.2, 0.25) * size, 0.001)
		var calf := 1.0 if i % 3 != 2 else 0.6
		# They are paintings: always seen from the side, looking where they run.
		var way := -1.0 if sin(a) < 0.0 else 1.0
		var yaw := -0.75 * cos(a) * way
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.12 * sin(t * 9.0 + i * 1.3)) * Basis.from_scale(Vector3(way, 1, 1) * big * calf), Vector3(cos(a) * r, 0.1 * step * size, sin(a) * r)))


## A slab of cave wall with a painting on both faces. One unit tall.
static func painted() -> ArrayMesh:
	return PropFx.made("ss_painted", func(st: SurfaceTool) -> void:
		var out := PackedVector2Array([Vector2(-0.36, 0), Vector2(0.38, 0), Vector2(0.42, 0.42), Vector2(0.34, 0.78), Vector2(0.12, 1.0), Vector2(-0.18, 0.95), Vector2(-0.38, 0.7), Vector2(-0.42, 0.3)])
		PropFx.sheet(st, out, 0.13, PropFx.paint("BBA88C"), Vector3.ZERO, PropFx.paint("8C7A64"))
		PropFx.sheet(st, _drawn(HERD, 1.2, Vector2(0.02, 0.24)), 0.16, PropFx.paint("7E4A18"))
		PropFx.sheet(st, _drawn(TUSK, 1.2, Vector2(0.02, 0.24)), 0.18, PropFx.paint("FFF4DC", 0.2))
		# Snow along the top.
		PropFx.sheet(st, PackedVector2Array([Vector2(0.36, 0.74), Vector2(0.13, 1.04), Vector2(-0.2, 1.0), Vector2(-0.41, 0.7), Vector2(-0.24, 0.84), Vector2(-0.02, 0.86), Vector2(0.14, 0.88)]), 0.2, PropFx.paint("F6FBFF", 0.1)))


## A cave pebble with a painted hand and a cap of snow, around its middle.
static func pebble() -> ArrayMesh:
	return PropFx.made("ss_pebble", func(st: SurfaceTool) -> void:
		_ball(st, func(e: float, a: float) -> Array:
			var hue := "C2AE92"
			if e > 0.75 + 0.2 * sin(a * 3.0):
				return [0.54, PropFx.paint("F8FCFF", 0.1)]
			var ring := absf(e - 0.05 - 0.12 * sin(a * 4.0))
			if ring < 0.2:
				hue = OCHER
			return [0.5 + 0.03 * _odd2(e, a, 2.1), PropFx.paint(hue, 0.25 if hue == OCHER else 0.03)], 0.86, Vector3.ZERO, 16, 9))


## One tusk, curving up out of y = 0 toward +Z. One unit tall.
static func tusk() -> ArrayMesh:
	return PropFx.made("ss_tusk", func(st: SurfaceTool) -> void:
		_tube(st, [Vector3(0, -0.1, 0), Vector3(0, 0.2, 0.18), Vector3(0, 0.5, 0.24), Vector3(0, 0.78, 0.14), Vector3(0, 1.0, -0.08)], [0.13, 0.12, 0.1, 0.065, 0.012], PropFx.paint("F4E8CE", 0.08)))


# ---------------------------------------------------------- river stones

## A flat river stone, standing on y = 0: about 1 wide and 0.45 tall. Kind 0 is
## gray with a pale band, 1 warm, 2 mossy.
static func river(kind: int) -> ArrayMesh:
	kind = posmod(kind, 3)
	return PropFx.made("ss_river%d" % kind, func(st: SurfaceTool) -> void:
		var body: String = ["9AA6A8", "C8B8A4", "8C9A94"][kind]
		var band: String = ["E8E6DC", "EFE4D2", "B4C48A"][kind]
		_ball(st, func(e: float, a: float) -> Array:
			var r := 0.5 + 0.02 * _odd2(e, a, 0.7 + kind)
			if kind == 2 and e > 0.5 + 0.25 * sin(a * 3.0):
				return [r + 0.015, PropFx.paint("8FA848", 0.08)]
			var on := absf(e - 0.1 - 0.1 * sin(a + kind)) < 0.16
			return [r, PropFx.paint(band if on else body, 0.05)], 0.46, Vector3(0, 0.23, 0), 16, 9))


## Shows river stones, each [Transform3D, delay], popping up for `life` seconds.
static func stones(root: Node3D, pieces: Array, life: float, reach := 4.0) -> void:
	solid(root, [river(0), river(1), river(2)], pieces, life, reach)


## Any pieces, each [Transform3D, delay], shared out over `meshes`.
static func solid(root: Node3D, meshes: Array, pieces: Array, life: float, reach := 4.0, rise := 0.14, look := {}) -> void:
	for k in meshes.size():
		var mine := range(k, pieces.size(), meshes.size())
		if mine.is_empty():
			continue
		PropFx.play(root, meshes[k], mine.size(), life, reach, func(i: int, t: float) -> Transform3D:
			var p: Array = pieces[mine[i]]
			var at: Transform3D = p[0]
			var big := PropFx.pop(t - float(p[1]), life - float(p[1]), rise, 0.2)
			if big <= 0.0:
				return PropFx.GONE
			return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * big), at.origin), look)


## The stones of a cairn `tall` stones high at `at`, `wide` at the foot, set one
## by one `step` seconds apart: for stones().
static func cairn(at: Vector3, tall: int, wide: float, delay := 0.0, step := 0.0) -> Array:
	var out := []
	var y := 0.0
	for i in tall:
		var w := wide * lerpf(1.0, 0.42, float(i) / maxf(tall - 1, 1))
		var off := Vector3(RiseFx.odd(i * 3 + int(at.x * 7.0)) - 0.5, 0, RiseFx.odd(i * 5 + int(at.z * 5.0)) - 0.5) * w * 0.16
		out.append([Transform3D(Basis(Vector3.UP, i * 2.1 + at.x) * Basis.from_scale(Vector3(w, w * 0.9, w * 0.86)), at + off + Vector3(0, y, 0)), delay + step * i])
		y += w * 0.40
	return out


# ------------------------------------------------------------------ moon

const PITS := [[Vector3(-0.4, 0.4, 0.8), 0.42], [Vector3(0.7, -0.1, 0.7), 0.3], [Vector3(0.1, -0.8, 0.5), 0.34], [Vector3(0.9, 0.4, -0.3), 0.36], [Vector3(-0.9, -0.2, -0.1), 0.34], [Vector3(0.1, 0.3, -0.95), 0.46], [Vector3(-0.2, 0.95, -0.2), 0.3]]


## A small whole moon around its middle, one unit across, cracks lit cold.
static func moon() -> ArrayMesh:
	return PropFx.made("ss_moon", func(st: SurfaceTool) -> void:
		_ball(st, func(e: float, a: float) -> Array:
			var d := Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a))
			var r := 0.5
			var col := PropFx.paint("B2B9CE", 0.05)
			for p: Array in PITS:
				var x := d.distance_to((p[0] as Vector3).normalized()) / float(p[1])
				if x < 1.0:
					r = minf(r, 0.5 - 0.035 * (1.0 - x * x))
				if x < 1.4:
					# A dark floor, a bright rim, and the plain past it.
					var rim := smoothstep(0.65, 1.0, x) * (1.0 - smoothstep(1.05, 1.4, x))
					col = col.lerp(PropFx.paint("65708F", 0.03), 1.0 - smoothstep(0.6, 1.0, x)).lerp(PropFx.paint("E2E6F2", 0.08), rim)
			var crack := absf(a - PI - 0.5 * sin(e * 5.0))
			if crack < 0.09:
				return [0.485, PropFx.paint("7FB8FF", 1.0)]
			return [r, col], 1.0, Vector3.ZERO, 40, 22, true))


## The crescent, lying in X and Y around its middle and one unit in radius.
static func crescent() -> ArrayMesh:
	return PropFx.made("ss_crescent", func(st: SurfaceTool) -> void:
		var outer := PackedVector2Array()
		for i in 19:
			var a := lerpf(-2.45, 2.45, i / 18.0) - PI / 2.0
			outer.append(Vector2(cos(a), sin(a)))
		for i in range(17, 0, -1):
			var a := lerpf(-2.45, 2.45, i / 18.0) - PI / 2.0
			var w := 0.42 * pow(maxf(cos((i / 18.0 - 0.5) * PI), 0.001), 0.8)
			outer.append(Vector2(cos(a), sin(a)) * (1.0 - w))
		PropFx.sheet(st, outer, 0.16, PropFx.paint("E6EAF6", 0.22), Vector3.ZERO, PropFx.paint("7FB0FF", 0.8))
		for p: Array in [[Vector2(0.05, -0.8), 0.11], [Vector2(-0.45, -0.68), 0.08], [Vector2(0.52, -0.62), 0.09], [Vector2(-0.72, -0.4), 0.05]]:
			PropFx.sheet(st, PropFx.round_(p[1], 10, p[0]), 0.2, PropFx.paint("9AA6C6", 0.08)))


# ----------------------------------------------------------------- grave

## A headstone with a round top, worn letters and moss at the foot. One unit
## tall, facing +Z and back.
static func headstone() -> ArrayMesh:
	return PropFx.made("ss_headstone", func(st: SurfaceTool) -> void:
		var out := PackedVector2Array([Vector2(-0.32, 0), Vector2(0.32, 0), Vector2(0.33, 0.66)])
		for i in range(1, 9):
			var a := PI * i / 9.0
			out.append(Vector2(cos(a) * 0.33, 0.66 + sin(a) * 0.34))
		out.append(Vector2(-0.33, 0.66))
		PropFx.sheet(st, out, 0.18, PropFx.paint("B4B8AE", 0.05), Vector3.ZERO, PropFx.paint("7A807A"))
		var inner := PackedVector2Array()
		for p in out:
			inner.append(Vector2(p.x * 0.8, 0.1 + p.y * 0.83))
		PropFx.sheet(st, inner, 0.2, PropFx.paint("989E94", 0.04))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.08, 0.6), Vector2(0.08, 0.6), Vector2(0.1, 0.72), Vector2(0, 0.82), Vector2(-0.1, 0.72)]), 0.23, PropFx.paint("FFCE7A", 1.0))
		for i in 3:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.17 + 0.02 * i, 0.48 - 0.09 * i), Vector2(0.17 - 0.03 * i, 0.48 - 0.09 * i), Vector2(0.17 - 0.03 * i, 0.45 - 0.09 * i), Vector2(-0.17 + 0.02 * i, 0.45 - 0.09 * i)]), 0.22, PropFx.paint("5E645E"))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.35, 0), Vector2(0.35, 0), Vector2(0.34, 0.16), Vector2(0.2, 0.1), Vector2(0.08, 0.17), Vector2(-0.1, 0.08), Vector2(-0.25, 0.2), Vector2(-0.35, 0.13)]), 0.24, PropFx.paint("8AA046", 0.05)))


## A stub of candle with wax down its sides. One unit tall; light its own flame.
static func candle() -> ArrayMesh:
	return PropFx.made("ss_candle", func(st: SurfaceTool) -> void:
		var wax := PropFx.paint("F6E2B4", 0.22)
		var lit := PropFx.paint("FFD890", 0.35)
		PropFx.lathe(st, [[0.0, 0.0, wax], [0.3, 0.0, wax], [0.22, 0.1, wax], [0.17, 0.6, lit], [0.18, 0.95, lit], [0.14, 1.0, lit], [0.0, 0.94, lit]], 10)
		for i in 3:
			var a := i * 2.2
			_tube(st, [Vector3(cos(a) * 0.17, 0.97, sin(a) * 0.17), Vector3(cos(a) * 0.21, 0.7 - 0.1 * i, sin(a) * 0.21), Vector3(cos(a) * 0.21, 0.5 - 0.12 * i, sin(a) * 0.21)], [0.03, 0.035, 0.05], wax, 5)
		PropFx.box(st, Vector3(0, 1.03, 0), Vector3(0.03, 0.14, 0.03), PropFx.paint("3A2A20")))


const FIRE := ["A8500E", "FF9E30", "FFDF90"]


## Candles standing at `spots`, each [where, how tall, delay], with real flames.
static func candles(root: Node3D, spots: Array, life: float, reach := 3.0) -> void:
	var pieces := []
	var fires := []
	for s: Array in spots:
		pieces.append([Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 0.8) * float(s[1])), s[0]), s[2]])
		fires.append([s[0] + Vector3(0, float(s[1]) * 1.0, 0), 0.2 * maxf(float(s[1]), 0.35), 0.55 * maxf(float(s[1]), 0.35), float(s[2]) + 0.1])
	solid(root, [candle()], pieces, life, reach)
	FlameFx.light(root, FIRE, fires, maxf(life - 0.25, 0.2), Vector2.ZERO, false)


static func candle_ring(count: int, r: float, tall: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.3) / count
		# The ones nearest the camera stay low.
		var k := tall * (0.7 + 0.5 * RiseFx.odd(i * 3)) * (0.7 if sin(a) > 0.5 else 1.0)
		out.append([Vector3(cos(a) * r, 0, sin(a) * r), k, delay + 0.02 * i])
	return out


## The stone sword around its middle, point toward +Y, two units long.
static func sword() -> ArrayMesh:
	return PropFx.made("ss_sword", func(st: SurfaceTool) -> void:
		var rock := PropFx.paint("BCC0B6", 0.06)
		var dark := PropFx.paint("767C76")
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.15, -0.5), Vector2(0.15, -0.5), Vector2(0.17, 0.2), Vector2(0.14, 0.7), Vector2(0, 1.0), Vector2(-0.14, 0.7), Vector2(-0.17, 0.2)]), 0.11, rock, Vector3.ZERO, dark)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.03, -0.42), Vector2(0.03, -0.42), Vector2(0.03, 0.66), Vector2(-0.03, 0.66)]), 0.14, PropFx.paint("FFCE7A", 0.8))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.38, -0.6), Vector2(0.38, -0.6), Vector2(0.4, -0.5), Vector2(-0.4, -0.5)]), 0.18, dark)
		_tube(st, [Vector3(0, -0.95, 0), Vector3(0, -0.6, 0)], [0.055, 0.05], PropFx.paint("4A3626"))
		_ball(st, func(_e: float, _a: float) -> Array: return [0.1, dark], 1.0, Vector3(0, -0.98, 0), 8, 5)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.17, -0.5), Vector2(0.17, -0.5), Vector2(0.15, -0.36), Vector2(0.02, -0.42), Vector2(-0.12, -0.3)]), 0.15, PropFx.paint("8AA046", 0.05)))


const IVY := [Color("5C6E2C"), Color("A2B850")]


## Ivy that climbs up round a body: `count` leaves, `r` out and `tall` high.
static func ivy(root: Node3D, count: int, r: float, tall: float, life: float, turns := 1.6, delay := 0.0) -> void:
	var out := []
	for i in count:
		var u := (i + 0.5) / count
		var a := TAU * turns * u
		var way := Vector3(sin(a), 0, cos(a))
		var size := 0.34 * (0.8 + 0.5 * RiseFx.odd(i * 3))
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 1.1 * (RiseFx.odd(i * 7) - 0.5)) * Basis.from_scale(Vector3(size * 1.3, size, size)), way * r * (1.0 - 0.25 * u) + Vector3(0, 0.05 + tall * u, 0)), delay + 0.3 * u, 0.7])
	GrowFx.up(root, GrowFx.leaf(), IVY[0], IVY[1], out, life, {"sprout": 0.2, "sway": 0.06, "glow": 0.12, "rough": 0.7, "soft": false})
