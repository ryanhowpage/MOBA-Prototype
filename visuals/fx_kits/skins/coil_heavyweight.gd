extends "res://visuals/fx_kits/coil.gd"
## Heavyweight: his field is the ropes of a boxing ring. They go up round every
## fight, he leaves glove prints on the deck, and the bell rings when he lands
## one. Two old ropes, then three under the lights, then the live ones he
## carries himself. Presentation only.

const Loud := preload("res://visuals/fx_kits/skins/loud.gd")
## The current in the ropes: pale sky, away from the blue team's blue.
const LIVE := ["2E8FB4", "9FE6FF", "FAFEFF"]
## Bell and ring lights.
const BELL := ["B87414", "FFC85A", "FFF8E0"]
const ROPE := [["9A6A28", "F0C070", "FFF4DC"], ["1E8C98", "7AE4E0", "F4FFFF"], ["2E8FB4", "9FE6FF", "FAFEFF"]]
const GLOVES := [["B87A2C", "E8DCC4"], ["FFC23A", "F6F2E6"], ["D88A4E", "9FE6FF"]]
const POST := ["6A4A2C", "1E7078", "B87444"]
const DUST := [Color("7C7264"), Color("E6DCCB")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/coil_heavyweight.gdshader")
	motes = false


func _glove(f: int) -> ArrayMesh:
	return Loud.glove(GLOVES[f][0], GLOVES[f][1], 0.12 + 0.08 * f)


## Glove prints on the deck, one after the other, at `spots` ([where, turn]).
func _prints(root: Node3D, f: int, spots: Array, size: float, life: float, gap := 0.06) -> void:
	for i in spots.size():
		var p := Loud.floor_at(root, Loud.GLOVE, size, life, {"main": GLOVES[f][0], "second": "FFF4DC", "open": 0.05, "shut": life * 0.5, "power": 1.1}, spots[i][0], gap * i)
		p.rotation.y = spots[i][1]
		if i % 2 == 1:
			p.scale.x = -p.scale.x


## The bell: rings that ring, thin and gold, `count` strokes.
func _bell(root: Node3D, at: Vector3, r: float, count := 1, gap := 0.3) -> void:
	var rings := []
	for i in count:
		for k in 2:
			rings.append([Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * r * (1.0 - 0.35 * k)), at), gap * i + 0.05 * k, 0.16 - 0.06 * k])
	StrandFx.up(root, StrandFx.hoop(), BELL, rings, 0.42, {"swell": Vector2(0.25, 1.0), "taper": 0.0, "wriggle": 0.03, "wriggle_size": 9.0})


func _current(root: Node3D, f: int, bolts: Array, life: float) -> void:
	ArcFx.strike(root, LIVE if f != 1 else ROPE[1], bolts, life)


## Current that runs along the ropes, side by side.
func _live_ropes(root: Node3D, r: float, low: float, life: float) -> void:
	var half := r * sqrt(0.5)
	var bolts := []
	for i in 4:
		var turn := Basis(Vector3.UP, PI / 2.0 * i)
		bolts.append([turn * Vector3(-half, low, half), turn * Vector3(0, low, half), 0.3, 0.04 * i])
		bolts.append([turn * Vector3(0, low, half), turn * Vector3(half, low, half), 0.3, 0.04 * i + 0.02])
	ArcFx.strike(root, LIVE, bolts, life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Loud.form(rec)
	match rec.ground:
		"dipole":
			_bell(root, Vector3(0, 1.3 * sc, 0), 1.0 * sc)
			_prints(root, f, [[Vector3(-0.35, 0, 0.2) * sc, 0.2], [Vector3(0.35, 0, 0.0) * sc, -0.2]], 0.42 * sc, 0.7)
		"field_collapse":
			_bell(root, Vector3(0, 2.5 * sc, 0), 1.6 * sc, 2, 0.16)
			_current(root, f, ArcFx.cage(4 + 2 * f, 0.9 * sc, 2.2 * sc, 0.5, 0.2), 0.5)
		"winding":
			_current(root, f, ArcFx.cage(3 + f, 0.5 * sc, 1.4 * sc, 0.4), 0.25)
		_:
			_current(root, f, ArcFx.cage(3 + f, 0.6 * sc, 1.6 * sc, 0.45), 0.3)


## Five in a row: the bell goes, a print the size of the blast stays on the
## deck, and the shock jumps to everyone it reaches.
func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := Loud.form(rec)
	ArcFx.link(u, target, LIVE, 0.3, 0.6)
	if ev.get("pe", "") != "chain_shock":
		return true
	var p = u.data.passive if u.get("data") != null else null
	var r: float = p.radius if p != null and p.radius > 0.0 else 2.5
	AbilityFx.ground_flash(root, rec, r, AbilityFx.DAMAGE_EDGE)
	_bell(root, Vector3(0, 1.7, 0), 1.3)
	_current(root, f, ArcFx.crawl(5 + f, r, 0.6, 0.7), 0.5)
	if f > 0:
		Loud.ropes(root, ROPE[f], POST[f], r * 0.8, 0.35, 0.3, 1 + f, 0.45, {"swell": Vector2(0.3, 1.0)}, 0.12, false)
	# Looked up here, so an online client shows the jumps too.
	for e in Game.units:
		if e == target or not AbilityFx._ok(e) or e.team == u.team or e.get("is_structure") == true or e.get("is_ward") == true \
				or e.get("alive") == false or e.get("targetable") == false:
			continue
		if Game.flat_dist(target.global_position, e.global_position) <= r + float(e.get("radius") if e.get("radius") != null else 0.0):
			ArcFx.link(target, e, LIVE, 0.4, 0.6, 1.0)
	return true


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := Loud.form(rec)
	var r: float = area.radius
	Loud.ropes(tel, ROPE[f], POST[f], r * 0.78, 0.4, 0.3, 2 + mini(f, 1), area.delay + 0.15, {"swell": Vector2(1.0, 0.9)}, 0.11)
	# Both fists over his head, about to come down.
	var fists := []
	for s in [-1.0, 1.0]:
		fists.append([Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3.ONE * (0.6 + 0.08 * f)), Vector3(0.30 * s, 2.5, 0)), 0.0])
	Loud.stand(tel, _glove(f), fists, area.delay + 0.1, {"climb": -1.6})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := Loud.form(rec)
	var r: float = area.radius
	match rec.ground:
		"winding":
			_spin(root, f, r)
		"field_collapse":
			_last_round(root, f, r)
		_:
			_slam(root, f, r)


## Magnet Spin: a hook that goes all the way round, with the ropes behind it.
func _spin(root: Node3D, f: int, r: float) -> void:
	var fists := []
	for i in 2 + f:
		var a := TAU * i / (2 + f)
		# Each flies knuckles first.
		fists.append([Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * (0.85 + 0.08 * f)), Vector3(cos(a), 0, sin(a)) * r * 0.78 + Vector3(0, 0.95, 0)), 0.0])
	Loud.stand(root, _glove(f), fists, 0.55, {"circle": 11.0})
	for i in 2 + mini(f, 1):
		var wide: float = r * [0.94, 0.78, 0.6][i]
		var arcs := []
		for k in 2:
			arcs.append([Transform3D(Basis(Vector3.UP, 2.1 * i + PI * k) * Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0, 0.45 + 0.4 * i, 0)), 0.03 * i, 0.4])
		StrandFx.up(root, StrandFx.arc(2.4), ROPE[f] if i != 1 else BELL, arcs, 0.55, {"spin": 11.0, "swell": Vector2(0.45, 1.0), "wriggle": 0.02 + 0.02 * f})
	var spots := []
	for i in 5 + f:
		var a := TAU * i / (5 + f)
		spots.append([Vector3(cos(a), 0, sin(a)) * r * 0.7, -a])
	_prints(root, f, spots, 0.42, 0.8, 0.03)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(12, r * 0.5, 0.8, 5.0, 0.5), 0.6, 0.35)
	if f == 2:
		_current(root, f, ArcFx.crawl(6, r, 0.6, 0.4, 0.05), 0.45)


## Polar Slam: the whole ring jumps, and there is a print in the middle of it.
func _slam(root: Node3D, f: int, r: float) -> void:
	_prints(root, f, [[Vector3(-0.42, 0, 0) * r * 0.8, 0.12], [Vector3(0.42, 0, 0) * r * 0.8, -0.12]], r * 0.36, 1.1, 0.0)
	Loud.ropes(root, ROPE[f], POST[f], r * 0.84, 0.3, 0.32, 2 + mini(f, 1), 0.75, {"swell": Vector2(0.55, 1.0), "climb": 0.35, "wriggle": 0.05}, 0.14, false)
	_bell(root, Vector3(0, 1.0, 0), r * 0.7)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(14, r * 0.55, 1.0, 4.5, 1.2), 0.75, 0.45)
	_current(root, f, ArcFx.crawl(5 + 2 * f, r, 0.6, 0.6), 0.5)
	if f == 2:
		_live_ropes(root, r * 0.84, 0.95, 0.6)


## Magnetic Collapse: a full ring goes up at the edge of his reach, the lights
## come on over it, and the ropes snap in on everybody.
func _last_round(root: Node3D, f: int, r: float) -> void:
	var canvas := Loud.floor_at(root, Loud.CANVAS, r * 0.66, 1.0, {"main": ROPE[f][1], "second": "D8D0BE", "open": 0.08, "shut": 0.6, "power": 0.8})
	canvas.transparency = 0.0
	Loud.ropes(root, ROPE[f], POST[f], r * 0.94, 0.45, 0.42, 3, 0.62, {"swell": Vector2(1.0, 0.2), "wriggle": 0.03}, 0.2)
	Loud.ropes(root, BELL if f < 2 else LIVE, POST[f], r * 0.94, 0.65, 0.42, 2, 0.5, {"swell": Vector2(1.0, 0.12)}, 0.12, false)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(20, r * 0.8, 1.4, -12.0, 0.6), 0.6, 0.4)
	var fists := []
	var count := 6 + 2 * f
	for i in count:
		var a := TAU * (i + 0.5) / count
		var out := Vector3(cos(a), 0, sin(a))
		fists.append([out, 0.02 * (i % 3)])
	# Gloves fly in from every side with them.
	PropFx.play(root, _glove(f), count, 0.45, r + 1.0, func(i: int, t: float) -> Transform3D:
		var on: float = t - fists[i][1]
		if on <= 0.0:
			return PropFx.GONE
		var u := clampf(on / 0.36, 0.0, 1.0)
		var out: Vector3 = fists[i][0]
		return Transform3D(Basis(Quaternion(Vector3.UP, -out)) * Basis.from_scale(Vector3.ONE * 0.95 * PropFx.pop(on, 0.42, 0.08, 0.08)), out * lerpf(r * 0.85, 0.7, u * u) + Vector3(0, 1.0, 0)), Loud.SHINE)
	for i in 2 + f:
		var a := TAU * i / (2 + f) + PI / 4.0
		Loud.spotlight(root, BELL, 0.9, 0.9, 6.0, Vector3(cos(a), 0, sin(a)) * r * 0.42, 0.35, 0.04 * i)
	# Everything meets.
	MomentKit.later(root, 0.3, func() -> void:
		_bell(root, Vector3(0, 1.3, 0), 2.6)
		_current(root, f, ArcFx.cage(6 + f, 1.4, 2.8, 0.7, 0.15), 0.5)
		RayFx.light(root, LIVE, [RayFx.column(Vector3(0, 0.1, -0.2), 1.1 + 0.3 * f, 5.5)], 0.4, {"floor": 1.6, "tip": 0.7}).power = 0.7
		_prints(root, f, [[Vector3.ZERO, 0.0]], 1.5, 0.8))
	if f == 2:
		_live_ropes(root, r * 0.9, 1.0, 0.35)


## Polar Slam's shield: his corner of the ring stands round him.
func help(_root: Node3D, rec: Dictionary, sc: float, u, _src) -> bool:
	if rec.ground != "poles":
		return true
	var f := Loud.form(rec)
	var secs := _shield_time(u)
	var on := AbilityFx.attach_root(u, secs + 0.2)
	if on == null:
		return true
	var turn := AbilityFx.Spin.new()
	turn.rate = 0.7
	on.add_child(turn)
	Loud.ropes(turn, ROPE[f], POST[f], 1.25 * sc, 0.5 * sc, 0.42 * sc, 2 + mini(f, 1), secs, {"beads": 4.0, "bead_speed": 1.4, "bead_power": 1.0, "wriggle": 0.015 * f}, 0.12)
	return true


## Charged Fist: current crawls over both gloves until the punch.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var f := Loud.form(rec)
	var m = root.get_parent().get("model")
	for hand in ["hand_l", "hand_r"]:
		var h = m.get(hand) if m != null else null
		if h is Node3D:
			var fist := Fist.new()
			fist.hand = h
			root.add_child(fist)
			var bolts := []
			for i in 4 + f:
				var a := Vector3(sin(i * 2.4), 0.7 * cos(i * 4.1), cos(i * 2.4)).normalized()
				bolts.append([a * 0.16 * sc, a * (0.5 + 0.08 * f) * sc, 0.34 * sc, 0.0])
			ArcFx.strike(fist, LIVE, bolts, life, 0.35)
			fist.add_child(AbilityFx.sprite(Color(BELL[1], 0.7), 0.8 * sc, "dot", Vector3.ZERO))
			StrandFx.up(fist, StrandFx.hoop(), BELL, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.42 * sc), Vector3.ZERO), 0.0, 0.08]], life, {"taper": 0.0, "spin": 5.0, "beads": 2.0})


## Footwork: a print left, a print right, all the way in.
func dash(u, rec: Dictionary) -> bool:
	var f := Loud.form(rec)
	PathFx.dash(u, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.normalized().cross(Vector3.UP) * (0.32 if n % 2 == 0 else -0.32)
		_prints(root, f, [[side, atan2(-way.x, -way.z)]], 0.36, 0.7)
		StrandFx.up(root, StrandFx.line(), ROPE[f], [[Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), Vector3(0, 0.9, 0) + side), 0.0, 0.22], [Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), Vector3(0, 1.25, 0) - side), 0.02, 0.14]], 0.35)
		if f == 2:
			ArcFx.strike(root, LIVE, [[side, way * 0.9 + Vector3(0, 1.1, 0), 0.5, 0.0]], 0.35))
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var f := Loud.form(rec)
	if rec.ground != "dipole":
		_current(root, f, ArcFx.cage(3, 0.6 * sc, 0.9 * sc, 0.4), 0.3)
		return
	# The one they came to see: the glove goes in, the bell rings.
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		way = Vector3(u.global_position.x - src.global_position.x, 0, u.global_position.z - src.global_position.z)
		way = way.normalized() if way.length() > 0.05 else Vector3(0, 0, 1)
	_jab(root, f, way, -0.9 * sc, 0.1 * sc, 1.35 * sc, 0.4)
	_bell(root, Vector3(0, 0.5, 0), 1.5 * sc)
	var out := []
	for i in 6 + f:
		var a := TAU * i / (6 + f)
		out.append([Vector3.ZERO, Vector3(sin(a), 0.75 * cos(a) + 0.1, 0.4 * sin(a * 2.0)) * 1.3 * sc, 0.5, 0.0])
	_current(root, f, out, 0.4)
	StrandFx.up(root, _star(), BELL, [[StrandFx.facing(Vector3(0, 0.1, 0.3), 1.7 * sc), 0.02, 0.14]], 0.35, {"swell": Vector2(0.3, 1.0), "taper": 0.0})


## A glove that goes from `a` to `b` along `way`, and back.
func _jab(root: Node3D, f: int, way: Vector3, a: float, b: float, size: float, life: float) -> void:
	var face := Basis(Quaternion(Vector3.UP, way))
	PropFx.play(root, _glove(f), 1, life, 3.0, func(_i: int, t: float) -> Transform3D:
		var u := t / life
		var out := smoothstep(0.0, 0.25, u) * (1.0 - 0.6 * smoothstep(0.5, 1.0, u))
		return Transform3D(face * Basis.from_scale(Vector3.ONE * size * maxf(PropFx.pop(t, life, 0.06, 0.12), 0.001)), way * lerpf(a, b, out)), Loud.SHINE)


## The burst a comic draws round a punch.
static func _star() -> ArrayMesh:
	var pts := []
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(Vector2(cos(a), sin(a)) * (0.5 if i % 2 == 0 else 0.29))
	return StrandFx.sign_of("heavyweight_star", pts)


## Basic attack: a straight right you can see coming, a little too late.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := Loud.form(rec)
	_jab(pivot, f, Vector3(0, 0, 1), 0.3, maxf(gap - 0.3, 0.6), 0.62 + 0.06 * f, 0.26)
	StrandFx.up(pivot, StrandFx.line(), ROPE[f], [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, maxf(gap - 0.3, 0.6), 1)), Vector3(0.12, 0.1, 0.3)), 0.0, 0.16], [Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, maxf(gap - 0.5, 0.5), 1)), Vector3(-0.12, -0.08, 0.3)), 0.02, 0.10]], 0.22, {"draw_time": 0.07})
	StrandFx.up(pivot, _star(), BELL, [[Transform3D(Basis.from_scale(Vector3.ONE * (0.7 + 0.12 * f)), Vector3(0, 0, gap)), 0.08, 0.09]], 0.22, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	if f == 2:
		ArcFx.strike(pivot, LIVE, [[Vector3(0, 0, gap), Vector3(0.4, 0.45, gap - 0.1), 0.3, 0.06], [Vector3(0, 0, gap), Vector3(-0.45, 0.2, gap), 0.3, 0.08]], 0.2)
	return true


## The winner has been carried out: the ring lights go out one by one over an
## empty canvas.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Loud.form(rec)
	Loud.floor_at(root, Loud.CANVAS, 1.15 * sc, 1.3, {"main": ROPE[f][1], "second": "D8D0BE", "open": 0.05, "shut": 0.4, "power": 0.8})
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		Loud.spotlight(root, BELL, 0.45 * sc, 0.45 + 0.22 * i, 4.6 * sc, Vector3(cos(a), 0, sin(a)) * 0.7 * sc, 0.5)
	Loud.ropes(root, ROPE[f], POST[f], 1.5 * sc, 0.4 * sc, 0.32 * sc, 2 + mini(f, 1), 1.1, {}, 0.1)
	# He was already off the canvas, both gloves up: the light takes him the rest of the way.
	RayFx.light(root, ROPE[f], [RayFx.column(Vector3(0, 0.6 * sc, 0), 0.6 * sc, 9.0)], 0.4, {"flow": 12.0, "foot": 0.1}).power = 0.6
	return true


## He sits. The bell rings three times, and nobody gets up.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Loud.form(rec)
	var gone: float = Loud.AT_REST
	MomentKit.later(root, 1.04, func() -> void:
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(7, 0.35 * sc, 0.4 * sc, 1.1, 0.3), 0.6, 0.45))
	# RINGS in his sound kit.
	MomentKit.later(root, 1.12, func() -> void:
		_bell(root, Vector3(0, 2.3 * sc, 0), 1.1 * sc, 3, 0.32))
	MomentKit.later(root, gone, func() -> void:
		Loud.floor_at(root, Loud.CANVAS, 1.0 * sc, 1.0, {"main": ROPE[f][1], "second": "D8D0BE", "open": 0.05, "shut": 0.6, "power": 0.8})
		Loud.throw(root, _glove(f), 2, Vector3(0, 0.8 * sc, 0), 0.8, 1.4, 0.6 * sc, 1.2)
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.4 * sc, 0.7 * sc, 1.4, 0.5), 0.9, 0.5)
		Loud.spotlight(root, BELL, 0.7 * sc, 0.9, 4.6 * sc, Vector3.ZERO, 0.45))
	return true
