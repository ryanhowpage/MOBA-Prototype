extends "res://visuals/fx_kits/meridian.gd"
## Star Atlas: every line they survey is one in the atlas. Constellations are
## drawn star by star, small brass globes spin, and the pages turn themselves.

const Heaven := preload("res://visuals/fx_kits/skins/heaven.gd")
const GOLD := ["B06A12", "FFD25A", "FFF6D8"]
const NIGHT := ["24348C", "8FA8FF", "FFFFFF"]
## The dipper, a unit across, and which of its stars are joined.
const DIPPER := [Vector2(-0.95, 0.35), Vector2(-0.5, 0.5), Vector2(-0.12, 0.28), Vector2(0.22, 0.05), Vector2(0.28, -0.45), Vector2(0.85, -0.5), Vector2(0.92, 0.08)]
const JOINED := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 3]]


# ------------------------------------------------------------------ pieces

## A brass globe turning over their head, with its orbit drawn round them.
func _globe(root: Node3D, r: float, life: float) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	var on := Heaven.level(root)
	var size := r * 0.95
	var at := Vector3(0, 2.35 + size * 0.45, -0.25)
	Heaven.play(on, Heaven.globe(), 1, life, 5.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, t * 5.0) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.15, 0.2)), at))
	var rings := []
	for s in [-1.0, 1.0]:
		rings.append([Transform3D(Basis(Vector3.BACK, 0.4 * s) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 1.0, 0)), 0.05, 0.13])
	StrandFx.up(root, StrandFx.hoop(), GOLD, rings, life, {"taper": 0.0, "draw_time": 0.2, "beads": 2.0})
	SkinKit.painting = previous


## A star pinned to the deck by a gold line.
func _pin(root: Node3D, at: Vector3, tall: float, life: float) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.line(), GOLD, [[_line(at, at + Vector3(0, tall, 0)), 0.0, 0.13]], life, {"taper": 0.0, "draw_time": 0.1})
	var size := minf(tall, 1.3) * 0.5
	Heaven.play(root, Heaven.star("FFE9A0", 1.3), 1, life, tall + 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, 0.3 * sin(t * 6.0)) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.14, 0.15)), at + Vector3(0, tall, 0)))
	SkinKit.painting = previous


## A brass dial round them, with a bearing taken off it.
func _scope(root: Node3D, r: float, life: float) -> void:
	super(root, r, life)
	var on := Heaven.level(root)
	Heaven.play(on, Heaven.star("FFE9A0", 1.3), 4, life, r * 3.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 4.0 + 1.5 * (1.0 - minf(t * 5.0, 1.0))
		return Transform3D(Heaven.FACING * Basis.from_scale(Vector3.ONE * 0.36 * r * PropFx.pop(t, life, 0.12, 0.15)), Vector3(0, 1.1 * r, 0) + Heaven.FACING * Vector3(cos(a), sin(a), 0) * r * 1.15))


## The dipper laid out over a circle `r` wide, its stars `tall` at the highest.
func _hill(root: Node3D, r: float, tall: float, life: float) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	var points := []
	for i in DIPPER.size():
		var p: Vector2 = DIPPER[i]
		points.append(Vector3(p.x * r * 0.9, 0.25 + tall * 0.55 * RiseFx.odd(i * 5 + 1), p.y * r * 1.3))
	Heaven.stars(root, points, JOINED, GOLD, life, 0.24 + 0.09 * r, minf(life * 0.4, 0.3), 0.12)
	StrandFx.up(root, StrandFx.hoop(), NIGHT, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.1, 0)), 0.0, 0.16], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.93), Vector3(0, 0.1, 0)), 0.04, 0.08]], life, {"swell": Vector2(0.5, 1.0), "taper": 0.0, "beads": 4.0})
	SkinKit.painting = previous


## Pages that come loose from `at` and turn over on the way down.
func _pages(root: Node3D, at: Vector3, count: int, size: float, life: float, out := 1.6, up := 3.4) -> void:
	Heaven.throw(root, Heaven.page(), count, at, out, up, size, life)


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	SkinKit.painting = null
	if rec.ground in ["benchmark", "longitude"]:
		_pages(root, Vector3(0, 1.2, 0) * sc, 6, 0.62 * sc, 1.0, 1.3)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if not rec.ground in ["longitude", "benchmark"]:
		return
	SkinKit.painting = null
	RayFx.light(root, GOLD, [[Vector3(0, -1.0 * sc, 0), Vector3(0, 2.6 * sc, 0), 0.6 * sc, 0.0]], 0.35, {"tip": 0.8})
	Heaven.throw(root, Heaven.star("FFE9A0", 1.3), 7, Vector3.ZERO, 2.4, 3.0, 0.3, 0.7, -1.0 * sc)


## Waypoint: they come down out of an open page, and the map is drawn at once.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(area, root, rec, mat)
	SkinKit.painting = null
	_pages(root, Vector3(0, 0.6, 0), 8, 0.75, 1.1, 2.2, 4.0)


## Draw Route: a constellation is drawn from one end of the road to the other.
func _route(line: LineHazard, root: Node3D) -> void:
	super(line, root)
	SkinKit.painting = null
	var far := maxf(line.length(), 0.3)
	var half := line.width * 0.5
	var n := maxi(3, roundi(far / 1.2) + 1)
	var points := []
	var links := []
	for i in n:
		var side := 0.0 if i == 0 or i == n - 1 else half * (0.8 if i % 2 == 0 else -0.8) * (0.5 + 0.5 * RiseFx.odd(i * 3))
		points.append(Vector3(side, 0.75 + 0.45 * RiseFx.odd(i * 7), lerpf(-far * 0.5, far * 0.5, float(i) / (n - 1))))
		if i > 0:
			links.append([i - 1, i])
	_sky(root, points, links, line.duration, 0.4, 0.35)


## Stars and lines that keep facing the camera though `root` is turned.
func _sky(root: Node3D, points: Array, links: Array, life: float, size: float, over: float) -> void:
	var on := Heaven.level(root)
	var back := Basis(Vector3.UP, root.global_rotation.y) if root.is_inside_tree() else Basis.IDENTITY
	var turned := []
	for p: Vector3 in points:
		turned.append(back * p)
	Heaven.stars(on, turned, links, GOLD, life, size, over, 0.13)


## Prime Meridian: the planets roll out along it, and swell when it strikes.
func _meridian(line: LineHazard, root: Node3D) -> void:
	super(line, root)
	SkinKit.painting = null
	var far := maxf(line.length(), 0.3)
	var life: float = line.duration
	var wait := line.burst_delay - maxf(_whole(line) - life, 0.0)
	var seas := ["2C62D0", "7A5CD8", "C98A3A", "4A8FE8", "9A6BE0"]
	for i in 5:
		var z := lerpf(-far * 0.42, far * 0.42, i / 4.0)
		var size: float = [0.75, 1.0, 1.35, 1.05, 0.8][i]
		Heaven.play(root, Heaven.globe(seas[i], i % 2 == 0), 1, life, far + 4.0, func(_i: int, t: float) -> Transform3D:
			var out := smoothstep(0.0, 0.45, t)
			var big := size * (1.0 + 0.45 * exp(-pow((t - wait - 0.08) / 0.12, 2.0))) * PropFx.pop(t, life, 0.25, 0.25)
			return Transform3D(Basis(Vector3.BACK, 0.35) * Basis(Vector3.UP, t * (3.5 - 0.4 * i)) * Basis.from_scale(Vector3.ONE * big), Vector3(0, 2.0 + 0.12 * sin(t * 2.5 + i), z * out)))
	var points := []
	var links := []
	for i in 9:
		points.append(Vector3(0.45 * (1.0 if i % 2 == 0 else -1.0), 0.5 + 0.5 * RiseFx.odd(i * 5), lerpf(-far * 0.48, far * 0.48, i / 8.0)))
		if i > 0:
			links.append([i - 1, i])
	_sky(root, points, links, life, 0.36, 0.4)


## Fence: a star on every post.
func _fence(thing: Construct, root: Node3D) -> void:
	super(thing, root)
	SkinKit.painting = null
	var far := Game.flat_dist(thing.a, thing.b)
	var here := _along(thing, root)
	var facing := here.global_basis.inverse() * Heaven.FACING
	var n := maxi(2, roundi(far / 1.1))
	var points := []
	var links := []
	for i in n + 1:
		points.append(Vector3(0, 1.95 + 0.25 * (i % 2), lerpf(-far * 0.5, far * 0.5, float(i) / n)))
		if i > 0:
			links.append([i - 1, i])
	Heaven.stars(here, points, links, GOLD, thing.delay + thing.duration, 0.42, thing.delay + 0.3, 0.13, facing)


## Waypoint's marker: a globe spins over it while it can be used.
func _marker(thing: Construct, root: Node3D) -> void:
	super(thing, root)
	SkinKit.painting = null
	var life: float = thing.delay + thing.duration
	Heaven.play(root, Heaven.globe(), 1, life, 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, t * 2.0) * Basis.from_scale(Vector3.ONE * 0.95 * PropFx.pop(t, life, 0.2, 0.2)), Vector3(0, 1.7 + 0.08 * sin(t * 2.0), 0)))


## Basic attack: the staff joins two stars with one stroke.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	SlashFx.cut(pivot, GOLD, 1.8, [[SlashFx.at(0.0, reach, 0.0, 0.25), 0.0, 1.0]], 0.26, {"swell": Vector2(0.85, 1.0), "body": 0.5})
	var points := []
	for i in 4:
		var a := lerpf(-0.8, 0.8, i / 3.0)
		points.append(Vector3(sin(a) * reach, 0.25 * (i % 2), cos(a) * reach))
	Heaven.stars(pivot, points, [[0, 1], [1, 2], [2, 3]], GOLD, 0.45, 0.3, 0.12, 0.1)
	return true


# ----------------------------------------------------- recall and death

## They are inside the drawing, and it has folded to a single line. The line
## closes to one star, and that is the one they picked.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	Heaven.play(on, PropFx.made("atlas_fold", func(s: SurfaceTool) -> void: PropFx.box(s, Vector3.ZERO, Vector3(0.05, 1, 0.03), PropFx.paint("FFE9A0", 1.2))), 1, 0.35, 4.0 * sc, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis.from_scale(Vector3(1.0, maxf(1.2 * (1.0 - pow(t / 0.32, 2.0)), 0.001), 1.0) * sc), Vector3(0, 2.1, 0) * sc))
	Heaven.play(on, Heaven.star("FFE9A0", 1.5), 1, 1.2, 5.0 * sc, func(_i: int, t: float) -> Transform3D:
		var up := PropFx.pop(t - 0.24, 0.96, 0.12, 0.35)
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, 0.2 * sin(t * 5.0)) * Basis.from_scale(Vector3.ONE * 0.9 * sc * up), Vector3(0, 2.1, 0) * sc))
	# It takes its place among the others.
	var points := []
	for p: Vector2 in DIPPER:
		points.append((Vector3(0, 2.1, 0) + Heaven.FACING * Vector3(p.x - 0.22, p.y - 0.05, 0) * 1.15) * sc)
	MomentKit.later(root, 0.36, func() -> void:
		Heaven.stars(on, points, JOINED, GOLD, 1.0, 0.24 * sc, 0.2, 0.1))
	return true


## The lines on the coat have gone out one by one. The book's loose pages blow
## over where they sat, and the last star goes.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	# The body lies in view until 1.75 s: what follows it starts just before.
	MomentKit.later(root, 1.55, func() -> void:
		_pages(on, Vector3(0, 0.45, 0) * sc, 5, 0.45 * sc, 1.35, 1.2, 2.6)
		Heaven.play(on, Heaven.star("FFE9A0", 1.4), 1, 1.2, 4.0 * sc, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Heaven.FACING * Basis.from_scale(Vector3.ONE * 0.6 * sc * PropFx.pop(t, 1.2, 0.2, 0.25) * (1.0 + 0.2 * sin(t * 14.0))), Vector3(0, 0.9 + 0.7 * t, 0) * sc)))
	return true
