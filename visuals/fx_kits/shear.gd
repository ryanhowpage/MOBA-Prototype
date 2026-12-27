extends FxKit
## Shear's effects: white-hot plasma off the saw, flung round with the cut,
## streaming from the torch and burning along the seam it leaves.

## Edge, body and heart of the plasma: yellower and whiter than Flashpoint's fire.
const PLASMA := ["E07A00", "FFC414", "FFF4B8"]
const SLAG := Color("3A332F")
const MELT := Color("FFC02A")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/shear.gdshader")
	grounds = ["hot_edge", "saw_ring", "cut_line", "torch_scar", "molten_run"]


## Drops of cut metal thrown off the saw.
func _slag(root: Node3D, count: int, at: Vector3, opts: Dictionary) -> void:
	TossFx.fling(root, TossFx.shard(), SLAG, MELT, count, at, {"size": 0.16, "heat": 1.0, "life": 0.7}.merged(opts, true))


## A jet of welding sparks.
func _sparks(root: Node3D, count: int, at: Vector3, dir: Vector3, speed: float, spread := 28.0) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.7, 1.35, 0.6), "size": 0.07, "amount": count, "life": 0.55,
		"dir": dir, "spread": spread, "speed": speed, "gravity": Vector3(0, -11, 0), "pos": at, "once": true})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"cut_line":
			# The saw flares up all round before the cut.
			FlameFx.light(root, PLASMA, FlameFx.ring(7, 0.75 * sc, 0.7, 1.5 * sc), 0.55)
		"saw_ring":
			FlameFx.light(root, PLASMA, FlameFx.ring(4, 0.5 * sc, 0.6, 0.8 * sc), 0.3)
		"torch_scar", "molten_run":
			FlameFx.light(root, PLASMA, FlameFx.ring(6, 0.7 * sc, 0.8, 1.2 * sc), 0.5)
			_slag(root, 8, Vector3(0, 0.2, 0), {"out": 3.0, "up": 3.5})
		_:
			FlameFx.light(root, PLASMA, FlameFx.ring(5, 0.6 * sc, 0.6, 0.85 * sc), 0.5)
			_sparks(root, 10, Vector3(0, 0.9 * sc, 0), Vector3.UP, 4.0, 60.0)


## Finishing Cut: the raised blade burns as a tall, thin torch.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "cut_line":
		return
	var sc := AbilityFx._scale(u)
	var ahead := AbilityFx.aim_dir(ev, u)
	var hand := ahead * 0.25 * sc + ahead.cross(Vector3.UP) * 0.4 * sc + Vector3(0, 1.1 * sc, 0)
	var up := (Vector3.UP + ahead * 0.15).normalized()
	FlameFx.light(root, PLASMA, [[hand, 0.75 * sc, 2.5 * sc, 0.0, up], [hand, 0.5 * sc, 1.9 * sc, 0.06, up]], 0.8, Vector2.ZERO, false)
	_sparks(root, 22, hand + up * 0.9 * sc, up, 6.5, 34.0)


## Spin Cut: plasma flung round the circle with the saw, one full sweep.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var tongues := []
	for i in 16:
		var a := -TAU * i / 16.0
		var out := Vector3(cos(a), 0, sin(a))
		# The way the blade travels, lifting as it goes.
		var way := (Vector3(sin(a), 0, -cos(a)) + out * 0.2 + Vector3.UP * (0.75 if i % 2 == 0 else 0.4)).normalized()
		tongues.append([out * r * (0.78 if i % 2 == 0 else 0.6) + Vector3(0, 0.3, 0), r * 0.5, r * (0.85 + 0.2 * RiseFx.odd(i)), 0.013 * i, way])
	# A last one standing straight up keeps the embers rising from the whole ring.
	tongues.append([Vector3.ZERO, r * 0.4, r * 0.5, 0.0, Vector3.UP])
	FlameFx.light(root, PLASMA, tongues, 0.55)
	StrandFx.up(root, StrandFx.arc(4.6), PLASMA, [[Transform3D(Basis.from_scale(Vector3(r * 0.86, 1, r * 0.86)), Vector3(0, 0.55, 0)), 0.0, 0.34]], 0.42, {"spin": -9.0})
	_slag(root, 14, Vector3(0, 0.4, 0), {"out": r * 2.2, "up": 2.6, "ring": r * 0.5})


## A cut burns where the saw went through: a slash of plasma across the body.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var big := 1.5 if rec.ground == "cut_line" else 1.0
	var way := Vector3(0.72, 0.69, 0.1).normalized()
	FlameFx.light(root, PLASMA, [[-way * 0.75 * big * sc, 0.55 * big * sc, 1.9 * big * sc, 0.0, way],
		[-way * 0.35 * big * sc, 0.35 * big * sc, 1.5 * big * sc, 0.04, way]], 0.4, Vector2.ZERO, false)
	_sparks(root, int(9 * big), Vector3.ZERO, way, 5.0)
	if big > 1.0:
		_slag(root, 7, Vector3.ZERO, {"out": 3.0, "up": 3.0})


## The loaded cut: licks of plasma round the feet until it is spent.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	FlameFx.light(root, PLASMA, FlameFx.ring(7, 0.8 * sc, 0.5, 0.65 * sc, 0.25), life * 1.4)


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var ram: bool = rec.ground == "molten_run"
	var lead := WakeFx.lead(u, 0.25 if ram else 0.9 * sc)
	if lead != null:
		if ram:
			# A bow wave of plasma peels off both sides of the ram.
			var bow := []
			for i in 4:
				for s: float in [-1.0, 1.0]:
					bow.append([Vector3(s * (0.15 + 0.22 * i), 0, 1.0 - 0.45 * i) * sc, 1.0 * sc, (1.5 + 0.3 * i) * sc, -0.3,
						Vector3(s * (0.55 + 0.1 * i), 0.75, -0.9).normalized()])
			FlameFx.light(lead, PLASMA, bow, 60.0, Vector2.ZERO, false)
		else:
			# The torch streams back off the blade.
			FlameFx.light(lead, PLASMA, [[Vector3(-0.3, 0, 0.5) * sc, 0.8 * sc, 3.0 * sc, -0.3, Vector3(0, 0.12, -1).normalized()],
				[Vector3(-0.3, 0, 0.4) * sc, 0.55 * sc, 2.1 * sc, -0.3, Vector3(0.1, 0.3, -1).normalized()]], 60.0, Vector2.ZERO, false)
		AbilityFx.particles(lead, {"tex": "spark", "col": Color(1.7, 1.35, 0.6), "size": 0.07, "amount": 26, "life": 0.45,
			"dir": Vector3(0, 0.6, -1), "spread": 32.0, "speed": 5.0, "gravity": Vector3(0, -9, 0), "world": true})
	WakeFx.behind(u, 1.1 if ram else 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		if ram:
			FlameFx.light(root, PLASMA, [[side * 0.55, 0.8, 1.15, 0.0, (Vector3.UP + side * 0.5 - way * 0.4).normalized()],
				[-side * 0.55, 0.8, 1.15, 0.03, (Vector3.UP - side * 0.5 - way * 0.4).normalized()]], 0.5, Vector2.ZERO, false)
			_slag(root, 4, Vector3(0, 0.15, 0), {"out": 2.4, "up": 3.2})
			return
		# The torch cuts a groove that flares and cools.
		var groove := Basis(side, way, -Vector3.UP)
		StrandFx.up(root, StrandFx.line(), PLASMA, [[Transform3D(groove, Vector3(0, 0.05, 0) - way * 0.5), 0.0, 0.22]], 0.8)
		FlameFx.light(root, PLASMA, [[side * 0.1 * (1 if n % 2 == 0 else -1), 0.75, 1.25, 0.04, (Vector3.UP - way * 0.5).normalized()],
			[-way * 0.35, 0.5, 0.7, 0.08, Vector3.UP]], 0.55, Vector2.ZERO, false)
		if n % 2 == 0:
			_slag(root, 3, Vector3(0, 0.1, 0), {"out": 1.8, "up": 3.0, "size": 0.12})
		)
	return true


## Molten Rush's seam: the deck runs molten and burns low until it cools.
func trail(zone, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = zone.a.distance_to(zone.b)
	var half: float = zone.width * 0.5
	var tongues := []
	var seam := []
	var n := maxi(int(far / 0.55), 2)
	for i in n + 1:
		var z := far * (float(i) / n - 0.5)
		var x := half * 0.55 * (RiseFx.odd(i * 3) - 0.5)
		seam.append(Vector3(x, 0.06, z))
		tongues.append([Vector3(x, 0, z), 0.62, 0.62 + 0.5 * RiseFx.odd(i * 5 + 1), 0.0])
		if i % 2 == 0:
			tongues.append([Vector3(half * (0.55 if i % 4 == 0 else -0.55), 0, z), 0.42, 0.42, 0.0])
	StrandFx.up(root, StrandFx.strip(seam), PLASMA, [[Transform3D.IDENTITY, 0.0, 0.42]], zone.duration)
	var fire := FlameFx.light(root, PLASMA, tongues, 60.0, Vector2.ZERO, false)
	var lip := []
	for i in n:
		var s := 1.0 if i % 2 == 0 else -1.0
		var z := far * ((i + RiseFx.odd(i)) / float(n) - 0.5)
		var tip := Basis(Vector3.UP, RiseFx.odd(i * 7) * TAU) * Basis(Vector3.RIGHT, 0.7)
		lip.append([Transform3D(tip * Basis.from_scale(Vector3(0.28, 0.14 + 0.12 * RiseFx.odd(i * 3), 0.4)), Vector3(s * half * 0.72, 0, z)), 0.0])
	RiseFx.up(root, RiseFx.slab(), SLAG, MELT, lip, zone.duration, 0.5, 0.75)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.5, 1.1, 0.35), "size": 0.08, "amount": clampi(int(far * 3.0), 8, 30), "life": 0.9,
		"box": Vector3(half * 0.6, 0.05, far * 0.5), "dir": Vector3.UP, "spread": 20.0, "speed": 1.2, "gravity": Vector3(0, 0.8, 0)})
	var burn := Burn.new()
	burn.zone = zone
	burn.fire = fire
	root.add_child(burn)
	return true


## Lets the seam's fire catch, flare and die down with the trail itself.
class Burn extends Node:
	var zone
	var fire: FlameFx.Fire
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var left: float = zone.time_left()
		fire.power = clampf(_t / 0.15, 0.1, 1.0) * smoothstep(0.0, 1.0, left) * (1.0 + 0.7 * zone.flare()) + 0.001
