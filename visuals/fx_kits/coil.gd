extends FxKit
## Coil's effects: magnetism you can see. Lightning jumps off his fists, scrap
## whirls in the field around him, iron filings stand up out of the deck, and
## field lines arc from pole to pole.

## Glow, body and heart of his lightning and field lines.
const SPARK := ["7A22D0", "FF4FD0", "FFF2FF"]
const FIELD := ["4A2AC0", "8E6BFF", "F6F0FF"]
const IRON := Color("39334A")
const SCRAP := Color("6B6478")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/coil.gdshader")
	grounds = ["discharge", "winding", "poles", "dipole", "field_collapse"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"dipole":
			# Charged Fist's own look is on the fist (aura) and behind the dash.
			ArcFx.strike(root, SPARK, ArcFx.cage(5, 0.7 * sc, 1.3 * sc, 0.45), 0.3)
		"field_collapse":
			ArcFx.strike(root, SPARK, ArcFx.cage(8, 0.9 * sc, 2.4 * sc, 0.6, 0.2), 0.55)
		"winding":
			# The coils on his fists catch; land() draws the spin itself.
			ArcFx.strike(root, SPARK, ArcFx.cage(4, 0.5 * sc, 1.4 * sc, 0.4), 0.25)
		_:
			ArcFx.strike(root, SPARK, ArcFx.cage(4, 0.6 * sc, 1.7 * sc, 0.45), 0.35)


## Polarity at full charge: the punch discharges into the deck around the
## target, and jumps to every enemy it shocks.
func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	ArcFx.link(u, target, SPARK, 0.3, 0.6)
	if ev.get("pe", "") != "chain_shock":
		return true
	var p = u.data.passive if u.get("data") != null else null
	var r: float = p.radius if p != null and p.radius > 0.0 else 2.5
	AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE)
	ArcFx.strike(root, SPARK, ArcFx.crawl(7, r, 0.7, 0.7) + ArcFx.cage(4, 0.8, 1.9, 0.5), 0.5)
	AbilityFx.flash(root, Vector3(0, 1.0, 0), rec.accent, 1.2, 0.2)
	_sparks(root, Vector3(0, 0.9, 0), rec, 16)
	# Looked up here, so an online client shows the jumps too.
	for e in Game.units:
		if e == target or not AbilityFx._ok(e) or e.team == u.team or e.get("is_structure") == true or e.get("is_ward") == true \
				or e.get("alive") == false or e.get("targetable") == false:
			continue
		if Game.flat_dist(target.global_position, e.global_position) <= r + float(e.get("radius") if e.get("radius") != null else 0.0):
			ArcFx.link(target, e, SPARK, 0.4, 0.6, 1.0)
	return true


## The slam gathers: filings stand up and lightning runs into the fists.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	_filings(tel, RiseFx.ring(14, r * 0.55, Vector3(0.14, 0.34, 0.14), 0.2, 0.0, 0.6), area.delay + 0.1)
	ArcFx.strike(tel, FIELD, ArcFx.cage(6, r * 0.5, 2.0, 0.55, 0.12), area.delay + 0.1)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"winding":
			# Scrap torn off the deck is whipped around him, with the field after it.
			BeltFx.ring(root, TossFx.shard(), SCRAP, rec.color, 18, r * 0.82, 0.72,
					{"speed": 11.0, "from": 0.25, "to": 1.15, "open": 0.22, "size": 0.42, "high_at": 0.85, "rough_y": 0.45, "spin": 9.0, "glow": 0.9})
			for i in 3:
				var up := 0.35 + 0.5 * i
				var wide: float = r * [0.96, 0.8, 0.6][i]
				StrandFx.up(root, StrandFx.arc(2.6), SPARK if i != 1 else FIELD,
						[[Transform3D(Basis(Vector3.UP, 2.1 * i) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0, up, 0)), 0.03 * i, 0.55],
						[Transform3D(Basis(Vector3.UP, 2.1 * i + PI) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0, up, 0)), 0.03 * i, 0.4]],
						0.55, {"spin": 13.0, "swell": Vector2(0.45, 1.0), "wriggle": 0.05})
			ArcFx.strike(root, SPARK, ArcFx.crawl(6, r, 0.6, 0.4, 0.05), 0.45)
			PuffFx.burst(root, Color("4B4358"), Color("A596B8"), PuffFx.ring(12, r * 0.5, 0.8, 5.0, 0.5), 0.6, 0.35)
			_sparks(root, Vector3(0, 0.8, 0), rec, 20)
		"field_collapse":
			_collapse(root, rec, r)
		_:
			# Both fists hit: filings stand up all round in the field, spike on spike.
			_filings(root, RiseFx.ring(7, r * 0.34, Vector3(0.32, 1.25, 0.32), 0.25, 0.0, 0.5), 0.95)
			_filings(root, RiseFx.ring(13, r * 0.6, Vector3(0.30, 0.95, 0.30), 0.55, 0.05, 0.5), 0.95)
			_filings(root, RiseFx.ring(20, r * 0.84, Vector3(0.22, 0.55, 0.22), 0.75, 0.1, 0.5), 0.9)
			ArcFx.strike(root, SPARK, ArcFx.crawl(8, r, 0.75, 0.9), 0.55)
			PuffFx.burst(root, Color("4B4358"), Color("A596B8"), PuffFx.ring(14, r * 0.55, 1.0, 4.5, 1.2), 0.75, 0.4)
			_sparks(root, Vector3(0, 0.4, 0), rec, 22)


## Magnetic Collapse catching someone it had magnetized: the field snaps tight
## between the two of them. (px, pz) is where they are dragged.
func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, rec: Dictionary) -> void:
	if what != "drag":
		return
	var to := Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 0.0))) - Vector3(root.global_position.x, 0.0, root.global_position.z)
	var mid := to * 0.5 + Vector3(0, 1.5, 0)
	ArcFx.strike(root, SPARK, [[Vector3(0, 1.0, 0), mid, 0.9, 0.0], [mid, to + Vector3(0, 1.1, 0), 0.9, 0.02]] + ArcFx.cage(5, 0.7, 1.8, 0.6), 0.45)
	_filings(root, RiseFx.ring(7, 0.7, Vector3(0.2, 0.8, 0.2), 0.5, 0.0, 0.6), 0.6)
	_sparks(root, Vector3(0, 0.9, 0), rec, 12)


func moment_life(_what: String) -> float:
	return 1.0


## Magnetic Collapse: field lines, scrap and lightning all fall in on him, and
## the charge goes up where they meet.
func _collapse(root: Node3D, rec: Dictionary, r: float) -> void:
	var lines := []
	for i in 12:
		var high := r * (0.42 + 0.14 * RiseFx.odd(i * 3))
		lines.append([Transform3D(Basis(Vector3.UP, TAU * i / 12.0) * Basis.from_scale(Vector3(r * 0.97, high, 1)), Vector3.ZERO), 0.015 * (i % 4), 0.5])
	StrandFx.up(root, _loop(), FIELD, lines, 0.7, {"swell": Vector2(1.0, 0.18), "taper": 0.0, "beads": 2.0, "bead_speed": -3.0, "bead_power": 1.0, "wriggle": 0.05})
	BeltFx.ring(root, TossFx.shard(), SCRAP, rec.color, 26, r * 0.82, 0.62,
			{"speed": 2.6, "from": 1.12, "to": 0.12, "open": 0.12, "shut": 0.42, "size": 0.55, "high_at": 0.9, "rough_y": 0.6, "rough_r": r * 0.14, "spin": 8.0, "glow": 0.9})
	PuffFx.burst(root, Color("4B4358"), Color("B7A3CC"), PuffFx.ring(20, r * 0.8, 1.5, -13.0, 0.6), 0.6, 0.4)
	var bolts := []
	for i in 7:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / 7.0
		var out := Vector3(sin(a), 0, cos(a))
		bolts.append([out * r * 0.93 + Vector3(0, 0.1, 0), out * r * 0.45 + Vector3(0, 0.9, 0), 0.8, 0.05 * RiseFx.odd(i * 3)])
		bolts.append([out * r * 0.45 + Vector3(0, 0.9, 0), Vector3(0, 1.1, 0), 0.8, 0.05 * RiseFx.odd(i * 3) + 0.04])
	ArcFx.strike(root, SPARK, bolts, 0.55)
	# Everything meets.
	ArcFx.strike(root, SPARK, ArcFx.cage(8, 1.5, 2.9, 0.8, 0.15, 0.3), 0.5)
	RayFx.light(root, SPARK, [RayFx.column(Vector3(0, 0.1, -0.2), 1.5, 5.5, 0.3)], 0.42, {"floor": 1.6, "tip": 0.7})
	_filings(root, RiseFx.ring(9, 1.15, Vector3(0.3, 0.95, 0.3), -0.35, 0.26, 0.5), 0.75)
	# The other pole: a wave of field and dust rolls out and throws the rest.
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * (1.0 - 0.07 * i)), Vector3(0, 0.25 + 0.5 * i, 0)), 0.16 + 0.03 * i, 0.5 - 0.1 * i])
	StrandFx.up(root, StrandFx.hoop(), SPARK, hoops, 0.5, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
	PuffFx.burst(root, Color("4B4358"), Color("B7A3CC"), PuffFx.ring(16, r * 0.3, 1.3, 12.0, 0.5, 0.18), 0.6, 0.38)


## Polar Slam's shield: field lines run from his head to his feet all around.
func help(_root: Node3D, rec: Dictionary, sc: float, u, _src) -> bool:
	if rec.ground != "poles":
		return true
	var secs := _shield_time(u)
	var on := AbilityFx.attach_root(u, secs + 0.2)
	if on == null:
		return true
	var lines := []
	for i in 7:
		lines.append([Transform3D(Basis(Vector3.UP, TAU * i / 7.0) * Basis.from_scale(Vector3(1.15, 2.5, 1) * sc), Vector3.ZERO), 0.04 * i, 0.3])
	StrandFx.up(on, _meridian(), FIELD, lines, secs, {"spin": 1.7, "beads": 1.0, "bead_speed": 1.4, "bead_power": 1.0, "taper": 0.0, "swell": Vector2(1.0, 1.0), "strength": 0.85})
	return true


static func _shield_time(u) -> float:
	var kit = u.get("abilities")
	return clampf(kit.W.duration, 0.8, 4.0) if kit is Dictionary and kit.get("W") != null else 2.5


## Charged Fist: lightning crawls over both fists until the punch.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	var m = root.get_parent().get("model")
	for hand in ["hand_l", "hand_r"]:
		var h = m.get(hand) if m != null else null
		if h is Node3D:
			var f := Fist.new()
			f.hand = h
			root.add_child(f)
			var bolts := []
			for i in 6:
				var a := Vector3(sin(i * 2.4), 0.7 * cos(i * 4.1), cos(i * 2.4)).normalized()
				bolts.append([a * 0.16 * sc, a * 0.62 * sc, 0.36 * sc, 0.0])
			ArcFx.strike(f, SPARK, bolts, life, 0.35)
			f.add_child(AbilityFx.sprite(Color(SPARK[1]), 0.9 * sc, "dot", Vector3.ZERO))


## Lightning strikes the deck behind him as he lunges.
func dash(u, _rec: Dictionary) -> bool:
	PathFx.dash(u, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.normalized().cross(Vector3.UP) * (0.35 if n % 2 == 0 else -0.35)
		ArcFx.strike(root, SPARK, [[side, way * 0.9 + Vector3(0, 1.1, 0), 0.6, 0.0], [-side * 0.6, side * 1.6 - way * 0.6 + Vector3(0, 0.06, 0), 0.5, 0.03]], 0.4)
		_filings(root, RiseFx.ring(4, 0.35, Vector3(0.16, 0.5, 0.16), 0.5, 0.02, 0.8, n), 0.5))
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "dipole":
		# The charged punch lands.
		var out := []
		for i in 8:
			var a := TAU * i / 8.0
			out.append([Vector3.ZERO, Vector3(sin(a), 0.75 * cos(a) + 0.1, 0.4 * sin(a * 2.0)) * 1.35 * sc, 0.6, 0.0])
		ArcFx.strike(root, SPARK, out, 0.4)
		StrandFx.up(root, StrandFx.hoop(), FIELD, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3.ZERO), 0.0, 0.4]], 0.35, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
		_sparks(root, Vector3.ZERO, rec, 18)
	else:
		ArcFx.strike(root, SPARK, ArcFx.cage(3, 0.6 * sc, 0.9 * sc, 0.4), 0.3)


## Iron filings: thin dark spikes that glow at the tips.
func _filings(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), IRON, Color(SPARK[1]), pieces, life, 0.16, 0.74)


static func _sparks(root: Node3D, at: Vector3, rec: Dictionary, count: int) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(rec.color).lightened(0.35), "pos": at, "once": true, "amount": count,
		"life": 0.5, "speed": 5.0, "spread": 180.0, "gravity": Vector3(0, -9, 0), "size": 0.09})


## A field line from the middle of a unit circle out to its rim, one unit high.
static func _loop() -> ArrayMesh:
	return _line("loop", func(u: float) -> Vector3: return Vector3(lerpf(0.06, 1.0, u), sin(PI * pow(u, 0.8)), 0))


## A field line from the top of a unit body around to its foot.
static func _meridian() -> ArrayMesh:
	return _line("meridian", func(u: float) -> Vector3:
		var a := PI * lerpf(0.05, 0.95, u)
		return Vector3(pow(sin(a), 1.6), 0.5 + 0.5 * cos(a), 0))


static var _lines := {}


static func _line(key: String, at: Callable) -> ArrayMesh:
	if not _lines.has(key):
		var pts := []
		for i in 29:
			pts.append(at.call(i / 28.0))
		_lines[key] = StrandFx.strip(pts)
	return _lines[key]


## Rides on a hand, wherever the pose takes it.
class Fist extends Node3D:
	var hand: Node3D

	func _process(_delta: float) -> void:
		if is_instance_valid(hand) and hand.is_inside_tree():
			global_position = hand.global_position
