extends "res://visuals/fx_kits/vela.gd"
## Silk Road: her sails are painted silk, the wind carries gold star tiles, and
## she rides a carpet when she tacks.

const Desert := preload("res://visuals/fx_kits/skins/desert.gd")
const SILK := Color("E86FBE")
const THREAD := ["8A2A70", "F08CCB", "FFF0F8"]
const SHINE := {"glow": 1.5, "metal": 0.2}


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"heading":
			_ribbons(root, 0.6 * sc, 1.4 * sc, 0.5, 1.0)
			_tiles(root, 5, sc, 1.6)
		"two_sails":
			_ribbons(root, 1.0 * sc, 1.9 * sc, 0.8, 1.4)
			_mosaic(root, 1.35 * sc, 0.9)
		"zigzag":
			_ribbons(root, 0.7 * sc, 1.3 * sc, 0.5, 1.1)
			Desert.puff(root, 7, 0.5 * sc, 0.7 * sc, 1.8, 0.6)
		"sun_rays":
			_ribbons(root, 0.95 * sc, 2.0 * sc, 0.9, 1.6)
			_mosaic(root, 2.1 * sc, 1.2)
		"compass_rose":
			# Full Sail is ready: a gold star opens over the silk.
			sails(root, 0.0, 1.7 * sc, SILK, 0.8)
			Desert.show(root, Desert.tile(0), Vector3(0, 2.3, -0.5) * sc, 1.0 * sc, 0.7, PI * 0.5, SHINE)
			_tiles(root, 6, sc, 1.4)
		"small_sun":
			Desert.show(root, Desert.tile(0), Vector3(0, 1.9, -0.4) * sc, 0.8 * sc, 0.5, PI * 0.5, SHINE)
			Desert.fan(root, Vector3(0, 1.4 * sc, -0.3), 1.3 * sc, 8, 0.45)
		_:
			_ribbons(root, 0.7 * sc, 1.2 * sc, 0.6, 1.1)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var d := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	var turn := atan2(d.x, d.z)
	match rec.ground:
		"heading":
			sails(root, turn, 1.35 * sc, SILK, 0.55, 0.1)
			# Two long ribbons of silk unroll down the shot's path.
			var far := minf(float(ev.get("rng", 12.0)), 6.5)
			var lie := Basis(Quaternion(Vector3.UP, d))
			var path := []
			for i in 2:
				path.append([Transform3D(lie * Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.26, far * (1.0 - 0.15 * i), 0.26)), Vector3(0, 1.0, 0) + d * 0.9), 0.03 * i, 0.42])
			StrandFx.up(root, StrandFx.helix(1.4, 2.0), THREAD, path, 0.6, {"draw_time": 0.2, "wisp": 0.4, "spin": 5.0})
			PropFx.play(root, Desert.tile(0), 6, 0.75, far + 2.0, func(i: int, t: float) -> Transform3D:
				var up := PropFx.pop(t - 0.035 * i, 0.55, 0.08, 0.25)
				return Transform3D(Basis(Vector3.RIGHT, -0.7) * Basis(Vector3.BACK, t * 5.0) * Basis.from_scale(Vector3.ONE * maxf(0.42 * up, 0.001)), Vector3(0, 1.0 - 0.5 * t, 0) + d * (1.2 + (far - 1.2) * i / 6.0)), SHINE)
		"two_sails":
			sails(root, turn, 2.35 * sc, SILK, 1.0)
			_tiles(root, 12, sc, 2.8)
			Desert.toss(root, Desert.coin(), 9, Vector3(0, 1.0, 0) * sc, 2.4, 3.8, 0.4 * sc)
		"zigzag":
			_ride(u, turn, sc)
			var ride := AbilityFx.attach_root(u, 0.8)
			if ride != null:
				sails(ride, turn, 1.5 * sc, SILK, 0.65, 0.08)
		"sun_rays":
			var at := Vector3(0, 1.9, -1.0) * sc
			Desert.show(root, Desert.tile(0), at + Vector3(0, 0.3, 0), 2.1 * sc, 1.1, PI * 0.5, SHINE, 0.5 * sc)
			Desert.fan(root, at, 2.7 * sc, 16, 0.95, 0.15)
			sails(root, turn, 2.6 * sc, SILK, 1.2)
			_tiles(root, 16, sc, 3.2)
			var ride := AbilityFx.attach_root(u, float(ev.get("dur", 6.0)) + 0.5)
			if ride != null:
				var on := Caravan.new()
				on.rider = u
				on.left = float(ev.get("dur", 6.0))
				ride.add_child(on)


## Sail Shot going through someone: a star tile breaks on them and coins fly.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground != "heading":
		return
	Desert.fan(root, Vector3.ZERO, 1.0 * sc, 9, 0.35)
	for kind in 2:
		Desert.toss(root, Desert.tile(kind), 4, Vector3.ZERO, 2.4 + kind, 2.6, 0.30 * sc, 0.7, 0.0, SHINE)
	Desert.toss(root, Desert.coin(), 5, Vector3.ZERO, 1.8, 3.0, 0.4 * sc, 0.75)


## Tack: a carpet slides under her feet and flies the whole way with her, and
## star tiles are laid where she passed.
func _ride(u, turn: float, sc: float) -> void:
	var on := AbilityFx.attach_root(u, 0.7)
	if on != null:
		PropFx.play(on, Desert.carpet(), 1, 0.62, 3.0, func(_i: int, t: float) -> Transform3D:
			var up := PropFx.pop(t, 0.62, 0.07, 0.18)
			return Transform3D(Basis(Vector3.UP, turn - on.global_rotation.y) * Basis(Vector3.RIGHT, 0.10 * sin(t * 18.0)) * Basis.from_scale(Vector3(1.35, 1.0, 1.35 * maxf(up, 0.001)) * sc), Vector3(0, 0.16 + 0.04 * sin(t * 22.0), 0)), SHINE)
	TrackFx.dash(u, 0.6, func(at: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.32 if n % 2 == 0 else -0.32)
		PropFx.play(at, Desert.tile(n % 3), 1, 0.85, 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, n * 0.9) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * maxf(0.62 * sc * PropFx.pop(t, 0.85, 0.09, 0.35), 0.001)), side + Vector3(0, 0.08, 0)), SHINE)
		StrandFx.up(at, StrandFx.line(), THREAD, [[Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1, 1.5, 1)), Vector3(0, 0.7, 0) - way * 0.9 - side), 0.0, 0.34]], 0.55, {"wriggle": 0.14, "wriggle_size": 1.0, "wisp": 0.4})
		Desert.grains(at, 5, 0.3, 1.4, 0.5), 0.95)


## Her sails have shut over her like a tent and the coins have rolled out: the
## silk is drawn up into the air and the last coin falls over.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	# The model spills her coins and folds the sails over her first.
	MomentKit.later(root, Desert.HIDES - 0.1, func() -> void:
		_ribbons(root, 0.9 * sc, 2.4 * sc, 0.95, 0.9)
		_mosaic(root, 1.3 * sc, 1.1)
		_tiles(root, 9, sc, 1.8)
		Desert.puff(root, 8, 0.8 * sc, 0.9 * sc, 1.4, 0.9))
	return true


## The rolled carpet is already in the sky: silk and tiles come down after it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	RayFx.light(root, Desert.SUN, [RayFx.column(Vector3.ZERO, 1.1 * sc, 11.0)], 0.55, {"flow": -10.0, "floor": 1.2 * sc})
	StrandFx.up(root, StrandFx.helix(1.4, 0.8), THREAD, [[Transform3D(Basis.from_scale(Vector3(0.8, 5.0, 0.8) * sc)), 0.0, 0.42], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.8, 5.0, 0.8) * sc)), 0.06, 0.42]], 0.9, {"spin": 5.0, "climb": 2.5, "wisp": 0.5, "draw_time": 0.25})
	_mosaic(root, 1.4 * sc, 1.2)
	Desert.puff(root, 10, 0.7 * sc, 0.9 * sc, 2.2, 0.8)
	Desert.toss(root, Desert.coin(), 7, Vector3(0, 2.4, 0) * sc, 1.2, 0.6, 0.42 * sc, 1.1)
	return true


# ----------------------------------------------------------------- pieces

## Broad ribbons of silk winding up round a body, one gold among the rose.
static func _ribbons(root: Node3D, r: float, tall: float, life: float, turns: float) -> void:
	for i in 3:
		StrandFx.up(root, StrandFx.helix(turns, 1.2), Desert.SUN if i == 1 else THREAD,
				[[Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(r, tall * (0.75 + 0.2 * i), r)), Vector3(0, 0.05, 0)), 0.04 * i, 0.34]], life, {"spin": 5.0, "draw_time": life * 0.4, "wisp": 0.35})


## Star tiles of three colors thrown up around her.
static func _tiles(root: Node3D, count: int, sc: float, out: float) -> void:
	for kind in 3:
		Desert.toss(root, Desert.tile(kind), maxi(count / 3, 1), Vector3(0, 0.9 + 0.15 * kind, 0) * sc, out * (0.8 + 0.2 * kind), 3.4, 0.30 * sc, 0.95, 0.02 * kind, SHINE)


## A floor of star tiles that lays itself outward and is swept up again.
static func _mosaic(root: Node3D, r: float, life: float) -> void:
	for kind in 3:
		var count: int = [8, 8, 8][kind]
		var far: float = [0.52, 0.80, 1.0][kind] * r
		PropFx.play(root, Desert.tile(kind), count, life, r + 1.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * (i + 0.5 * kind) / count
			var up := PropFx.pop(t - 0.05 * kind - 0.008 * i, life - 0.1 * kind, 0.10, 0.3)
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * maxf(0.36 * r * up, 0.001)), Vector3(sin(a) * far, 0.06, cos(a) * far)), SHINE)


## Solar Sail while it lasts: star tiles go round her feet and gold dust lifts
## off them. It ends with the buff.
class Caravan extends Node3D:
	var rider: Node3D
	var left := 6.0
	var _t := 0.0
	var _on := 0.0
	var _motes: CPUParticles3D
	var _ring: PropFx.Props

	func _ready() -> void:
		_ring = PropFx.play(self, Desert.tile(0), 8, 600.0, 2.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 8.0 + 1.4 * t
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -1.0) * Basis.from_scale(Vector3.ONE * maxf(0.30 * _on, 0.001)), Vector3(sin(a) * 0.85, 0.22 + 0.05 * sin(t * 3.0 + i), cos(a) * 0.85)), SHINE)
		_motes = AbilityFx.particles(self, {"tex": "spark", "col": Color(1.6, 1.2, 0.5, 1.0), "ring": [0.3, 0.8], "pos": Vector3(0, 0.1, 0), "amount": 14,
			"life": 1.0, "speed": 1.3, "dir": Vector3.UP, "spread": 8.0, "size": 0.09})

	func _process(delta: float) -> void:
		_t += delta
		var on: bool = AbilityFx._ok(rider) and rider.get("alive") == true
		left = left - delta if on else 0.0
		_on = clampf(minf(_t / 0.4, left / 0.4), 0.0, 1.0)
		if left <= 0.0:
			_motes.emitting = false
			_ring.visible = false
			set_process(false)
