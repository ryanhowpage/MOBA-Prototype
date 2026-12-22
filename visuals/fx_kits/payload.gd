extends FxKit
## Payload's effects: a pink designator beam says where, and tungsten rods and
## a warm gun-line of light from orbit do the rest.

## Her targeting laser: halo, body, heart.
const LASER := ["8A0A44", "FF308C", "FFE2EE"]
## What the platform overhead fires.
const ORBIT := ["7A6A18", "E2E07A", "FFFFEE"]
## The fire where it lands.
const FIRE := ["A8480C", "FFAE3C", "FFF6C0"]
const ROD := Color("4A4D50")
const OLIVE := Color("6F7848")
const DECK := Color("59637A")
const SMOKE := [Color("33332C"), Color("8C8A74")]
## Evac's screen is pale, so the fight in it still shows.
const SCREEN := [Color("6A705A"), Color("D6D4BC")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/payload.gdshader")
	grounds = ["uplink", "grid_ref", "flyover", "smoke_screen", "danger_close", "lock_on", "kill_box"]


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, Color(ORBIT[1]), RiseFx.ring(count, r, size, 0.6, delay), life, 0.7, 0.84)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"grid_ref":
			_uplink(root, sc, 0.5)
			RiseFx.up(root, RiseFx.plate(), OLIVE, Color(LASER[1]), RiseFx.ring(4, 0.75 * sc, Vector3(0.4, 0.5, 0.5) * sc, -0.2, 0.0, 0.0), 0.5, 0.9, 0.84)
		"flyover":
			_uplink(root, sc, 0.6)
			RiseFx.up(root, RiseFx.plate(), OLIVE, Color("FFB950"), RiseFx.ring(6, 0.95 * sc, Vector3(0.5, 0.8, 0.6) * sc, 0.3, 0.0, 0.0), 0.7, 0.9, 0.84)
		"smoke_screen":
			# Boot jets kick her off; three canisters stay and burst.
			FlameFx.light(root, FIRE, FlameFx.ring(6, 0.55 * sc, 0.8, 1.3 * sc), 0.45)
			_slabs(root, 5, 0.65 * sc, Vector3(0.45, 0.5, 0.5) * sc, 0.5)
			TossFx.fling(root, TossFx.casing(), OLIVE, Color(FIRE[1]), 3, Vector3(0, 0.6, -0.3), {"size": 0.55, "out": 1.6, "up": 3.6, "life": 1.3, "heat": 0.25, "metal": 0.1})
		"danger_close":
			_uplink(root, sc, 0.8)
			_slabs(root, 7, 0.8 * sc, Vector3(0.5, 0.65, 0.55) * sc, 0.6)
		_:
			_uplink(root, sc, 0.45)
			RiseFx.up(root, RiseFx.plate(), OLIVE, Color(LASER[1]), RiseFx.ring(3, 0.65 * sc, Vector3(0.36, 0.45, 0.4) * sc, 0.1, 0.0, 0.0), 0.5, 0.9, 0.84)


## The call going up to the platform.
func _uplink(root: Node3D, sc: float, life: float) -> void:
	RayFx.light(root, LASER, [RayFx.column(Vector3(-0.25, 1.4, -0.2) * sc, 0.16, 10.0)], life, {"flow": -8.0, "boil": 0.4})


## The laser holds the spot until the rod comes down it. Danger Close walks
## four beams in from the rim.
func warn(strike, tel: Node3D, _rec: Dictionary) -> void:
	if not strike is DelayedStrike:
		return
	var aim := Aim.new()
	aim.strike = strike
	aim.big = strike.mode == "point" and strike.ability != null and strike.ability.kind == "delayed_shot"
	aim.r = strike.radius
	tel.add_child(aim)


func land(strike, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	if not strike is DelayedStrike:
		return
	var r: float = strike.radius
	if strike.mode == "unit":
		if AbilityFx._ok(strike.target) and not AbilityFx.viewer_sees(strike.target):
			return
		# The third attack: one slim rod through the target.
		RayFx.light(root, ORBIT, [RayFx.column(Vector3.ZERO, 0.8)], 0.4, {"flow": 12.0, "floor": 0.7})
		FlameFx.light(root, FIRE, FlameFx.ring(5, 0.5, 0.6, 0.95), 0.5)
		_slabs(root, 5, 0.6, Vector3(0.36, 0.42, 0.45), 0.6)
		TossFx.fling(root, TossFx.shard(), ROD, Color(FIRE[1]), 8, Vector3(0, 0.4, 0), {"size": 0.26, "out": 3.0, "up": 4.0, "life": 0.7, "heat": 1.0})
		return
	if strike.ability != null and strike.ability.kind == "delayed_shot":
		# The main battery: a column of light as wide as what it hits.
		RayFx.light(root, ORBIT, [RayFx.column(Vector3.ZERO, r * 2.5, 13.0)], 0.95, {"flow": 13.0, "floor": r * 1.15, "foot": 0.015, "boil": 1.3})
		FlameFx.light(root, FIRE, FlameFx.ring(12, r * 0.95, r * 0.8, r * 1.3, 0.04), 0.9)
		_slabs(root, 9, r * 0.5, Vector3(0.5, 0.95, 0.6), 1.0, 0.03)
		_slabs(root, 12, r * 0.88, Vector3(0.45, 0.5, 0.5), 0.85, 0.08)
		TossFx.fling(root, TossFx.shard(), DECK, Color(FIRE[1]), 22, Vector3(0, 0.3, 0), {"size": 0.42, "out": 5.0, "up": 6.5, "life": 1.0, "heat": 1.0, "ring": r * 0.6})
		PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(12, r * 0.9, r * 1.1, 3.6, 1.2, 0.08), 1.1, 0.5)
		return
	# Paint: a tungsten rod, buried in the deck and glowing.
	var rod := _rod(1.0)
	root.add_child(rod)
	rod.position = Vector3(0, -0.5, 0)
	rod.rotation = Vector3(0.1, 0.4, -0.14)
	var tw := rod.create_tween()
	tw.tween_interval(0.65)
	tw.tween_property(rod, "position:y", -3.4, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	RayFx.light(root, ORBIT, [RayFx.column(Vector3.ZERO, 1.1)], 0.35, {"flow": 12.0, "floor": r * 0.8})
	FlameFx.light(root, FIRE, FlameFx.ring(3, r * 0.2, r * 0.8, r * 1.25) + FlameFx.ring(8, r * 0.65, r * 0.6, r * 0.75, 0.04), 0.65)
	_slabs(root, 9, r * 0.62, Vector3(0.5, 0.7, 0.55), 0.85)
	TossFx.fling(root, TossFx.shard(), DECK, Color(FIRE[1]), 12, Vector3(0, 0.3, 0), {"size": 0.32, "out": 3.6, "up": 4.8, "life": 0.85, "heat": 0.9})
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(8, r * 0.5, r * 0.8, 2.4, 0.9, 0.05), 0.9, 0.5)


## Overwatch: a small spotter craft circles her and sweeps the deck.
func help(root: Node3D, rec: Dictionary, sc: float, u, _src) -> bool:
	if rec.ground != "flyover":
		return false
	RayFx.light(root, ORBIT, [RayFx.column(Vector3(0, 0, -0.3), 0.5 * sc, 9.0)], 0.4, {"flow": 9.0, "floor": 0.8})
	var life := 4.0
	var kit = u.get("abilities")
	if kit is Dictionary and kit.get("W") != null and kit["W"].duration > 0.0:
		life = kit["W"].duration
	var stay := AbilityFx.attach_root(u, life)
	if stay != null:
		var craft := Spotter.new()
		craft.life = life
		craft.sc = sc
		stay.add_child(craft)
	return true


## Evac's smoke: canisters hiss in the middle and the screen hugs the deck.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.5)
	PuffFx.burst(zone, SCREEN[0], SCREEN[1], PuffFx.disc(12, r * 0.75, r * 0.6, 0.5) + PuffFx.ring(9, r * 0.2, r * 0.55, 2.6, 0.35), last * 0.95, 0.34, {"drag": 2.4, "rise": 0.04, "grow": 1.6})
	PuffFx.burst(zone, SCREEN[0], SCREEN[1], PuffFx.disc(9, r * 0.65, r * 0.55, 0.6, last * 0.35), last * 0.62, 0.3, {"drag": 2.0, "rise": 0.04, "grow": 1.6})
	var cans := []
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var lay := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.25)
		cans.append([Transform3D(lay * Basis.from_scale(Vector3(0.28, 0.5, 0.28)), Vector3(sin(a), 0.12, cos(a)) * Vector3(r * 0.35, 1, r * 0.35)), 0.05 * i])
	RiseFx.up(zone, _can(), OLIVE, Color(FIRE[1]), cans, last, 1.0, 0.8)


static var _can_mesh: ArrayMesh

## A smoke canister standing on y = 0, one unit tall.
static func _can() -> ArrayMesh:
	if _can_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in [[0.5, 0.78, 0.39], [0.36, 0.1, 0.83], [0.44, 0.14, 0.93]]:
			var c := CylinderMesh.new()
			c.top_radius = part[0]
			c.bottom_radius = part[0]
			c.height = part[1]
			c.radial_segments = 12
			c.rings = 1
			st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0, part[2], 0)))
		_can_mesh = st.commit()
	return _can_mesh


## A tungsten rod with fins, point down at y = 0 and about 2.6 m long.
static func _rod(k: float) -> Node3D:
	var rod := Node3D.new()
	var steel := DarkRelay.hull_mat(ROD)
	var hot := DarkRelay.glow_mat(Color(FIRE[1]), 1.6)
	var tip := CylinderMesh.new()
	tip.top_radius = 0.13 * k
	tip.bottom_radius = 0.01
	tip.height = 0.55 * k
	tip.radial_segments = 10
	AbilityFx._mesh(rod, tip, hot, Vector3(0, 0.27 * k, 0), Vector3.ZERO)
	AbilityFx._mesh(rod, AbilityFx._cyl(0.13 * k, 1.7 * k), steel, Vector3(0, 1.4 * k, 0), Vector3.ZERO)
	AbilityFx._mesh(rod, AbilityFx._cyl(0.17 * k, 0.12 * k), hot, Vector3(0, 0.85 * k, 0), Vector3.ZERO)
	AbilityFx._mesh(rod, AbilityFx._cyl(0.17 * k, 0.12 * k), DarkRelay.hull_mat(OLIVE), Vector3(0, 1.75 * k, 0), Vector3.ZERO)
	for i in 4:
		var a := TAU * i / 4.0
		var fin := AbilityFx._mesh(rod, AbilityFx._box(Vector3(0.3, 0.5, 0.04) * k), DarkRelay.hull_mat(OLIVE), Vector3(cos(a) * 0.24, 2.2, -sin(a) * 0.24) * k, Vector3(0, rad_to_deg(a), 0))
		fin.rotation.z = 0.0
	return rod


## The designator over a pending strike. It reads the strike's own clock, so
## Overwatch bringing it down sooner shows.
class Aim extends Node3D:
	const FALL := 0.24
	var strike: DelayedStrike
	var big := false
	var r := 1.0
	var _spot: RayFx.Rays
	var _walk: Array[RayFx.Rays] = []
	var _rod: Node3D

	func _ready() -> void:
		_spot = RayFx.light(self, LASER, [RayFx.column(Vector3.ZERO, 0.22 if big or strike.mode == "point" else 0.15, 11.0)], 60.0, {"flow": 5.0, "boil": 0.35, "foot": 0.0, "floor": 0.32})
		if big:
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				var beam := RayFx.light(self, LASER, [RayFx.column(Vector3.ZERO, 0.26, 11.0, 0.05 * i, Vector3(cos(a), 0, sin(a)) * 1.6)], 60.0, {"flow": 5.0, "boil": 0.4, "foot": 0.0, "floor": 0.3})
				_walk.append(beam)
		else:
			_rod = PayloadRod.make(1.0 if strike.mode == "point" else 0.6)
			_rod.visible = false
			add_child(_rod)
		_process(0.0)

	func _process(_delta: float) -> void:
		if not is_instance_valid(strike):
			return
		var left := strike.time_left()
		var k := clampf(1.0 - left / maxf(strike.delay, 0.05), 0.0, 1.0)
		# A beam this tall would point at a target the viewer has lost sight of.
		visible = not strike._landed and (strike.mode != "unit" or not AbilityFx._ok(strike.target) or AbilityFx.viewer_sees(strike.target))
		_spot.power = lerpf(0.45, 1.5, k * k)
		for i in _walk.size():
			var a := TAU * (i + 0.5) / 4.0 + k * 1.6
			_walk[i].position = Vector3(cos(a), 0, sin(a)) * r * 0.9 * (1.0 - k * k)
			_walk[i].power = lerpf(0.5, 1.6, k)
		if _rod != null:
			_rod.visible = left < FALL
			_rod.position.y = 11.0 * left / FALL


## The falling rod with the fire it pulls behind it.
class PayloadRod:
	static func make(k: float) -> Node3D:
		var rod: Node3D = FxKit.of("payload:Q")._rod(k)
		RayFx.light(rod, ORBIT, [[Vector3(0, 0.3, 0), Vector3(0, 7.0, 0), 0.9 * k, 0.0]], 60.0, {"flow": 12.0, "foot": 0.05, "tip": 0.7, "taper": 0.5})
		return rod


## Overwatch's craft: a hull with two solar wings, circling with its light on
## the deck, there for as long as the buff is.
class Spotter extends Node3D:
	var life := 4.0
	var sc := 1.0
	var _t := 0.0
	var _hull := Node3D.new()
	var _eye: RayFx.Rays

	func _ready() -> void:
		add_child(_hull)
		_hull.scale = Vector3.ONE * sc
		var body := DarkRelay.hull_mat(OLIVE.lightened(0.15))
		var wing := DarkRelay.hull_mat(Color("2C3A5C"))
		AbilityFx._mesh(_hull, AbilityFx._box(Vector3(0.3, 0.2, 0.36)), body, Vector3.ZERO, Vector3.ZERO)
		AbilityFx._mesh(_hull, AbilityFx._cyl(0.09, 0.12), DarkRelay.glow_mat(Color(LASER[1]), 2.4), Vector3(0, -0.14, 0), Vector3.ZERO)
		for s in [-1.0, 1.0]:
			AbilityFx._mesh(_hull, AbilityFx._box(Vector3(0.46, 0.03, 0.26)), wing, Vector3(s * 0.42, 0.03, 0), Vector3(0, 0, s * 8.0))
			AbilityFx._mesh(_hull, AbilityFx._box(Vector3(0.05, 0.04, 0.28)), DarkRelay.glow_mat(Color("FFB950"), 1.4), Vector3(s * 0.66, 0.06, 0), Vector3(0, 0, s * 8.0))
		_eye = RayFx.light(self, ORBIT, [[Vector3.ZERO, Vector3(0, -2.3, 0) * sc, 0.55 * sc, 0.0]], 60.0, {"flow": 3.0, "boil": 0.5, "foot": 0.05, "tip": 0.25})
		_eye.power = 0.4

	func _process(delta: float) -> void:
		_t += delta
		# Comes down out of orbit, and leaves the same way.
		var in_ := 1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0)
		var out := clampf((_t - life + 0.4) / 0.4, 0.0, 1.0)
		var a := _t * 2.6
		var at := Vector3(cos(a) * 0.95, 2.35, sin(a) * 0.95 - 0.1) * sc + Vector3(0, (1.0 - in_) * 7.0 + out * out * 8.0, 0)
		_hull.position = at
		_hull.rotation = Vector3(0, -a, 0.18)
		_eye.position = at
		_eye.power = 0.45 * in_ * (1.0 - out)
