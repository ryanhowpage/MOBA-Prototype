extends FxKit
## Spall's effects: a miner's work. Violet nebula crystal, gold ore, rock dust
## and a drill that runs too hot. The light inside his rifle is GunShots'.

## Edge, body and heart of the seam's fire, and the glow of cut crystal.
const SEAM := ["C46A08", "FFC02E", "FFF6C8"]
const GLOW := ["5A22B0", "BE8CFF", "FBF4FF"]
const DEEP := Color("4A1C9C")
const PALE := Color("C08CFF")
const ROCK := Color("6E5F55")
const GOLD := Color("FFC83C")
const DUST := [Color("5A4C40"), Color("B8A48C")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/spall.gdshader")
	grounds = ["crystal_shot", "kickback", "hot_vein", "mother_lode"]
	shapes = ["crystal_round"]


static func _crystal(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), DEEP, PALE, pieces, life, 1.2)


## Slabs of rock with a vein of gold along the top.
static func _ore(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), ROCK, GOLD, RiseFx.ring(count, r, size, 0.55, delay), life, 1.0, 0.72)


static func _chips(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, opts := {}) -> void:
	TossFx.fling(root, TossFx.shard(), Color("6A34C4"), PALE, count, at, {"size": size, "out": out, "up": up, "life": 0.8, "heat": 1.1, "metal": 0.1, "rough": 0.15}.merged(opts, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"kickback":
			_ore(root, 6, 0.6 * sc, Vector3(0.45, 0.45, 0.5) * sc, 0.45)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.4 * sc, 0.95 * sc, 2.8, 0.4), 0.8, 0.55)
		"hot_vein":
			# The seam under him lights: rock splits and the heat comes up.
			_ore(root, 9, 0.95 * sc, Vector3(0.55, 0.65, 0.55) * sc, 0.8)
			FlameFx.light(root, SEAM, FlameFx.ring(8, 0.72 * sc, 0.8, 1.6 * sc), 0.6)
		"mother_lode":
			_crystal(root, RiseFx.ring(7, 0.75 * sc, Vector3(0.24, 0.9, 0.24) * sc, 0.45), 0.6)
			FlameFx.light(root, SEAM, FlameFx.ring(5, 0.5 * sc, 0.6, 1.0 * sc), 0.4)
		_:
			_crystal(root, RiseFx.ring(4, 0.55 * sc, Vector3(0.16, 0.5, 0.16) * sc, 0.6), 0.4)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(6, 0.4 * sc, 0.7 * sc, 2.0, 0.3), 0.6, 0.45)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not rec.ground in ["crystal_shot", "kickback"]:
		return
	var sc := AbilityFx._scale(u)
	var aim := AbilityFx.aim_dir(ev, u)
	if rec.ground == "crystal_shot":
		GunShots.at_muzzle(u, root, aim, Vector3(0, 1.0 * sc, 1.1), 0.06, func(f: Node3D) -> void:
			FlameFx.light(f, SEAM, [[Vector3.ZERO, 0.45, 0.9, 0.0, Vector3.BACK]], 0.16).mat.set_shader_parameter("lean", 0.0))
		return
	# Kickback: he lets the drill go off behind him and rides the kick.
	aim = -aim
	var blast := []
	for i in 5:
		var way := aim.rotated(Vector3.UP, (i - 2) * 0.28)
		blast.append([Vector3(0, 0.6 * sc, 0) + way * 0.2, 0.95, 1.7 - 0.25 * absf(i - 2), 0.02 * absf(i - 2), way])
	FlameFx.light(root, SEAM, blast, 0.45)
	var puffs := []
	for i in 6:
		var way := aim.rotated(Vector3.UP, (i - 2.5) * 0.24)
		puffs.append([way * 0.9 + Vector3(0, 0.4, 0), way * (4.0 + 1.5 * RiseFx.odd(i)) + Vector3(0, 0.6, 0), 1.1, 0.03 * i])
	PuffFx.burst(root, DUST[0], DUST[1], puffs, 0.8, 0.5)
	_chips(root, 9, Vector3(0, 0.6, 0) + aim * 0.9, 0.26, 4.0, 2.8, {"aim": aim})


## His boots plough the deck all the way.
func dash(u, _rec: Dictionary) -> bool:
	TrackFx.dash(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		PuffFx.burst(root, DUST[0], DUST[1], [[side * 0.3, side * 0.9 - way, 0.85, 0.0], [-side * 0.3, -side * 0.9 - way, 0.85, 0.03]], 0.7, 0.5)
		RiseFx.up(root, RiseFx.slab(), ROCK, GOLD, [[Transform3D(Basis(way, 0.5 if n % 2 == 0 else -0.5) * Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(0.4, 0.4, 0.5)), side * (0.35 if n % 2 == 0 else -0.35)), 0.0]], 0.5, 1.0, 0.72))
	return true


## Kickback leaves the drill hot: a lick of fire off his boots.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground != "kickback":
		return false
	FlameFx.light(root, SEAM, FlameFx.ring(6, 0.55 * sc, 0.45, 0.9 * sc), 0.45)
	return true


## Hot Seam: the vein keeps burning around his boots.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "hot_vein":
		return
	FlameFx.light(root, SEAM, FlameFx.ring(8, 0.72 * sc, 0.5, 0.6 * sc, 0.35), life * 1.5)
	_ore(root, 6, 0.85 * sc, Vector3(0.36, 0.34, 0.36) * sc, life, 0.5)


## Mother Lode coming up: the deck shakes, and points of crystal show.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var last := maxf(area.delay, 0.1)
	var buds := RiseFx.ring(9, r * 0.36, Vector3(0.3, 0.75, 0.3), 0.35) + RiseFx.ring(13, r * 0.7, Vector3(0.24, 0.5, 0.24), 0.5)
	for i in buds.size():
		buds[i][1] = last * 0.75 * i / buds.size()
	_crystal(tel, buds, last + 0.2)
	var dust := []
	for i in 3:
		for p: Array in PuffFx.disc(5, r * 0.7, r * 0.3, 0.4, last * 0.28 * i):
			dust.append(p)
	PuffFx.burst(tel, DUST[0], DUST[1], dust, 0.55, 0.35, {"rise": 0.7})


## The whole vein stands up at once.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_crystal(root, RiseFx.ring(6, r * 0.27, Vector3(r * 0.26, r * 0.85, r * 0.26), 0.35), 1.15)
	_crystal(root, RiseFx.ring(11, r * 0.58, Vector3(r * 0.19, r * 0.55, r * 0.19), 0.55, 0.05), 1.1)
	_ore(root, 13, r * 0.82, Vector3(r * 0.24, r * 0.26, r * 0.22), 1.0, 0.08)
	_chips(root, 16, Vector3(0, 0.6, 0), 0.42, 4.6, 5.8)
	TossFx.fling(root, TossFx.shard(), GOLD.darkened(0.2), GOLD, 14, Vector3(0, 0.5, 0), {"size": 0.3, "out": 4.0, "up": 5.0, "life": 0.9, "heat": 0.6, "metal": 0.6})
	RayFx.light(root, GLOW, [RayFx.column(Vector3(0, 0, -0.2), r * 0.75, r * 1.9)], 0.5, {"flow": -6.0, "tip": 0.9, "floor": r * 0.7, "power": 0.8})
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(12, r * 0.55, r * 0.55, 2.6, 0.8, 0.05), 0.95, 0.45)


## A crystal cut to a point, still hot from the drill.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var fly := RiftFx.turned(Vector3.BACK)
	_crystal(node, [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.55, w * 2.6, w * 0.55)), Vector3(0, 0, -w * 1.3)), 0.0]], 60.0)
	var back := Vector3.FORWARD
	RayFx.light(node, SEAM, [[Vector3(0, 0, w * 0.4), back * 3.2, w * 0.75, 0.0]], 60.0, {"flow": 10.0, "tip": 0.8, "taper": 0.8, "foot": 0.08})
	StrandFx.up(node, StrandFx.helix(3.0, 0.3), GLOW, [[Transform3D(RiftFx.turned(back) * Basis.from_scale(Vector3(w * 0.45, 2.6, w * 0.45)), Vector3(0, 0, w * 0.3)), 0.0, w * 0.22]], 60.0)
	TrackFx.shot(node, 1.5, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.18 if n % 2 == 0 else -0.18)
		_crystal(root, [[Transform3D(Basis(Vector3.UP.cross(way).normalized(), 0.5) * Basis.from_scale(Vector3(0.2, 0.5 + 0.25 * RiseFx.odd(n), 0.2)), side), 0.0]], 0.5), 0.7)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "crystal_shot":
		# It goes straight through and takes plating with it.
		var spikes := []
		for i in 5:
			var a := TAU * i / 5.0 + 0.5
			var way := Vector3(cos(a), sin(a) * 0.85 + 0.2, 0.15).normalized()
			spikes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.22, 0.75 + 0.3 * RiseFx.odd(i), 0.22) * sc), way * 0.15 * sc), 0.0])
		_crystal(root, spikes, 0.45)
		_chips(root, 9, Vector3.ZERO, 0.28 * sc, 3.6, 3.2, {"deck": -0.95 * sc})


## Fracture goes off on every shot, so it stays small: a splinter lodges and
## chips of plating fly.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var to: Vector3 = u.global_position - target.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.05 else Vector3.LEFT
	var at := Vector3(0, 1.0 * sc, 0) + to * 0.3 * sc
	_crystal(root, [[Transform3D(RiftFx.turned((to + Vector3(0, 0.35, 0)).normalized()) * Basis.from_scale(Vector3(0.18, 0.62, 0.18) * sc), at), 0.0],
		[Transform3D(RiftFx.turned((to + Vector3(0, 0.9, 0.5)).normalized()) * Basis.from_scale(Vector3(0.13, 0.42, 0.13) * sc), at), 0.02]], 0.45)
	_chips(root, 6, at, 0.2 * sc, 2.6, 2.6, {"life": 0.6})
	return true


## Hot Seam's splinters: the far side of the target blows out in crystal, as wide
## and as long as it hurts.
func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> void:
	if what != "splinter":
		return
	var way := Vector3(float(ev.get("px", 1.0)), 0, float(ev.get("pz", 0.0))).normalized()
	splinter(root, way, float(ev.get("r", 4.0)), deg_to_rad(float(ev.get("n", 60)) * 0.5))


func moment_life(_what: String) -> float:
	return 1.2


## Shards thrown out along `way`, `half` to each side, to `r` meters: pieces of
## [Transform3D, delay] for a crystal that lies along its flight.
static func _spray(way: Vector3, r: float, half: float) -> Array:
	var out := []
	for row in 3:
		var many := 2 + row * 2
		for i in many:
			var dir := way.rotated(Vector3.UP, lerpf(-half, half, (i + 0.5) / many))
			var long := r * 0.34
			out.append([Transform3D(RiftFx.turned((dir + Vector3(0, 0.16, 0)).normalized()) * Basis.from_scale(Vector3(0.16, long, 0.16)), dir * (r * (row + 1) / 3.0 - long) + Vector3(0, 0.75 - 0.2 * row, 0)), 0.04 * row])
	return out


func splinter(root: Node3D, way: Vector3, r: float, half: float) -> void:
	_crystal(root, _spray(way, r, half), 0.38)
	FlameFx.light(root, SEAM, [[Vector3(0, 0.9, 0), 0.5, 1.5, 0.0, way]], 0.25)
	_chips(root, 10, Vector3(0, 0.9, 0) + way * 0.5, 0.22, 5.0, 1.6, {"aim": way})
