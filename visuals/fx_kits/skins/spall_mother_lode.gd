extends "res://visuals/fx_kits/spall.gd"
## Mother Lode: purple crystal that bursts from plain gray rock. In the first
## form it is mostly rock with a gleam in it, in the last mostly crystal.

const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const VIOLET := ["6A22B8", "BE84FF", "FBF2FF"]
const GEM := Color("5C1CA8")
const GEM_LIT := Color("B468FF")
const STONE := Color("64605E")
const STONE_LIT := Color("A8A29E")
const GRAY := [Color("565250"), Color("B4AEA8")]
const GLINT := Color(1.5, 1.05, 1.9)


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/spall_mother_lode.gdshader")


static func _gems(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), GEM, GEM_LIT, pieces, life, 0.75)


static func _rock(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.boulder(), STONE, STONE_LIT, pieces, life, 0.0)


static func _puff(root: Node3D, puffs: Array, life := 0.75, thick := 0.5) -> void:
	PuffFx.burst(root, GRAY[0], GRAY[1], puffs, life, thick)


## Rock with crystal in it, thrown: `f` sets how much of it is crystal.
static func _bits(root: Node3D, count: int, at: Vector3, f: int, opts := {}) -> void:
	var gems := maxi(count * f / 4, 1)
	var how := {"size": 0.2, "out": 3.4, "up": 3.4, "life": 0.8}.merged(opts, true)
	TossFx.fling(root, RiseFx.rock(), STONE, STONE_LIT, maxi(count - gems, 1), at, how.merged({"heat": 0.0, "metal": 0.0, "rough": 0.95}, true))
	TossFx.fling(root, RiseFx.crystal(), GEM, GEM_LIT, gems, at, how.merged({"heat": 0.7, "metal": 0.1, "rough": 0.15}, true))


static func _glints(root: Node3D, count: int, at: Vector3, r: float) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": GLINT, "ring": [r * 0.2, r], "pos": at, "amount": count, "life": 0.8, "speed": 1.2, "dir": Vector3.UP, "spread": 60.0,
		"damping": 0.8, "size": 0.15, "once": true})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := E.form(rec)
	match rec.ground:
		"kickback":
			_rock(root, RiseFx.ring(6, 0.65 * sc, Vector3(0.4, 0.4, 0.4) * sc, 0.4), 0.45)
			_puff(root, PuffFx.ring(9, 0.4 * sc, 0.95 * sc, 2.8, 0.4))
		"hot_vein":
			# The seam under him opens: rock splits and crystal comes up through it.
			_rock(root, RiseFx.ring(8, 1.05 * sc, Vector3(0.5, 0.45, 0.5) * sc, 0.4), 0.8)
			_gems(root, RiseFx.ring(4 + 2 * f, 0.85 * sc, Vector3(0.22, 0.6 + 0.14 * f, 0.22) * sc, 0.45, 0.06), 0.8)
			FireRock.crack(root, E.star(4 + 2 * f, 0.2, 1.5 * sc), 0.8, 0.2, VIOLET)
			_glints(root, 4 * f, Vector3(0, 0.5, 0), 0.9 * sc)
		"mother_lode":
			_rock(root, RiseFx.ring(6, 0.8 * sc, Vector3(0.36, 0.34, 0.36) * sc, 0.4), 0.55)
			_gems(root, RiseFx.ring(3 + 2 * f, 0.7 * sc, Vector3(0.2, 0.8, 0.2) * sc, 0.45), 0.6)
		_:
			_rock(root, RiseFx.ring(4, 0.55 * sc, Vector3(0.24, 0.22, 0.24) * sc, 0.4), 0.4)
			_puff(root, PuffFx.ring(5, 0.4 * sc, 0.6 * sc, 1.8, 0.3), 0.55, 0.4)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not rec.ground in ["crystal_shot", "kickback"]:
		return
	var f := E.form(rec)
	var sc := AbilityFx._scale(u)
	var aim := AbilityFx.aim_dir(ev, u)
	if rec.ground == "crystal_shot":
		GunShots.at_muzzle(u, root, aim, Vector3(0, 1.0 * sc, 1.1), 0.06, func(at: Node3D) -> void:
			RayFx.light(at, VIOLET, [[Vector3.ZERO, Vector3(0, 0, 0.7 + 0.15 * f), 0.36, 0.0]], 0.16, {"tip": 0.9, "taper": 0.8}))
		return
	# Kickback: the charge goes off behind him and a bank of crystal shoots up.
	aim = -aim
	var bank := []
	for i in 3 + 2 * f:
		var way := aim.rotated(Vector3.UP, (i - 1.0 - f) * 0.26)
		bank.append([Transform3D(Basis(Vector3.UP.cross(way).normalized(), 0.75) * Basis.from_scale(Vector3(0.28, 0.9 + 0.35 * RiseFx.odd(i), 0.28) * sc), way * (0.75 + 0.3 * RiseFx.odd(i * 3))), 0.015 * i])
	_gems(root, bank, 0.55)
	var puffs := []
	for i in 6:
		var way := aim.rotated(Vector3.UP, (i - 2.5) * 0.24)
		puffs.append([way * 0.9 + Vector3(0, 0.4, 0), way * (4.0 + 1.5 * RiseFx.odd(i)) + Vector3(0, 0.6, 0), 1.1, 0.03 * i])
	_puff(root, puffs, 0.8)
	_bits(root, 9 + 2 * f, Vector3(0, 0.6, 0) + aim * 0.9, f, {"aim": aim, "size": 0.24, "out": 4.0})


## His boots plough the deck, and crystal comes up in the furrow.
func dash(u, rec: Dictionary) -> bool:
	var f := E.form(rec)
	TrackFx.dash(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var s := 1.0 if n % 2 == 0 else -1.0
		_puff(root, [[side * 0.3, side * 0.9 - way, 0.8, 0.0], [-side * 0.3, -side * 0.9 - way, 0.8, 0.03]], 0.65)
		_rock(root, [[Transform3D(Basis(Vector3.UP, n * 2.0) * Basis.from_scale(Vector3(0.34, 0.3, 0.34)), side * 0.35 * s), 0.0]], 0.5)
		var up := []
		for i in f:
			up.append([Transform3D(Basis(way, -0.4 * s) * Basis.from_scale(Vector3(0.15, 0.4 + 0.1 * f, 0.15)), -side * (0.25 + 0.12 * i) * s + way * 0.2 * i), 0.02 * i])
		_gems(root, up, 0.5))
	return true


## Kickback leaves the round shining: a ring of glints off his boots.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground != "kickback":
		return false
	_glints(root, 5 + 3 * E.form(rec), Vector3(0, 0.6, 0), 0.8 * sc)
	E.ring_out(root, VIOLET, 1.1 * sc, 1, 0.4, 0.15)
	return true


## Hot Seam: the opened vein goes with him, a ring of rock with crystal in it.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "hot_vein":
		return
	var f := E.form(rec)
	_rock(root, RiseFx.ring(6, 0.95 * sc, Vector3(0.28, 0.24, 0.28) * sc, 0.3, 0.4), life)
	_gems(root, RiseFx.ring(4 + 2 * f, 0.85 * sc, Vector3(0.15, 0.3 + 0.08 * f, 0.15) * sc, 0.5, 0.45), life)
	StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.08, 0)), 0.3, 0.14]], life - 0.3, {"taper": 0.0, "beads": 5.0, "bead_speed": 1.6})
	if f > 1:
		OrbitFx.hang(root, RiseFx.crystal(), GEM, GEM_LIT, OrbitFx.ring(2 + f, 1.05 * sc, 1.0 * sc, Vector3(0.12, 0.32, 0.12) * sc, 0.3, 0.2), life,
			{"spin": 2.0, "enter": 0.25, "leave": 0.2, "from_r": 0.4, "from_y": -0.8, "to_r": 1.4, "to_y": 0.3, "bob": 0.06, "glow": 1.0, "near": 0.7})


## Mother Lode coming up: plain rock first, then points of crystal in it.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := E.form(rec)
	var r: float = area.radius
	var last := maxf(area.delay, 0.1)
	var stones := RiseFx.ring(8, r * 0.6, Vector3(0.4, 0.28, 0.4), 0.3)
	for i in stones.size():
		stones[i][1] = last * 0.4 * i / stones.size()
	_rock(tel, stones, last + 0.2)
	var buds := RiseFx.ring(5 + 2 * f, r * 0.36, Vector3(0.26, 0.65, 0.26), 0.35) + RiseFx.ring(6 + 2 * f, r * 0.7, Vector3(0.2, 0.42, 0.2), 0.5)
	for i in buds.size():
		buds[i][1] = last * (0.25 + 0.55 * i / buds.size())
	_gems(tel, buds, last + 0.2)
	FireRock.crack(tel, E.star(4 + 2 * f, 0.2, r * 0.75, last * 0.3), last, 0.18, VIOLET)


## The ground breaks and the whole geode stands up.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := E.form(rec)
	var r: float = area.radius
	_gems(root, RiseFx.ring(4 + f, r * 0.26, Vector3(r * 0.25, r * (0.68 + 0.08 * f), r * 0.25), 0.35), 1.15)
	_gems(root, RiseFx.ring(7 + 2 * f, r * 0.56, Vector3(r * 0.17, r * 0.5, r * 0.17), 0.55, 0.05), 1.1)
	_rock(root, RiseFx.ring(13, r * 0.80, Vector3(r * 0.24, r * 0.20, r * 0.22), 0.35, 0.06), 1.05)
	_bits(root, 16 + 4 * f, Vector3(0, 0.6, 0), f, {"size": 0.34, "out": 4.6, "up": 5.6})
	if f > 1:
		RayFx.light(root, VIOLET, [RayFx.column(Vector3(0, 0, -0.2), r * 0.6, r * (0.9 + 0.3 * f))], 0.5, {"flow": -6.0, "tip": 0.9, "floor": r * 0.7, "power": 0.5})
		_glints(root, 8 * f, Vector3(0, 1.0, 0), r * 0.6)
	E.ring_out(root, VIOLET, r, f, 0.55, 0.15, 0.04)
	_puff(root, PuffFx.ring(12, r * 0.6, r * 0.5, 2.6, 0.7, 0.05), 0.9, 0.45)


## A crystal cut to a point with gray rock still on its foot.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := E.form(rec)
	var fly := RiftFx.turned(Vector3.BACK)
	var shaft := [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.55, w * 2.6, w * 0.55)), Vector3(0, 0, -w * 1.3)), 0.0]]
	for i in 2 * (f - 1):
		var a := TAU * i / maxi(2 * (f - 1), 1)
		var out := Vector3(cos(a), sin(a), 0)
		shaft.append([Transform3D(RiftFx.turned((Vector3.BACK + out * 0.35).normalized()) * Basis.from_scale(Vector3(w * 0.3, w * 1.5, w * 0.3)), out * w * 0.15 + Vector3(0, 0, -w * 1.2)), 0.0])
	_gems(node, shaft, 60.0)
	PropFx.play(node, E.boulder(1, "64605E"), 1, 60.0, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 6.0) * Basis.from_scale(Vector3(0.72, 0.72, 0.6) * w), Vector3(0, 0, -w * 1.25)), {"rough": 0.95})
	RayFx.light(node, VIOLET, [[Vector3(0, 0, w * 0.4), Vector3.FORWARD * (2.4 + 0.4 * f), w * 0.7, 0.0]], 60.0, {"flow": 10.0, "tip": 0.8, "taper": 0.8, "foot": 0.08, "power": 0.7})
	TrackFx.shot(node, 1.3, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.18 if n % 2 == 0 else -0.18)
		_rock(root, [[Transform3D(Basis.from_scale(Vector3(0.26, 0.2, 0.26)), side), 0.0]], 0.5)
		_gems(root, [[Transform3D(Basis(Vector3.UP.cross(way).normalized(), 0.5) * Basis.from_scale(Vector3(0.16, 0.36 + 0.1 * f + 0.2 * RiseFx.odd(n), 0.16)), side), 0.03]], 0.5), 0.7)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "crystal_shot":
		return
	var f := E.form(rec)
	var spikes := []
	for i in 3 + 2 * f:
		var a := TAU * i / (3.0 + 2.0 * f) + 0.5
		var way := Vector3(cos(a), sin(a) * 0.85 + 0.2, 0.15).normalized()
		spikes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.22, 0.75 + 0.3 * RiseFx.odd(i), 0.22) * sc), way * 0.15 * sc), 0.0])
	_gems(root, spikes, 0.5)
	_bits(root, 9 + f, Vector3.ZERO, f, {"size": 0.24 * sc, "deck": -0.95 * sc})
	_glints(root, 4 * f, Vector3.ZERO, 0.6 * sc)


## Basic attack and Fracture go off on every shot, so they stay small: a
## splinter lodges, chips of rock fly, and more crystal shows each form.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := E.form(rec)
	var sc := AbilityFx._scale(target)
	var to: Vector3 = u.global_position - target.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.05 else Vector3.LEFT
	var at := Vector3(0, 1.0 * sc, 0) + to * 0.3 * sc
	var shards := []
	for i in 1 + f:
		var way := (to + Vector3(0, 0.35 + 0.4 * i, 0.45 * (i % 2) - 0.3 * (i / 2))).normalized()
		shards.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.17, 0.60 - 0.08 * i, 0.17) * sc), at), 0.02 * i])
	_gems(root, shards, 0.45)
	_bits(root, 6, at, f, {"size": 0.16 * sc, "out": 2.4, "up": 2.4, "life": 0.6})
	return true


## The plain gray rock has gone up (the model's own recall): where it stood a
## few crystals show how full it was.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	_gems(root, RiseFx.ring(3 + 2 * f, 0.7 * sc, Vector3(0.16, 0.4, 0.16) * sc, 0.5), 1.1)
	_puff(root, PuffFx.ring(9, 0.6 * sc, 0.7 * sc, 1.2, 0.5), 0.9, 0.45)
	_glints(root, 6 * f, Vector3(0, 0.6, 0), 0.7 * sc)
	return true


## Splinters jump from the crack, dust and light come out as the two halves
## fall open, and the crystals chime away when they lie still.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	for t: float in [0.05, 0.2]:
		MomentKit.later(root, t, func() -> void: _bits(root, 3 + f, Vector3(0, 1.0, 0) * sc, 3, {"size": 0.13, "out": 1.5, "up": 1.5}))
	MomentKit.later(root, 1.0, func() -> void: _glints(root, 5 * f, Vector3(0, 0.5, 0), 0.5 * sc))
	MomentKit.later(root, 1.36, func() -> void: _puff(root, PuffFx.ring(7, 0.9 * sc, 0.45 * sc, 0.6, 0.3), 0.7, 0.35))
	MomentKit.later(root, E.AFTER, func() -> void:
		_bits(root, 10 + 2 * f, Vector3(0, 0.4, 0) * sc, 3, {"size": 0.22, "out": 2.0, "up": 2.6})
		_puff(root, PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 1.3, 0.5), 0.9, 0.45)
		_glints(root, 8 * f, Vector3(0, 0.6, 0), 0.8 * sc))
	return true


## Rock and crystal burst out of the far side.
func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	root.set_meta("form", E.form(rec))
	super(what, ev, u, target, root, rec)


func splinter(root: Node3D, way: Vector3, r: float, half: float) -> void:
	_gems(root, _spray(way, r, half), 0.4)
	_bits(root, 10, Vector3(0, 0.9, 0) + way * 0.5, int(root.get_meta("form", 1)), {"aim": way, "out": 5.0, "up": 1.6})
	_puff(root, [[Vector3(0, 0.6, 0) + way * 0.5, way * r * 0.8, 0.9, 0.0], [Vector3(0, 0.4, 0) + way, way * r * 0.6, 0.8, 0.04]], 0.5, 0.35)
