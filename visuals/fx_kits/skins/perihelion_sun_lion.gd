extends "res://visuals/fx_kits/perihelion.gd"
## Sun Lion's effects: a mane of sun rays that stands up out of the deck, hot
## gold rings that carry a roar, and a lion's head of sunlight that leads when
## she leaps. The reach, timing and warnings are all Perihelion's own.

## Edge, body and heart of her gold.
const GOLD := ["CF7A10", "FFC040", "FFF8DC"]
const DUST := [Color("8A6A40"), Color("FFE6B0")]
const LOOK := {"glow": 0.55, "rough": 0.45}


func _init() -> void:
	super()
	motes = false


## A mane round a circle `r` wide: long rays leaning out and short ones between.
static func mane(root: Node3D, count: int, r: float, tall: float, life: float, lean := 0.75, delay := 0.0, out := 1.0, spin := 0.0) -> void:
	DanceFx.ring(root, DanceFx.ray("deep"), count, r, Vector3(tall * 0.9, tall, tall * 0.9), life, {"lean": lean + 0.12, "delay": delay, "out": out, "uneven": 0.22, "spin": spin, "rise": 0.12, "sink": 0.28, "look": LOOK})
	DanceFx.ring(root, DanceFx.ray("gold"), count, r * 0.93, Vector3(tall * 0.75, tall * 0.68, tall * 0.75), life * 0.94, {"lean": lean - 0.12, "delay": delay + 0.03, "out": out, "uneven": 0.15, "spin": spin, "turn": PI / count, "rise": 0.12, "sink": 0.24, "look": LOOK})


## Rings of gold running out over the deck: a roar.
static func roar(root: Node3D, r: float, life := 0.5, count := 3, delay := 0.0) -> void:
	var rows := []
	for i in count:
		rows.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * (1.0 - 0.06 * i)), Vector3(0, 0.12 + 0.12 * i, 0)), delay + 0.08 * i, 0.26 - 0.05 * i])
	StrandFx.up(root, StrandFx.hoop(), GOLD, rows, life, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


## The lion's head at `at`, looking along +Z of `root`, that opens up to `size`.
static func lion(root: Node3D, at: Vector3, size: float, life: float, face := Basis.IDENTITY, push := 0.0, delay := 0.0) -> void:
	PropFx.play(root, DanceFx.lion(), 1, life + delay, at.length() + size * 2.0 + push, func(_i: int, t: float) -> Transform3D:
		var k := t - delay
		var s := PropFx.pop(k, life, 0.12, 0.18)
		if s <= 0.0:
			return PropFx.GONE
		# It shakes with the roar.
		var shake := Basis(Vector3.BACK, 0.05 * sin(k * 47.0)) * Basis(Vector3.RIGHT, 0.04 * sin(k * 39.0))
		return Transform3D(face * shake * Basis.from_scale(Vector3.ONE * size * s), at + face * Vector3(0, 0, push * k / life)), LOOK)


## The burning mane on the deck in place of her flares.
func _corona(root: Node3D, count: int, r: float, tall: float, hold := 0.12, turn := 0.0) -> void:
	SkinKit.painting = null
	if count == 1:
		# Passive: one ray lifts off the mane now and then.
		PropFx.play(root, DanceFx.ray("gold"), 1, 0.7, 3.0, func(_i: int, t: float) -> Transform3D:
			var s := PropFx.pop(t, 0.7, 0.12, 0.35)
			var way := Vector3(sin(turn), 0, cos(turn))
			return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.7) * Basis.from_scale(Vector3.ONE * tall * 0.7 * maxf(s, 0.02)), way * r + Vector3(0, 0.25 + 0.9 * t, 0)), LOOK)
		return
	mane(root, count * 2, r, tall * 0.62, 0.45 + hold, 0.7)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"flyby":
			mane(root, 7, 0.6 * sc, 0.7 * sc, 0.45, 0.9)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(7, 0.5 * sc, 0.55 * sc, 2.4, 0.3), 0.5, 0.35)
		"corona":
			# She roars: the mane stands up all round her.
			mane(root, 12, 0.85 * sc, 1.25 * sc, 0.8, 0.65)
			lion(root, Vector3(0, 2.45, -0.7) * sc, 1.0 * sc, 0.8, Basis(Vector3.RIGHT, -0.4))
			roar(root, 1.9 * sc, 0.5)
		"aphelion":
			mane(root, 9, 0.6 * sc, 0.8 * sc, 0.5, 0.85)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.5 * sc, 0.6 * sc, 3.0, 0.4), 0.55, 0.4)
		"orbit":
			lion(root, Vector3(0, 2.55, -0.7) * sc, 1.15 * sc, 0.9, Basis(Vector3.RIGHT, -0.4))
			DanceFx.rings(root, 4, 1.0 * sc, 0.2, 1.8 * sc, 0.7, 1.35)
			mane(root, 10, 0.8 * sc, 0.9 * sc, 0.65, 0.85)
			roar(root, 2.4 * sc, 0.55, 4)
		_:
			mane(root, 6, 0.6 * sc, 0.6 * sc, 0.5)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	match rec.ground:
		"corona":
			var burn := Pride.new()
			burn.u = u
			burn.left = maxf(float(ev.get("dur", 3.0)), 0.5)
			burn.r = float(ev.get("ar", 2.5))
			AbilityFx.spawn_into_world(burn, u.global_position)
		"aphelion":
			# The leap away: claw marks where she pushed off, and gold in the air.
			var aim := AbilityFx.aim_dir(ev, u) * float(ev.get("rng", 5.0))
			var way := AbilityFx.cast_landing(ev, root.global_position + aim) - root.global_position
			if way.length_squared() < 0.0001:
				return
			var f := PilotFx.aimed(root, way)
			claws(f, Vector3(0, 0.1, -0.2), 1.3, true)
			var side := way.normalized().cross(Vector3.UP) * 0.35
			RibbonFx.strands(root, GOLD, [RibbonFx.arch(side, way + side * 0.4, 1.7, 0.2), RibbonFx.arch(-side, way - side * 0.4, 1.4, -0.2)],
					0.4, 0.24, 0.1, 0.35)


## Four claw marks, `long`, on the deck under `f` or standing up across its way.
static func claws(f: Node3D, at: Vector3, long: float, flat := false) -> void:
	var rays := []
	for i in 4:
		var x := (i - 1.5) * long * 0.2
		var bow := long * (1.0 - 0.12 * absf(i - 1.4))
		if flat:
			rays.append([at + Vector3(x, 0, -bow * 0.5), Vector3(x * 0.25, 0, bow), long * 0.13, 0.015 * i])
		else:
			rays.append([at + Vector3(x + bow * 0.28, bow * 0.5, 0), Vector3(-bow * 0.56, -bow, 0), long * 0.13, 0.015 * i])
	RayFx.light(f, GOLD, rays, 0.34, {"foot": 0.5, "tip": 0.95, "taper": 0.85})


func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	if rec.ground == "flyby":
		head(f, rec, 0.34)
	var tails := []
	for s in [-1.0, 1.0]:
		tails.append([Vector3(0.35 * s, 0.95, 0.4), Vector3(0.3 * s, -0.1, -2.6), 0.42, 0.0])
	tails.append([Vector3(0, 1.3, 0.3), Vector3(0, 0.0, -3.0), 0.5, 0.0])
	RayFx.light(f, GOLD, tails, 60.0, {"flow": 11.0, "tip": 0.8, "taper": 0.7})
	PilotFx.path(f, 0.85, func(root: Node3D, way: Vector3, n: int) -> void:
		# Claw marks of light, left and right, and rays shed from the mane.
		claws(PilotFx.aimed(root, way), Vector3(0.3 if n % 2 == 0 else -0.3, 0.09, 0), 0.6, true)
		DanceFx.drift(root, DanceFx.ray("gold"), 2, 0.2, 0.9, 0.36, 0.6, 0.6, 0.2)
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(3, 0.2, 0.45, 0.8, 0.4), 0.45, 0.3), 1.1)
	return true


## Swing In: the lion's head, jaws open, ahead of her.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var size := w * 3.1
	PropFx.play(node, DanceFx.lion(), 1, 60.0, 4.0, func(_i: int, t: float) -> Transform3D:
		var s := minf(PropFx.pop(t, 60.0, 0.12, 0.2), 1.2)
		return Transform3D(Basis(Vector3.RIGHT, -0.5 + 0.05 * sin(t * 40.0)) * Basis.from_scale(Vector3.ONE * size * maxf(s, 0.02)), Vector3(0, 0.95, 0.95)), LOOK)


## Swing In lands on all fours: claw marks, a roar and the mane all round it.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	mane(root, 13, r * 0.6, r * 0.52, 0.6, 0.95, 0.02, 1.12)
	roar(root, r * 0.97, 0.5)
	for i in 3:
		var a := TAU * i / 3.0 + PI
		claws(PilotFx.aimed(root, Vector3(sin(a), 0, cos(a))), Vector3(0, 0.1, r * 0.5), r * 0.62, true)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(11, r * 0.45, r * 0.32, r * 1.4, 0.5), 0.65, 0.4)


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	if rec.ground == "flyby":
		# The mane closes round her like the leaves of a shield.
		DanceFx.ring(root, DanceFx.ray("gold"), 9, 0.92 * sc, Vector3(1.15, 0.95, 0.8) * sc, 1.4, {"y": 0.05, "lean": 0.18, "step": 0.012, "spin": 0.7, "sink": 0.25, "look": LOOK})
		DanceFx.rings(root, 2, 0.98 * sc, 0.3, 0.6 * sc, 1.2, 1.0, 0.04)
	elif rec.ground == "aphelion":
		DanceFx.rings(root, 4, 0.75 * sc, 0.1, 2.0 * sc, 0.75, 1.0, 0.08)
		DanceFx.drift(root, DanceFx.ray("pale"), 8, 0.4 * sc, 0.9 * sc, 0.3 * sc, 0.95, 0.4 * sc, 1.0 * sc)
	return true


## Orbit Lock: the hunt. A leash of gold, and two lions pacing round the prey
## at the length of it.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is Construct or thing.kind != "lock":
		return super(thing, root, rec)
	SkinKit.painting = null
	var id: int = thing.get_instance_id()
	var held := func() -> bool: return is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
	(func() -> void:
		if held.call() and AbilityFx._ok(thing.caster) and AbilityFx._ok(thing.target):
			SkinKit.painting = null
			var cord := StrandFx.cord(thing.caster, thing.target, 60.0, GOLD, [], 0.42)
			if cord != null:
				cord.held = held).call_deferred()
	var ring := Hunt.new()
	ring.lock = thing
	root.add_child(ring)
	return true


## Heat Flare: a mane as wide as the burn that turns with her while it lasts,
## and roars again and again.
class Pride extends Node3D:
	const SUNLION := preload("res://visuals/fx_kits/skins/perihelion_sun_lion.gd")
	var u: Node3D
	var left := 3.0
	var r := 2.5
	var _t := 0.0
	var _next := 0.2

	func _ready() -> void:
		SkinKit.painting = null
		SUNLION.mane(self, 18, r * 0.8, r * 0.27, left, 0.95, 0.0, 1.0, 1.4)
		DanceFx.whirl(self, DanceFx.hoop(0.014), Vector3(r * 0.4, 1.5, r * 0.4), Vector3(r * 0.8, 1.5, r * 0.8), left, {"spin": 2.0, "y": 0.12, "look": LOOK})

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(u) or u.get("alive") == false or _t > left + 0.5:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(u)
		global_position = Vector3(u.global_position.x, 0, u.global_position.z)
		_next -= delta
		if _next <= 0.0 and _t < left - 0.3:
			_next = 0.75
			SkinKit.painting = null
			SUNLION.roar(self, r * 0.95, 0.55, 2)


## The leash round Orbit Lock's target, with two lions running along it.
class Hunt extends Node3D:
	var lock

	func _ready() -> void:
		var r := 3.0
		if lock.ability != null and lock.ability.leash_range > 0.0:
			r = lock.ability.leash_range
		StrandFx.up(self, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.13]], 60.0, {"beads": 6.0})
		PropFx.play(self, DanceFx.lion(), 2, 60.0, r + 1.5, func(i: int, t: float) -> Transform3D:
			var a := PI * i + 1.9 * t
			var way := Vector3(sin(a), 0, cos(a))
			# They look where they run, a little in toward the prey, nodding.
			var run := Vector3(cos(a), 0, -sin(a)) - way * 0.5
			return Transform3D(Basis(Vector3.UP, atan2(run.x, run.z)) * Basis(Vector3.RIGHT, 0.1 * sin(t * 9.0) - 0.35) * Basis.from_scale(Vector3.ONE * 0.52 * clampf(t / 0.2, 0.02, 1.0)), way * r + Vector3(0, 0.52 + 0.08 * absf(sin(t * 9.0)), 0)), LOOK)
		var tails := []
		for i in 2:
			tails.append([Transform3D(Basis(Vector3.UP, PI * i - 0.85) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.45, 0)), 0.0, 0.32])
		StrandFx.up(self, StrandFx.arc(1.4), GOLD, tails, 60.0, {"spin": 1.9})
		top_level = true
		# Until it is known where the target is and who may see it.
		visible = false

	func _process(_delta: float) -> void:
		var t = lock.target if is_instance_valid(lock) else null
		visible = AbilityFx._ok(t) and AbilityFx.viewer_sees(t)
		if visible:
			global_position = Vector3(t.global_position.x, 0, t.global_position.z)


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	claws(root, Vector3(0, 0, 0.35), 1.4 * sc)


## She is gone up with the sun: it goes on rising, small and dark on it the
## lion with her head on her paws.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var life := 1.45
	var way := func(t: float) -> Vector3:
		return Vector3(0, 1.3 + 0.4 * t + 3.0 * t * t, -0.9) * sc
	var size := func(t: float) -> float:
		return (1.2 - 0.3 * t / life) * sc * clampf((life - t) / 0.2, 0.02, 1.0)
	var lie := Basis(Vector3.RIGHT, -0.3)
	PropFx.play(root, DanceFx.sun(), 1, life, 9.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(lie * Basis(Vector3.BACK, 0.5 * t) * Basis.from_scale(Vector3.ONE * size.call(t)), way.call(t)), LOOK)
	PropFx.play(root, DanceFx.lion_shape(), 1, life, 9.0, func(_i: int, t: float) -> Transform3D:
		var s: float = size.call(t)
		return Transform3D(lie * Basis.from_scale(Vector3.ONE * 0.85 * s), way.call(t) + lie * Vector3(0, -0.38, 0.12) * s), {"glow": 0.0})
	RayFx.light(root, GOLD, [RayFx.column(Vector3(0, 0, -1.3) * sc, 1.1 * sc, 9.0)], 0.7, {"flow": 6.0, "floor": 1.1 * sc}).power = 0.5
	DanceFx.drift(root, DanceFx.ray("gold"), 12, 0.4 * sc, 1.6 * sc, 0.26 * sc, 1.3, 1.0 * sc, 0.5 * sc)
	return true


## The mane has burned down. When she is gone its last rays lie on the deck as
## embers and go out one after another; the last one glows a moment longer.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		PropFx.play(root, DanceFx.ray("deep"), 9, 1.55, 2.5 * sc, func(i: int, t: float) -> Transform3D:
			var own := 0.45 + 0.09 * i + (0.35 if i == 8 else 0.0)
			var s := clampf((own - t) / 0.3, 0.0, 1.0)
			if s <= 0.0:
				return PropFx.GONE
			var a := TAU * i / 9.0 * 4.0
			var way := Vector3(sin(a), 0, cos(a))
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0 - 0.1) * Basis.from_scale(Vector3(0.6, 0.42 * s, 0.6) * sc), way * 0.42 * sc + Vector3(0, 0.07, 0)), {"glow": 1.8, "rough": 0.4})
		AbilityFx.particles(root, {"tex": "dot", "col": Color(2.0, 1.2, 0.35), "ring": [0.2 * sc, 0.8 * sc], "amount": 16, "life": 1.1,
			"speed": 0.7, "dir": Vector3.UP, "spread": 20.0, "size": 0.07 * sc, "once": true})
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(6, 0.4 * sc, 0.6 * sc, 0.6, 0.5), 0.9, 0.3))
	return true
