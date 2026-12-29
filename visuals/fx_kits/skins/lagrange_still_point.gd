extends "res://visuals/fx_kits/lagrange.gd"
## Still Point (Lagrange, Flagship): slow planets on thin rings that stop in
## place. Form 1 has amber beads, form 2 small planets, form 3 a whole solar
## system that stands still, and the further she gets the less moves. The
## reach, timing and warnings are Lagrange's own.

const Orbits := preload("res://visuals/fx_kits/skins/orbits.gd")
## Halo, body and heart of a ring's light, by form.
const LINE := [["A8741A", "FFD98A", "FFF9E8"], ["5A78D8", "C9D6FF", "FFFFFF"], ["B08A3A", "FFE9B0", "FFFFFF"]]
const CALM := [Color("A89C84"), Color("FFF6E4")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/orbits_ground.gdshader")
	grounds = ["", "", "", "", "", "held_fast", "lagrange_point", "co_orbit", "mooring", "transfer_ring"]
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## `count` beads or planets on rings of their own from `near` to `far`.
static func _system(root: Node3D, f: int, count: int, near: float, far: float, size: float, y: float, life: float, tip := 0.0, halt := 0.55, turns := 0.6) -> void:
	var rows := []
	for i in count:
		var u := i / maxf(count - 1, 1.0)
		rows.append([i % 5, lerpf(near, far, u), 0.8 + 2.4 * i, size * (0.8 + 0.4 * RiseFx.odd(i * 3)), y, Vector3(tip * sin(i * 1.7), 0, tip * cos(i * 1.7))])
	if f > 0:
		Orbits.worlds(root, rows, life, LINE[f], halt, turns)
		return
	# Form 1: beads on their threads.
	var lines := []
	for p: Array in rows:
		lines.append([p[1], p[4], 0.0, p[5]])
	Orbits.hoops(root, LINE[0], lines, life, Vector2(0.9, 1.0), 0.07)
	PropFx.play(root, Orbits.bead(), count, life, far + y + 1.0, func(i: int, t: float) -> Transform3D:
		var p: Array = rows[i]
		var left := 1.0 - clampf(t / maxf(life * halt, 0.01), 0.0, 1.0)
		var a: float = p[2] + TAU * turns * (1.0 - left * left * left)
		return Transform3D(Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, life, 0.18, 0.22) * p[3] * 0.85, 0.0001)), Basis.from_euler(p[5]) * Vector3(cos(a), 0, sin(a)) * p[1] + Vector3(0, y, 0)))


## Rings that settle: they ease in to their size and stay.
static func _settle(root: Node3D, f: int, r: float, count: int, life: float, from := 1.25, y := 0.12) -> void:
	var rows := []
	for i in count:
		rows.append([r * (1.0 - 0.17 * i), y, 0.06 * i])
	Orbits.hoops(root, LINE[f], rows, life, Vector2(from, 1.0), 0.12)


func _slabs(_root: Node3D, _count: int, _r: float, _size: Vector3, _life: float, _lean := 0.6, _delay := 0.0) -> void:
	pass


## Held Fast's clamps are beads that stand still round her knees.
func _clamps(root: Node3D, count: int, r: float, size: Vector3, life: float, _lean := -0.15) -> RiseFx.Pieces:
	var out := RiseFx.up(root, StrandFx.line(), Color.WHITE, Color.WHITE, [], 0.1)
	var stay := Node3D.new()
	out.add_child(stay)
	PropFx.play(stay, Orbits.bead(), count, life, r + 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5) / count + 0.5 * maxf(1.0 - t, 0.0)
		return Transform3D(Basis.from_scale(Vector3.ONE * size.x * 0.4 * smoothstep(0.0, 0.3, t)), Vector3(cos(a) * r, 0.24, sin(a) * r)))
	StrandFx.up(stay, StrandFx.hoop(), LINE[0], [[Orbits.hoop_at(r, 0.24), 0.0, 0.05]], life, {"taper": 0.0})
	return out


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"lagrange_point":
			_system(root, f, 2 + f, 0.7 * sc, 1.05 * sc, 0.22 * sc, 1.0 * sc, 0.6, 0.25)
		"co_orbit":
			_system(root, f, 3 + f, 0.75 * sc, 1.25 * sc, 0.22 * sc, 1.1 * sc, 0.8, 0.35)
			_settle(root, f, 1.2 * sc, 2, 0.6)
		"mooring":
			_settle(root, f, 1.1 * sc, 2 + f, 0.6, 0.4)
			PuffFx.burst(root, CALM[0], CALM[1], PuffFx.ring(7, 0.4 * sc, 0.6 * sc, 1.8, 0.3), 0.7, 0.3)
		"transfer_ring":
			# The whole system comes out round her, and one after the other stands still.
			_system(root, f, 5, 0.8 * sc, 1.7 * sc, 0.28 * sc, 1.1 * sc, 1.9, 0.12, 0.6, 0.9)
			_settle(root, f, 1.7 * sc, 3, 1.6, 0.3)
			RayFx.light(root, LINE[f], [[Vector3(0, 0.1, 0), Vector3(0, 4.0 * sc, 0), 0.5 * sc, 0.2]], 1.4, {"flow": 2.0, "tip": 0.8, "taper": 0.5})
		_:
			_settle(root, f, 1.0 * sc, 1 + f, 0.6, 1.4, 0.3)


## Lock Point: a system turns ever slower over the spot, and when it stands
## still, it takes hold. Transfer Orbit: five worlds glide along the ring and
## come to rest one by one, and a line of light shows where she will be.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = area.radius
	var wait := maxf(area.delay, 0.1)
	if rec.ground == "transfer_ring":
		var rows := []
		for i in 5 + f:
			rows.append([i % 5, r * (0.88 if i < 5 else 0.55), TAU * i / 5.0 + 0.3, 0.42 + 0.08 * (i % 2), 0.55, Vector3.ZERO])
		if f > 0:
			Orbits.worlds(tel, rows, wait + 0.25, LINE[f], 0.8, 0.45, 0.1)
		else:
			_system(tel, f, 5, r * 0.45, r * 0.88, 0.42, 0.45, wait + 0.25, 0.0, 0.8, 0.5)
		var shaft := RayFx.light(tel, LINE[f], [RayFx.column(Vector3.ZERO, r * 0.24, 11.0)], 60.0, {"flow": 1.5, "floor": r * 0.3})
		shaft.power = 0.1
		shaft.create_tween().tween_property(shaft, "power", 0.9, wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		return
	_system(tel, f, 3 + f, r * 0.3, r * 0.85, 0.3 + 0.04 * f, 0.55, wait + 0.15, 0.10, 0.92, 0.75)
	# The point itself: a small light that everything leans to.
	OrbFx.hang(tel, OrbFx.SUN, LINE[f], [[Vector3(0, 0.7, 0), 0.18 + 0.05 * f, 0.0]], wait + 0.1, {"dawn": 0.1, "boil": 0.8})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	if rec.ground == "transfer_ring":
		# She is there, and for a moment nothing else moves.
		RayFx.light(root, LINE[f], [RayFx.column(Vector3.ZERO, r * 0.34, 12.0)], 0.6, {"flow": 3.0, "floor": r * 0.5})
		_settle(root, f, r * 0.96, 3 + f, 1.0, 0.08)
		_system(root, f, 5 + f, r * 0.4, r * 0.92, 0.46, 0.7, 1.15, 0.05, 0.12, 0.1)
		PuffFx.burst(root, CALM[0], CALM[1], PuffFx.ring(14, r * 0.4, r * 0.34, 4.6, 0.6), 1.0, 0.4)
		Orbits.stars(root, Vector3(0, 0.8, 0), Color(LINE[f][1]), 18 + 10 * f, 6.0, 0.18, 0.9)
		return
	_settle(root, f, r * 0.9, 2 + f, 0.7, 0.1)
	_system(root, f, 3 + f, r * 0.12, r * 0.4, 0.3, 0.75, 0.8, 0.5, 0.2, 0.15)
	OrbFx.hang(root, OrbFx.SUN, LINE[f], [[Vector3(0, 0.75, 0), 0.34 + 0.08 * f, 0.0]], 0.5, {"dawn": 0.02, "dusk": 0.4, "swell": Vector2(1.6, 0.3), "boil": 0.8})
	PuffFx.burst(root, CALM[0], CALM[1], PuffFx.ring(9, r * 0.8, r * 0.36, -3.0, 0.4), 0.8, 0.35)


## Co-Orbit: small worlds on tilted rings round whoever is shielded. They slow
## down and stand still, and hold until the shield is done.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := _f(rec)
	if rec.ground != "co_orbit":
		_settle(root, f, 1.2 * sc, 2, 0.9)
		return true
	var own: bool = rec.get("cue", "") == "buffed"
	var life := 2.0 if own else 3.0
	if not own and _ok_kit(src):
		life = src.abilities["W"].duration
	var stay := AbilityFx.attach_root(u, life) if own else OrbitFx.wear(u, "CoOrbitShield", life, true)
	if stay != null:
		_system(stay, f, 2 if own else 3 + f, 0.95 * sc, 1.2 * sc, 0.26 * sc, 1.05 * sc, life, 0.45, 0.45, 0.8)
	return true


## Mooring Line: a thread of light runs out, and rings settle where it ends.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mooring":
		return
	var f := _f(rec)
	var from: Vector3 = u.global_position
	var to := Vector3(ev.get("px", from.x) - from.x, 0, ev.get("pz", from.z) - from.z)
	var far := clampf(to.length(), 1.0, float(ev.get("rng", 7.0)))
	var dest := AbilityFx.cast_landing(ev, Vector3(from.x, 0, from.z) + AbilityFx.aim_dir(ev, u) * far)
	far = Game.flat_dist(from, dest)
	if not Game.viewer_sees_landing(u.team, dest):
		return
	var spot := AbilityFx.spawn_root(dest, 1.4)
	if spot == null:
		return
	var cable := StrandFx.cord(u, spot, 0.2 + far / 20.0, LINE[f], [], 0.26)
	if cable != null:
		cable.to_up = 0.5
	_system(spot, f, 2 + f, 0.45, 1.05, 0.26, 0.5, 1.2, 0.15)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	_system(root, f, 2 + f, 0.6 * sc, 0.95 * sc, 0.2 * sc, 0.0, 0.75, 0.6, 0.3, 0.2)
	Orbits.stars(root, Vector3.ZERO, Color(LINE[f][1]), 6 + 3 * f, 1.8, 0.13, 0.6)


## She is not there: a thin upright line fades and the rings lie still.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	RayFx.light(root, LINE[f], [[Vector3(0, 0.05, 0), Vector3(0, 2.4 * sc, 0), 0.16, 0.0]], 0.8, {"flow": 0.0, "tip": 0.9, "taper": 0.3, "boil": 0.0})
	_system(root, f, 5, 0.5 * sc, 1.3 * sc, 0.2 * sc, 0.95 * sc, 1.4, 0.0, 0.01, 0.0)
	return true


## Her planets drifted off as she bowed. When she is gone they come back, and
## move on without her: slowly out and away.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, 1.55, func() -> void:
		_settle(root, f, 1.4 * sc, 2, 1.2, 0.5)
		for k in 5:
			PropFx.play(root, Orbits.bead() if f == 0 else Orbits.world(k), 1, 1.6, 5.0 * sc, func(_i: int, t: float) -> Transform3D:
				var u := t / 1.6
				var a := 0.8 + 2.4 * k + 1.8 * u * u
				var r := (0.57 + 0.12 * k + 1.1 * u * u) * sc
				return Transform3D(Basis.from_scale(Vector3.ONE * 0.22 * sc * clampf((1.6 - t) / 0.5, 0.0, 1.0) * minf(t / 0.15, 1.0) + Vector3.ONE * 0.0001), Vector3(cos(a) * r, (0.35 + 0.8 * u) * sc, sin(a) * r))))
	return true
