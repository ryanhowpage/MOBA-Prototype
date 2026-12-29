extends FxKit
## Photon's effects: beams of gold light, and the glass that bends them.

const GOLD := ["D08C0C", "FFE562", "FFFFF0"]
## How high a mirror's middle hangs, and beams run (abilities/mirror.gd).
const GLASS_UP := 1.35


func _init() -> void:
	shader = preload("res://visuals/fx_kits/photon.gdshader")
	grounds = ["glance", "far_lens", "set_mirror", "focal", "lightstep", "aperture"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"far_lens":
			# Two slivers of lens at the scope; the lens itself is on the target.
			_glass(root, _halo(2, 0.45 * sc, 1.35 * sc, 0.26 * sc), 0.3, {"spin": 5.0})
		"set_mirror":
			# The pane is cut out of light in front of her, then thrown.
			_glass(root, _halo(6, 0.8 * sc, 1.2 * sc, 0.5 * sc), 0.5, {"gather": 0.5, "spin": 4.0})
			_hoops(root, [[1.2 * sc, 0.8 * sc, 0.0]], 0.45, Vector2(1.5, 0.5))
		"focal":
			# Lens rings close down on her from outside.
			_hoops(root, [[0.35 * sc, 0.95 * sc, 0.0], [0.95 * sc, 0.8 * sc, 0.08], [1.55 * sc, 0.66 * sc, 0.16]], 0.8, Vector2(2.2, 0.9))
			_glass(root, _halo(8, 0.9 * sc, 1.0 * sc, 0.42 * sc), 0.8, {"gather": 0.9, "spin": 3.0})
			PaneFx.pool(root, Color(GOLD[1]), 1.3 * sc, 0.7, 0.4)
		"lightstep":
			# She turns into a column of light that folds in on itself.
			RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 1.7 * sc, 3.4 * sc)], 0.42, {"tip": 0.75, "floor": 1.2 * sc, "boil": 0.4})
			_hoops(root, [[0.3 * sc, 0.9 * sc, 0.0], [1.0 * sc, 0.8 * sc, 0.04], [1.7 * sc, 0.6 * sc, 0.08]], 0.4, Vector2(1.3, 0.1))
			_burst(root, Vector3(0, 1.0 * sc, 0), 7, 0.3 * sc)
		"aperture":
			_glass(root, _halo(7, 1.0 * sc, 1.1 * sc, 0.62 * sc), 0.85, {"gather": 0.8, "spin": -3.2})
			_hoops(root, [[0.2, 1.1 * sc, 0.0]], 0.8, Vector2(1.6, 0.8))
		_:
			_glass(root, _halo(4, 0.55 * sc, 1.2 * sc, 0.34 * sc), 0.35, {"spin": 5.0})


## Focus: splinters of lens keep turning round her while it lasts.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground == "focal":
		_glass(root, _halo(5, 0.72 * sc, 1.05 * sc, 0.3 * sc), life, {"spin": 3.4, "leave": 0.1, "glass": 0.35})


## Focal Length at its full bonus: a lens snaps into focus on the target.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "far_lens":
		return false
	var s := AbilityFx._scale(target)
	_hoops(root, [[0.95 * s, 0.75 * s, 0.0], [0.95 * s, 0.5 * s, 0.06]], 0.35, Vector2(1.7, 0.6))
	_burst(root, Vector3(0, 1.0 * s, 0), 4, 0.2)
	return true


## Lightstep: the ray that carries her, and the flash where she steps out.
func acted(_ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "lightstep":
		return
	var step := Step.new()
	step.who = u
	step.kit = self
	root.add_child(step)


func dress(thing, root: Node3D, _rec: Dictionary) -> bool:
	if thing is Mirror:
		_set_mirror(thing, root)
	elif thing is LightBeam:
		_charge(thing, root)
	return false


## Place Mirror: shards of light fly together into the pane, which then
## sweeps two beams round as far as it can catch a shot.
func _set_mirror(mirror: Mirror, root: Node3D) -> void:
	var mid := Vector3(0, GLASS_UP, 0)
	var shards := []
	for i in 9:
		var a := i * 2.39996
		var way := Vector3(sin(a), 0.5 * cos(i * 1.7), cos(a)).normalized()
		shards.append([Transform3D(PaneFx.facing(way) * Basis(Vector3.BACK, i * 1.1) * Basis.from_scale(Vector3.ONE * 0.62), mid + way * 0.2), 0.015 * i])
	PaneFx.up(root, PaneFx.shard(), GOLD, shards, 0.55, {"unfold": 1.0, "gather": 1.7, "glass": 0.5, "snap": 0.3})
	RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.9, 4.2)], 0.45, {"tip": 0.8, "floor": 1.0, "boil": 0.3})
	var sweep := Sweep.new()
	sweep.mirror = mirror
	sweep.position = mid
	root.add_child(sweep)
	var far: float = mirror.reach
	var rays := []
	for s in [-1.0, 1.0]:
		rays.append([Vector3(0, 0, 0.1 * s), Vector3(0, -0.12, far * s), 0.42, 0.0])
	sweep.rays = RayFx.light(sweep, GOLD, rays, 600.0, {"tip": 0.6, "taper": -0.7, "boil": 0.3, "flow": 3.0})
	StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62)), Vector3(0, 0.35, 0)), 0.2, 0.12]], 600.0,
		{"taper": 0.0, "beads": 4.0, "bead_speed": 0.8, "strength": 0.7})


## Laser charging: light is drawn in to the muzzle through closing rings.
func _charge(beam: LightBeam, root: Node3D) -> void:
	if beam.flash_only or beam.delay <= 0.1:
		return
	var way := beam.direction()
	var u: Variant = beam.caster if beam.caster != null else GunShots.shooter_at(beam.fx_style, beam.team, beam.start)
	# The rifle is level by then.
	var wait := minf(0.12, beam.delay * 0.3)
	var shooter: WeakRef = weakref(u) if is_instance_valid(u) else WeakRef.new()
	GunShots.at_muzzle(u, root, way, Vector3(0, 1.1, 0.75), wait, _gather.bind(shooter, beam.start, beam.delay - wait))


## The rings and motes that close on the muzzle of `u`'s rifle over `time`
## seconds. `f` is at the muzzle, facing +Z the way it points, and stays on it
## while she stands at `start`, where the beam comes from.
func _gather(f: Node3D, shooter: WeakRef, start: Vector3, time: float) -> void:
	f.create_tween().tween_method(func(_t: float) -> void:
		var u = shooter.get_ref()
		var at: Variant = GunShots.muzzle(u) if is_instance_valid(u) and Game.flat_dist(start, u.global_position) < 1.0 else null
		if at != null:
			f.global_position = at, 0.0, 1.0, time)
	var hoops := []
	for i in 4:
		var turned := Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * (0.8 - 0.08 * i))
		hoops.append([Transform3D(turned, Vector3(0, 0, 0.22 * i)), time * 0.17 * i, 0.13])
	StrandFx.up(f, StrandFx.hoop(), GOLD, hoops, time * 0.5, {"swell": Vector2(1.0, 0.12), "taper": 0.0})
	var motes := []
	for i in 12:
		var a := i * 2.39996
		var side := Vector3(sin(a), cos(a), 0) * (0.8 + 0.5 * RiseFx.odd(i)) - Vector3(0, 0, 0.2 * RiseFx.odd(i * 3))
		motes.append([Vector3(0, 0, 0.1) + side, -side * 0.92, 0.1, time * 0.7 * RiseFx.odd(i * 7)])
	RayFx.light(f, GOLD, motes, time * 0.35, {"tip": 0.1, "foot": 0.5, "boil": 0.1})
	var core := AbilityFx.sprite(Color(GOLD[1]), 0.6, "dot", Vector3(0, 0, 0.1))
	f.add_child(core)
	core.scale = Vector3.ONE * 0.1
	var tw := core.create_tween()
	tw.tween_property(core, "scale", Vector3.ONE, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(core, "scale", Vector3.ONE * 0.05, 0.12)


## Meters from the muzzle by which Laser is as wide as it hits.
const OPENS := 3.0


## The beam itself: Laser as wide as it hits, and the thin glance off a mirror.
func lit(beam, a: Vector3, b: Vector3, w: float, _rec: Dictionary) -> bool:
	var way := b - a
	var root := AbilityFx.spawn_root(a, 0.9)
	if root == null or way.length() < 0.05:
		return root != null
	var dir := way.normalized()
	if beam.flash_only:
		RayFx.light(root, GOLD, [[Vector3.ZERO, way, 0.34, 0.0]], 0.3, {"tip": 0.03, "boil": 0.2})
		_burst(root, Vector3.ZERO, 6, 0.26, dir)
		_ring(root, dir * 0.15, dir, 0.75, 0.3)
		_ring(root, way, dir, 0.45, 0.25, 0.05)
		return true
	var wide: float = maxf(beam.width, w)
	# As thin as the barrel where it leaves the rifle (`w` across), then as wide as it hits.
	var thin := clampf(w / wide, 0.04, 1.0) if beam.from_gun else 1.0
	RayFx.light(root, GOLD, [[Vector3.ZERO, way, wide * 1.35, 0.0], [Vector3.ZERO, way, wide * 0.55, 0.0]], 0.5,
			{"tip": 0.02, "foot": 0.0, "boil": 0.8, "flow": 14.0, "throat": thin, "open_by": clampf(OPENS / way.length(), 0.02, 0.6)})
	# Rings of light blow open along the first stretch.
	for i in 4:
		var at := 0.5 + 1.7 * i
		if at < way.length():
			_ring(root, dir * at, dir, wide * (0.95 - 0.1 * i) * lerpf(thin, 1.0, smoothstep(0.0, OPENS, at)), 0.4, 0.03 * i)
	_burst(root, dir * 0.3, 10, 0.24, dir)
	# It lights the deck it passes over.
	var strip := Node3D.new()
	strip.position.y = -a.y
	strip.rotation.y = atan2(dir.x, dir.z)
	root.add_child(strip)
	var pool := PaneFx.pool(strip, Color(GOLD[1]), 1.0, 0.5, 0.5)
	pool.scale = Vector3(wide * 0.7, way.length() * 0.62, 1)
	pool.position.z = way.length() * 0.5
	var fans := []
	for i in 6:
		var turn := (i - 2.5) * 0.24
		fans.append([Vector3.ZERO, dir.rotated(Vector3.UP, turn) * 1.3 + Vector3(0, 0.3 * absf(turn), 0), 0.16, 0.0])
	RayFx.light(root, GOLD, fans, 0.28, {"tip": 0.85, "taper": 0.5, "boil": 0.3})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, src) -> void:
	if rec.ground != "aperture":
		return
	var push := Vector3.ZERO
	if AbilityFx._ok(src):
		push = (root.global_position - src.global_position) * Vector3(1, 0, 1)
	_burst(root, Vector3.ZERO, 9, 0.34 * sc, push.normalized())
	_ring(root, Vector3.ZERO, push if push.length() > 0.1 else Vector3.UP, 1.1 * sc, 0.35)


# ---------------------------------------------------------------- pieces

func _glass(root: Node3D, pieces: Array, life: float, look := {}) -> PaneFx.Panes:
	return PaneFx.up(root, PaneFx.shard(), GOLD, pieces, life, {"unfold": 1.0, "glass": 0.45, "edge": 1.2}.merged(look, true))


## `n` splinters of lens in a ring `r` wide at height `y`, points up.
func _halo(n: int, r: float, y: float, size: float) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var way := Vector3(sin(a), 0.1, cos(a))
		out.append([Transform3D(PaneFx.facing(way) * Basis(Vector3.BACK, 0.35 if i % 2 == 0 else -0.35) * Basis.from_scale(Vector3(size, size * 1.35, 1)),
			way * r + Vector3(0, y + 0.18 * (i % 2) * size, 0)), 0.012 * i])
	return out


## Lens rings round a body: [height, radius, delay].
func _hoops(root: Node3D, rings: Array, life: float, swell: Vector2) -> void:
	var out := []
	for h: Array in rings:
		out.append([Transform3D(Basis.from_scale(Vector3(h[1], 1, h[1])), Vector3(0, h[0], 0)), h[2], 0.17])
	StrandFx.up(root, StrandFx.hoop(), GOLD, out, life, {"swell": swell, "taper": 0.0, "beads": 3.0})


## A ring standing across `way` that opens to `r`.
func _ring(root: Node3D, at: Vector3, way: Vector3, r: float, life: float, delay := 0.0) -> void:
	var turned := Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().dot(Vector3.UP) > -0.99 else Basis.IDENTITY
	StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(turned * Basis.from_scale(Vector3.ONE * r), at), delay, 0.13]], life, {"swell": Vector2(0.25, 1.0), "taper": 0.0})


func _burst(root: Node3D, at: Vector3, count: int, size: float, push := Vector3.ZERO) -> void:
	var bits := PaneFx.splinters(count, at, size, 0.0, 0.4)
	if push != Vector3.ZERO:
		for b in bits:
			var way: Vector3 = (b[0] as Transform3D).basis.z.normalized() * 0.8 + push
			b[0] = Transform3D(PaneFx.facing(way) * Basis.from_scale(Vector3(size, size, 1)), b[0].origin)
	PaneFx.up(root, PaneFx.shard(), GOLD, bits, 0.55, {"unfold": 1.0, "fly": 6.0, "glass": 0.6, "edge": 1.3})


## The two beams a standing mirror sweeps round, brighter while Focus runs.
class Sweep extends Node3D:
	var mirror: Mirror
	var rays: RayFx.Rays

	func _process(_delta: float) -> void:
		if not is_instance_valid(mirror) or mirror._panel == null or rays == null:
			return
		rotation.y = mirror._panel.rotation.y
		var who = mirror.caster
		var bright: bool = is_instance_valid(who) and who.get("mirror_focus_time") != null and who.mirror_focus_time > 0.0
		rays.power = lerpf(rays.power, 0.95 if bright else 0.5, 0.15)


## Watches Photon jump to a mirror and draws the ray between the two places.
class Step extends SkinKit.Trail:
	## Farther than she can walk in the time this watches.
	const JUMP := 2.0
	var who
	var kit
	var _t := 0.0

	func _advance(delta: float) -> void:
		_t += delta
		if _t > 0.35 or not AbilityFx._ok(who):
			queue_free()
			return
		var to: Vector3 = who.global_position - global_position
		to.y = 0.0
		if to.length() < JUMP:
			return
		if AbilityFx.viewer_sees(who):
			var up := Vector3(0, 1.0, 0)
			RayFx.light(get_parent(), GOLD, [[up, to, 0.8, 0.0]], 0.38, {"tip": 0.02, "boil": 0.4, "flow": 12.0})
			var there := AbilityFx.spawn_root(who.global_position, 1.0)
			if there != null:
				kit._burst(there, up, 9, 0.34)
				kit._ring(there, up, to, 1.1, 0.4)
				kit._hoops(there, [[0.3, 0.9, 0.0], [1.2, 0.8, 0.05]], 0.45, Vector2(0.2, 1.4))
				PaneFx.pool(there, Color(GOLD[1]), 1.4, 0.6, 0.5)
		queue_free()
