class_name SapperFx
extends RefCounted
## Sapper's own effects (Drifter demolitions, Voyager Test): real charges with a
## lamp that blinks faster as the fuse runs down, fan-shaped blasts of fire,
## soot and torn deck, a woven blast mat that stands up out of the deck in
## front of him, boots-first jumps on a charge, a hammer head that burns while
## it is primed, and Controlled Demolition's brick on a ring of det cord that
## burns away as the time runs out. Presentation only: AbilityFx calls in here
## and nothing touches the simulation.
##
## Hooks (keyed on the recipe or the champion id "sapper"):
##   AbilityFx.cast     cast() for sapper:Q, sapper:W, sapper:E and sapper:R
##   AbilityFx.passive  on_passive() for the kit's events (abilities/sapper_kit.gd):
##                      hammer_ready, hammer, charge_stuck, charge_blow,
##                      cone_blow, blast_jump_land, mat_blow, demo_plant,
##                      demo_tick, demo_drop, demo_blow (target = "tgt";
##                      position = px/pz, else the event's x/z; keys dur, r)

const FIRE := ["C9480A", "FF9A2A", "FFF0B8"]
const SOOT_LOW := Color("1C1715")
const SOOT_HIGH := Color("6E5A4C")
const DUST_LOW := Color("4A4039")
const DUST_HIGH := Color("A08B76")
const CHAR := Color("2E2825")
const HEAT := Color("FF7A22")
const TAPE := Color("F1C928")
const HOT := Color(1.0, 0.85, 0.55)
const RED := Color(1.0, 0.25, 0.18)
const SCORCH := preload("res://visuals/shaders/sapper_scorch.gdshader")
## Numbers from the design, used when an event leaves one out.
const STUCK_FUSE := 2.0
const PLANT_FUSE := 1.5
const PLANT_REACH := 2.0
const CONE_R := 4.0
const CONE_ANGLE := 90.0
const MAT_R := 3.0
const JUMP_R := 1.5
const DEMO_FUSE := 3.0
const DEMO_SPLASH := 2.0
const HAMMER_WINDOW := 4.0
const MAT_SECS := 1.5
const MAT_ARC := 120.0

## What stands until its own event ends it: instance id of who it is for -> its
## root. Shaped Charge's brick and Blast Mat's curtain per Sapper, his burning
## hammer, and Controlled Demolition per target.
static var _plants := {}
static var _mats := {}
static var _hammers := {}
static var _demo := {}


## True for a unit built from data/sapper.tres.
static func is_sapper(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "sapper"


## Sapper's events that draw on a victim or a spot on the ground. They show
## wherever the viewer sees that victim or spot, even with Sapper in fog
## (online he may not exist on this client yet).
const WORLD_PASSIVES := ["hammer", "charge_stuck", "charge_blow", "demo_plant", "demo_tick", "demo_drop",
	"demo_blow", "cone_blow", "blast_jump_land", "mat_blow"]


static func is_world_passive(ev: Dictionary) -> bool:
	return ev.get("st") == "passive:sapper" and ev.get("pe") in WORLD_PASSIVES


## True if the viewer may see a world passive: Sapper is theirs or in sight,
## the victim is theirs or in sight, or (no living victim) the spot is seen.
static func viewer_sees(ev: Dictionary) -> bool:
	var vt := Game.viewer_team()
	if vt < 0:
		return true
	var u = ev.get("unit")
	if AbilityFx._ok(u) and (u.team == vt or Game.can_see(vt, u)):
		return true
	var t = ev.get("tgt")
	if AbilityFx._ok(t) and t.alive:
		return t.team == vt or Game.can_see(vt, t)
	var at := _ground(ev, null)
	if Game.vision != null and Game.vision.has_method("point_seen"):
		return Game.vision.point_seen(vt, Vector2(at.x, at.z))
	return true


static func _ground(ev: Dictionary, u) -> Vector3:
	if ev.has("px") and ev.has("pz"):
		return Vector3(float(ev.px), 0.0, float(ev.pz))
	if ev.has("x") and ev.has("z"):
		return Vector3(float(ev.x), 0.0, float(ev.z))
	if AbilityFx._ok(u):
		var p: Vector3 = u.global_position
		return Vector3(p.x, 0.0, p.z)
	return Vector3.ZERO


## Flat direction from Sapper to `at` (his facing when he stands on it).
static func _dir(u, at: Vector3) -> Vector3:
	if AbilityFx._ok(u):
		var d: Vector3 = at - u.global_position
		d.y = 0.0
		if d.length() > 0.1:
			return d.normalized()
		var f: Vector3 = u.global_basis.z
		f.y = 0.0
		if f.length() > 0.01:
			return f.normalized()
	return Vector3.FORWARD


# ------------------------------------------------------------------ casts

## Draws sapper:Q/W/E/R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, _rec: Dictionary) -> bool:
	match str(ev.get("st", "")):
		"sapper:Q":
			# The hammer drives a charge into the deck ahead of him, its dish
			# facing the way it will blow.
			if not AbilityFx._ok(u):
				return true
			var d := _dir(u, _ground(ev, u))
			var at := _ground({}, u) + d * PLANT_REACH
			_slam(at, 1.0)
			_end(_plants, u)
			var root := _brick_on_deck(at, d, PLANT_FUSE)
			if root != null:
				_plants[u.get_instance_id()] = root
			return true
		"sapper:W":
			takeoff(u)
			return true
		"sapper:E":
			raise_mat(u)
			return true
		"sapper:R":
			# The slap and the plunger: sparks at his fists. The brick itself
			# comes with demo_plant.
			var root := AbilityFx.attach_root(u, 0.8)
			if root != null:
				_sparks(root, Vector3(0, 1.0, 0.7), 14, 0.9)
				PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(7, 0.45, 0.5, 1.3, 0.3), 0.6, 0.45)
			return true
	return false


## The hammer head striking the deck: chips, dust and a cracked plate.
static func _slam(at: Vector3, sc: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.0)
	if root == null:
		return
	_sparks(root, Vector3(0, 0.15, 0), 14, 0.9 * sc)
	PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(9, 0.35 * sc, 0.6 * sc, 2.0 * sc, 0.4), 0.7, 0.55)
	TossFx.fling(root, TossFx.shard(), CHAR, HEAT, 7, Vector3(0, 0.1, 0), {"out": 2.2 * sc, "up": 3.6, "size": 0.16 * sc, "heat": 0.3, "life": 0.7})


## Blast Jump: a charge goes off under his boots. Fire and soot kick out flat,
## and two boot jets and a soot trail follow him over.
static func takeoff(u) -> void:
	if not AbilityFx._ok(u):
		return
	var root := AbilityFx.spawn_root(_ground({}, u), 1.5)
	if root != null:
		FlameFx.light(root, FIRE, FlameFx.ring(8, 0.55, 0.8, 1.3), 0.4)
		PuffFx.burst(root, SOOT_LOW, SOOT_HIGH, PuffFx.ring(11, 0.4, 0.95, 3.4, 0.5, 0.03), 1.0, 0.75)
		TossFx.fling(root, TossFx.shard(), CHAR, HEAT, 10, Vector3(0, 0.15, 0), {"out": 3.4, "up": 4.2, "size": 0.2, "heat": 0.8})
		_scorch(root, 0.95, 180.0, 0.9, false)
	var ride := AbilityFx.attach_root(u, 0.75)
	if ride == null:
		return
	var down := Vector3(0, -1, -0.55).normalized()
	FlameFx.light(ride, FIRE, [[Vector3(-0.14, 0.3, 0), 0.42, 1.05, 0.0, down], [Vector3(0.14, 0.3, 0), 0.42, 1.05, 0.03, down]], 0.5, Vector2.ZERO, false)
	var soot := PuffFx.trail(u, SOOT_LOW, SOOT_HIGH, 0.55)
	if soot != null:
		soot.size = 0.6
		soot.up = 1.6
		soot.life = 0.8
		soot.dashing = true
		soot.keeper = ride


## Blast Mat: a curtain of woven tire strips on a steel cable stands up around
## his front, over the arc it covers, until it blows or drops.
static func raise_mat(u) -> void:
	if not AbilityFx._ok(u):
		return
	_end(_mats, u)
	var root := AbilityFx.attach_root(u, MAT_SECS + 0.1)
	if root == null:
		return
	_mats[u.get_instance_id()] = root
	GearFx.tie(root)
	var sc := AbilityFx._scale(u)
	var panels := _mat_places(sc, 0.05)
	RiseFx.up(root, mat_weave(), Color("2A241F"), Color("77654F"), panels, MAT_SECS, 0.05)
	RiseFx.up(root, mat_cable(), Color("8F8A80"), TAPE, panels, MAT_SECS, 0.35, 0.9)
	PuffFx.burst(root, DUST_LOW, DUST_HIGH, panels.map(func(p: Array) -> Array:
		var at: Vector3 = p[0].origin
		return [at * 1.05 + Vector3(0, 0.12, 0), at.normalized() * 1.3 + Vector3(0, 0.4, 0), 0.5, p[1]]), 0.7, 0.5)


## Where the mat's panels stand, each [Transform3D, delay]: side by side over
## the arc in front (+Z), the middle one first.
static func _mat_places(sc: float, wave: float) -> Array:
	var out := []
	for i in 5:
		var a := deg_to_rad(MAT_ARC) * (i - 2) / 5.0
		var here := Vector3(sin(a), 0, cos(a)) * 1.02 * sc
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(0.46, 1.0, 0.46) * sc), here), wave * absf(i - 2)])
	return out


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:sapper":
		return false
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"hammer_ready":
			hammer_ready(u, float(ev.get("dur", HAMMER_WINDOW)))
		"hammer":
			_end(_hammers, u)
			if AbilityFx._ok(t):
				hammer_hit(t, _dir(u, t.global_position) if AbilityFx._ok(u) else Vector3.FORWARD)
		"charge_stuck":
			if AbilityFx._ok(t):
				stuck_charge(t, float(ev.get("dur", STUCK_FUSE)))
		"charge_blow":
			var at := _ground(ev, t if AbilityFx._ok(t) else u)
			pop(at, AbilityFx._scale(t))
		"cone_blow":
			_end(_plants, u)
			var at := _ground(ev, u)
			cone(at, _blast_way(ev, u, at), float(ev.get("r", CONE_R)))
		"blast_jump_land":
			boom(_ground(ev, u), float(ev.get("r", JUMP_R)), 0.75)
		"mat_blow":
			# Blown where he stood, facing the way he looked ("sx", "sz" is a
			# point behind him), so it draws right with Sapper unseen.
			_end(_mats, u)
			var at := _ground(ev, u)
			var d := _blast_way(ev, u, at)
			cone(at, d, float(ev.get("r", MAT_R)))
			_throw_mat(at, d)
		"demo_plant":
			if AbilityFx._ok(t):
				demo_plant(t, float(ev.get("dur", DEMO_FUSE)))
		"demo_tick":
			if AbilityFx._ok(t):
				demo_tick(t, float(ev.get("dur", 0.0)))
		"demo_drop":
			# The target died or slipped away: the charge falls off and keeps
			# blinking on the ground until it blows.
			_end(_demo, t)
			_brick_on_deck(_ground(ev, null), Vector3.ZERO, maxf(float(ev.get("dur", 0.5)), 0.05), 1.5)
		"demo_blow":
			_end(_demo, t)
			var at := _ground(ev, t if AbilityFx._ok(t) and not ev.has("px") else u)
			boom(at, float(ev.get("r", DEMO_SPLASH)), 1.6)
		_:
			return false
	return true


## Which way a cone blows: the kit sends a point behind it ("sx", "sz") along
## the cast direction. Without one, away from Sapper.
static func _blast_way(ev: Dictionary, u, at: Vector3) -> Vector3:
	if ev.has("sx") and ev.has("sz"):
		var back := Vector3(float(ev.sx), 0.0, float(ev.sz))
		if back.distance_to(at) > 0.1:
			return (at - back).normalized()
	return _dir(u, at)


## Ends what `kept` holds for `who`, if it still stands.
static func _end(kept: Dictionary, who) -> void:
	if who == null or not is_instance_valid(who):
		return
	var id: int = who.get_instance_id()
	var root = kept.get(id)
	kept.erase(id)
	if root != null and is_instance_valid(root):
		root.queue_free()


## Breaching Hammer primed: the head of his hammer burns until the window runs
## out or the blow lands.
static func hammer_ready(u, secs: float) -> void:
	_end(_hammers, u)
	var root := AbilityFx.attach_root(u, secs)
	if root == null:
		return
	_hammers[u.get_instance_id()] = root
	GearFx.tie(root)
	var fire := HammerFire.new()
	fire.of = u
	root.add_child(fire)
	FlameFx.light(fire, FIRE, [[Vector3(0, -0.1, 0), 0.5, 0.75, 0.0], [Vector3(0.09, -0.06, 0.05), 0.34, 0.55, 0.05], [Vector3(-0.09, -0.06, -0.05), 0.34, 0.6, 0.08]], secs * 1.2, Vector2.ZERO, false)
	AbilityFx.particles(fire, {"tex": "dot", "col": Color(1.9, 0.85, 0.25), "amount": 12, "life": 0.55, "speed": 0.7,
		"dir": Vector3.UP, "spread": 40.0, "size": 0.06, "gravity": Vector3(0, 1.4, 0), "sphere": 0.1, "world": true})


## The primed blow: iron on armor. The fire on the head bursts through the
## target, away from Sapper.
static func hammer_hit(t, d: Vector3) -> void:
	var at := _ground({}, t)
	var root := AbilityFx.spawn_root(at, 1.1)
	if root == null:
		return
	_turn(root, d)
	var sc := AbilityFx._scale(t)
	var chest := Vector3(0, 0.95 * sc, 0)
	AbilityFx.flash(root, chest, HOT, 0.8, 0.12)
	var tongues := []
	for i in 6:
		var a := deg_to_rad(-50.0 + 20.0 * i)
		tongues.append([chest, 0.42, 0.95 + 0.4 * RiseFx.odd(i), 0.0, Vector3(sin(a), 0.35 + 0.3 * RiseFx.odd(i + 3), cos(a)).normalized()])
	FlameFx.light(root, FIRE, tongues, 0.36, Vector2.ZERO, false)
	_sparks(root, chest, 20, 1.2, Vector3(0, 0.4, 1))
	TossFx.fling(root, TossFx.shard(), CHAR, HEAT, 6, chest, {"aim": Vector3(0, 0, 1), "out": 3.2, "up": 2.0, "size": 0.14, "heat": 1.0})
	PuffFx.burst(root, SOOT_LOW, SOOT_HIGH, PuffFx.ring(6, 0.4 * sc, 0.55, 1.4, 0.5), 0.7, 0.5)


## A charge stuck to a unit's side, its lamp blinking faster until it blows.
static func stuck_charge(t, fuse: float) -> void:
	var root := AbilityFx.attach_root(t, fuse + 0.05)
	if root == null:
		return
	GearFx.tie(root)
	var sc := AbilityFx._scale(t)
	var brick := Brick.new()
	brick.fuse = fuse
	brick.position = Vector3(0.3 * sc, 1.15 * sc, 0.3 * sc)
	brick.rotation = Vector3(0.5, 0.75, 0.12)
	brick.scale = Vector3.ONE * 0.8 * sc
	root.add_child(brick)


## A charge on the deck until it blows. With a direction it is Shaped Charge:
## the dish faces `d`. Without, it is a dropped brick.
static func _brick_on_deck(at: Vector3, d: Vector3, fuse: float, sc := 1.25) -> Node3D:
	var root := AbilityFx.spawn_root(at, fuse + 0.05)
	if root == null:
		return null
	var brick := Brick.new()
	brick.fuse = fuse
	brick.dish = d != Vector3.ZERO
	brick.scale = Vector3.ONE * sc
	brick.position.y = 0.2 * sc
	if brick.dish:
		_turn(root, d)
	else:
		brick.rotation = Vector3(0, 0.6, 0.18)
	root.add_child(brick)
	return root


## Turns `root` so its +Z points along `d`.
static func _turn(root: Node3D, d: Vector3) -> void:
	root.rotation.y = atan2(d.x, d.z)


## A stuck charge going off: a small hard burst.
static func pop(at: Vector3, sc: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.2)
	if root == null:
		return
	var chest := Vector3(0, 0.9 * sc, 0)
	AbilityFx.flash(root, chest, HOT, 0.9, 0.12)
	FlameFx.light(root, FIRE, FlameFx.ring(6, 0.42 * sc, 0.7, 1.3 * sc), 0.42)
	_sparks(root, chest, 16, 1.0)
	TossFx.fling(root, TossFx.shard(), CHAR, HEAT, 8, chest, {"out": 3.0, "up": 2.8, "size": 0.15, "heat": 1.0})
	PuffFx.burst(root, SOOT_LOW, SOOT_HIGH, PuffFx.ring(8, 0.35 * sc, 0.7, 1.9, 0.9, 0.05), 0.85, 0.6)


## An explosion on the deck out to `r`: torn plates lean out of the crater,
## fire stands in the middle, soot rolls to the edge and scrap flies. `sc` is
## how heavy it is; from 1.4 up, a column of smoke climbs out of it.
static func boom(at: Vector3, r: float, sc: float) -> void:
	var root := AbilityFx.spawn_root(at, 2.0)
	if root == null:
		return
	var big := sc >= 1.4
	AbilityFx.flash(root, Vector3(0, 0.6, 0), HOT, 1.0, 0.14)
	_scorch(root, r, 180.0, 1.3 if big else 0.9)
	var core := FlameFx.ring(4, r * 0.18, r * 0.7, 1.5 * sc + 0.4 * r)
	FlameFx.light(root, FIRE, core + FlameFx.ring(9, r * 0.6, r * 0.5, 0.95 * sc + 0.2 * r, 0.04), 0.75 if big else 0.5)
	RiseFx.up(root, RiseFx.slab(), CHAR, Color("7A6A5C"), RiseFx.ring(9 if big else 6, r * 0.5, Vector3(0.42, 0.55, 0.5) * (0.7 + 0.3 * sc), 0.75, 0.0, 0.6), 0.85 if big else 0.6, 0.1)
	PuffFx.burst(root, SOOT_LOW, SOOT_HIGH, PuffFx.ring(15 if big else 11, r * 0.45, 0.42 * r + 0.25, 1.7 * r, 0.5, 0.06), 1.1, 0.75)
	TossFx.fling(root, TossFx.shard(), CHAR, HEAT, 18 if big else 10, Vector3(0, 0.3, 0), {"out": 1.6 * r + 0.8, "up": 4.0 + 1.6 * sc, "size": 0.16 + 0.07 * sc, "heat": 1.0, "life": 1.1})
	_sparks(root, Vector3(0, 0.5, 0), 26 if big else 14, 1.2 * sc)
	if big:
		# Fire turning to smoke as it climbs.
		var column := []
		for i in 9:
			var odd := RiseFx.odd(i * 7 + 2)
			var a := i * 2.4
			column.append([Vector3(cos(a) * 0.3, 0.5, sin(a) * 0.3 - 0.2), Vector3(cos(a) * 0.9, 4.0 + 4.5 * odd, sin(a) * 0.5 - 0.6), 0.9 + 0.6 * odd, 0.14 + 0.1 * odd])
		PuffFx.burst(root, SOOT_LOW, SOOT_HIGH, column, 1.3, 0.7, {"drag": 3.4, "rise": 0.7})


## A 90-degree blast from `at` along `d` out to `r`: walls of fire run outward
## one behind the other, soot and torn deck ahead of them.
static func cone(at: Vector3, d: Vector3, r: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.7)
	if root == null:
		return
	_turn(root, d)
	AbilityFx.flash(root, Vector3(0, 0.5, 0.2), HOT, 1.0, 0.14)
	_scorch(root, r, CONE_ANGLE * 0.5, 1.2)
	var tongues := []
	var puffs := []
	for k in 5:
		var out := r * (0.13 + 0.19 * k)
		var n := 3 + k
		for i in n:
			var odd := RiseFx.odd(k * 11 + i * 3)
			var a := deg_to_rad(CONE_ANGLE * 0.5 - 7.0) * ((i + 0.5) / n * 2.0 - 1.0)
			var way := Vector3(sin(a), 0, cos(a))
			# Toward the camera's side the flames stay lower, as in FlameFx.ring.
			var near := maxf((root.global_basis * way).z, 0.0)
			var tall := (1.75 - 0.2 * k) * (0.8 + 0.45 * odd) * (1.0 - 0.18 * near)
			tongues.append([way * out, 0.95 + 0.1 * k, tall, 0.035 * k + 0.02 * odd, (way * 0.75 + Vector3.UP).normalized()])
			if k > 0:
				puffs.append([way * out * 0.7 + Vector3(0, 0.25, 0), way * r * (0.75 + 0.5 * odd) + Vector3(0, 0.7 * odd, 0), 0.75 + 0.35 * odd, 0.07 + 0.04 * k])
	FlameFx.light(root, FIRE, tongues, 0.5, Vector2.ZERO, false)
	PuffFx.burst(root, SOOT_LOW, SOOT_HIGH, puffs, 1.1, 0.7, {"drag": 2.6})
	TossFx.fling(root, TossFx.shard(), CHAR, HEAT, 14, Vector3(0, 0.3, 0.3), {"aim": Vector3(0, 0, 1), "out": 1.5 * r, "up": 3.2, "size": 0.2, "heat": 1.0, "life": 1.0})
	_sparks(root, Vector3(0, 0.4, 0.2), 26, 0.5 * r, Vector3(0, 0.45, 1), 42.0)


## The blast throws the mat's panels ahead of it.
static func _throw_mat(at: Vector3, d: Vector3) -> void:
	var root := AbilityFx.spawn_root(at + d * 0.9, 1.3)
	if root == null:
		return
	_turn(root, d)
	TossFx.fling(root, mat_weave(), Color("5A4B3B"), HEAT, 5, Vector3(0, 0.5, 0), {"aim": Vector3(0, 0, 1), "out": 4.2, "up": 3.4, "ring": 0.5, "size": 0.42, "heat": 0.12, "life": 1.0, "spin": 5.0})


## The burnt deck, out to where the blast really reached: `half` is half its
## angle in degrees (180 for a full circle), +Z its middle. `rim` draws the
## edge of the hit.
static func _scorch(root: Node3D, r: float, half: float, life: float, rim := true) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2) * r * 1.04
	var m := ShaderMaterial.new()
	m.shader = SCORCH
	m.set_shader_parameter("half_angle", deg_to_rad(half))
	m.set_shader_parameter("rim", 1.0 if rim else 0.0)
	m.set_shader_parameter("edge", AbilityFx.DAMAGE_EDGE)
	var mark := AbilityFx._mesh(root, pm, m, Vector3(0, 0.05, 0), Vector3.ZERO)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("u", v), 0.0, 1.0, life)


## Controlled Demolition planted: a brick strapped to the target and a ring of
## det cord around its feet that burns away as the time runs out.
static func demo_plant(t, fuse: float) -> void:
	_end(_demo, t)
	# Hits only ever shorten it.
	var root := AbilityFx.attach_root(t, fuse + 0.3)
	if root == null:
		return
	_demo[t.get_instance_id()] = root
	GearFx.tie(root)
	var sc := AbilityFx._scale(t)
	var brick := Brick.new()
	brick.name = "Brick"
	brick.fuse = fuse
	brick.position = Vector3(0, 1.2 * sc, 0.36 * sc)
	brick.scale = Vector3.ONE * 1.5 * sc
	root.add_child(brick)
	var cord := FuseCord.new()
	cord.name = "Cord"
	cord.fuse = fuse
	cord.r = 1.18 * sc
	root.add_child(cord)
	_sparks(root, Vector3(0, 1.2 * sc, 0.4 * sc), 10, 0.7)


## A hit shortened the fuse: a length of cord flares off at once.
static func demo_tick(t, left: float) -> void:
	var root = _demo.get(t.get_instance_id())
	if root == null or not is_instance_valid(root):
		return
	var cord: FuseCord = root.get_node("Cord")
	cord.cut_to(left)
	var brick: Brick = root.get_node("Brick")
	brick.left = left
	_sparks(root, brick.position, 12, 0.9)


## White-hot bits off a strike or a blast.
static func _sparks(root: Node3D, pos: Vector3, n: int, sc: float, way := Vector3.UP, spread := 75.0) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(2.0, 1.25, 0.55), "amount": n, "life": 0.45,
		"speed": 5.0 * sc, "dir": way.normalized(), "spread": spread, "size": 0.09, "gravity": Vector3(0, -9, 0),
		"once": true, "explosive": 1.0, "pos": pos})


# ----------------------------------------------------------------- meshes

## One panel of the blast mat, one unit wide and tall, standing on y = 0: tire
## strips woven over and under each other.
static func mat_weave() -> ArrayMesh:
	return GearFx._made("sapper_mat", func() -> Array:
		var out := []
		for y in 5:
			for x in 4:
				var over := 0.05 if (x + y) % 2 == 0 else -0.05
				var at := Vector3(-0.375 + 0.25 * x, 0.1 + 0.18 * y, 0)
				out.append([GearFx._box(0.27, 0.15, 0.09), Transform3D(Basis(), at + Vector3(0, 0, over))])
				out.append([GearFx._box(0.17, 0.2, 0.09), Transform3D(Basis(), at - Vector3(0, 0, over))])
		return out)


## The steel that holds that panel: cables down its seams, a taped bar on top.
static func mat_cable() -> ArrayMesh:
	return GearFx._made("sapper_cable", func() -> Array:
		var out := [[GearFx._box(1.06, 0.07, 0.24), Transform3D(Basis(), Vector3(0, 0.96, 0))]]
		for x in [-0.5, 0.0, 0.5]:
			out.append([GearFx._cyl(0.035, 0.035, 0.96, 6), Transform3D(Basis(), Vector3(x, 0.48, 0.1))])
		return out)


# ------------------------------------------------------------ helper nodes

## Rides the head of his hammer, wherever the swing takes it, and stays upright
## so the fire on it burns upward.
class HammerFire extends Node3D:
	var of

	func _ready() -> void:
		top_level = true
		_process(0.0)

	func _process(_delta: float) -> void:
		var model = of.get("model") if AbilityFx._ok(of) else null
		if model == null or not is_instance_valid(model):
			visible = false
			return
		var at := Vector3(0.35, 0.9, 0.3)
		var hammer = model.get("_hammer")
		if hammer is Node3D:
			var body = model.get("sculpted")
			at = (body.drawn_xform(hammer) if body != null else BlendedBody.model_xform(model, hammer)) * Vector3(0, -0.86, 0.02)
		global_transform = Transform3D(Basis(), model.global_transform * at)
		# Top level nodes don't hide with their parent in the fog.
		visible = of.is_visible_in_tree()


## A demolition charge: two taped sticks on a steel plate under a red lamp
## that blinks faster and faster. `dish` gives it Shaped Charge's copper bowl.
class Brick extends Node3D:
	var fuse := 1.5
	var left := -1.0
	var dish := false
	var _phase := 0.0
	var _lamp: StandardMaterial3D
	var _halo: MeshInstance3D

	func _ready() -> void:
		if left < 0.0:
			left = fuse
		var dark := DarkRelay.hull_mat(Color("35302C"))
		var stick := DarkRelay.hull_mat(Color("B4581F"))
		var tape := DarkRelay.hull_mat(SapperFx.TAPE)
		AbilityFx._mesh(self, AbilityFx._box(Vector3(0.46, 0.08, 0.32)), dark, Vector3(0, -0.13, 0), Vector3.ZERO)
		for x in [-0.12, 0.0, 0.12]:
			AbilityFx._mesh(self, AbilityFx._cyl(0.065, 0.36), stick, Vector3(x, -0.03, 0), Vector3(90, 0, 0))
		for z in [-0.09, 0.09]:
			AbilityFx._mesh(self, AbilityFx._box(Vector3(0.4, 0.15, 0.05)), tape, Vector3(0, -0.03, z), Vector3.ZERO)
		_lamp = DarkRelay.glow_mat(SapperFx.RED, 2.0).duplicate()
		var dome := SphereMesh.new()
		dome.radius = 0.06
		dome.height = 0.12
		AbilityFx._mesh(self, dome, _lamp, Vector3(0, 0.09, 0), Vector3.ZERO)
		_halo = AbilityFx.sprite(SapperFx.RED, 0.55, "dot", Vector3(0, 0.1, 0))
		add_child(_halo)
		if dish:
			var bowl := CylinderMesh.new()
			bowl.top_radius = 0.25
			bowl.bottom_radius = 0.1
			bowl.height = 0.16
			bowl.cap_top = false
			var copper := DarkRelay.hull_mat(Color("C07A3C")).duplicate()
			copper.cull_mode = BaseMaterial3D.CULL_DISABLED
			AbilityFx._mesh(self, bowl, copper, Vector3(0, 0.03, 0.26), Vector3(90, 0, 0))

	func _process(delta: float) -> void:
		left = maxf(left - delta, 0.0)
		_phase += delta * lerpf(11.0, 2.5, clampf(left / maxf(fuse, 0.05), 0.0, 1.0))
		var lit := pow(0.5 + 0.5 * cos(_phase * TAU), 4.0)
		_lamp.emission_energy_multiplier = 0.4 + 4.0 * lit
		_halo.transparency = 1.0 - 0.75 * lit


## Det cord laid in a ring around the target, burning from one end. What is left
## of it is the time left.
class FuseCord extends Node3D:
	const BEADS := 40
	var fuse := 3.0
	var r := 1.0
	var _left := -1.0
	var _shown := 1.0
	var _cord: MultiMesh
	var _spark: Node3D

	func _ready() -> void:
		_left = fuse
		_cord = MultiMesh.new()
		_cord.transform_format = MultiMesh.TRANSFORM_3D
		_cord.use_colors = true
		var bit := CapsuleMesh.new()
		bit.radius = 0.07
		bit.height = TAU * r / BEADS * 1.25
		bit.radial_segments = 6
		bit.rings = 2
		_cord.mesh = bit
		_cord.instance_count = BEADS
		for i in BEADS:
			var a := _angle(float(i) / BEADS)
			_cord.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.5 + (0.12 if i % 2 == 0 else -0.12)), _at(a)))
			_cord.set_instance_color(i, SapperFx.TAPE if i % 4 < 2 else Color("8E3B1E"))
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.7
		mat.emission_enabled = true
		mat.emission = Color("6A4A12")
		var drawn := MultiMeshInstance3D.new()
		drawn.multimesh = _cord
		drawn.material_override = mat
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drawn)
		_spark = Node3D.new()
		add_child(_spark)
		FlameFx.light(_spark, SapperFx.FIRE, [[Vector3.ZERO, 0.34, 0.6, 0.0], [Vector3(0.05, 0, 0), 0.24, 0.42, 0.04]], fuse * 1.3, Vector2.ZERO, false)
		AbilityFx.particles(_spark, {"tex": "spark", "col": Color(2.2, 1.5, 0.6), "amount": 16, "life": 0.3, "speed": 2.2,
			"dir": Vector3.UP, "spread": 70.0, "size": 0.07, "gravity": Vector3(0, -6, 0), "world": true})
		_place()

	## The fuse now ends in `left` seconds: the cord burns down to that fast.
	func cut_to(left: float) -> void:
		_left = left

	static func _angle(u: float) -> float:
		return PI + u * TAU

	func _at(a: float) -> Vector3:
		return Vector3(sin(a) * r, 0.1, cos(a) * r)

	func _place() -> void:
		_cord.visible_instance_count = clampi(ceili(_shown * BEADS), 0, BEADS)
		_spark.position = _at(_angle(_shown))

	func _process(delta: float) -> void:
		# The ring stays put while the target turns.
		global_basis = Basis()
		_left = maxf(_left - delta, 0.0)
		var want := _left / maxf(fuse, 0.05)
		# A hit burns off its length in a rush, not in one frame.
		_shown = maxf(want, _shown - delta * 1.6)
		_place()
