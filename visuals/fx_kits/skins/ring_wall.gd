extends RefCounted
## What Airlock's three skins with effects of their own share: a wall of props
## that stands in place of the Outer Door (AirlockFx.DoorWall), on exactly the
## same edge and with the same team stripe, and solid things that snap, stamp
## and lie on the deck. Pieces are PropFx meshes in their own paint.

const Wall := AirlockFx.DoorWall
## Turns something that faces +Z up toward the game camera.
const TOWARD := Basis(Vector3.RIGHT, -0.75)
## Lays something that faces +Z flat on the deck, its top toward -Z.
const FLAT := Basis(Vector3.RIGHT, -PI / 2.0)
const NO_SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## Longer than any door stands.
const STANDS := 60.0


# ----------------------------------------------------------------- the ring

## Place `i` of `n` on a ring `r` wide, +Z facing outward. Place 0 is the far
## side.
static func spot(i: float, n: int, r: float) -> Transform3D:
	var face := Basis(Vector3.UP, PI - TAU * i / n)
	return Transform3D(face, face.z * r)


## How near the camera place `i` is, 0 to 1. What stands there is lower, so the
## duel inside stays in view.
static func near(i: float, n: int) -> float:
	return smoothstep(-0.25, 0.85, -cos(TAU * i / n))


## How far a piece of `door` is up: 0 in the deck, 1 on its bolts. It comes
## `late` seconds after the first and leaves half as late.
static func up(door: Wall, late := 0.0) -> float:
	var c := clampf((door._t - late) / 0.15, 0.0, 1.0) - 1.0
	var o := clampf((door._opening - late * 0.5) / 0.24, 0.0, 1.0)
	return maxf(1.0 + 2.2 * c * c * c + 1.2 * c * c, 0.0) * (1.0 - o * o)


## 0 while the door has time left, and the alarm's pulse in its last second.
static func warn(door: Wall) -> float:
	var secs := door.left()
	if not door.is_open() and (secs >= 1.0 or door.life <= 1.0):
		return 0.0
	return 0.15 + 0.85 * smoothstep(0.35, 0.75, 0.5 + 0.5 * cos(TAU * 4.0 * secs))


## The solid foot all of them stand on, as thick as the usual wall and on the
## same edge: `rows` are [out from the edge in walls, height, color] from the
## outside over the top to the inside. The team's stripe runs along both faces
## from `low` to `high`, and over the top of it.
static func foot(door: Wall, key: String, rows: Array, low: float, high: float) -> void:
	var r := door.radius
	var ring := func(st: SurfaceTool) -> void:
		PropFx.lathe(st, rows.map(func(p: Array) -> Array: return [r + p[0] * Wall.THICK, p[1], p[2]]), 96)
	var top := 0.0
	for p: Array in rows:
		top = maxf(top, p[1])
	var paint := StandardMaterial3D.new()
	paint.emission_enabled = true
	paint.emission_energy_multiplier = 0.55
	paint.roughness = 0.5
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color.GRAY
	paint.emission = Color.GRAY
	door.stripes.append(paint)
	var mi := MeshInstance3D.new()
	mi.mesh = PropFx.made("ring_stripe_%.2f_%.2f_%.2f" % [r, low, high], func(st: SurfaceTool) -> void:
		var c := Color.WHITE
		PropFx.lathe(st, [[r + Wall.THICK * 1.06, low, c], [r + Wall.THICK * 1.06, high, c]], 96)
		PropFx.lathe(st, [[r - Wall.THICK * 1.06, high, c], [r - Wall.THICK * 1.06, low, c]], 96)
		PropFx.lathe(st, [[r + Wall.THICK * 0.4, top + 0.012, c], [r - Wall.THICK * 0.4, top + 0.012, c]], 96))
	mi.material_override = paint
	mi.cast_shadow = NO_SHADOW
	door.add_child(mi)
	PropFx.play(door, PropFx.made("%s_%.2f" % [key, r], ring), 1, STANDS, r + 1.0, func(_i: int, _t: float) -> Transform3D:
		var y := (up(door) - 1.0) * (top + 0.05)
		mi.position.y = y
		return Transform3D(Basis.IDENTITY, Vector3(0, y, 0)))


## `count` of `mesh` round the ring, each standing where place(i) says, that
## come out of the deck one after another over `gap` seconds each.
static func stand(door: Wall, mesh: Mesh, count: int, gap: float, place: Callable, look := {}) -> PropFx.Props:
	return PropFx.play(door, mesh, count, STANDS, door.radius + 2.5, func(i: int, _t: float) -> Transform3D:
		var k := up(door, gap * i)
		if k <= 0.001:
			return PropFx.GONE
		var at: Transform3D = place.call(i)
		return Transform3D(at.basis.scaled(Vector3(1, k, 1)), at.origin * Vector3(1, k, 1)), look)


## The clock of the ring: `count` lamps at place(i) that go out one by one as
## the door's time runs down, and flash together (`alarm`) in its last second.
static func lamps(door: Wall, lit: Mesh, alarm: Mesh, count: int, gap: float, place: Callable) -> void:
	for red in 2:
		stand(door, alarm if red == 1 else lit, count, gap, func(i: int) -> Transform3D:
			var w := warn(door)
			var on := w > 0.5 if red == 1 else w <= 0.0 and (i + 0.5) / count <= door.left() / maxf(door.life, 0.05)
			return place.call(i) if on else PropFx.GONE, {"glow": 1.3}).cast_shadow = NO_SHADOW


# --------------------------------------------------------------- on the deck

## Something flat (built facing +Z) that comes down on the deck at `at`, stamps
## and stays for `life` seconds. `r` is how wide it is.
static func stamp(root: Node3D, mesh: Mesh, at: Vector3, r: float, life: float, delay := 0.0, turn := 0.0) -> PropFx.Props:
	var out := PropFx.play(root, mesh, 1, life + delay, at.length() + r + 1.0, func(_i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var fall := clampf(t / 0.08, 0.0, 1.0)
		var k := r * lerpf(1.35, 1.0, fall) * (1.0 + 0.06 * sin(minf((t - 0.08) / 0.12, 1.0) * PI) * step(0.08, t))
		var y := lerpf(0.55, 0.06, fall * fall) - 0.10 * smoothstep(life - 0.18, life, t)
		return Transform3D(Basis(Vector3.UP, turn) * FLAT * Basis.from_scale(Vector3(k, k, 1.0)), at + Vector3.UP * y), {"glow": 1.0})
	out.cast_shadow = NO_SHADOW
	return out


static func step(edge: float, x: float) -> float:
	return 1.0 if x >= edge else 0.0


## A line of `links` pieces (one unit long along +Z) laid along path(u, t),
## `u` from 0 to 1. wide(t) is how thick it is.
static func line(root: Node3D, mesh: Mesh, links: int, life: float, reach: float, path: Callable, wide: Callable) -> PropFx.Props:
	var out := PropFx.play(root, mesh, links, life, reach, func(i: int, t: float) -> Transform3D:
		var w: float = wide.call(t)
		if w <= 0.001:
			return PropFx.GONE
		var a: Vector3 = path.call(float(i) / links, t)
		var b: Vector3 = path.call(float(i + 1) / links, t)
		var way := b - a
		if way.length_squared() < 1e-6:
			return PropFx.GONE
		var side := Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT
		return Transform3D(Basis.looking_at(-way, side) * Basis.from_scale(Vector3(w, w, way.length() * 1.06)), a), {"glow": 1.0, "rough": 0.8})
	out.cast_shadow = NO_SHADOW
	return out


## A band along `outline` (closed), from `a` to `b` of its size, for sheet-like
## rings that face +Z.
static func band(st: SurfaceTool, a: float, b: float, col: Color, sides := 48, z := 0.0, from := 0.0, to := TAU) -> void:
	for i in sides:
		var p := lerpf(from, to, float(i) / sides)
		var q := lerpf(from, to, float(i + 1) / sides)
		var u := Vector3(cos(p), sin(p), 0)
		var v := Vector3(cos(q), sin(q), 0)
		PropFx.face(st, [u * a + Vector3(0, 0, z), v * a + Vector3(0, 0, z), v * b + Vector3(0, 0, z), u * b + Vector3(0, 0, z)], col)
