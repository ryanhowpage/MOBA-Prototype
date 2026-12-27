extends "res://visuals/fx_kits/payload.gd"
## Orbital Strike's effects: thin aiming lines from above, then columns of light
## that fall. Her first form asks for the shot with a lamp and a flag, her
## second has a ring of satellites that all aim at once, and her third is
## standing under the cannon that fires.

const Sig := preload("res://visuals/fx_kits/skins/signals.gd")
const AIM := ["A86A08", "FFC23A", "FFF6DC"]
const BEAM := [["B87A14", "FFD27A", "FFFFFF"], ["A8842E", "FFE3A0", "FFFFFF"], ["8E8AA8", "FFF0C8", "FFFFFF"]]
const BRASS := Color("C89A3A")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/payload_orbital_strike.gdshader")


## Light that drops from the sky onto `at`: a hot front comes down first and
## the column fills in behind it.
static func _fall(root: Node3D, f: int, at: Vector3, width: float, life: float, floor_r: float, delay := 0.0) -> void:
	RayFx.light(root, BEAM[f], [RayFx.column(at, width, 13.0, delay)], life, {"flow": 15.0, "floor": floor_r, "foot": 0.012, "boil": 0.5})
	RayFx.light(root, ["FFE9B0", "FFFFFF", "FFFFFF"], [RayFx.column(at, width * 0.34, 13.0, delay)], life * 0.7, {"flow": 18.0, "foot": 0.0, "boil": 0.2})


## Rings that run down a column to the deck, one after the other.
static func _drop(root: Node3D, r: float, count: int, life: float, delay := 0.0) -> void:
	var rows := []
	for i in count:
		rows.append([Sig.flat(r, 1.3 + 0.9 * i), delay + 0.05 * i, 0.11])
	Sig.hoops(root, AIM, rows, life, {"climb": -1.6, "swell": Vector2(1.35, 1.0)})


func _uplink(root: Node3D, sc: float, life: float) -> void:
	# Three thin lines down onto her hand: the ring has heard her.
	var lines := []
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		lines.append(RayFx.column(Vector3(-0.25, 1.4, -0.2) * sc, 0.12, 10.0, 0.05 * i, Vector3(cos(a) * 1.8, 0, sin(a) * 1.8)))
	RayFx.light(root, AIM, lines, life, {"flow": -8.0, "boil": 0.2})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Sig.form(rec)
	match rec.ground:
		"grid_ref":
			_uplink(root, sc, 0.5)
			Sig.sight(root, AIM, 0.95 * sc, 0.55, 0.1)
		"flyover":
			_uplink(root, sc, 0.6)
			Sig.sight(root, AIM, 1.25 * sc, 0.7, 0.12)
			_drop(root, 0.8 * sc, 3 + f, 0.6)
		"smoke_screen":
			_fall(root, f, Vector3.ZERO, 0.5 * sc, 0.35, 0.9 * sc)
			_slabs(root, 5, 0.65 * sc, Vector3(0.45, 0.5, 0.5) * sc, 0.5)
			TossFx.fling(root, TossFx.casing(), BRASS, Color(AIM[1]), 3, Vector3(0, 0.6, -0.3), {"size": 0.5, "out": 1.6, "up": 3.6, "life": 1.2, "heat": 0.4, "metal": 0.6})
		"danger_close":
			_uplink(root, sc, 0.9)
			Sig.sight(root, AIM, 1.4 * sc, 0.9, 0.14)
			_drop(root, 0.9 * sc, 5 + f, 0.8)
			if f > 0:
				Sig.orbiters(root, Sig.satellite("F4F6FA", "2E58B8", "F0B840"), 3 * f, 1.5 * sc, Vector3(0, 2.9, -0.2) * sc, 0.55 * sc, 1.1, 2.6, 0.1)
		_:
			_uplink(root, sc, 0.45)
			Sig.sight(root, AIM, 0.75 * sc, 0.45, 0.09)


## The aim: a gunsight that closes on the spot, and thin lines from above that
## come together as the wait runs out. It reads the strike's own clock.
func warn(strike, tel: Node3D, rec: Dictionary) -> void:
	if not strike is DelayedStrike:
		return
	var aim := Lines.new()
	aim.strike = strike
	aim.big = strike.mode == "point" and rec.ground == "danger_close"
	aim.f = Sig.form(rec)
	tel.add_child(aim)


func land(strike, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	if not strike is DelayedStrike:
		return
	var f := Sig.form(rec)
	var r: float = strike.radius
	if strike.mode == "unit":
		if not AbilityFx.viewer_sees(strike.target):
			return
		_fall(root, f, Vector3.ZERO, 0.7 + 0.12 * f, 0.4, 0.75)
		Sig.hoops(root, AIM, [[Sig.flat(0.95), 0.0, 0.16], [Sig.flat(0.95, 0.5), 0.04, 0.12]], 0.4, {"swell": Vector2(0.2, 1.0)})
		_slabs(root, 5, 0.6, Vector3(0.36, 0.42, 0.45), 0.6)
		HandShots.burst(root, AIM, 7, 0.7, 0.14, 0.3, 0.0)
		return
	if rec.ground == "danger_close":
		# The cannon: a column as wide as what it hits, and a crown of thinner
		# ones around it in her later forms.
		_fall(root, f, Vector3.ZERO, r * 2.4, 1.0, r * 1.2)
		if f > 0:
			for i in 4 + 2 * f:
				var a := TAU * i / (4 + 2 * f)
				_fall(root, 0, Vector3(cos(a), 0, sin(a)) * r * 0.92, r * 0.24, 0.55, r * 0.2, 0.04 + 0.02 * i)
		_drop(root, r * 0.98, 6 + f, 0.7)
		Sig.hoops(root, AIM, [[Sig.flat(r * 0.98), 0.0, 0.26], [Sig.flat(r * 0.98), 0.1, 0.18], [Sig.flat(r * 0.98, 0.7), 0.05, 0.14]], 0.75, {"swell": Vector2(0.15, 1.0)})
		_slabs(root, 9, r * 0.5, Vector3(0.5, 0.95, 0.6), 1.0, 0.03)
		_slabs(root, 12, r * 0.88, Vector3(0.45, 0.5, 0.5), 0.85, 0.08)
		TossFx.fling(root, TossFx.shard(), DECK, Color(BEAM[0][1]), 20, Vector3(0, 0.3, 0), {"size": 0.4, "out": 5.0, "up": 6.5, "life": 1.0, "heat": 1.0, "ring": r * 0.6})
		PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(10, r * 0.9, r * 1.0, 3.4, 1.0, 0.1), 0.95, 0.4)
		return
	# Paint: one clean column, and the deck rings like a struck bell.
	_fall(root, f, Vector3.ZERO, r * (0.72 + 0.14 * f), 0.5, r * 0.95)
	_drop(root, r * 0.6, 3 + f, 0.45)
	Sig.hoops(root, AIM, [[Sig.flat(r * 0.97), 0.0, 0.2], [Sig.flat(r * 0.97), 0.09, 0.14]], 0.55, {"swell": Vector2(0.15, 1.0)})
	_slabs(root, 9, r * 0.62, Vector3(0.5, 0.7, 0.55), 0.85)
	TossFx.fling(root, TossFx.shard(), DECK, Color(BEAM[0][1]), 12, Vector3(0, 0.3, 0), {"size": 0.3, "out": 3.6, "up": 4.8, "life": 0.85, "heat": 1.0})
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, r * 0.5, r * 0.7, 2.2, 0.8, 0.06), 0.8, 0.4)


## Overwatch: satellites keep station over her for as long as it lasts, each
## with its line on the deck.
func help(root: Node3D, rec: Dictionary, sc: float, u, _src) -> bool:
	if rec.ground != "flyover":
		return false
	var f := Sig.form(rec)
	var a = AbilityFx._ability_of(u, "W")
	var life := float(rec.get("dur", a.duration if a != null and a.duration > 0.0 else 4.0))
	_drop(root, 0.9 * sc, 3, 0.5)
	var stay := AbilityFx.attach_root(u, life)
	if stay == null:
		return true
	var count := 2 + f
	var at := Vector3(0, 2.75, -0.1) * sc
	Sig.orbiters(stay, Sig.satellite("F4F6FA", "2E58B8", "F0B840"), count, 0.95 * sc, at, (0.42 + 0.06 * f) * sc, life, 1.9, 0.06)
	Sig.hoops(stay, AIM, [Sig.orbit(0.95 * sc, at, 0.07, 0.06)], life, {"beads": float(count), "bead_speed": 0.6})
	# Their lines, turning with them.
	var spin := AbilityFx.Spin.new()
	spin.rate = 1.9
	stay.add_child(spin)
	var rays := []
	for i in count:
		var b := TAU * i / count
		rays.append([Vector3(sin(b) * 0.95, 2.6, cos(b) * 0.95) * sc, Vector3(0, -2.5, 0) * sc, 0.13, 0.05 * i])
	RayFx.light(spin, AIM, rays, life, {"flow": 4.0, "boil": 0.2, "foot": 0.05, "tip": 0.05, "power": 0.55})
	return true


## Evac's screen is chaff and steam under a turning gunsight.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	super(field, zone, rec)
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.5)
	Sig.hoops(zone, AIM, [[Sig.flat(r * 0.6), 0.0, 0.08]], last, {"beads": 6.0, "bead_speed": 0.8, "strength": 0.7})
	AbilityFx.particles(zone, {"tex": "spark", "col": Color(1.7, 1.35, 0.7), "size": 0.08, "amount": 14 + 8 * Sig.form(rec), "life": 1.1, "ring": [0.2, r * 0.8], "dir": Vector3.UP, "spread": 20.0, "speed": 1.6, "gravity": Vector3(0, -1.5, 0)})


## The gunsight and the lines over a pending strike.
class Lines extends Node3D:
	var strike: DelayedStrike
	var big := false
	var f := 0
	var _spot: RayFx.Rays
	var _walk: Array[RayFx.Rays] = []

	func _ready() -> void:
		var wide := 0.12 if strike.mode == "unit" else 0.16
		_spot = RayFx.light(self, AIM, [RayFx.column(Vector3.ZERO, wide, 11.0)], 60.0, {"flow": 6.0, "boil": 0.15, "foot": 0.0, "floor": 0.25})
		var count := (3 + 2 * f) if big else (2 + f)
		for i in count:
			var a := TAU * i / count
			_walk.append(RayFx.light(self, AIM, [RayFx.column(Vector3.ZERO, 0.11, 11.0, 0.0, Vector3(cos(a), 0, sin(a)) * 1.2)], 60.0, {"flow": 6.0, "boil": 0.15, "foot": 0.0, "floor": 0.16}))
		var r: float = strike.radius if strike.mode == "point" else 0.8
		Sig.sight(self, AIM, r * 0.62, maxf(strike.time_left(), 0.1) + 0.05, 0.09, 1.35, 0.12)
		_process(0.0)

	func _process(_delta: float) -> void:
		if not is_instance_valid(strike):
			return
		var k := clampf(1.0 - strike.time_left() / maxf(strike.delay, 0.05), 0.0, 1.0)
		visible = not strike._landed and (strike.mode != "unit" or AbilityFx.viewer_sees(strike.target))
		_spot.power = lerpf(0.35, 1.5, k * k)
		var r: float = strike.radius if strike.mode == "point" else 0.8
		for i in _walk.size():
			var a := TAU * i / _walk.size() + k * 1.8
			_walk[i].position = Vector3(cos(a), 0, sin(a)) * r * 0.85 * (1.0 - k * k)
			_walk[i].power = lerpf(0.45, 1.4, k)


## The beam came down for her and she rode it up; it shuts from the deck.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	RayFx.light(root, BEAM[f], [RayFx.column(Vector3.ZERO, 1.1 * sc, 12.0)], 0.55, {"flow": -14.0, "floor": 1.3 * sc, "boil": 0.4})
	var rows := []
	for i in 5 + f:
		rows.append([Sig.flat(0.8 * sc, 0.2 + 0.4 * i), 0.05 * i, 0.12])
	Sig.hoops(root, AIM, rows, 0.6, {"climb": 5.0, "swell": Vector2(1.0, 0.5)})
	Sig.sight(root, AIM, 1.0 * sc, 0.6, 0.1, 1.0)
	return true


## She points up and the line from above answers, then lets go as her knees
## do (0.98 s). A ring of lamps round her goes out one by one, the last as her
## flag, or the cannon, comes down across her (1.5 s).
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	var count := 8 + 2 * f
	for i in count:
		var a := TAU * i / count
		var at := Vector3(sin(a), 0, cos(a)) * 1.05 * sc
		RayFx.light(root, AIM, [[at, Vector3(0, 0.55, 0) * sc, 0.22, 0.0]], 0.5 + 1.0 * i / count, {"tip": 0.6, "flow": 1.0, "boil": 0.3})
	RayFx.light(root, AIM, [RayFx.column(Vector3.ZERO, 0.14)], 0.95, {"flow": -3.0, "boil": 0.2, "power": 0.6})
	Sig.hoops(root, AIM, [[Sig.flat(1.05 * sc), 0.0, 0.1]], 1.5, {"strength": 0.6})
	PuffFx.burst(root, Color("6E6A62"), Color("E8E2D2"), PuffFx.ring(6 + 3 * f, 0.35 * sc, 0.32 * sc, 1.2, 0.3, 1.5), 0.5, 0.35)
	Sig.hoops(root, AIM, [[Sig.flat((0.8 + 0.1 * f) * sc), 1.62, 0.12]], 0.42, {"swell": Vector2(1.0, 0.05)})
	return true
