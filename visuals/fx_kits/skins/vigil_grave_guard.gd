extends "res://visuals/fx_kits/vigil.gd"
## Grave Guard (Vigil): headstones stand up for her, ivy takes hold of whoever
## her stone blade finds, candles are lit wherever she makes a stand, and one
## far bell tolls for the last of it. Presentation only.

const Snow := preload("res://visuals/fx_kits/skins/stone_snow.gd")
const CANDLE := ["A8641A", "FFC46A", "FFF6DC"]
const GRAVE := [Color("5E645F"), Color("C2C6BA")]
const EARTH := [Color("4A443A"), Color("A89C86")]


static func _graves(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0, turn := 0.0) -> void:
	Snow.solid(root, [Snow.headstone()], RiseFx.ring(count, r, Vector3.ONE * tall, 0.1, delay, 0.25, turn), life, r + tall)


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), GRAVE[0], GRAVE[1], RiseFx.ring(count, r, size, 0.55, delay), life, 0.08, 0.85)


func _plates(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0, turn := 0.0) -> void:
	_graves(root, count, r, size.y, life, delay, turn)


static func _crumbs(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, BeltFx.rock(), GRAVE[0].lerp(GRAVE[1], 0.5), GRAVE[1], count, at, {"size": 0.22, "out": 3.2, "up": 3.6, "life": 0.8, "heat": 0.05, "metal": 0.0, "rough": 0.9}.merged(opts, true))


static func _earth(root: Node3D, count: int, r: float, size: float, out: float, delay := 0.0) -> void:
	PuffFx.burst(root, EARTH[0], EARTH[1], PuffFx.ring(count, r, size, out, 0.5, delay), 0.8, 0.5)


## A toll of the far bell: hoops of candle light rolling out.
static func _toll(root: Node3D, r: float, life := 0.8, count := 2) -> void:
	var hoops := []
	for i in count:
		hoops.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.25 + 0.2 * i, 0)), 0.16 * i, 0.24])
	StrandFx.up(root, StrandFx.hoop(), CANDLE, hoops, life, {"swell": Vector2(0.12, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"closing_gap":
			_slabs(root, 7, 0.75 * sc, Vector3(0.75, 0.7, 0.8) * sc, 0.5)
			_earth(root, 9, 0.4 * sc, 0.85 * sc, 2.4)
		"breakwater":
			_graves(root, 7, 1.15 * sc, 1.15 * sc, 0.95)
			_earth(root, 9, 0.9 * sc, 0.7 * sc, 1.4)
			Snow.candles(root, Snow.candle_ring(5, 0.72 * sc, 0.4 * sc, 0.1), 0.95)
		"let_it_take":
			_vigil(root, sc)
		"fixation":
			# Ivy winds up round her and a few candles catch.
			Snow.ivy(root, 18, 0.7 * sc, 1.7 * sc, 0.9)
			Snow.candles(root, Snow.candle_ring(5, 0.95 * sc, 0.42 * sc), 0.85)
		_:
			Snow.ivy(root, 12, 0.62 * sc, 1.0 * sc, 0.6, 1.1)
			StrokeFx.sweep(root, CANDLE, 2.8, 0.38, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.15 * sc, 0.4, 0.3), 0.0]], 0.35)


## Let It Take Me: the last post. A round of headstones, every candle lit, ivy
## over all of it, and the bell.
func _vigil(root: Node3D, sc: float) -> void:
	_graves(root, 8, 1.55 * sc, 1.35 * sc, 1.25, 0.03)
	Snow.candles(root, Snow.candle_ring(9, 1.05 * sc, 0.55 * sc, 0.08), 1.25)
	Snow.ivy(root, 26, 0.85 * sc, 2.0 * sc, 1.2, 2.2)
	_slabs(root, 9, 1.2 * sc, Vector3(0.6, 0.5, 0.6) * sc, 0.75)
	_earth(root, 14, 0.8 * sc, 1.2 * sc, 3.4)
	_toll(root, 3.2 * sc, 0.95, 3)
	RayFx.light(root, CANDLE, [RayFx.column(Vector3(0, 0, -0.45) * sc, 1.2 * sc, 4.2 * sc)], 0.7, {"flow": 1.5, "tip": 0.9, "taper": 0.3, "floor": 1.2 * sc, "power": 0.55})


## While it lasts the candles stay lit round her feet and the ivy holds on.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	if rec.ground == "breakwater":
		_graves(root, 5, 0.95 * sc, 0.62 * sc, life, 0.4)
		return
	if rec.ground != "let_it_take":
		return
	Snow.candles(root, Snow.candle_ring(8, 0.95 * sc, 0.4 * sc, 0.6), life)
	Snow.ivy(root, 14, 0.62 * sc, 0.95 * sc, life, 1.4, 0.4)
	StrandFx.up(root, StrandFx.hoop(), CANDLE, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.1, 0)), 0.5, 0.2]], life, {"spin": 0.6, "beads": 8.0, "bead_speed": 0.2, "taper": 0.0, "strength": 0.7})


## Close the Gap: a row of headstones goes in front of her, turning up earth.
func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if rec.ground != "closing_gap":
		return false
	var sc := AbilityFx._scale(u)
	var f := AbilityFx.Follow.new()
	f.target = u
	f.until_not_dashing = true
	f.max_time = 1.5
	f.face_motion = true
	f.linger = 0.1
	if AbilityFx.spawn_into_world(f, u.global_position):
		var wall := []
		for i in 3:
			var a := 0.72 * (i - 1)
			wall.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * (1.35 - 0.25 * absf(i - 1)) * sc), Vector3(sin(a), 0, cos(a)) * 0.95 * sc), 0.0])
		Snow.solid(f, [Snow.headstone()], wall, 60.0, 3.0, 0.08)
		StrokeFx.sweep(f, CANDLE, 2.4, 0.26, [[StrokeFx.at(Vector3(0, 0.6, 0) * sc, 1.4 * sc), 0.0]], 0.6)
	TrackFx.dash(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var torn := []
		for s in [-1.0, 1.0]:
			var odd := RiseFx.odd(n * 2 + int(s) + 1)
			torn.append([Transform3D(Basis(way, s * (0.4 + 0.5 * odd)) * Basis(Vector3.UP, atan2(way.x, way.z) + (odd - 0.5) * 1.4) * Basis.from_scale(Vector3(0.9, 0.4 + 0.4 * odd, 0.8)), side * s * (0.45 + 0.35 * odd)), 0.0])
		RiseFx.up(root, RiseFx.slab(), GRAVE[0], GRAVE[1], torn, 0.55, 0.08, 0.85)
		PuffFx.burst(root, EARTH[0], EARTH[1], [[side * 0.4, side * 1.2 - way, 0.9, 0.0], [-side * 0.4, -side * 1.2 - way, 0.9, 0.03]], 0.7, 0.45))
	return true


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	_slabs(root, 8, r * 0.5, Vector3(0.7, 0.6, 0.7), 0.7)
	_graves(root, clampi(int(r * 4.0), 7, 12), r * 0.82, 0.85, 0.85, 0.05)
	_earth(root, 11, r * 0.45, r * 0.6, 2.8)
	_crumbs(root, 12, Vector3(0, 0.4, 0))


## Shard Lash: she throws the stone sword, point first.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	PropFx.play(node, Snow.sword(), 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(HandShots.FORE * Basis(Vector3.UP, t * 9.0) * Basis.from_scale(Vector3(w * 1.5, 1.05, w * 1.5)), Vector3(0, 0, -0.45)))
	RayFx.light(node, CANDLE, [[Vector3(0, 0, 0.5), Vector3(0, 0, -2.4), w * 0.8, 0.0]], 60.0, {"flow": 8.0, "tip": 0.8, "taper": 0.6, "foot": 0.1, "power": 0.6})


## Ivy runs from her hand to the sword.
func tether(shot, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not AbilityFx._ok(shot.caster):
		return false
	var vine := Vine.new()
	vine.from = shot.caster
	vine.to = shot
	return AbilityFx.spawn_into_world(vine, shot.global_position)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var feet := Node3D.new()
	root.add_child(feet)
	feet.position.y = -1.0 * sc
	match rec.ground:
		"shard_lash":
			# It takes hold of the feet: that is the slow.
			Snow.ivy(feet, 20, 0.52 * sc, 1.0 * sc, 1.0, 2.0)
			_crumbs(root, 7, Vector3.ZERO, {"deck": -0.95 * sc})
		"breakwater":
			# A row of graves comes up behind the blow.
			var row := []
			for i in 7:
				var a := lerpf(-1.1, 1.1, i / 6.0) - PI / 2.0
				var out := Vector3(cos(a), 0, sin(a))
				row.append([Transform3D(Basis(Vector3.UP, -a + PI / 2.0) * Basis.from_scale(Vector3.ONE * (1.25 - 0.4 * absf(i - 3.0) / 3.0) * sc), out * 1.0 * sc), 0.02 * absf(i - 3.0)])
			Snow.solid(feet, [Snow.headstone()], row, 0.8, 3.0)
			_earth(feet, 8, 0.6 * sc, 0.8 * sc, 1.6)
			StrokeFx.sweep(root, CANDLE, 2.6, 0.42, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.35 * sc, 0.2), 0.0]], 0.4)
		"closing_gap":
			_crumbs(root, 8, Vector3.ZERO, {"deck": -0.95 * sc})
			_earth(feet, 6, 0.4 * sc, 0.6 * sc, 1.6)


## Fixation's hit: the blade goes through, and what it took comes back to her
## as candle light.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if str(ev.get("pe", "")) != "spellblade_hit":
		return false
	var sc := AbilityFx._scale(target)
	var chest := Vector3(0, 1.0 * sc, 0.05)
	PropFx.play(root, Snow.sword(), 1, 0.55, 3.0, func(_i: int, t: float) -> Transform3D:
		var drop := 1.0 - (1.0 - clampf(t / 0.1, 0.0, 1.0)) * (1.0 - clampf(t / 0.1, 0.0, 1.0))
		return Transform3D(Basis(Vector3.BACK, PI - 0.35) * Basis.from_scale(Vector3.ONE * 0.85 * sc * maxf(PropFx.pop(t, 0.55, 0.05, 0.15), 0.001)), Vector3(0.12, lerpf(2.6, 1.15, drop), -0.1) * sc))
	_crumbs(root, 10, chest, {"out": 3.6})
	Snow.ivy(root, 10, 0.5 * sc, 0.8 * sc, 0.8, 1.2)
	StrokeFx.sweep(root, CANDLE, 2.4, 0.46, [[StrokeFx.across(chest + Vector3(0, 0, 0.2), 1.35 * sc, 2.2), 0.0]], 0.35)
	if AbilityFx._ok(u):
		StrandFx.cord(target, u, 0.5, CANDLE, [], 0.24)
	return true


## She is a figure in the arch, and the arch is gone: dust falls, and the
## candles somebody left there burn on a moment.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_earth(root, 14, 0.8 * sc, 0.9 * sc, 1.4)
	_crumbs(root, 12, Vector3(0, 2.0, 0) * sc, {"out": 1.2, "up": 0.6, "size": 0.16, "ring": 0.6})
	Snow.candles(root, Snow.candle_ring(6, 0.85 * sc, 0.4 * sc), 1.45)
	_toll(root, 1.9 * sc, 0.9, 1)
	return true


## The candles going out are the model's own. A breath of smoke, one toll, and
## when she is gone her headstone stands in the ivy.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_earth(root, 8, 0.6 * sc, 0.7 * sc, 1.2, 0.5)
	MomentKit.later(root, 1.2, func() -> void: _toll(root, 2.2 * sc, 1.0, 2))
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		_earth(root, 12, 0.5 * sc, 0.9 * sc, 1.4)
		Snow.solid(root, [Snow.headstone()], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.25 * sc), Vector3.ZERO), 0.04]], 1.4, 2.0 * sc, 0.25)
		Snow.ivy(root, 12, 0.45 * sc, 0.7 * sc, 1.35, 1.0, 0.2)
		Snow.candles(root, [[Vector3(0.55, 0, 0.25) * sc, 0.4 * sc, 0.1], [Vector3(-0.55, 0, 0.3) * sc, 0.3 * sc, 0.15]], 1.35))
	return true


## Leaves on a runner from `from` to `to`, gone a moment after the shot is.
## Never drawn to or from anything the viewer can't see.
class Vine extends "res://visuals/fx_kits/vigil.gd".Lash:
	func _ready() -> void:
		super()
		multimesh.mesh = GrowFx.leaf()
		material_override = DarkRelay.hull_mat(Color("8C9E44"))
		material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		var runner := StrandFx.cord(from, to, 1.6, ["5C6E2C", "B4C468", "FAFFDC"], ["4A3E24", "8C8A48", "E8ECB0"], 0.3)
		if runner != null:
			runner.sag = 0.1
