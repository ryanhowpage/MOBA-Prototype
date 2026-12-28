extends "res://visuals/fx_kits/mirage.gd"
## Desert Fox: veils of warm sand instead of violet haze, strings of turquoise
## beads round whoever it hides, and paw prints that say where a fox was.

const Desert := preload("res://visuals/fx_kits/skins/desert.gd")
const WATER := ["0E7C80", "36DAD6", "EAFFFA"]
const WARM := ["9A6E2C", "F0CE8E", "FFF8E2"]
const PALM := [Color("8A5E38"), Color("4FC4B4")]
const REEDS := [Color("8C6A3C"), Color("F2D9A0")]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"heat_haze":
			_veil(root, [[0.62 * sc, 1.7 * sc, 0.0, 0.7]], 0.8)
			Desert.puff(root, 7, 0.55 * sc, 0.7 * sc, 0.9, 0.7)
		"twinned":
			_veil(root, [[0.62 * sc, 2.0 * sc, 0.0, 0.8]], 0.8)
			Desert.puff(root, 9, 0.6 * sc, 0.9 * sc, 1.4, 0.8)
		"heat_fade":
			# One swish and nobody is there: only prints, running in a ring.
			_veil(root, [[0.6 * sc, 2.4 * sc, 0.0, 1.0], [1.0 * sc, 1.5 * sc, 0.06, 0.7]], 0.9)
			_swish(root, sc)
			_prints(root, 9, 1.05 * sc, 1.4)
		"oasis":
			_veil(root, [[0.7 * sc, 2.4 * sc, 0.0, 0.9]], 1.0)
			_swish(root, sc * 1.2)
			Desert.toss(root, Desert.bead(1), 9, Vector3(0, 1.0, 0) * sc, 2.4, 3.6, 0.28 * sc)
		_:
			_veil(root, [[0.6 * sc, 1.6 * sc, 0.0, 0.7]], 0.8)
			Desert.grains(root, 12, 0.5 * sc, 1.8, 0.5)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	if rec.ground == "twinned":
		# Stands in the world between the two, and nothing rides on the real one.
		rec["quiet"] = true
		var at := AbilityFx.spawn_root(_between(u), 1.3)
		if at != null:
			_veil(at, [[1.9 * sc, 2.5 * sc, 0.0, 0.95], [1.2 * sc, 2.9 * sc, 0.05, 0.7]], 1.0)
			_swish(at, 1.9 * sc)
			Desert.puff(at, 14, 1.5 * sc, 1.25 * sc, 0.7, 0.9, 0.0, 0.65)
			Desert.grains(at, 40, 1.6 * sc, 3.2, 0.9)
	else:
		_veil(root, [[0.8 * sc, 2.7 * sc, 0.0, 1.0], [1.15 * sc, 1.6 * sc, 0.08, 0.8]], 1.55)
		_string(root, 14, 0.95 * sc, 0.30 * sc, 0.24 * sc, 1.5, 2.6)
		_string(root, 10, 0.62 * sc, 2.35 * sc, 0.20 * sc, 1.4, -3.0)
		Desert.puff(root, 9, 0.8 * sc, 0.7 * sc, 0.6, 0.8)
		if AbilityFx._ok(src) and src != u:
			StrandFx.cord(src, u, 0.6, WATER, [], 0.4)
	return true


func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	_veil(root, [[0.7 * sc, 2.2 * sc, 0.0, 0.75], [1.0 * sc, 1.1 * sc, 0.1, 0.5]], life + 0.3)
	_string(root, 9, 0.80 * sc, 0.25 * sc, 0.20 * sc, life, 4.0)
	AbilityFx.particles(root, {"tex": "dot", "col": Desert.GRAIN, "ring": [0.2, 0.6 * sc], "pos": Vector3(0, 0.12, 0), "amount": 26, "life": 0.6,
		"speed": 1.6, "dir": Vector3.UP, "spread": 55.0, "gravity": Vector3(0, -5, 0), "size": 0.075, "world": true})


## Shimmer saves an ally: a sheet of sand, and a broken string of beads.
func save(root: Node3D, sc: float) -> void:
	SkinKit.painting = null
	_veil(root, [[0.8 * sc, 3.2 * sc, 0.0, 1.1], [1.25 * sc, 2.1 * sc, 0.07, 0.8]], 1.3)
	_swish(root, 1.3 * sc)
	Desert.puff(root, 14, 0.9 * sc, 1.1 * sc, 1.6, 0.9, 0.0, 0.6)
	Desert.toss(root, Desert.bead(0), 14, Vector3(0, 1.1, 0) * sc, 2.8, 3.6, 0.28 * sc, 1.0)


## Whoever hit a decoy gets a face full of sand and light.
func feedback(root: Node3D, sc: float) -> void:
	SkinKit.painting = null
	Desert.fan(root, Vector3(0, 1.1, 0) * sc, 0.95 * sc, 7, 0.35)
	Desert.grains(root, 18, 0.4 * sc, 2.6, 0.5, Vector3(0, 0.9, 0) * sc)


## A decoy running out or breaking: sand, a few beads and two paw prints.
func vanish(root: Node3D) -> void:
	SkinKit.painting = null
	_veil(root, [[0.55, 2.2, 0.0, 0.9]], 0.65)
	Desert.heaps(root, [[Vector3.ZERO, Vector3(0.7, 0.8, 0.7), 0.0]], 0.65)
	Desert.puff(root, 9, 0.4, 0.9, 1.1, 0.65, 0.0, 0.6)
	Desert.toss(root, Desert.bead(0), 5, Vector3(0, 0.9, 0), 1.6, 2.4, 0.22, 0.65)


## Oasis: the same pool and palms, with bead strings lying on the water's edge
## and prints of whoever came to drink.
func dress(dome, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not dome is VisionDome:
		return false
	var r: float = dome.radius
	var last := maxf(dome.duration, 0.4)
	_veil(root, [[r * 0.97, 1.5, 0.0, 0.8]], last, 30.0)
	_veil(root, [[r * 0.5, 2.6, 0.0, 0.35]], 1.0, 14.0)
	# Palms stand behind and to the sides, never between the camera and a fight.
	var palms := []
	for p in [[-2.75, 1.0], [-1.95, 0.8], [2.8, 0.95], [2.1, 0.78], [PI, 0.7]]:
		var at := Vector3(sin(p[0]), 0, cos(p[0])) * r * 0.9
		palms.append([Transform3D(Basis(Vector3.UP, p[0]) * Basis.from_scale(Vector3.ONE * r * 0.78 * p[1]), at), 0.1 + 0.12 * RiseFx.odd(palms.size()), 0.10])
	GrowFx.up(root, GrowFx.palm(), PALM[0], PALM[1], palms, last, {"soft": true, "solid": 0.88, "waver": 0.03, "glow": 0.7, "sprout": 0.45, "sway": 0.05})
	var reeds := GrowFx.ring(44, r * 0.88, Vector3(1.5, 0.85, 1.5), 0.25, 0.05, 0.8).filter(func(p) -> bool: return p[0].origin.z < r * 0.2)
	GrowFx.up(root, GrowFx.blade(), REEDS[0], REEDS[1], reeds, last, {"soft": true, "waver": 0.03, "glow": 0.7, "sway": 0.10, "sprout": 0.35})
	AbilityFx.particles(root, {"tex": "star", "col": Color(0.9, 1.3, 1.2, 0.9), "ring": [0.2, r * 0.75], "pos": Vector3(0, 0.1, 0), "amount": 20, "life": 1.4,
		"speed": 0.6, "dir": Vector3.UP, "spread": 12.0, "size": 0.16})
	Desert.puff(root, 16, r * 0.8, 1.2, 1.0, 0.9)
	PropFx.play(root, Desert.bead(0), 40, last, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 40.0
		var up := PropFx.pop(t - 0.012 * i, last - 0.012 * i, 0.15, 0.25)
		var here := r * (0.93 + 0.018 * sin(a * 9.0))
		return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * maxf((0.62 if i % 5 == 0 else 0.42) * up, 0.001)), Vector3(cos(a) * here, 0.12, sin(a) * here)))
	_prints(root, 12, r * 0.74, last)
	return true


## A lick of turquoise from the lantern: one bead with sand streaming off it.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PropFx.play(node, Desert.bead(1), 3, 60.0, 1.5, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 3.0 + t * 11.0
		return Transform3D(Basis(Vector3.BACK, a) * Basis.from_scale(Vector3.ONE * (0.42 if i == 0 else 0.26)), Vector3.ZERO if i == 0 else Vector3(cos(a), sin(a), -1.2 * i) * 0.17))
	HandShots.streak(node, WATER, 1.0, 0.26, Vector3(0, 0, 0.1))
	AbilityFx.particles(node, {"tex": "dot", "col": Desert.GRAIN, "sphere": 0.08, "amount": 16, "life": 0.35, "speed": 0.5, "dir": Vector3.UP, "spread": 180.0,
		"gravity": Vector3(0, -3, 0), "size": 0.065, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, WATER, 0.32, 0.28)
	HandShots.burst(f, WARM, 5, 0.4, 0.12, 0.2)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PuffFx.burst(root, Desert.SAND[0], Desert.SAND[1], HandShots.puffs(6, 0.32, 1.5, 0.7), 0.45, 0.45)
	HandShots.burst(root, WATER, 6, 0.5, 0.13, 0.26, -0.6)
	Desert.toss(root, Desert.bead(0), 4, Vector3.ZERO, 1.5, 1.8, 0.16, 0.5)


## The veil of sand comes down, and there was nobody behind it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Desert.heaps(root, [[Vector3.ZERO, Vector3(1.0, 0.5, 1.0) * sc, 0.0]], 1.2)
	Desert.puff(root, 12, 0.7 * sc, 1.0 * sc, 1.6, 0.9, 0.0, 0.55)
	Desert.grains(root, 40, 0.8 * sc, 2.6, 0.9)
	Desert.toss(root, Desert.bead(1), 7, Vector3(0, 0.4, 0) * sc, 1.6, 3.4, 0.24 * sc, 1.0)
	# Prints lead away, one after another, and stop.
	PropFx.play(root, Desert.paw(), 6, 1.6, 5.0, func(i: int, t: float) -> Transform3D:
		var up := PropFx.pop(t - 0.10 * i, 1.4 - 0.10 * i, 0.08, 0.35)
		return Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(0.34, 0.34, 0.34) * maxf(up, 0.001)), Basis(Vector3.UP, 0.7) * Vector3(0.16 if i % 2 == 0 else -0.16, 0.05, 0.8 + 0.42 * i)))
	return true


## Asleep under the sand: the heap sighs once and runs out, and the beads are
## left.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Desert.puff(root, 7, 0.7 * sc, 0.7 * sc, 0.8, 0.9, 1.0, 0.4)
	var who := Desert.fallen(root)
	MomentKit.later(root, Desert.HIDES, func() -> void:
		Desert.heaps(root, [[Desert.lies(root, who), Vector3(1.1, 0.44, 1.0) * sc, 0.0]], 1.15)
		Desert.toss(root, Desert.bead(1), 8, Vector3(0, 0.4, 0) * sc, 1.2, 2.2, 0.24 * sc, 1.2)
		_veil(root, [[0.8 * sc, 2.4 * sc, 0.1, 0.6]], 1.1))
	return true


# ----------------------------------------------------------------- pieces

## Curtains of blown sand, in turquoise and gold instead of violet.
func _veil(root: Node3D, rings: Array, life: float, rays := 9.0) -> void:
	super._veil(root, rings, life, rays)
	var out: RiseFx.Pieces = root.get_child(root.get_child_count() - 1)
	out.mat.set_shader_parameter("low", Color("F0C27A"))
	out.mat.set_shader_parameter("high", Color("5FD8D0"))
	out.mat.set_shader_parameter("hot", Color("FFF4DC"))


## Two sweeps of a sandy tail, one each way.
func _swish(root: Node3D, sc: float) -> void:
	StrokeFx.sweep(root, WARM, 4.2, 0.42, [[StrokeFx.at(Vector3(0, 0.45, 0) * sc, 1.15 * sc, 0.4, 0.12), 0.0], [StrokeFx.at(Vector3(0, 1.0, 0) * sc, 0.95 * sc, 2.4, -0.14, true), 0.10]], 0.5, {"cover": 0.65})
	Desert.grains(root, 22, 0.8 * sc, 2.2, 0.7)


## A string of beads circling at height `y`.
func _string(root: Node3D, count: int, r: float, y: float, size: float, life: float, turn: float) -> void:
	PropFx.play(root, Desert.bead(0), count, life, r + y + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + turn * t
		var up := PropFx.pop(t - 0.02 * i, life - 0.02 * i, 0.12, 0.2) * (1.35 if i % 5 == 0 else 1.0)
		return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * maxf(size * up, 0.001)), Vector3(cos(a) * r, y + 0.10 * sin(a * 2.0 + t * 2.0), sin(a) * r)))


## Paw prints pressed one after another round a ring.
func _prints(root: Node3D, count: int, r: float, life: float) -> void:
	PropFx.play(root, Desert.paw(), count, life, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count
		var up := PropFx.pop(t - 0.06 * i, life - 0.06 * i, 0.08, 0.4)
		var on := r * (1.06 if i % 2 == 0 else 0.92)
		return Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.36, 0.36, 0.36) * maxf(up, 0.001)), Vector3(cos(a) * on, 0.06, sin(a) * on)))
