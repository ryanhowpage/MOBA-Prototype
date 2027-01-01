extends "res://visuals/fx_kits/lagrange.gd"
## Balancing Stones (Lagrange): a garden of river stones over still water.
## Cairns are set stone by stone while an ability winds up, fall when it lands,
## and slow green rings run out over the water. Presentation only.

const Snow := preload("res://visuals/fx_kits/skins/stone_snow.gd")
const WATER := [Color("4A6E62"), Color("B9D8B0"), Color("F6FFE6")]
const RING := ["5E7A2A", "C4E07E", "FBFFE6"]
const MIST := [Color("8E9C90"), Color("EAF0E0")]


static func _flat(r: float, up: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, up, 0))


## Rings on the water, one after the other.
func _ripples(root: Node3D, r: float, count := 3, life := 0.9, wait := 0.16, out := true) -> void:
	var hoops := []
	for i in count:
		hoops.append([_flat(r, 0.08 + 0.02 * i), wait * i, 0.2])
	StrandFx.up(root, StrandFx.hoop(), RING, hoops, life, {"swell": Vector2(0.1, 1.0) if out else Vector2(1.0, 0.1), "taper": 0.0})


static func _stones(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0, lean := 0.0) -> void:
	Snow.stones(root, RiseFx.ring(count, r, Vector3.ONE * size, lean, delay, 0.35), life, r + size)


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, lean := 0.6, delay := 0.0) -> void:
	_stones(root, count, r, maxf(size.x, size.y) * 0.95, life, delay, lean * 0.5)


## Where Lagrange's clamps come up, a small cairn does. (Held Fast keeps them
## standing, so this one is a plain set of pieces.)
func _clamps(root: Node3D, count: int, r: float, size: Vector3, life: float, _lean := -0.15) -> RiseFx.Pieces:
	SkinKit.painting = null
	var all := []
	for p: Array in RiseFx.ring(count, r, Vector3.ONE, 0.0, 0.0, 0.0):
		var y := 0.0
		for i in 3:
			var w := size.x * [0.95, 0.68, 0.44][i] as float
			all.append([Transform3D(Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3(w, w * 0.8, w)), p[0].origin + Vector3(0, y, 0)), 0.05 * i])
			y += w * 0.36
	return RiseFx.up(root, Snow.river(0), Color("8E9A90"), Color("E4E6D6"), all, life, 0.06)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"lagrange_point":
			_ripples(root, 1.5 * sc, 2, 0.6)
			_stones(root, 6, 0.8 * sc, 0.42 * sc, 0.6)
		"co_orbit":
			_ripples(root, 1.4 * sc, 3, 0.8)
			_lift(root, 7, 0.95 * sc, 0.34 * sc, 0.95, 1.7 * sc)
		"mooring":
			_stones(root, 7, 0.7 * sc, 0.5 * sc, 0.55, 0.0, 0.3)
			TideFx.wave(root, WATER, 0.3 * sc, 1.4 * sc, 0.4 * sc, 0.55, {"thick": 0.7})
		"transfer_ring":
			# She sets herself: cairns rise round her while the water circles.
			var all := []
			for i in 7:
				var a := TAU * i / 7.0 + 0.2
				all.append_array(Snow.cairn(Vector3(cos(a), 0, sin(a)) * 1.25 * sc, 5 if sin(a) < 0.4 else 3, 0.52 * sc, 0.06 * i, 0.16))
			Snow.stones(root, all, 1.55, 3.0 * sc)
			_ripples(root, 2.2 * sc, 5, 1.0, 0.24)
			_lift(root, 9, 0.85 * sc, 0.3 * sc, 1.5, 2.6 * sc)
		_:
			_ripples(root, 1.2 * sc, 2, 0.7)
			_stones(root, 5, 0.8 * sc, 0.4 * sc, 0.75)


## Stones that lift off the deck and hang turning in the air, `high` up.
static func _lift(root: Node3D, count: int, r: float, size: float, life: float, high: float) -> void:
	for k in 3:
		var mine := range(k, count, 3)
		PropFx.play(root, Snow.river(k), mine.size(), life, high + r, func(i: int, t: float) -> Transform3D:
			var n: int = mine[i]
			var a := TAU * n / count + t * 0.7
			var up := smoothstep(0.0, life * 0.7, t - 0.03 * n) * high * (0.35 + 0.65 * RiseFx.odd(n * 3))
			return Transform3D(Basis(Vector3.UP, a * 2.0) * Basis(Vector3.RIGHT, 0.2 * sin(t * 3.0 + n)) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life) * size, 0.001)), Vector3(cos(a) * r, up, sin(a) * r)))


## Lock Point: a cairn is set in the middle, stone by stone, the rings on the
## water running in toward it. Transfer Orbit: small cairns light the edge one
## by one, and the biggest stone of all comes down.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	if rec.ground == "transfer_ring":
		var edge := []
		for i in 12:
			var a := TAU * i / 12.0
			edge.append_array(Snow.cairn(Vector3(cos(a), 0, sin(a)) * r * 0.86, 3, 0.55, wait * 0.55 * i / 12.0, 0.06))
		Snow.stones(tel, edge, wait + 0.15, r + 1.0)
		var rings := []
		for i in maxi(int(wait / 0.35), 2):
			rings.append([_flat(r * 0.84, 0.1), 0.35 * i, 0.24])
		StrandFx.up(tel, StrandFx.hoop(), RING, rings, 1.1, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
		# Five great stones hang over the ring as specks, then fall at the last.
		_great(tel, r, wait + 0.05, func(t: float) -> float: return 13.0 * clampf((wait - t) / 0.4, 0.0, 1.0))
		return
	_ripples(tel, r * 0.85, 4, wait * 0.55, wait * 0.15, false)
	Snow.stones(tel, Snow.cairn(Vector3.ZERO, 5, 0.85, 0.0, wait * 0.15), wait + 0.1, 3.0)
	# The stones round it slide in as the point takes hold.
	PropFx.play(tel, Snow.river(1), 9, wait + 0.05, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 9.0 + 0.5 * t / wait
		var k := clampf(t / wait, 0.0, 1.0)
		var far := r * lerpf(0.86, 0.5, k * k)
		return Transform3D(Basis(Vector3.UP, a * 3.0) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t - 0.02 * i, wait * 2.0) * (0.36 + 0.16 * RiseFx.odd(i)), 0.001)), Vector3(cos(a) * far, 0.0, sin(a) * far)))


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	if rec.ground == "transfer_ring":
		# The great stones stand where they fell and she is among them; the pond
		# jumps out from under.
		_great(root, r, 1.2, func(t: float) -> float: return -4.0 * maxf(t - 0.95, 0.0))
		TideFx.wave(root, WATER, r * 0.45, r * 0.95, 1.3, 0.8, {"thick": 0.8})
		_stones(root, 14, r * 0.68, 0.85, 1.1, 0.04, 0.35)
		_stones(root, 18, r * 0.88, 0.6, 1.0, 0.1, 0.3)
		_ripples(root, r * 0.96, 3, 0.9, 0.14)
		PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(16, r * 0.6, r * 0.32, 4.0, 1.0, 0.05), 1.0, 0.5)
		TossFx.fling(root, BeltFx.rock(), Color("9AA6A0"), Color("E8E6DC"), 20, Vector3(0, 0.4, 0), {"size": 0.34, "out": 6.0, "up": 6.5, "life": 1.0, "heat": 0.05, "ring": r * 0.3, "metal": 0.0, "rough": 0.8})
		return
	# The cairn goes over: every stone of it rolls out as far as the ring.
	_topple(root, 14, r * 0.85, 0.5, 0.95)
	TideFx.wave(root, WATER, r * 0.9, r * 0.2, 0.7, 0.4, {"thick": 0.7})
	_ripples(root, r * 0.94, 3, 0.7, 0.12)
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(10, r * 0.55, r * 0.4, 1.8, 0.7), 0.7, 0.45)


## Transfer Orbit's five stones round the middle, `high` (a function of the
## time) off the deck.
static func _great(root: Node3D, r: float, life: float, high: Callable) -> void:
	for k in 3:
		var mine := range(k, 5, 3)
		PropFx.play(root, Snow.river(k), mine.size(), life, 16.0, func(i: int, t: float) -> Transform3D:
			var n: int = mine[i]
			var a := TAU * n / 5.0 + 0.3
			var y: float = high.call(t)
			var big := r * 0.42 * (1.0 if y < 6.0 else 0.5)
			return Transform3D(Basis(Vector3.UP, a * 2.0) * Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3(big, big * 1.15, big)), Vector3(cos(a) * r * 0.52, y, sin(a) * r * 0.52)))


## A stack falling over: each stone drops from its place, rolls out up to `r`
## and lies still.
static func _topple(root: Node3D, count: int, r: float, size: float, life: float) -> void:
	for k in 3:
		var mine := range(k, count, 3)
		PropFx.play(root, Snow.river(k), mine.size(), life, r + 2.0, func(i: int, t: float) -> Transform3D:
			var n: int = mine[i]
			var a := n * 2.39996
			var u := clampf(t / 0.42, 0.0, 1.0)
			var far := r * sqrt((n + 0.7) / count) * (1.0 - (1.0 - u) * (1.0 - u))
			var y := maxf((0.35 + 1.5 * float(n) / count) * (1.0 - u * u * 1.6), 0.0)
			var big := size * (0.6 + 0.7 * RiseFx.odd(n * 3)) * clampf((life - t) / 0.2, 0.0, 1.0)
			return Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), -u * TAU) * Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), Vector3(cos(a) * far, y + 0.02, sin(a) * far)))


## Co-Orbit: three stones circle whoever is shielded, a green ring under each
## pass, for as long as the shield can hold.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	if rec.ground != "co_orbit":
		Snow.stones(root, RiseFx.ring(6, 0.95 * sc, Vector3.ONE * 0.5 * sc, 0.0), 0.9, 2.0 * sc)
		_ripples(root, 1.3 * sc, 2, 0.7)
		return true
	var own: bool = rec.get("cue", "") == "buffed"
	var life := 2.0 if own else 3.0
	if not own and _ok_kit(src):
		life = src.abilities["W"].duration
	var stay := AbilityFx.attach_root(u, life) if own else OrbitFx.wear(u, "CoOrbitShield", life, true)
	if stay == null:
		return true
	var count := 3 if own else 7
	for k in 3:
		var mine := range(k, count, 3)
		PropFx.play(stay, Snow.river(k), mine.size(), life, 2.6 * sc, func(i: int, t: float) -> Transform3D:
			var n: int = mine[i]
			var a := -TAU * n / count - t * 1.5
			var far := 1.05 * sc * lerpf(1.7, 1.0, smoothstep(0.0, 0.35, t))
			var y := (1.0 + 0.45 * sin(a + 0.8) + 0.07 * sin(t * 2.4 + n)) * sc
			return Transform3D(Basis(Vector3.UP, a * 2.0) * Basis(Vector3.RIGHT, 0.25 * sin(t * 1.7 + n)) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life, 0.2, 0.25) * (0.36 + 0.14 * RiseFx.odd(n * 5)) * sc, 0.001)), Vector3(cos(a) * far, y, sin(a) * far)))
	StrandFx.up(stay, StrandFx.hoop(), RING, [[Transform3D(Basis(Vector3.RIGHT, 0.42) * Basis.from_scale(Vector3.ONE * 1.05 * sc), Vector3(0, 1.0 * sc, 0)), 0.05, 0.16 * sc], [_flat(0.95 * sc, 0.12), 0.1, 0.16 * sc]], life, {"spin": 0.8, "beads": 3.0, "bead_speed": 0.5, "taper": 0.0, "strength": 0.8})
	return true


## Mooring Line: a green cord runs out to a cairn that sets itself on the spot.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "mooring":
		return
	var from: Vector3 = u.global_position
	var to := Vector3(ev.get("px", from.x) - from.x, 0, ev.get("pz", from.z) - from.z)
	var far := clampf(to.length(), 1.0, float(ev.get("rng", 7.0)))
	var dest := AbilityFx.cast_landing(ev, Vector3(from.x, 0, from.z) + AbilityFx.aim_dir(ev, u) * far)
	far = Game.flat_dist(from, dest)
	if not Game.viewer_sees_landing(u.team, dest):
		return
	var spot := AbilityFx.spawn_root(dest, 1.2)
	if spot == null:
		return
	var cable := StrandFx.cord(u, spot, 0.2 + far / 20.0, RING, ["4A5A3A", "A8BC88", "F6FFE6"], 0.34)
	if cable != null:
		cable.to_up = 0.25
	Snow.stones(spot, Snow.cairn(Vector3(0, 0, -0.55), 5, 0.72, 0.0, 0.03) + RiseFx.ring(7, 0.95, Vector3.ONE * 0.45, 0.2, 0.08), 1.0, 3.0)
	_ripples(spot, 1.5, 3, 0.8, 0.12)
	_mist(spot, 0.6)


static func _mist(root: Node3D, r: float) -> void:
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(7, r, 0.7, 2.0, 0.5, 0.05), 0.7, 0.45)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var big: bool = rec.ground in ["transfer_ring", "mooring", "lagrange_point"]
	TossFx.fling(root, BeltFx.rock(), Color("9AA6A0"), Color("E8E6DC"), 9 if big else 5, Vector3.ZERO, {"size": 0.24 * sc, "out": 3.0, "up": 3.4, "life": 0.7, "heat": 0.05, "deck": -0.95 * sc, "metal": 0.0, "rough": 0.8})
	StrandFx.up(root, StrandFx.hoop(), RING, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3.ZERO), 0.0, 0.2]], 0.35, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


## The last stone has gone up: the pond it left closes with three slow rings.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_ripples(root, 1.9 * sc, 4, 1.1, 0.2)
	_mist(root, 0.5 * sc)
	Snow.stones(root, Snow.cairn(Vector3.ZERO, 3, 0.34 * sc, 0.1, 0.12), 1.5, 2.0)
	return true


## Dust where the stones hit (1.09 s) and rings rolling out from it. When they
## are gone a few are left, balanced again.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for i in 3:
		PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(6, (0.4 + 0.25 * i) * sc, 0.7 * sc, 1.5, 0.4, 1.04 + 0.1 * i), 0.8, 0.4)
	MomentKit.later(root, 1.09, func() -> void: _ripples(root, 1.7 * sc, 2, 1.0, 0.22))
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		_ripples(root, 1.6 * sc, 3, 1.0, 0.2)
		Snow.stones(root, Snow.cairn(Vector3.ZERO, 4, 0.6 * sc, 0.25, 0.1), 1.6, 2.0))
	return true
