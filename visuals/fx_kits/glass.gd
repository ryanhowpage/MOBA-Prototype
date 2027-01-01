extends FxKit
## Glass's effects: crystal grown out of phase, knives with their own echoes,
## and panes that hang in the air for a moment before they break.

## Glow, body and heart of light through the crystal.
const PRISM := ["C03A90", "FF9AD8", "FFFFFF"]
## The colors a white ray splits into.
const SPLIT := [["B8860F", "FFD65C", "FFFFFF"], ["C03A90", "FF8CD2", "FFFFFF"], ["6A2AC8", "C08CFF", "FFFFFF"]]
const DEEP := Color("A01E74")
const PALE := Color("FF9ADC")
## The echoes: where a knife might be instead.
const ECHO := Color("5226B4")
const FAINT := Color("C49AFF")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/glass.gdshader")
	grounds = ["phase_knife", "slipstream", "shatterpoint", "thousand_edges"]
	shapes = ["phase_blade", "edge_storm"]


static func _grow(root: Node3D, pieces: Array, life: float, low := DEEP) -> void:
	RiseFx.up(root, RiseFx.crystal(), low, PALE if low == DEEP else FAINT, pieces, life, 1.3)


static func _break(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, opts := {}) -> void:
	TossFx.fling(root, TossFx.shard(), Color("D84AA0"), PALE, count, at,
		{"size": size, "out": out, "up": up, "life": 0.85, "heat": 1.0, "metal": 0.2, "rough": 0.1}.merged(opts, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"slipstream":
			_grow(root, RiseFx.ring(5, 0.6 * sc, Vector3(0.24, 0.9, 0.2) * sc, 0.5), 0.45)
			_break(root, 6, Vector3(0, 0.8, 0) * sc, 0.26 * sc, 2.8, 2.6)
		"shatterpoint":
			_grow(root, RiseFx.ring(7, 0.65 * sc, Vector3(0.22, 1.1, 0.22) * sc, 0.25), 0.4)
		"thousand_edges":
			# Every blade in the air at once, points out.
			_grow(root, RiseFx.ring(10, 0.85 * sc, Vector3(0.2, 1.5, 0.12) * sc, 0.45), 0.7)
			_grow(root, RiseFx.ring(6, 0.5 * sc, Vector3(0.16, 1.9, 0.1) * sc, 0.2, 0.05), 0.65, ECHO)
			StrokeFx.sweep(root, PRISM, 4.2, 0.4, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.5 * sc, 0.0, 0.15), 0.0]], 0.4)
		_:
			_grow(root, RiseFx.ring(4, 0.5 * sc, Vector3(0.16, 0.7, 0.12) * sc, 0.5), 0.4)
			StrokeFx.sweep(root, PRISM, 2.6, 0.4, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 0.95 * sc, 0.6, 0.3), 0.0]], 0.3)


## Shatter: cracks run out under the feet before it goes.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	_grow(tel, RiseFx.ring(10, area.radius * 0.6, Vector3(0.2, 0.6, 0.2), 0.5), area.delay + 0.15)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_grow(root, RiseFx.ring(9, r * 0.45, Vector3(r * 0.17, r * 0.75, r * 0.14), 0.45), 0.6)
	_grow(root, RiseFx.ring(14, r * 0.80, Vector3(r * 0.13, r * 0.5, r * 0.11), 0.75, 0.05), 0.65, ECHO)
	_break(root, 26, Vector3(0, 0.7, 0), 0.42, 4.6, 5.2)
	StrokeFx.sweep(root, PRISM, 5.6, 0.22, [[StrokeFx.at(Vector3(0, 0.55, 0), r * 0.92), 0.02], [StrokeFx.at(Vector3(0, 1.0, 0), r * 0.7, 2.0, 0.0, true), 0.05]], 0.45)
	# One flash, split into its colors.
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		RayFx.light(root, SPLIT[i], [[Vector3(0, 0.6, 0), Vector3(cos(a) * r * 0.75, r * 0.65, sin(a) * r * 0.4 - 0.3), 0.32, 0.0], [Vector3(0, 0.6, 0), Vector3(-cos(a) * r * 0.6, r * 0.5, -sin(a) * r * 0.4), 0.2, 0.03]],
			0.35, {"taper": -0.6, "tip": 0.8, "boil": 0.4})


## Slipstream: a pane is left standing at every step, and breaks.
func dash(u, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.42 if n % 2 == 0 else -0.42) * sc
		var face := Basis(Vector3.UP, atan2(way.x, way.z) + (0.5 if n % 2 == 0 else -0.5))
		_grow(root, [[Transform3D(face * Basis.from_scale(Vector3(0.62, 1.75 + 0.3 * RiseFx.odd(n), 0.10) * sc), side), 0.0],
			[Transform3D(face * Basis(Vector3.BACK, 0.4) * Basis.from_scale(Vector3(0.34, 1.0, 0.08) * sc), side * 1.5), 0.04]], 0.42, DEEP if n % 2 == 0 else ECHO)
		_break(root, 5, side + Vector3(0, 0.9, 0), 0.26, 1.6, 2.0, {"delay": 0.32, "life": 0.55}), 0.95)
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.95 * sc, 0)
	f.until_not_dashing = true
	f.max_time = 1.5
	f.face_motion = true
	f.linger = 0.1
	if AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		RayFx.light(f, PRISM, [[Vector3(0.28, 0.25, 0) * sc, Vector3(0, 0, -2.2), 0.32, 0.0], [Vector3(-0.28, 0.1, 0) * sc, Vector3(0, 0, -2.2), 0.32, 0.0], [Vector3(0, -0.45, 0) * sc, Vector3(0, 0, -1.7), 0.28, 0.0]],
			60.0, {"flow": 12.0, "tip": 0.8, "taper": 0.8, "foot": 0.05})
	return true


## A knife half out of phase, with the places it might be instead; or a whole
## wall of them.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "edge_storm":
		_storm(node, w)
		return
	var fly := RiftFx.turned(Vector3.BACK)
	var blades := [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.75, w * 2.6, w * 0.22)), Vector3(0, 0, -w * 1.2)), 0.0]]
	_grow(node, blades, 60.0)
	var echoes := []
	for s in [-1.0, 1.0]:
		echoes.append([Transform3D(fly * Basis.from_scale(Vector3(w * 0.5, w * 2.0, w * 0.14)), Vector3(s * w * 0.55, 0.1 * s, -w * 2.0)), 0.0])
	_grow(node, echoes, 60.0, ECHO)
	RayFx.light(node, PRISM, [[Vector3(0, 0, w * 0.4), Vector3(0, 0, -3.0), w * 1.0, 0.0]], 60.0, {"flow": 10.0, "tip": 0.8, "taper": 0.8, "foot": 0.08})
	TrackFx.shot(node, 1.3, func(root: Node3D, _way: Vector3, _n: int) -> void:
		_break(root, 3, Vector3(0, 1.0, 0), 0.2, 0.9, 1.0, {"life": 0.6}), 0.8)


func _storm(node: Node3D, w: float) -> void:
	var fly := RiftFx.turned(Vector3.BACK)
	var near := []
	var far := []
	var tails := []
	var count := clampi(int(w * 10.0), 18, 36)
	for i in count:
		var x := ((i + 0.5) / count - 0.5) * w * 0.96
		var up := 0.75 * (RiseFx.odd(i * 5 + 1) - 0.45)
		var z := -1.9 * RiseFx.odd(i * 7 + 3) - absf(x) * 0.35
		var big := 0.75 + 0.6 * RiseFx.odd(i * 3)
		var way := Basis(Vector3.UP, (RiseFx.odd(i * 11) - 0.5) * 0.35) * Basis(Vector3.BACK, RiseFx.odd(i) * PI)
		(near if i % 3 != 0 else far).append([Transform3D(way * fly * Basis.from_scale(Vector3(0.28, 1.15, 0.09) * big), Vector3(x, up, z)), 0.0])
		if i % 3 == 0:
			tails.append([Vector3(x, up, z + 0.4), Vector3(0, 0, -2.4), 0.30 * big, 0.0])
	_grow(node, near, 60.0)
	_grow(node, far, 60.0, ECHO)
	RayFx.light(node, PRISM, tails, 60.0, {"flow": 12.0, "tip": 0.85, "taper": 0.8, "foot": 0.05})
	# It cuts the deck along both sides of its path.
	TrackFx.shot(node, 1.15, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var cuts := []
		for s in [-1.0, 1.0]:
			var lean := Basis(Vector3.UP.cross(way).normalized(), 0.55)
			cuts.append([Transform3D(lean * Basis.from_scale(Vector3(0.24, 0.65 + 0.4 * RiseFx.odd(n + int(s)), 0.16)), side * s * w * 0.42 * (0.6 + 0.4 * RiseFx.odd(n * 3 + int(s)))), 0.02])
		_grow(root, cuts, 0.55)
		_break(root, 3, Vector3(0, 0.6, 0), 0.24, 2.0, 2.4, {"ring": w * 0.3, "life": 0.6}), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var deck := {"deck": -0.95 * sc, "life": 0.7}
	if rec.ground == "shatterpoint":
		_break(root, 6, Vector3.ZERO, 0.26 * sc, 2.8, 2.6, deck)
		return
	# Crystal bursts out of the far side.
	var spikes := []
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var way := Vector3(cos(a), sin(a) * 0.85 + 0.2, 0.15).normalized()
		spikes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.2, 0.75 + 0.45 * RiseFx.odd(i), 0.14) * sc), way * 0.18 * sc), 0.01 * i])
	_grow(root, spikes, 0.45, DEEP if rec.ground == "phase_knife" else ECHO)
	_break(root, 9 if rec.ground == "thousand_edges" else 6, Vector3.ZERO, 0.28 * sc, 3.6, 3.2, deck)


## Refraction: the hit splits. Three colors fan out of the crystal in the
## target, and the time they carry goes back to Glass.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var away: Vector3 = target.global_position - u.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
	var chest := Vector3(0, 1.05 * sc, 0)
	for i in 3:
		var fan := away.rotated(Vector3.UP, (i - 1) * 0.55) + Vector3(0, 0.45 - 0.12 * i, 0)
		RayFx.light(root, SPLIT[i], [[chest, fan * 2.1 * sc, 0.55 * sc, 0.03 * i]], 0.5, {"taper": -0.9, "tip": 0.85, "boil": 0.3, "foot": 0.1})
	RayFx.light(root, PRISM, [[chest - away * 1.3 * sc, away * 1.35 * sc, 0.2 * sc, 0.0]], 0.35, {"boil": 0.2, "tip": 0.05})
	_grow(root, [[Transform3D(Basis(Vector3.BACK, 0.3) * Basis.from_scale(Vector3(0.34, 1.0, 0.28) * sc), chest - Vector3(-0.1, 0.45, 0.25) * sc), 0.0],
		[Transform3D(Basis(Vector3.BACK, -0.5) * Basis.from_scale(Vector3(0.24, 0.8, 0.2) * sc), chest + Vector3(0.1, -0.35, -0.25) * sc), 0.03]], 0.6)
	_break(root, 6, chest, 0.24 * sc, 2.8, 2.8)
	return true


# ---------------------------------------------- the knife that stays (GlassKit)

## Where it stuck: hers for as long as it stays, with a ring on the deck round it
## that shows how far pulling it out cuts.
func knife_look(z, rec: Dictionary) -> void:
	var floor_ := AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, rec.color, "phase_knife")
	AbilityFx.mark_zone(floor_, z.team, null)
	stuck(z, rec, z.dir if z.dir.length() > 0.05 else Vector3.RIGHT, z.left + 0.2)


## The knife itself for `life` seconds, thrown along `way`: the point is in, the
## rest stands out toward where she threw it from.
func stuck(root: Node3D, _rec: Dictionary, way: Vector3, life: float) -> void:
	var out := (Vector3(0, 0.75, 0) - way).normalized()
	_grow(root, [[Transform3D(RiftFx.turned(out) * Basis.from_scale(Vector3(0.36, 1.5, 0.14)), Vector3(0, 0.75, 0)), 0.0]], life)
	var side := way.cross(Vector3.UP)
	_grow(root, [[Transform3D(RiftFx.turned((out + side * 0.25).normalized()) * Basis.from_scale(Vector3(0.24, 1.2, 0.08)), Vector3(0, 0.75, 0) + side * 0.22), 0.05],
		[Transform3D(RiftFx.turned((out - side * 0.25).normalized()) * Basis.from_scale(Vector3(0.24, 1.2, 0.08)), Vector3(0, 0.75, 0) - side * 0.22), 0.05]], life, ECHO)


func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, rec: Dictionary) -> void:
	if what == "pull":
		pulled(root, rec, float(ev.get("r", 1.5)))


## Out it comes: one cut all the way round, as wide as it hurts.
func pulled(root: Node3D, _rec: Dictionary, r: float) -> void:
	StrokeFx.sweep(root, PRISM, 6.0, 0.24, [[StrokeFx.at(Vector3(0, 0.9, 0), r), 0.0], [StrokeFx.at(Vector3(0, 0.5, 0), r * 0.75, 2.2, 0.1, true), 0.04]], 0.35)
	_break(root, 14, Vector3(0, 0.9, 0), 0.3, 3.4, 3.4)
	RayFx.light(root, PRISM, [RayFx.column(Vector3.ZERO, r * 0.4, 2.6)], 0.3, {"floor": r * 0.6, "tip": 0.9})
