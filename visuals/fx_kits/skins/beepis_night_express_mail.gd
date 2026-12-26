extends "res://visuals/fx_kits/beepis.gd"
## Night Express Mail (Beepis): every shot is a sealed letter that bursts into
## light, and paper cranes fly behind. One lantern's worth of post in his first
## form, a sleigh's in his second, and in his third the letters are light and
## the trail is a comet's. Presentation only.

const Winter := preload("res://visuals/fx_kits/skins/winter.gd")
const LAMP := ["B8761E", "FFD27A", "FFFBEC"]
const STAR := ["6A48C8", "C0A8FF", "FFFFFF"]
const DUST := [Color("6E6048"), Color("F2E2C0")]


func _init() -> void:
	super()
	shapes = ["letter"]


static func _ink(f: int) -> Array:
	return STAR if f == 2 else LAMP


## Letters thrown out of a bag that go off like small lamps at the end.
func _post(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 0.7, way := Vector3.ZERO) -> void:
	Winter.toss(root, Winter.letter(f == 2), count, at, out, up, size, life, 0.0, way)
	Winter.sparks(root, Color(_ink(f)[1]), at, 6 + 5 * f, out * 1.2 + 1.0, 0.08, "spark" if f == 2 else "dot", life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	var ink := _ink(f)
	match rec.ground:
		"rail_spike":
			_post(root, f, 4 + 2 * f, Vector3(0, 0.9, 0) * sc, 1.8, 1.6, 0.34 * sc)
			Winter.postmark(root, ink, 0.75 * sc, 0.45)
		"thruster_burst":
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.5 * sc, 0.7 * sc, 3.0, 0.6), 0.75, 0.4)
			Winter.circle(root, Winter.crane(f == 2), 2 + f, 0.8 * sc, 0.8 * sc, 0.6 * sc, 0.6, 1.1, 0.8)
			_post(root, f, 3 + 2 * f, Vector3(0, 0.6, 0) * sc, 2.6, 1.2, 0.31 * sc)
		"charged_slug":
			# Special delivery: the stamp comes down and the letter is sealed.
			_stamp(root, Vector3(0, 2.0, 0.1) * sc, 0.55 * sc)
			Winter.postmark(root, ink, (0.95 + 0.15 * f) * sc, 0.8, 0.17)
			Winter.orbit(root, Winter.letter(f == 2), 4 + 2 * f, 0.95 * sc, 1.0 * sc, 0.42 * sc, 0.8, 0.7)
			MomentKit.later(root, 0.17, func() -> void:
				SkinKit.painting = null
				Winter.sparks(root, Color(ink[1]), Vector3(0, 0.3, 0), 18 + 8 * f, 3.4))
		"long_haul":
			Winter.wind(root, Winter.letter(f == 2), 10 + 5 * f, 1.15 * sc, 2.4 * sc, 0.42 * sc, 1.0)
			Winter.circle(root, Winter.crane(f == 2), 3 + 2 * f, 1.35 * sc, 0.9 * sc, 0.75 * sc, 1.0, 0.7, 1.2)
			Winter.hoops(root, ink, [[0.12, 1.5 * sc, 0.26 * sc, 0.0], [0.7 * sc, 1.2 * sc, 0.16 * sc, 0.1], [1.4 * sc, 0.9 * sc, 0.12 * sc, 0.2]], 0.7, {"beads": 5.0, "bead_speed": 2.0})
			if f == 2:
				_tails(root, 5, 1.3 * sc, 2.6 * sc, 0.9)
		"courier_second":
			_post(root, f, 2, Vector3(0, 1.0, 0) * sc, 1.4, 1.2, 0.25 * sc, 0.4)
		_:
			# Three bells of the sleigh: a ring of light for each.
			Winter.hoops(root, ink, [[0.7 * sc, 0.62 * sc, 0.13, 0.0], [1.12 * sc, 0.5 * sc, 0.12, 0.09], [1.5 * sc, 0.38 * sc, 0.11, 0.18]], 0.45)
			Winter.wind(root, Winter.letter(f == 2), 3 + f, 0.6 * sc, 1.5 * sc, 0.28 * sc, 0.6)


## The big stamp: down in a blink, a short rest, gone.
static func _stamp(root: Node3D, from: Vector3, size: float) -> void:
	Winter.one(root, Winter.stamp(), 0.5, 4.0, func(t: float) -> Transform3D:
		var u := clampf(t / 0.17, 0.0, 1.0)
		var y := lerpf(from.y, 0.06, u * u) + 0.9 * smoothstep(0.3, 0.5, t)
		return Transform3D(Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, 0.5, 0.08, 0.14)), Vector3(from.x + 1.0 * size, y, from.z + 0.9 * size)), 0.6)


## Comet tails sweeping up round him.
static func _tails(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	var list := []
	for i in count:
		list.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.04 * i, 0.3])
	StrandFx.up(root, StrandFx.helix(0.7, 0.4), STAR, list, life, {"spin": 3.0, "draw_time": 0.35, "wisp": 0.5})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var way := AbilityFx.aim_dir(ev, u)
	var f := Winter.form(rec)
	match rec.ground:
		"rail_spike":
			GunShots.at_muzzle(u, root, way, Vector3(0, 1.0, 1.1), 0.05, func(m: Node3D) -> void: _send(m, f, 0.7))
			Winter.flock(root, Winter.crane(f == 2), 1 + f, Vector3(0, 1.1, 0), way, 3.4, 0.5, 0.75, 0.55, 0.7)
		"long_haul":
			GunShots.at_muzzle(u, root, way, Vector3(0, 1.05, 1.2), 0.09, func(m: Node3D) -> void: _send(m, f, 1.15))
			Winter.flock(root, Winter.crane(f == 2), 3 + 2 * f, Vector3(0, 1.2, 0), way, 6.0, 0.8, 1.1, 0.6, 1.3)
			_lock(AbilityFx.lock_target(u, Vector3(ev.get("px", root.global_position.x), 0.0, ev.get("pz", root.global_position.z)), float(ev.get("rng", 26.0))))


## The letter leaves the gun: a lamp's flash and a short bright track.
func _send(m: Node3D, f: int, k: float) -> void:
	SkinKit.painting = null
	var ink := _ink(f)
	RayFx.light(m, ink, [[Vector3.ZERO, Vector3(0, 0, 2.6 * k), 0.34 * k, 0.0]], 0.35, {"flow": 10.0, "tip": 0.6, "taper": 0.6})
	HandShots.hoop(m, ink, 0.42 * k, 0.3, 0.15)
	HandShots.hoop(m, ink, 0.28 * k, 0.3, 0.5, 0.1, 0.05)
	Winter.toss(m, Winter.letter(f == 2), 2 + f, Vector3(0, 0, 0.2), 0.7, 0.6, 0.16 * k, 0.5, 0.0, Vector3(0, 0, 3.0))


func _muzzle(m: Node3D, k: float) -> void:
	SkinKit.painting = null
	HandShots.burst(m, LAMP, 5, 0.7 * k, 0.18 * k, 0.25)
	HandShots.hoop(m, LAMP, 0.35 * k, 0.25)


## The address: a postmark snaps shut on whoever the letter is for.
func _lock(t) -> void:
	SkinKit.painting = null
	if t == null or not AbilityFx.viewer_sees(t):
		return
	var root := AbilityFx.attach_root(t, 0.9)
	if root == null:
		return
	var held := Node3D.new()
	held.position.y = 1.0
	root.add_child(held)
	held.global_basis = Basis(Vector3.RIGHT, PI * 0.5 - 0.6)
	Winter.postmark(held, LAMP, 0.95, 0.75, 0.0, 0.0)


## The letter waits in the breech: others circle until it is sent.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	PilotFx.mortal(root, root.get_parent())
	var f := Winter.form(rec)
	Winter.orbit(root, Winter.letter(f == 2), 3 + f, 0.85 * sc, 1.05 * sc, 0.36 * sc, life, 0.45)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(_ink(f)[1]), "pos": Vector3(0, 0.1, 0), "ring": [0.5 * sc, 0.8 * sc], "ring_axis": Vector3.UP, "dir": Vector3.UP, "spread": 5.0,
		"speed": 1.6, "amount": 14 + 6 * f, "life": 0.8, "size": 0.09})


## He flies off with the cranes beside him and leaves post in the air.
func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if rec.ground != "thruster_burst":
		return false
	var at := PilotFx.dash(u, 0.85)
	if at == null:
		return true
	var f := Winter.form(rec)
	var ink := _ink(f)
	RayFx.light(at, ink, [[Vector3(0.24, 0.1, 0), Vector3(0, -0.1, -1.6 - 0.5 * f), 0.34, 0.0], [Vector3(-0.24, 0.1, 0), Vector3(0, -0.1, -1.6 - 0.5 * f), 0.34, 0.0]], 60.0, {"flow": 10.0, "tip": 0.8, "taper": 0.7})
	PropFx.play(at, Winter.crane(f == 2), 2, 60.0, 4.0, func(i: int, t: float) -> Transform3D:
		return Transform3D(Winter.beat(0.6 * PropFx.pop(t, 60.0, 0.1), t * 18.0 + i), Vector3(0.85 * (1.0 if i == 0 else -1.0), 0.4 + 0.06 * sin(t * 8.0 + i), -0.25)), {"glow": 0.7})
	PilotFx.path(at, 0.6, func(root: Node3D, _way: Vector3, n: int) -> void:
		SkinKit.painting = null
		Winter.toss(root, Winter.letter(f == 2), 1 + mini(f, 1), Vector3(0, 0.6, 0), 0.8, 0.8, 0.22, 0.8)
		if n % 2 == 0:
			Winter.sparks(root, Color(ink[1]), Vector3(0, 0.4, 0), 5 + 3 * f, 1.4, 0.08), 1.0)
	return true


## A sealed letter, seal first, with a tail of lamp light.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	var ink := _ink(f)
	var big: float = w * (2.6 if rec.ground == "long_haul" else 2.2)
	Winter.one(node, Winter.letter(f == 2), 60.0, 4.0, func(t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.95) * Basis(Vector3.BACK, 0.18 * sin(t * 9.0)) * Basis.from_scale(Vector3.ONE * big), Vector3.ZERO), 1.0)
	RayFx.light(node, ink, [[Vector3(0, 0, w * 0.2), Vector3(0, 0, -w * (4.0 + 1.6 * f)), w * 1.1, 0.0]], 60.0, {"flow": 7.0, "tip": 0.85, "taper": 0.75})
	HandShots.threads(node, ink, 2 + f, w * 0.4, w * (3.0 + f), w * 0.4, {"wriggle": 0.1})
	AbilityFx.particles(node, {"tex": "spark" if f == 2 else "dot", "col": Color(ink[1]), "sphere": w * 0.4, "amount": 12 + 8 * f, "life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.1, "world": true})


## The seal breaks: light out of the envelope, paper everywhere.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := Winter.form(rec)
	var ink := _ink(f)
	var k := (1.5 if rec.ground == "long_haul" else 1.0) * sc
	HandShots.burst(root, ink, 7 + 2 * f, 1.1 * k, 0.24 * k, 0.32, 0.0)
	Winter.toss(root, Winter.letter(f == 2), 4 + 2 * f, Vector3.ZERO, 2.4 * k, 2.2, 0.2 * k, 0.7)
	Winter.sparks(root, Color(ink[1]), Vector3.ZERO, 12 + 8 * f, 3.0 * k)
	if rec.ground == "long_haul":
		Winter.circle(root, Winter.crane(f == 2), 2 + f, 0.8 * k, 0.1, 0.5 * k, 0.9, 0.7, 1.4)
		MomentKit.flash(root, MomentKit.of("light", "star", Color(ink[1]), Color(ink[2])), Vector3.ZERO, 0.8 * k)


func struck(ev: Dictionary, u, _target, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if ev.get("pe", "") != "double_shot_fire":
		return true
	var f := Winter.form(rec)
	if AbilityFx.viewer_sees(u):
		var way: Vector3 = root.global_position - u.global_position
		var m := AbilityFx.spawn_root(Vector3(u.global_position.x, 0, u.global_position.z), 0.6)
		if m != null:
			GunShots.at_muzzle(u, m, way, Vector3(0.2, 1.05, 0.9), 0.0, func(at: Node3D) -> void: _muzzle(at, 0.6))
	Winter.toss(root, Winter.letter(f == 2), 2 + f, Vector3(0, 1.0, 0), 1.6, 1.4, 0.15, 0.5)
	Winter.sparks(root, Color(_ink(f)[1]), Vector3(0, 1.0, 0), 8, 3.0)
	return true


# --------------------------------------------------------- leaving and dying

## The cranes have him: a last look at them, high up, and one loose letter.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Winter.flock(root, Winter.crane(f == 2), 2 + f, Vector3(0, 2.2, 0) * sc, Vector3(0.4, 0, -1), 3.2, 0.8 * sc, 1.3, 0.8, 2.6)
	Winter.toss(root, Winter.letter(f == 2), 3 + 2 * f, Vector3(0, 2.0, 0) * sc, 0.9, 0.5, 0.34 * sc, 1.4)
	Winter.postmark(root, _ink(f), 0.95 * sc, 1.0, 0.1)
	return true


## His engine coughs twice, he lands on his belly and slides. The bag spills on
## the model; once his body goes (1.6 s) the letters find their own way.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Winter.form(rec)
	Winter.sparks(root, Color(_ink(f)[1]), Vector3(0, 1.0, 0) * sc, 8 + 4 * f, 1.8)
	MomentKit.later(root, 0.69, func() -> void:
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.5 * sc, 0.6 * sc, 1.8, 0.3), 0.8, 0.4))
	MomentKit.later(root, 1.6, func() -> void:
		SkinKit.painting = null
		for i in 3 + f:
			var a := TAU * i / (3.0 + f) + 0.5
			Winter.flock(root, Winter.letter(f == 2), 2, Vector3(0, 0.15, 0) * sc, Vector3(sin(a), 0, cos(a)), 2.6, 0.34 * sc, 1.0, 0.4, 1.8, 0.05 * i)
		Winter.sparks(root, Color(_ink(f)[1]), Vector3(0, 0.3, 0), 16 + 8 * f, 2.6))
	return true
