class_name BaseYard
extends Node3D
## One base's service yard (BaseLife): a platform off the rim wall with a
## landing pad, where a shuttle sets down, a crane lifts its crates onto a
## cart, the cart drives them into a shed on the wall, and the crew
## guides, welds and keeps count. Then the shuttle leaves and the next comes.
##
## Its own space: +x points away from the map, `flip` x +z toward the bottom
## of the screen, and y = 0 is the match's floor. pose(t) puts everything where
## it is at second `t`; nothing is kept between frames, so a yard that was off
## screen needs no catching up.

## The platform along the wall, out from it, and its top.
const LONG := 12.5
const DEEP := 10.6
const TOP := -0.35
## The pad's middle and the ship's height when it stands on it.
const PAD := Vector2(6.9, 1.9)
## The crane: its mast, its jib's height, and where the cart is loaded.
const MAST := Vector2(4.6, -4.0)
const JIB_Y := 4.6
const LOAD := Vector2(3.1, 0.6)
const HATCH := Vector2(1.1, -1.7)
## One ship's visit: it arrives, is unloaded in LIFTS lifts of LIFT seconds,
## leaves, and the pad is empty until the next.
const ARRIVE := 9.0
const LIFT := 11.0
const LIFTS := 2
const LEAVE := 9.0
const GAP := 5.0
const ROUND := ARRIVE + LIFT * LIFTS + LEAVE + GAP
const SIGNALLER := Vector2(3.4, 4.9)

var team := 0
## Seconds its clock is ahead, so the yards aren't in step.
var start := 0.0
var flip := 1.0
## Its middle on the map, for what is on screen.
var middle := Vector3.ZERO

var _ship: MeshInstance3D
var _jets: MeshInstance3D
var _jib: Node3D
var _hook: Node3D
var _cable: MeshInstance3D
var _lifted: MeshInstance3D
var _cart: Node3D
var _carried: MeshInstance3D
var _bodies: MultiMesh
var _arms: MultiMesh
var _spark: MeshInstance3D
## When the yard shut down for good (its team was knocked out), on its clock.
var _shut := INF


func at(p: Vector2, y := TOP) -> Vector3:
	return Vector3(p.x, y, p.y * flip)


func build(th: Dictionary, paint: Material) -> void:
	middle = transform * at(Vector2(DEEP * 0.5, 0.0))
	_part("Platform", _platform(th), paint, self)
	_ship = _part("Shuttle", shuttle(th), paint, self, true)
	_jets = _part("Jets", _flames(), _glow_material(), _ship)
	_jib = _pivot(at(MAST, 0.0), self)
	_part("Jib", _jib_mesh(th), paint, _jib)
	_hook = _pivot(Vector3.ZERO, _jib)
	_part("Hook", _hook_mesh(th), paint, _hook)
	var crate := _crate(th)
	_lifted = _part("LiftedCrate", crate, paint, _hook, true)
	_lifted.position.y = -1.15
	_cable = _part("Cable", _cable_mesh(th), paint, _jib)
	_cart = _pivot(at(LOAD), self)
	_part("Cart", _cart_mesh(th), paint, _cart, true)
	_carried = _part("CartCrate", crate, paint, _cart, true)
	_carried.position = Vector3(0, 0.42, -0.35)
	_bodies = _crowd("Crew", _body(th), 4, paint)
	_arms = _crowd("CrewArms", _arm(th), 8, paint)
	_spark = _part("Weld", _star(), _glow_material(), self)
	_spark.position = at(Vector2(9.0, -3.2), TOP + 0.75)
	pose(0.0)


func _pivot(p: Vector3, under: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = p
	under.add_child(n)
	return n


func _part(nm: String, mesh: Mesh, mat: Material, under: Node3D, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(mi)
	return mi


func _crowd(nm: String, mesh: Mesh, count: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.custom_aabb = AABB(Vector3(0, TOP, -LONG * 0.5), Vector3(DEEP, 3.0, LONG))
	add_child(mmi)
	return mm


# --- What happens when ---------------------------------------------------------

## Puts everything where it is at second `now` of BaseLife's clock.
func pose(now: float) -> void:
	var t := now + start
	if not Game.is_eliminated(team):
		# Also when a replay goes back to before the team fell.
		_shut = INF
	elif _shut == INF:
		_shut = t
	# A dead yard: the crane and the cart stop where they were, everyone is gone.
	var dead := t >= _shut
	t = minf(t, _shut)
	var visit := floori(t / ROUND)
	var s := t - visit * ROUND
	var ship := ship_at(s)
	_ship.visible = ship.here and not dead
	if _ship.visible:
		_ship.transform = ship.place
		_jets.scale = Vector3(1.0, 1.0, 1.0) * maxf(0.01, ship.thrust * (0.85 + 0.15 * sin(now * 41.0)))
		_jets.visible = ship.thrust > 0.02
	var crane := crane_at(s)
	_jib.rotation.y = crane.turn
	_hook.position = Vector3(crane.reach, JIB_Y - 0.35 - crane.drop, 0.0)
	_cable.position = Vector3(crane.reach, JIB_Y - 0.35, 0.0)
	_cable.scale.y = maxf(crane.drop, 0.05)
	_lifted.visible = crane.loaded
	var cart := cart_at(s)
	_cart.position = cart.place
	_cart.rotation.y = cart.turn
	_carried.visible = cart.loaded
	_spark.visible = not dead and fposmod(now + start, 7.0) < 4.2
	if _spark.visible:
		var beat := floorf(now * 20.0)
		_spark.scale = Vector3.ONE * (0.35 + 0.75 * fposmod(sin(beat * 12.9898) * 43758.5453, 1.0))
		_spark.rotation.y = beat * 1.7
	_crew(s, now, ship, dead)


## Where on the map its shuttle is at second `now` (the yard when it is away).
func ship_spot(now: float) -> Vector3:
	var ship := ship_at(fposmod(now + start, ROUND))
	return transform * (ship.place as Transform3D).origin if ship.here else middle


## The shuttle at second `s` of a visit: whether it is there, where, and how
## hard its jets burn (0 to 1).
func ship_at(s: float) -> Dictionary:
	var down := at(PAD)
	var over := down + Vector3.UP * 2.4
	var nose := PI if flip < 0.0 else 0.0
	var leaves := ARRIVE + LIFT * LIFTS
	if s < ARRIVE:
		var k := ease(minf(s / (ARRIVE - 2.0), 1.0), 0.45)
		var from := at(Vector2(PAD.x + 30.0, PAD.y - 26.0), -12.0)
		var bend := at(Vector2(PAD.x + 5.0, PAD.y - 15.0), 1.5)
		var sink := smoothstep(ARRIVE - 2.2, ARRIVE - 0.2, s)
		return {"here": true, "thrust": 1.0 - smoothstep(ARRIVE - 0.6, ARRIVE, s) , "place": _flying(from, bend, over, k, nose, -1.0, over.lerp(down, sink) - over)}
	if s < leaves:
		return {"here": true, "thrust": 0.0, "place": Transform3D(Basis(Vector3.UP, nose), down)}
	if s < leaves + LEAVE:
		var q := s - leaves
		var k := pow(clampf((q - 1.6) / (LEAVE - 1.6), 0.0, 1.0), 2.0)
		var to := at(Vector2(PAD.x + 34.0, PAD.y + 32.0), -13.0)
		var bend := at(Vector2(PAD.x + 3.0, PAD.y + 16.0), 2.5)
		var rise := smoothstep(0.3, 2.3, q)
		return {"here": true, "thrust": smoothstep(0.0, 0.5, q), "place": _flying(over, bend, to, k, nose, 1.0, down.lerp(over, rise) - over)}
	return {"here": false, "thrust": 0.0, "place": Transform3D(Basis(), at(PAD, -40.0))}


## On the arc a, b, c at `k`, nose along it far from the pad and along the pad
## near it, leaning into the turn. `lift` moves it up or down from the arc.
func _flying(a: Vector3, b: Vector3, c: Vector3, k: float, nose: float, way: float, lift: Vector3) -> Transform3D:
	var p := a.lerp(b, k).lerp(b.lerp(c, k), k)
	var v := (b - a).lerp(c - b, k)
	var near := smoothstep(0.55, 1.0, k if way < 0.0 else 1.0 - k)
	var turn := lerp_angle(atan2(v.x, v.z), nose, near)
	var lean := 0.22 * sin(PI * k) * flip * way
	return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, lean), p + lift)


## The crane: its turn, how far out the hook hangs, how far down, and whether
## a crate is on it. Each lift goes to the ship, down, up, to the cart, down, up.
func crane_at(s: float) -> Dictionary:
	var to_ship := _aim(PAD + Vector2(0.0, -0.7))
	var to_cart := _aim(LOAD + Vector2(0.0, 0.0))
	var work := s - ARRIVE
	if work < 0.0 or work >= LIFT * LIFTS:
		# Waiting over the cart's place, swaying a little.
		return {"turn": to_cart.x + 0.05 * sin(s * 0.5), "reach": to_cart.y, "drop": 1.0, "loaded": false}
	var q := fposmod(work, LIFT)
	var there := smoothstep(0.2, 2.6, q) * (1.0 - smoothstep(5.4, 8.0, q))
	var low := smoothstep(2.6, 3.8, q) * (1.0 - smoothstep(4.2, 5.4, q))
	var set_down := smoothstep(8.0, 9.2, q) * (1.0 - smoothstep(9.6, 10.8, q))
	# Down to the ship's bed (1.2 m up) and the cart's (0.4 m up).
	var drop := 1.0 + low * (JIB_Y - TOP - 3.7) + set_down * (JIB_Y - TOP - 2.95)
	return {"turn": lerp_angle(to_cart.x, to_ship.x, there), "reach": lerpf(to_cart.y, to_ship.y, there), "drop": drop,
		"loaded": q > 4.0 and q < 9.4}


## The crane's turn and reach to a spot on the platform.
func _aim(p: Vector2) -> Vector2:
	var d := Vector2(p.x - MAST.x, (p.y - MAST.y) * flip)
	return Vector2(-d.angle(), d.length())


## The cart: it takes each crate into the shed and comes back empty.
func cart_at(s: float) -> Dictionary:
	var q := INF
	var work := s - ARRIVE - 9.4
	if work >= 0.0:
		q = fposmod(work, LIFT) if work < LIFT * LIFTS else INF
	if q > 8.6:
		return {"place": at(LOAD), "turn": _heading(Vector2(0, -1)), "loaded": false}
	# Ahead to the turn, and in; then backward out again.
	var corner := Vector2(LOAD.x, HATCH.y)
	var in_k := smoothstep(0.6, 3.8, q) * (1.0 - smoothstep(5.0, 8.4, q))
	var first := LOAD.distance_to(corner)
	var all := first + corner.distance_to(HATCH)
	var d := in_k * all
	var p := LOAD.move_toward(corner, d) if d < first else corner.move_toward(HATCH, d - first)
	var turned := smoothstep(first - 1.1, first + 0.6, d)
	return {"place": at(p), "turn": lerp_angle(_heading(Vector2(0, -1)), _heading(Vector2(-1, 0)), turned), "loaded": q < 4.4}


func _heading(d: Vector2) -> float:
	return atan2(d.x, d.y * flip)


## The crew: 0 guides the ship in and out with light wands, 1 keeps count by
## the crates, 2 stands at the fuel pump, 3 watches the crane.
func _crew(s: float, now: float, ship: Dictionary, dead: bool) -> void:
	var places := [SIGNALLER, Vector2(7.6, -4.7), Vector2(10.0, 4.6), Vector2(1.6, 3.2)]
	var faces := [PAD, Vector2(8.6, -5.4), PAD, MAST]
	var guiding: float = ship.thrust if ship.here else 0.0
	for i in 4:
		var d: Vector2 = faces[i] - places[i]
		var turn := _heading(d) + 0.14 * sin(now * 0.6 + i * 2.1) * (1.0 - guiding)
		var size := Vector3.ZERO if dead else Vector3.ONE
		var body := Transform3D(Basis(Vector3.UP, turn).scaled(size), at(places[i]) + Vector3.UP * 0.008 * sin(now * 1.7 + i))
		_bodies.set_instance_transform(i, body)
		for k in 2:
			var side := 1.0 if k == 0 else -1.0
			var fore := 0.1 * sin(now * 1.1 + i + k)  # Swing forward (negative lifts the hand ahead).
			var out := 0.12
			match i:
				0:
					# Both wands up and waving while the ship moves.
					fore = lerpf(fore, -2.75, guiding)
					out = lerpf(out, 0.42 + 0.34 * sin(now * 5.0), guiding)
				1:
					fore = -1.15 + 0.06 * sin(now * 2.3 + k) + (0.16 * sin(now * 6.0) if k == 0 and fposmod(now, 5.0) < 2.0 else 0.0)
					out = -0.22
				3:
					# Points the crane on while it works.
					if k == 0 and s > ARRIVE and s < ARRIVE + LIFT * LIFTS:
						fore = -1.5 - 0.25 * sin(now * 2.0)
			var arm := Transform3D(Basis(Vector3.BACK, out * side) * Basis(Vector3.RIGHT, fore), Vector3(0.25 * side, 1.12, 0.0))
			_arms.set_instance_transform(i * 2 + k, body * arm)


# --- Meshes ----------------------------------------------------------------------

func _platform(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	var mid := Vector3(DEEP * 0.5, TOP - 0.35, 0)
	k.box(mid, Vector3(DEEP, 0.7, LONG), th.hull, 0.12)
	# Deck plates, a tone apart, with gaps between them for seams.
	for i in 4:
		for j in 5:
			var size := Vector2(DEEP / 4.0, LONG / 5.0)
			var tone: Color = (th.hull as Color).lightened(0.05 + 0.05 * ((i * 3 + j * 2) % 4) / 3.0)
			k.box(Vector3((i + 0.5) * size.x, TOP + 0.005, (j + 0.5) * size.y - LONG * 0.5), Vector3(size.x - 0.07, 0.03, size.y - 0.07), tone)
	# Braces back under the deck, and a girder along the outer edge.
	for z in [-4.4, 0.0, 4.4]:
		k.beam(Vector3(DEEP - 1.6, TOP - 0.6, z), Vector3(0.2, TOP - 4.4, z), 0.4, 0.55, th.dark)
	k.beam(Vector3(DEEP, TOP - 0.55, -LONG * 0.5), Vector3(DEEP, TOP - 0.55, LONG * 0.5), 0.3, 0.5, th.steel)
	# The pad: a ring and four ticks, worn pale paint, and small lamps.
	var pad := at(PAD, TOP + 0.03)
	for i in 28:
		var a := TAU * i / 28.0
		var b := Basis(Vector3.UP, -a)
		k.box_at(Transform3D(b, pad + b * Vector3(3.1, 0, 0)), Vector3(0.16, 0.02, 0.62), th.pale)
		if i % 7 == 0:
			k.box_at(Transform3D(b, pad + b * Vector3(2.5, 0, 0)), Vector3(0.8, 0.02, 0.16), th.pale)
		if i % 4 == 2:
			k.box_at(Transform3D(b, pad + b * Vector3(3.42, 0.04, 0)), Vector3(0.14, 0.1, 0.14), th.lamp, 0.0, 0.8)
	# A handrail round the three open sides, with a gap where ships come in.
	var posts := [Vector2(1.0, 6.05), Vector2(4.0, 6.05), Vector2(7.0, 6.05), Vector2(10.35, 6.05),
		Vector2(10.35, -2.2), Vector2(10.35, -6.05), Vector2(7.0, -6.05), Vector2(4.0, -6.05), Vector2(1.0, -6.05)]
	for i in posts.size():
		k.box(at(posts[i], TOP + 0.42), Vector3(0.09, 0.84, 0.09), th.steel)
		if i > 0 and i != 4:
			for y in [0.45, 0.82]:
				k.beam(at(posts[i - 1], TOP + y), at(posts[i], TOP + y), 0.06, 0.06, th.steel)
	# The crane's mast, with a ladder side and a counterweight foot.
	k.loft([[TOP, 0.75, 0.75], [TOP + 0.35, 0.7, 0.7], [TOP + 0.5, 0.42, 0.42]], 0.3, th.dark, 0.0, at(MAST, 0.0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.beam(at(MAST, TOP + 0.4) + Vector3(sx, 0, sz) * 0.3, at(MAST, JIB_Y - 0.3) + Vector3(sx, 0, sz) * 0.3, 0.11, 0.11, th.cargo)
	for i in 4:
		var y0 := TOP + 0.7 + i * 1.0
		k.beam(at(MAST, y0) + Vector3(-0.3, 0, 0.3), at(MAST, y0 + 0.9) + Vector3(0.3, 0, 0.3), 0.07, 0.07, th.cargo)
		k.beam(at(MAST, y0) + Vector3(0.3, 0, 0.3), at(MAST, y0 + 0.9) + Vector3(0.3, 0, -0.3), 0.07, 0.07, th.cargo)
	# Stacked crates, the count keeper's corner.
	for c in [Vector3(9.3, 0, -5.2), Vector3(8.2, 0, -5.45), Vector3(9.25, 0.86, -5.25)]:
		_crate_into(k, at(Vector2(c.x, c.z), TOP + 0.02 + c.y), th, c.y > 0.0)
	# The hull plate being welded, on trestles, and the welder kneeling at it.
	var plate := at(Vector2(9.15, -3.1), TOP)
	k.box(plate + Vector3(0, 0.62, 0), Vector3(1.0, 0.08, 1.5), th.steel, 0.02)
	for z in [-0.5, 0.5]:
		k.box(plate + Vector3(0, 0.3, z), Vector3(0.7, 0.58, 0.1), th.dark)
	_kneeler(k, at(Vector2(8.25, -3.0), TOP), th)
	# The fuel tank and its hose to the pad.
	var tank := at(Vector2(8.9, 5.2), TOP)
	k.lathe([[0.55, 0.0], [0.6, 0.1], [0.6, 1.0], [0.42, 1.25], [0.0, 1.3]], 12, th.pale, 0.0, Transform3D(Basis(), tank))
	k.lathe([[0.615, 0.45], [0.615, 0.7]], 12, th.cargo, 0.0, Transform3D(Basis(), tank))
	k.tube(PackedVector3Array([tank + Vector3(-0.5, 0.3, 0), tank + Vector3(-1.1, 0.06, -0.3 * flip), at(Vector2(7.6, 4.2), TOP + 0.06), at(Vector2(7.2, 3.4), TOP + 0.08)]), 0.06, th.dark, 5)
	# The shed on the wall: open toward the pad, deep enough to hide the cart.
	var shed := at(Vector2(1.1, HATCH.y), TOP)
	for z in [-0.95, 0.95]:
		k.box(shed + Vector3(0, 0.8, z), Vector3(2.2, 1.6, 0.16), th.steel, 0.03)
	k.box(shed + Vector3(-1.0, 0.8, 0), Vector3(0.1, 1.6, 1.8), th.dark)
	k.box(shed + Vector3(0.05, 1.68, 0), Vector3(2.4, 0.18, 2.2), (th.steel as Color).darkened(0.12), 0.05)
	for x in [-0.55, 0.45]:
		k.box(shed + Vector3(x, 1.79, 0), Vector3(0.5, 0.06, 1.7), th.hull)
	k.box(shed + Vector3(1.26, 1.66, 0), Vector3(0.05, 0.1, 1.4), th.lamp, 0.0, 0.9)
	# Lamp masts at the outer corners.
	for p in [Vector2(10.3, -6.0), Vector2(1.0, 6.0)]:
		k.box(at(p, TOP + 1.1), Vector3(0.12, 2.2, 0.12), th.dark)
		k.box(at(p, TOP + 2.25), Vector3(0.42, 0.14, 0.42), th.lamp, 0.03, 0.9)
	return k.commit()


## A kneeling worker in a welding mask, facing +x.
func _kneeler(k: SpireKit, p: Vector3, th: Dictionary) -> void:
	var suit: Color = th.suit
	k.box(p + Vector3(-0.12, 0.14, 0.13), Vector3(0.5, 0.2, 0.18), suit.darkened(0.25), 0.03)
	k.box(p + Vector3(0.12, 0.26, -0.13), Vector3(0.2, 0.5, 0.18), suit.darkened(0.25), 0.03)
	k.box_at(Transform3D(Basis(Vector3.BACK, -0.35), p + Vector3(0.08, 0.66, 0)), Vector3(0.28, 0.56, 0.42), suit, 0.05)
	k.box(p + Vector3(-0.14, 0.72, 0), Vector3(0.18, 0.4, 0.32), th.dark, 0.03)
	k.box(p + Vector3(0.3, 1.02, 0), Vector3(0.3, 0.3, 0.28), th.pale, 0.07)
	k.box(p + Vector3(0.45, 1.0, 0), Vector3(0.06, 0.2, 0.22), th.dark, 0.02)
	for z in [-0.2, 0.2]:
		k.beam(p + Vector3(0.18, 0.82, z), p + Vector3(0.66, 0.74, z * 0.35), 0.12, 0.12, suit)


func _jib_mesh(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	# Along +x: two rails with lacing between them, a counterweight behind.
	for z in [-0.24, 0.24]:
		k.beam(Vector3(-2.0, JIB_Y, z), Vector3(7.4, JIB_Y, z), 0.12, 0.2, th.cargo)
	k.beam(Vector3(0.0, JIB_Y + 0.9, 0), Vector3(7.2, JIB_Y + 0.1, 0), 0.07, 0.07, th.steel)
	k.beam(Vector3(0.0, JIB_Y + 0.9, 0), Vector3(-1.9, JIB_Y + 0.1, 0), 0.07, 0.07, th.steel)
	k.beam(Vector3(0.0, JIB_Y, 0), Vector3(0.0, JIB_Y + 1.0, 0), 0.16, 0.16, th.cargo)
	for i in 9:
		var x := -1.6 + i * 1.0
		k.beam(Vector3(x, JIB_Y, -0.24), Vector3(x + 0.5, JIB_Y, 0.24), 0.06, 0.08, th.cargo)
	k.box(Vector3(-1.75, JIB_Y - 0.25, 0), Vector3(0.9, 0.7, 0.8), th.dark, 0.06)
	# The cab, with its driver behind the glass.
	k.box(Vector3(0.55, JIB_Y - 0.45, 0.62), Vector3(0.9, 0.9, 0.6), th.hull, 0.08)
	k.box(Vector3(1.0, JIB_Y - 0.4, 0.62), Vector3(0.06, 0.5, 0.46), th.lamp, 0.0, 0.45)
	k.box(Vector3(7.4, JIB_Y + 0.12, 0), Vector3(0.14, 0.14, 0.14), th.lamp, 0.0, 1.0)
	return k.commit()


func _hook_mesh(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	k.box(Vector3(0, -0.1, 0), Vector3(0.3, 0.26, 0.24), th.cargo, 0.04)
	k.beam(Vector3(0, -0.2, 0), Vector3(0, -0.34, 0), 0.1, 0.1, th.dark)
	return k.commit()


## One meter long, hanging from its top: stretched to the hook.
func _cable_mesh(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	k.box(Vector3(0, -0.5, 0), Vector3(0.05, 1.0, 0.05), th.dark)
	return k.commit()


static func _crate(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	_crate_into(k, Vector3.ZERO, th, false)
	return k.commit()


## A ribbed crate standing at `p`, 0.95 m long and 0.82 m high.
static func _crate_into(k: SpireKit, p: Vector3, th: Dictionary, pale: bool) -> void:
	var c: Color = th.steel if pale else th.cargo
	k.box(p + Vector3(0, 0.41, 0), Vector3(0.86, 0.78, 0.86), c, 0.05)
	for x in [-0.4, 0.4]:
		for z in [-0.4, 0.4]:
			k.box(p + Vector3(x, 0.41, z), Vector3(0.14, 0.82, 0.14), c.darkened(0.45))
	k.box(p + Vector3(0, 0.82, 0), Vector3(0.5, 0.04, 0.14), th.pale)


## An open cart 1.9 m long, its driver at the front (+z).
func _cart_mesh(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	k.box(Vector3(0, 0.28, 0), Vector3(1.05, 0.22, 1.9), th.pale, 0.05)
	k.box(Vector3(0, 0.45, 0.78), Vector3(0.9, 0.3, 0.28), th.hull, 0.05)
	for x in [-0.5, 0.5]:
		for z in [-0.62, 0.62]:
			k.lathe([[0.0, -0.09], [0.22, -0.09], [0.22, 0.09], [0.0, 0.09]], 10, th.dark, 0.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0.22, z)))
		k.box(Vector3(x * 0.6, 0.46, 0.94), Vector3(0.14, 0.1, 0.05), th.lamp, 0.0, 1.0)
	var suit: Color = th.suit
	k.box(Vector3(0, 0.78, 0.38), Vector3(0.38, 0.5, 0.26), suit, 0.05)
	k.box(Vector3(0, 1.16, 0.4), Vector3(0.28, 0.3, 0.3), th.pale, 0.08)
	k.box(Vector3(0, 1.17, 0.55), Vector3(0.22, 0.14, 0.05), th.dark)
	for x in [-0.2, 0.2]:
		k.beam(Vector3(x, 0.9, 0.42), Vector3(x * 0.6, 0.68, 0.74), 0.11, 0.11, suit)
	return k.commit()


## A standing worker, 1.55 m tall with the helmet, facing +z, without arms.
func _body(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	var suit: Color = th.suit
	for x in [-0.11, 0.11]:
		k.box(Vector3(x, 0.32, 0), Vector3(0.16, 0.62, 0.18), suit.darkened(0.25), 0.03)
		k.box(Vector3(x, 0.06, 0.04), Vector3(0.18, 0.12, 0.3), th.dark, 0.03)
	k.box(Vector3(0, 0.86, 0), Vector3(0.42, 0.56, 0.27), suit, 0.06)
	k.box(Vector3(0, 0.84, 0), Vector3(0.44, 0.1, 0.29), th.lamp, 0.0, 0.25)
	k.box(Vector3(0, 0.9, -0.2), Vector3(0.34, 0.44, 0.18), th.dark, 0.04)
	k.box(Vector3(0, 1.34, 0.01), Vector3(0.3, 0.32, 0.32), th.pale, 0.08)
	k.box(Vector3(0, 1.34, 0.17), Vector3(0.24, 0.15, 0.05), th.dark, 0.02)
	return k.commit()


## An arm hanging from the shoulder, with a small light in the hand.
func _arm(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	var suit: Color = th.suit
	k.box(Vector3(0, -0.26, 0), Vector3(0.13, 0.56, 0.14), suit, 0.03)
	k.box(Vector3(0, -0.58, 0), Vector3(0.14, 0.14, 0.15), th.dark, 0.03)
	k.box(Vector3(0, -0.8, 0), Vector3(0.07, 0.34, 0.07), th.lamp, 0.0, 1.0)
	return k.commit()


## The cargo shuttle, 5 m long, nose +z: an open bed with crates behind a
## cab, and an engine pod on each side.
static func shuttle(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	var hull: Color = (th.steel as Color).lightened(0.08)
	k.loft([[0.3, 0.8, 2.1], [0.55, 1.05, 2.4], [1.0, 1.05, 2.4], [1.15, 0.95, 2.3]], 0.3, hull)
	# Bed, sunk between its sides, with what is left of the cargo.
	k.box(Vector3(0, 1.16, -0.75), Vector3(1.5, 0.03, 2.5), th.dark)
	for x in [-0.84, 0.84]:
		k.box(Vector3(x, 1.25, -0.75), Vector3(0.14, 0.3, 2.6), hull.darkened(0.15), 0.03)
	for p in [Vector3(-0.38, 1.17, -1.55), Vector3(0.42, 1.17, -1.5)]:
		k.box(p + Vector3(0, 0.3, 0), Vector3(0.66, 0.6, 0.7), th.cargo, 0.05)
	# Cab and glass.
	k.loft([[1.0, 0.85, 0.75], [1.5, 0.75, 0.6], [1.72, 0.55, 0.42]], 0.3, hull, 0.0, Vector3(0, 0, 1.25))
	k.box_at(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 1.45, 1.86)), Vector3(1.05, 0.42, 0.08), th.dark, 0.02)
	k.box(Vector3(0, 0.95, 2.42), Vector3(1.2, 0.12, 0.06), th.lamp, 0.0, 0.8)
	k.box(Vector3(0, 1.16, 0.3), Vector3(1.9, 0.05, 0.22), th.cargo)
	# Pods on stubs, feet under them.
	for x in [-1.0, 1.0]:
		k.beam(Vector3(x * 0.8, 0.85, -0.5), Vector3(x * 1.5, 0.95, -0.5), 0.7, 0.22, th.dark)
		k.lathe([[0.0, -1.0], [0.3, -1.0], [0.42, -0.6], [0.42, 0.5], [0.26, 0.95], [0.0, 1.0]], 10, hull.darkened(0.08), 0.0,
			Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x * 1.62, 0.95, -0.55)))
		k.lathe([[0.425, -0.1], [0.425, 0.15]], 10, th.cargo, 0.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x * 1.62, 0.95, -0.55)))
		k.box(Vector3(x * 1.62, 1.39, -0.55), Vector3(0.12, 0.08, 0.12), th.lamp, 0.0, 1.0)
		k.box(Vector3(x * 1.62, 0.95, -1.56), Vector3(0.36, 0.36, 0.04), th.lamp, 0.0, 0.9)
		for z in [-1.3, 1.3]:
			k.box(Vector3(x * 0.75, 0.16, z), Vector3(0.16, 0.32, 0.16), th.dark)
			k.box(Vector3(x * 0.75, 0.04, z), Vector3(0.36, 0.08, 0.36), th.steel)
	return k.commit()


## A long hauler of containers on a spine, 12 m, nose +z.
static func freighter(th: Dictionary) -> Mesh:
	var k := SpireKit.new()
	k.box(Vector3(0, 0.0, -0.5), Vector3(1.0, 0.7, 10.0), th.dark, 0.1)
	for i in 4:
		var z := 2.6 - i * 2.2
		for x in [-0.95, 0.95]:
			var tones := [th.cargo, th.steel, th.hull, (th.pale as Color).darkened(0.25)]
			var c: Color = tones[(i * 2 + (1 if x > 0.0 else 0) * 3) % 4]
			k.box(Vector3(x, 0.55, z), Vector3(1.6, 1.3, 2.0), c, 0.08)
			k.box(Vector3(x, 1.21, z), Vector3(1.3, 0.04, 0.16), c.darkened(0.35))
	k.loft([[-0.6, 1.1, 1.1], [0.6, 1.3, 1.3], [1.5, 1.0, 0.9], [1.9, 0.6, 0.5]], 0.35, th.steel, 0.0, Vector3(0, 0, 5.2))
	k.box(Vector3(0, 1.25, 6.25), Vector3(1.3, 0.3, 0.1), th.lamp, 0.0, 0.8)
	k.loft([[-0.8, 1.5, 0.9], [1.3, 1.5, 0.9], [1.6, 1.2, 0.6]], 0.3, th.steel, 0.0, Vector3(0, 0, -6.2))
	for x in [-0.8, 0.8]:
		k.box(Vector3(x, 0.3, -7.12), Vector3(0.9, 0.9, 0.06), th.lamp, 0.0, 1.0)
		k.box(Vector3(x * 1.8, 1.62, -6.2), Vector3(0.16, 0.1, 0.16), th.lamp, 0.0, 1.0)
	return k.commit()


# --- Light --------------------------------------------------------------------------

const GLOW := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	ALBEDO = COLOR.rgb * COLOR.a * COLOR.a;
}
"""


static func _glow_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Terrain._shader(GLOW)
	return m


## Two flames under the shuttle's pods, pointing down and fading out.
static func _flames() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-1.62, 1.62]:
		for ring in [[0.3, 1.5, Color(0.5, 0.75, 1.0, 0.75)], [0.15, 0.9, Color(1.0, 1.0, 1.0, 0.9)]]:
			for i in 8:
				var a := TAU * i / 8.0
				var b := TAU * (i + 1) / 8.0
				var top: Color = ring[2]
				for v in [[Vector3(cos(a), 0, sin(a)) * ring[0], top], [Vector3(cos(b), 0, sin(b)) * ring[0], top], [Vector3.DOWN * ring[1], Color(top, 0.0)]]:
					st.set_color(v[1])
					st.add_vertex(Vector3(x, 0.6, -0.55) + v[0])
	return st.commit()


## The welder's spark: a few thin rays, bright in the middle.
static func _star() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector3(cos(a), 0.35 + 0.5 * (i % 3) / 2.0, sin(a)).normalized() * (0.7 + 0.4 * (i % 2))
		var side := d.cross(Vector3.UP).normalized() * 0.07
		for v in [[side, 1.0], [-side, 1.0], [d, 0.0]]:
			st.set_color(Color(0.8, 0.9, 1.0, v[1]))
			st.add_vertex(v[0])
	return st.commit()
