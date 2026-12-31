extends FxKit
## Perihelion's effects: a sun up close. Flares arch off its edge and fall
## back, and whatever she throws herself at gets a corona.

## Edge, body and heart: paler and whiter than a furnace fire.
const SUN := ["E07A08", "FFB02A", "FFF6D2"]
const FLARE := ["E6780A", "FFB833", "FFF8DC"]
const SHIELD := Color("4A3A30")
const FOIL := Color("FFC85A")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/perihelion.gdshader")
	grounds = ["sungraze", "flyby", "corona", "aphelion", "orbit"]
	shapes = ["near_sun"]


## Flares standing in a ring, as if the deck were the edge of a sun.
func _corona(root: Node3D, count: int, r: float, tall: float, hold := 0.12, turn := 0.0) -> void:
	RibbonFx.strands(root, FLARE, RibbonFx.corona(count, r, tall, 1.15, turn), 0.62 * clampf(tall, 0.7, 1.4), 0.22, hold, 0.4)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"flyby":
			_corona(root, 4, 0.7 * sc, 1.0 * sc)
			FlameFx.light(root, SUN, FlameFx.ring(5, 0.6 * sc, 0.75, 0.9 * sc), 0.45)
		"corona":
			_corona(root, 6, 1.0 * sc, 2.0 * sc, 0.15)
			FlameFx.light(root, SUN, FlameFx.ring(10, 0.9 * sc, 0.9, 1.7 * sc), 0.7)
		"aphelion":
			_corona(root, 5, 0.75 * sc, 1.3 * sc)
			FlameFx.light(root, SUN, FlameFx.ring(6, 0.55 * sc, 0.8, 1.0 * sc), 0.5)
		"orbit":
			# Two orbits swing up around her and lock.
			RibbonFx.strands(root, FLARE, [RibbonFx.coil(1.0 * sc, 1.15, 0.15, 1.5 * sc),
				RibbonFx.coil(1.0 * sc, 1.15, 0.15, 1.5 * sc, PI)], 0.5, 0.35, 0.2, 0.4)
			FlameFx.light(root, SUN, FlameFx.ring(6, 0.8 * sc, 0.7, 0.9 * sc), 0.5)
		_:
			_corona(root, 3, 0.7 * sc, 1.0 * sc)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	match rec.ground:
		"corona":
			var burn := Burning.new()
			burn.u = u
			burn.left = maxf(float(ev.get("dur", 3.0)), 0.5)
			burn.r = float(ev.get("ar", 2.5))
			AbilityFx.spawn_into_world(burn, u.global_position)
		"aphelion":
			# The slingshot: one flare throws her out and falls where she lands.
			var aim := AbilityFx.aim_dir(ev, u) * float(ev.get("rng", 5.0))
			var way := AbilityFx.cast_landing(ev, root.global_position + aim) - root.global_position
			if not Game.viewer_sees_landing(u.team, root.global_position + way):
				way = aim.normalized() * 1.25
			if way.length_squared() < 0.0001:
				return
			var side := way.normalized().cross(Vector3.UP) * 0.5
			RibbonFx.strands(root, FLARE, [RibbonFx.arch(side, way + side * 0.4, 2.1, 0.5), RibbonFx.arch(-side, way - side * 0.4, 1.4, -0.4)],
					0.8, 0.24, 0.12, 0.45)


func dash(u, rec: Dictionary) -> bool:
	var c := BlazeFx.comet(u, SUN, 2.6 if rec.ground == "flyby" else 2.0)
	if c == null:
		return true
	if rec.ground == "flyby":
		head(c, rec, 0.34)
	return true


## Swing In: a small sun carried in front, `w` in radius, with flares around it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var at := Vector3(0, 0.1, 0.85)
	_sun(node, at, w)
	RibbonFx.strands(node, FLARE, [_loop(w * 1.8, 0.0), _loop(w * 1.8, PI * 0.5)], w, 0.05, 2.0, 0.1).position = at


## A ring around a small sun, tipped by `tip`.
static func _loop(r: float, tip: float) -> Array:
	var out := []
	for i in 17:
		var a := TAU * i / 16.0
		out.append(Vector3(cos(a) * r, sin(a) * r, 0).rotated(Vector3.UP, tip + 0.5))
	return out


static func _sun(root: Node3D, at: Vector3, r: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.0
	ball.radial_segments = 16
	ball.rings = 8
	AbilityFx._mesh(root, ball, DarkRelay.glow_mat(Color("FFF3C4"), 2.2), at, Vector3.ZERO)
	root.add_child(AbilityFx.sprite(Color(SUN[1]), r * 5.0, "dot", at))


## Swing In lands like a pass over a sun: flares leap up all around it.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_corona(root, 7, r * 0.68, r * 1.05, 0.16)
	FlameFx.light(root, SUN, FlameFx.ring(4, r * 0.22, r * 0.7, r * 0.95) + FlameFx.ring(9, r * 0.7, r * 0.5, r * 0.55, 0.05), 0.65)


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground == "flyby":
		# Her heat shield takes the pass: scorched plates, hot along the top.
		RiseFx.up(root, RiseFx.plate(), SHIELD, FOIL, RiseFx.ring(6, 0.95 * sc, Vector3(0.62, 0.95, 0.6) * sc, 0.12, 0.0, 0.0), 1.4, 1.3, 0.82)
	elif rec.ground == "aphelion":
		# The warmth she comes back with climbs around her.
		RibbonFx.strands(root, FLARE, [RibbonFx.coil(0.62 * sc, 1.0, 0.1, 2.0 * sc), RibbonFx.coil(0.62 * sc, 1.0, 0.1, 2.0 * sc, PI)],
				0.42, 0.4, 0.15, 0.45)
	return true


## Orbit Lock: a stream of sunfire holds the two together, and small suns run
## around the target at the length of the leash.
func dress(thing, root: Node3D, _rec: Dictionary) -> bool:
	if not thing is Construct or thing.kind != "lock":
		return false
	var id: int = thing.get_instance_id()
	var held := func() -> bool: return is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
	# Added on the next frame: the construct is still being set up now.
	(func() -> void:
		if held.call() and AbilityFx._ok(thing.caster) and AbilityFx._ok(thing.target):
			var cord := StrandFx.cord(thing.caster, thing.target, 60.0, FLARE, [], 0.55)
			# No cord if either of them died in the meantime.
			if cord != null:
				cord.held = held).call_deferred()
	var ring := Leash.new()
	ring.lock = thing
	root.add_child(ring)
	return true


## Passive: the closer she is to an enemy Voyager, the more she flares.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var near := Near.new()
	near.champ = champ
	near.kit = self
	root.add_child(near)


class Near extends Node:
	const REACH := 8.0
	var champ
	var kit
	var _wait := 0.5

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = 0.5
		if not AbilityFx.viewer_sees(champ) or not champ.alive:
			return
		var best := REACH
		for e in Game.units:
			if is_instance_valid(e) and e.is_champion and e.alive and e.team != champ.team and AbilityFx.viewer_sees(e):
				best = minf(best, Game.flat_dist(e.global_position, champ.global_position))
		if best >= REACH:
			return
		var hot := 1.0 - best / REACH
		_wait = lerpf(1.5, 0.7, hot)
		var root := AbilityFx.attach_root(champ, 1.0)
		if root != null:
			kit._corona(root, 1, 0.62, lerpf(0.4, 1.0, hot), 0.08, randf() * TAU)


## Heat Flare: a corona as wide as the burn that turns with her for as long
## as it lasts, throwing off flares.
class Burning extends Node3D:
	var u: Node3D
	var left := 3.0
	var r := 2.5
	var _fires: Array = []
	var _turn: Node3D
	var _t := 0.0
	var _next := 0.25
	var _n := 0

	func _ready() -> void:
		_turn = Node3D.new()
		add_child(_turn)
		_fires.append(FlameFx.light(self, SUN, FlameFx.ring(18, r * 0.8, 1.05, 1.25), 60.0))
		_fires.append(FlameFx.light(_turn, SUN, FlameFx.ring(6, r * 0.45, 0.7, 0.75), 60.0))
		for f in _fires:
			f.power = 0.02

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(u) or u.get("alive") == false or _t > left + 0.4:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(u)
		global_position = Vector3(u.global_position.x, 0, u.global_position.z)
		_turn.rotation.y += delta * 2.2
		var power := smoothstep(0.0, 0.25, _t) * (1.0 - smoothstep(left - 0.1, left + 0.3, _t))
		for f in _fires:
			f.power = maxf(power, 0.02)
		_next -= delta
		if _next <= 0.0 and _t < left - 0.2:
			_next = 0.32
			_n += 1
			var gone := RibbonFx.strands(self, FLARE, RibbonFx.corona(3, r * 0.8, 1.7, 0.42, _n * 0.9), 0.6, 0.2, 0.08, 0.35)
			gone.get_tree().create_timer(0.8, false).timeout.connect(gone.queue_free)


## The leash around Orbit Lock's target, with two suns running along it.
class Leash extends Node3D:
	var lock
	var _spin: Node3D

	func _ready() -> void:
		var r := 3.0
		if lock.ability != null and lock.ability.leash_range > 0.0:
			r = lock.ability.leash_range
		StrandFx.up(self, StrandFx.hoop(), SUN, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.26]], 60.0, {"beads": 6.0, "taper": 0.0, "wisp": 0.35})
		_spin = Node3D.new()
		add_child(_spin)
		var tails := []
		for i in 2:
			var a := PI * i
			tails.append(RibbonFx.coil(r, 0.2, 0.55, 0.55, a))
			PERIHELION._sun(_spin, Vector3(cos(a + TAU * 0.2) * r, 0.55, sin(a + TAU * 0.2) * r), 0.17)
		# Slimmer and curling more than a flare, so the tails read as fire, not paint.
		var fire := RibbonFx.strands(_spin, FLARE, tails, 0.42, 0.2, 60.0, 0.2)
		fire.mat.set_shader_parameter("power", 0.72)
		fire.mat.set_shader_parameter("curls", 9.0)
		top_level = true
		# Until it is known where the target is and who may see it.
		visible = false

	func _process(delta: float) -> void:
		var t = lock.target if is_instance_valid(lock) else null
		visible = AbilityFx._ok(t) and AbilityFx.viewer_sees(t)
		if visible:
			global_position = Vector3(t.global_position.x, 0, t.global_position.z)
		# The suns lead their tails around.
		_spin.rotation.y -= delta * 2.6


const PERIHELION := preload("res://visuals/fx_kits/perihelion.gd")
