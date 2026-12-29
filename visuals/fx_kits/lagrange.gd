extends FxKit
## Lagrange's effects: gravity that bends light and deck alike, station
## hardware in teal steel, and amber beacons that say where to stand clear.

## Halo, body and heart of bent light.
const FIELD := ["0B5F62", "35D8C6", "F0FFF4"]
const AMBER := ["8A5A0A", "FFC93A", "FFF8D8"]
const STEEL := Color("4C6A70")
const LIGHT := Color("FFD84A")
const DECK := Color("59637A")
const DUST := [Color("2F3F44"), Color("8FA9A8")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/lagrange.gdshader")
	grounds = ["held_fast", "lagrange_point", "co_orbit", "mooring", "transfer_ring"]


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, lean := 0.6, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, Color(FIELD[1]), RiseFx.ring(count, r, size, lean, delay), life, 0.8, 0.82)


func _clamps(root: Node3D, count: int, r: float, size: Vector3, life: float, lean := -0.15) -> RiseFx.Pieces:
	return RiseFx.up(root, RiseFx.plate(), STEEL, LIGHT, RiseFx.ring(count, r, size, lean, 0.0, 0.0), life, 1.1, 0.84)


func _hoops(root: Node3D, r: float, at: Array, wait: float, life: float, swell: Vector2, width := 0.2, colors := FIELD) -> void:
	var hoops := []
	for i in at.size():
		hoops.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, at[i], 0)), wait * i, width])
	StrandFx.up(root, StrandFx.hoop(), colors, hoops, life, {"swell": swell, "taper": 0.0, "beads": 5.0, "bead_speed": 1.5})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"lagrange_point":
			_clamps(root, 4, 0.75 * sc, Vector3(0.5, 0.55, 0.5) * sc, 0.5)
			_hoops(root, 0.95 * sc, [0.5, 0.9], 0.06, 0.4, Vector2(0.3, 1.2), 0.16)
		"co_orbit":
			_clamps(root, 5, 0.85 * sc, Vector3(0.45, 0.75, 0.5) * sc, 0.7, 0.2)
			_hoops(root, 0.9 * sc, [0.4, 0.9, 1.4], 0.08, 0.5, Vector2(0.4, 1.25), 0.16)
		"mooring":
			_slabs(root, 6, 0.65 * sc, Vector3(0.5, 0.55, 0.5) * sc, 0.5)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.4 * sc, 0.75 * sc, 2.8, 0.4), 0.7, 0.5)
		"transfer_ring":
			# The wind-up: he locks himself down while the launch rail builds.
			_clamps(root, 8, 1.05 * sc, Vector3(0.62, 1.15, 0.6) * sc, 1.5, 0.12)
			StrandFx.up(root, StrandFx.helix(2.5, 0.75), FIELD, [[Transform3D(Basis.from_scale(Vector3(1.0, 3.2, 1.0) * sc), Vector3.ZERO), 0.0, 0.26 * sc],
				[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.0, 3.2, 1.0) * sc), Vector3.ZERO), 0.1, 0.18 * sc]], 1.5,
				{"spin": 4.0, "draw_time": 0.9, "beads": 6.0, "bead_speed": 1.4})
		_:
			_clamps(root, 4, 0.8 * sc, Vector3(0.6, 0.6, 0.55) * sc, 0.7)
			_hoops(root, 1.0 * sc, [0.3], 0.0, 0.45, Vector2(1.3, 0.8), 0.16, AMBER)


## Lock Point: the buoy hangs over the middle, and light, dust and deck all
## lean toward it until they go. Transfer Orbit: beacons light one by one
## around the ring and the rail comes down out of the sky.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	if rec.ground == "transfer_ring":
		_beacons(tel, r, wait)
		var rail := Rail.new()
		rail.area = area
		tel.add_child(rail)
		return
	var buoy := GravBuoy.new()
	buoy.area = area
	tel.add_child(buoy)
	_hoops(tel, r * 0.78, [0.15, 0.55, 0.95, 0.35], wait * 0.17, wait * 0.55, Vector2(1.0, 0.1), 0.22)
	StrandFx.up(tel, StrandFx.helix(0.8, 0.15), FIELD, [
		[Transform3D(Basis.from_scale(Vector3(r * 0.75, 1.2, r * 0.75)), Vector3(0, 0.05, 0)), 0.0, 0.2],
		[Transform3D(Basis(Vector3.UP, TAU / 3.0) * Basis.from_scale(Vector3(r * 0.75, 1.2, r * 0.75)), Vector3(0, 0.05, 0)), 0.0, 0.2],
		[Transform3D(Basis(Vector3.UP, TAU / 1.5) * Basis.from_scale(Vector3(r * 0.75, 1.2, r * 0.75)), Vector3(0, 0.05, 0)), 0.0, 0.2]], wait + 0.15,
		{"spin": -5.0, "beads": 3.0, "bead_speed": -2.0})
	_slabs(tel, 9, r * 0.66, Vector3(0.36, 0.42, 0.4), wait + 0.2, -0.5, wait * 0.3)


func _beacons(tel: Node3D, r: float, wait: float) -> void:
	var posts := RiseFx.ring(12, r * 0.8, Vector3(0.34, 0.95, 0.34), 0.0, 0.0, 0.0)
	var beams := []
	for i in posts.size():
		posts[i][1] = wait * 0.55 * i / posts.size()
		var top: Transform3D = posts[i][0]
		beams.append([top * Vector3(0, 0.9, 0), Vector3(0, 1.5 - 0.7 * maxf(top.origin.z / r, 0.0), 0), 0.26, posts[i][1] + 0.12])
	RiseFx.up(tel, _post(), STEEL, LIGHT, posts, wait + 0.2, 2.0, 0.72)
	RayFx.light(tel, AMBER, beams, wait, {"flow": 2.0, "tip": 0.8, "boil": 0.4})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "transfer_ring":
		# He comes down like a dropped keel: a crater of plating and light.
		RayFx.light(root, FIELD, [RayFx.column(Vector3.ZERO, r * 0.62, 12.0)], 0.6, {"flow": 13.0, "floor": r * 0.4})
		FlameFx.light(root, FIELD, FlameFx.ring(7, r * 0.26, r * 0.36, r * 0.55) + FlameFx.ring(15, r * 0.66, r * 0.28, r * 0.3, 0.09), 0.8)
		_slabs(root, 8, r * 0.3, Vector3(1.0, 1.45, 1.0), 1.15, 0.65)
		_slabs(root, 13, r * 0.56, Vector3(0.95, 1.0, 0.9), 1.05, 0.6, 0.06)
		_slabs(root, 18, r * 0.84, Vector3(0.75, 0.55, 0.7), 0.9, 0.55, 0.13)
		TossFx.fling(root, TossFx.shard(), DECK, Color(FIELD[1]), 24, Vector3(0, 0.4, 0), {"size": 0.5, "out": 6.5, "up": 7.0, "life": 1.1, "heat": 0.8, "ring": r * 0.25})
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(14, r * 0.55, r * 0.34, 5.0, 1.0, 0.05), 1.1, 0.5)
		return
	# Everything folds in on the point, and the point lets go.
	_slabs(root, 11, r * 0.62, Vector3(0.6, 0.95, 0.6), 0.95, -0.75)
	_slabs(root, 6, r * 0.3, Vector3(0.4, 0.55, 0.45), 0.7, -0.6, 0.05)
	_hoops(root, r * 0.85, [0.2, 0.7, 1.2], 0.05, 0.4, Vector2(1.0, 0.05), 0.34)
	RayFx.light(root, FIELD, [[Vector3(0, 0.1, 0), Vector3(0, 4.2, 0), r * 0.42, 0.1]], 0.5, {"flow": -8.0, "tip": 0.7, "taper": 0.6, "floor": r * 0.35})
	TossFx.fling(root, TossFx.shard(), DECK, Color(FIELD[1]), 14, Vector3(0, 0.3, 0), {"size": 0.3, "out": -2.8, "up": 4.6, "ring": r * 0.7, "life": 0.85, "heat": 0.7})
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(10, r * 0.85, r * 0.42, -4.0, 0.7), 0.8, 0.5)


## Co-Orbit: tenders swing onto tilted orbits around whoever is shielded.
## Landing with Transfer Orbit braces the allies in the ring with clamps.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground != "co_orbit":
		_clamps(root, 5, 0.95 * sc, Vector3(0.6, 0.75, 0.6) * sc, 0.9)
		return true
	var own: bool = rec.get("cue", "") == "buffed"
	var life := 2.0 if own else 3.0
	if not own and _ok_kit(src):
		life = src.abilities["W"].duration
	var stay := AbilityFx.attach_root(u, life) if own else OrbitFx.wear(u, "CoOrbitShield", life, true)
	if stay != null:
		var t := Tenders.new()
		t.life = life
		t.sc = sc
		t.count = 1 if own else 3
		stay.add_child(t)
	return true


static func _ok_kit(src) -> bool:
	return AbilityFx._ok(src) and src.get("abilities") is Dictionary and src.abilities.get("W") != null and src.abilities["W"].duration > 0.0


## Mooring Line: the cable is shot out, bites the deck and hauls him along it.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mooring":
		return
	var from: Vector3 = u.global_position
	var to := Vector3(ev.get("px", from.x) - from.x, 0, ev.get("pz", from.z) - from.z)
	var far := clampf(to.length(), 1.0, float(ev.get("rng", 7.0)))
	var dest := AbilityFx.cast_landing(ev, Vector3(from.x, 0, from.z) + AbilityFx.aim_dir(ev, u) * far)
	far = Game.flat_dist(from, dest)
	if not Game.viewer_sees_landing(u.team, dest):
		return
	var spot := AbilityFx.spawn_root(dest, 1.0)
	if spot == null:
		return
	# No cable when he died as he threw it.
	var cable := StrandFx.cord(u, spot, 0.2 + far / 20.0, FIELD, ["1B2B30", "7FA8A6", "F4FFFA"], 0.34)
	if cable != null:
		cable.to_up = 0.25
	_clamps(spot, 4, 0.5, Vector3(0.5, 0.5, 0.5), 0.8, -0.45)
	_slabs(spot, 7, 0.95, Vector3(0.45, 0.5, 0.5), 0.75, 0.6, 0.1)
	RayFx.light(spot, AMBER, [RayFx.column(Vector3(0, 0.2, 0), 0.4, 2.2, 0.08)], 0.6, {"flow": 2.0, "tip": 0.8})
	PuffFx.burst(spot, DUST[0], DUST[1], PuffFx.ring(7, 0.5, 0.8, 2.6, 0.5, 0.1), 0.7, 0.5)


## Held Fast: mooring clamps come up around his boots while an enemy Voyager
## he can see is close enough to count.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var s := Station.new()
	s.champ = champ
	s.kit = self
	root.add_child(s)


static var _post_mesh: ArrayMesh

## A beacon post, one unit tall, lamp on top.
static func _post() -> ArrayMesh:
	if _post_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in [[0.42, 0.5, 0.14, 0.07], [0.12, 0.2, 0.6, 0.42], [0.3, 0.3, 0.06, 0.73], [0.2, 0.24, 0.22, 0.87]]:
			var c := CylinderMesh.new()
			c.top_radius = part[0]
			c.bottom_radius = part[1]
			c.height = part[2]
			c.radial_segments = 8
			c.rings = 1
			st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0, part[3], 0)))
		_post_mesh = st.commit()
	return _post_mesh


## A gravity buoy: an amber core in two steel gimbals, `k` m across.
class Buoy extends Node3D:
	var k := 1.0
	var _gimbals: Array[Node3D] = []

	func _ready() -> void:
		var core := SphereMesh.new()
		core.radius = 0.24 * k
		core.height = 0.48 * k
		core.radial_segments = 14
		core.rings = 7
		AbilityFx._mesh(self, core, DarkRelay.glow_mat(LIGHT, 2.4), Vector3.ZERO, Vector3.ZERO)
		for i in 2:
			var ring := TorusMesh.new()
			ring.inner_radius = (0.34 + 0.11 * i) * k
			ring.outer_radius = (0.42 + 0.13 * i) * k
			ring.rings = 22
			ring.ring_segments = 6
			_gimbals.append(AbilityFx._mesh(self, ring, DarkRelay.hull_mat(STEEL.lightened(0.25) if i == 0 else Color(FIELD[1]).darkened(0.3)),
				Vector3.ZERO, Vector3(90.0 * i, 0, 25.0)))

	func spin(by: float) -> void:
		_gimbals[0].rotate_y(by)
		_gimbals[0].rotate_x(by * 0.7)
		_gimbals[1].rotate_z(by * 1.1)


## Lock Point's buoy: lobbed in from him, then it hangs and winds up.
class GravBuoy extends Node3D:
	var area
	var _b := Buoy.new()
	var _from := Vector3(0, 3.5, 0)

	func _ready() -> void:
		_b.k = 0.95
		add_child(_b)
		var c = area.get("caster")
		if AbilityFx._ok(c) and AbilityFx.viewer_sees(c):
			_from = c.global_position + Vector3(0, 1.4, 0) - area.global_position
		_b.position = _from

	func _process(delta: float) -> void:
		if not is_instance_valid(area):
			return
		var k := clampf(area._time / maxf(area.delay, 0.05), 0.0, 1.0)
		var fly := clampf(k / 0.4, 0.0, 1.0)
		_b.position = _from.lerp(Vector3(0, 1.0, 0), fly) + Vector3(0, sin(fly * PI) * 1.2, 0)
		_b.scale = Vector3.ONE * (1.0 - 0.55 * smoothstep(0.75, 1.0, k))
		_b.spin(delta * lerpf(6.0, 26.0, k * k))


## Transfer Orbit's rail of light over the ring: it thickens through the
## flight, and in the last moment he comes down it burning.
class Rail extends Node3D:
	const FALL := 0.4
	var area
	var _ray: RayFx.Rays
	var _ball := Node3D.new()

	func _ready() -> void:
		var wait: float = maxf(area.delay, 0.1)
		_ray = RayFx.light(self, FIELD, [RayFx.column(Vector3.ZERO, 1.3, 12.0)], 60.0, {"flow": 5.0, "boil": 0.8, "foot": 0.0, "floor": 1.1})
		_ray.power = 0.15
		var rings := []
		for i in maxi(int(wait / 0.4), 1):
			rings.append([Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5)), Vector3(0, 7.0, 0)), 0.4 * i, 0.22])
		StrandFx.up(self, StrandFx.hoop(), FIELD, rings, 1.0, {"climb": -6.6, "swell": Vector2(0.5, 1.2), "taper": 0.0})
		add_child(_ball)
		_ball.visible = false
		var shell := SphereMesh.new()
		shell.radius = 0.55
		shell.height = 1.1
		AbilityFx._mesh(_ball, shell, DarkRelay.glow_mat(Color(AMBER[1]), 2.4), Vector3.ZERO, Vector3.ZERO)
		RayFx.light(_ball, AMBER, [[Vector3(0, -0.6, 0), Vector3(0, 8.0, 0), 2.3, 0.0]], 60.0, {"flow": 12.0, "foot": 0.05, "tip": 0.6, "taper": 0.4})

	func _process(_delta: float) -> void:
		if not is_instance_valid(area):
			return
		var left: float = maxf(area.delay - area._time, 0.0)
		var k := clampf(area._time / maxf(area.delay, 0.05), 0.0, 1.0)
		_ray.power = lerpf(0.15, 1.1, k * k)
		_ball.visible = left < FALL
		_ball.position.y = 0.5 + 13.0 * left / FALL


## Small tenders on tilted orbits, each drawing its orbit behind it.
class Tenders extends Node3D:
	const TILT := [Vector3(0.45, 0, 0.15), Vector3(-0.35, 0, 0.5), Vector3(0.1, 0, -0.6)]
	var life := 3.0
	var sc := 1.0
	var count := 3
	var _t := 0.0
	var _arms: Array[Node3D] = []
	var _buoys: Array[Buoy] = []

	func _ready() -> void:
		position = Vector3(0, 1.05 * sc, 0)
		for i in count:
			var plane := Node3D.new()
			plane.rotation = TILT[i]
			add_child(plane)
			var arm := Node3D.new()
			arm.rotation.y = TAU * i / count
			plane.add_child(arm)
			_arms.append(arm)
			var b := Buoy.new()
			b.k = 0.42 * sc
			b.position = Vector3(1.05 * sc, 0, 0)
			arm.add_child(b)
			_buoys.append(b)
			# The arc runs up to the tender, which leads it round toward -Z.
			StrandFx.up(arm, StrandFx.arc(2.6), FIELD if i != 1 else AMBER,
				[[Transform3D(Basis(Vector3.UP, 1.25 + PI / 2.0 - PI) * Basis.from_scale(Vector3(1.05, 1, 1.05) * sc), Vector3.ZERO), 0.0, 0.2 * sc]], 60.0, {})
		_process(0.0)

	func _process(delta: float) -> void:
		_t += delta
		var show_ := smoothstep(0.0, 0.25, _t) * smoothstep(life, life - 0.3, _t)
		scale = Vector3.ONE * maxf(show_, 0.01) * lerpf(1.8, 1.0, smoothstep(0.0, 0.3, _t))
		for i in _arms.size():
			_arms[i].rotation.y += delta * (3.4 + 0.5 * i)
			_buoys[i].spin(delta * 5.0)


## Held Fast's clamps, up while an enemy Voyager his team can see is in reach.
class Station extends Node3D:
	var champ
	var kit
	var _up: RiseFx.Pieces
	var _next := 0.0

	func _process(delta: float) -> void:
		_next -= delta
		if _next > 0.0 or not AbilityFx._ok(champ):
			return
		_next = 0.2
		var on := _near()
		if on == (_up != null):
			return
		if on:
			_up = kit._clamps(self, 4, 0.82 * AbilityFx._scale(champ), Vector3(0.42, 0.3, 0.42) * AbilityFx._scale(champ), 36000.0, -0.3)
		else:
			var old := _up
			_up = null
			var tw := old.create_tween()
			tw.tween_property(old, "position:y", -0.6, 0.25)
			tw.tween_callback(old.queue_free)

	func _near() -> bool:
		if not champ.alive or champ.data == null or champ.data.passive == null:
			return false
		for e in Game.enemies_of(champ.team):
			if is_instance_valid(e) and e.is_champion and e.alive and Game.can_see(champ.team, e) \
					and Game.flat_dist(e.global_position, champ.global_position) <= champ.data.passive.radius + e.radius:
				return true
		return false
