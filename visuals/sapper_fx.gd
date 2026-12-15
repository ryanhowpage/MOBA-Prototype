class_name SapperFx
extends RefCounted
## Sapper's own effects (Drifter demolitions, Voyager Test): blinking stuck
## charges with a fuse that speeds up, orange-and-soot blasts with flying
## debris, Shaped Charge's and Blast Mat's 90-degree cone blasts, Blast
## Jump's landing crater, the hammer's glow and impact, and Controlled
## Demolition's big charge with its fuse ring that ticks down and snaps
## shorter on every hit. Burnt orange and soot, hot white cores.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "sapper"):
##   AbilityFx.cast     cast() for sapper:Q, sapper:W, sapper:E and sapper:R
##   AbilityFx.passive  on_passive() for the kit's events (abilities/sapper_kit.gd):
##                      hammer_ready, hammer, charge_stuck, charge_blow,
##                      cone_blow, blast_jump_land, mat_blow, demo_plant,
##                      demo_tick, demo_blow (target = "tgt"; position =
##                      px/pz, else the event's x/z; keys dur)

const ORANGE := Color(1.0, 0.48, 0.18)
const HOT := Color(1.0, 0.85, 0.55)
const SOOT := Color(0.16, 0.13, 0.12)
const RED := Color(1.0, 0.25, 0.18)
## Numbers from the design, used when an event leaves one out.
const STUCK_FUSE := 2.0
const PLANT_FUSE := 1.5
const CONE_R := 4.0
const MAT_R := 3.0
const JUMP_R := 1.5
const DEMO_FUSE := 3.0
const DEMO_SPLASH := 2.0
const HAMMER_WINDOW := 4.0

## Controlled Demolition's fuse ring per target: instance id -> ring node,
## so demo_tick can shrink it and demo_blow can clear it.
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
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	match str(ev.get("st", "")):
		"sapper:Q":
			# The hammer slam plants a charge 2 m ahead; it blinks until it blows.
			_slam(u, rec, 0.8)
			var at := _ground(ev, u)
			if not ev.has("px") and AbilityFx._ok(u):
				at = _ground({}, u) + _dir(u, at) * 2.0
			_ground_charge(at, PLANT_FUSE, rec)
			return true
		"sapper:W":
			# Take-off: a charge under his boots kicks out a soot ring.
			if not AbilityFx._ok(u):
				return true
			var root := AbilityFx.spawn_root(_ground({}, u), 1.2)
			if root != null:
				AbilityFx.flash(root, Vector3(0, 0.3, 0), HOT, 1.6, 0.25)
				AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 1.6, 0.35, 0.1)
				_smoke(root, Vector3(0, 0.2, 0), 1.0, 16)
			return true
		"sapper:E":
			# The mat goes up: a puff of dust and a hard edge flash in front.
			if not AbilityFx._ok(u):
				return true
			var root := AbilityFx.attach_root(u, 0.8)
			if root != null:
				AbilityFx.flash(root, Vector3(0, 0.9, 0.5), rec.accent, 1.2, 0.2)
				_smoke(root, Vector3(0, 0.3, 0.5), 0.6, 8)
			return true
		"sapper:R":
			# Planting the big charge: a red target flash under him.
			_slam(u, rec, 0.6)
			return true
	return false


## A hammer slam at his feet: dust ring, sparks.
static func _slam(u, rec: Dictionary, sc: float) -> void:
	if not AbilityFx._ok(u):
		return
	var root := AbilityFx.spawn_root(_ground({}, u), 1.0)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.2 * sc, 0.3, 0.07)
	_sparks(root, Vector3(0, 0.2, 0.4), 10 * sc)
	_smoke(root, Vector3(0, 0.15, 0.3), 0.5 * sc, 8)


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:sapper":
		return false
	var rec := FxCatalog.recipe("passive:sapper")
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"hammer_ready":
			hammer_ready(u, float(ev.get("dur", HAMMER_WINDOW)))
		"hammer":
			if AbilityFx._ok(t):
				var root := AbilityFx.attach_root(t, 0.8)
				if root != null:
					AbilityFx.flash(root, Vector3(0, 1.0, 0), HOT, 1.4, 0.2)
					AbilityFx.shock_ring(root, Vector3.ZERO, ORANGE, 1.1, 0.3, 0.08)
					_sparks(root, Vector3(0, 1.0, 0), 12)
		"charge_stuck":
			if AbilityFx._ok(t):
				stuck_charge(t, float(ev.get("dur", STUCK_FUSE)), 0.8)
		"charge_blow":
			var at := _ground(ev, t if AbilityFx._ok(t) else u)
			boom(at, 1.2, rec, 0.8)
		"cone_blow":
			var at := _ground(ev, u)
			# The kit sends a point behind the charge ("sx", "sz") along the
			# cast direction; else blow away from where he stands.
			var d := _dir(u, at) if AbilityFx._ok(u) and _ground({}, u).distance_to(at) > 0.5 else _facing(u)
			if ev.has("sx") and ev.has("sz"):
				var back := Vector3(float(ev.sx), 0.0, float(ev.sz))
				if back.distance_to(at) > 0.1:
					d = (at - back).normalized()
			cone(at, d, float(ev.get("r", CONE_R)), rec)
		"blast_jump_land":
			boom(_ground(ev, u), JUMP_R, rec, 0.9)
		"mat_blow":
			# Blown where he stood, facing the way he looked ("sx", "sz" is a
			# point behind him), so it draws right with Sapper unseen.
			var at := _ground(ev, u)
			var d := _facing(u)
			if ev.has("sx") and ev.has("sz"):
				var back := Vector3(float(ev.sx), 0.0, float(ev.sz))
				if back.distance_to(at) > 0.1:
					d = (at - back).normalized()
			cone(at + d * 0.4, d, MAT_R, rec)
		"demo_plant":
			if AbilityFx._ok(t):
				demo_plant(t, float(ev.get("dur", DEMO_FUSE)), rec)
		"demo_tick":
			if AbilityFx._ok(t):
				demo_tick(t, float(ev.get("dur", 0.0)))
		"demo_drop":
			# The target died or slipped away: the charge falls off and keeps
			# blinking on the ground until it blows.
			if AbilityFx._ok(t):
				_clear_demo(t)
			_ground_charge(_ground(ev, null), maxf(float(ev.get("dur", 0.5)), 0.05), rec)
		"demo_blow":
			if AbilityFx._ok(t):
				_clear_demo(t)
			var at := _ground(ev, t if AbilityFx._ok(t) and not ev.has("px") else u)
			if ev.has("px"):
				at = Vector3(float(ev.px), 0.0, float(ev.pz))
			boom(at, DEMO_SPLASH, rec, 1.8)
		_:
			return false
	return true


static func _facing(u) -> Vector3:
	if AbilityFx._ok(u):
		var f: Vector3 = u.global_basis.z
		f.y = 0.0
		if f.length() > 0.01:
			return f.normalized()
	return Vector3.FORWARD


## Breaching Hammer armed: the hammer head smolders (embers off his hand)
## until the window runs out or the blow lands.
static func hammer_ready(u, secs: float) -> void:
	var root := AbilityFx.attach_root(u, secs)
	if root == null:
		return
	AbilityFx.particles(root, {"tex": "spark", "col": ORANGE, "amount": 10, "life": 0.6, "speed": 0.6,
		"dir": Vector3.UP, "spread": 40.0, "size": 0.12, "gravity": Vector3(0, 1.2, 0),
		"pos": Vector3(0.35, 0.9, 0.3)})


## A charge stuck to a unit: a blinking red light that blinks faster as the
## fuse runs down, riding on it until it blows.
static func stuck_charge(t, fuse: float, sc: float) -> void:
	var root := AbilityFx.attach_root(t, fuse + 0.05)
	if root == null:
		return
	var body := AbilityFx.sprite(Color(SOOT, 1.0), 0.45 * sc, "square", Vector3(0, 1.1, 0))
	root.add_child(body)
	var light := AbilityFx.sprite(RED, 0.7 * sc, "dot", Vector3(0, 1.1, 0))
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, Color(ORANGE, 0.6), 0.7, 0.08)
	ring.transparency = 0.3
	root.add_child(light)
	_blink(light, fuse)


## A charge on the ground (Shaped Charge's plant): blinks until it blows.
static func _ground_charge(at: Vector3, fuse: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, fuse + 0.05)
	if root == null:
		return
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, Color(rec.accent, 0.5), 0.45, 0.12)
	ring.transparency = 0.2
	var light := AbilityFx.sprite(RED, 0.45, "dot", Vector3(0, 0.2, 0))
	root.add_child(light)
	_blink(light, fuse)


## Blinks `mi` on and off, faster and faster over `fuse` seconds.
static func _blink(mi: MeshInstance3D, fuse: float) -> Tween:
	var tw := mi.create_tween()
	mi.set_meta("blink", tw)
	var left := fuse
	var gap := 0.35
	while left > 0.05:
		var on := minf(0.08, left)
		tw.tween_property(mi, "transparency", 0.0, 0.0)
		tw.tween_interval(on)
		tw.tween_property(mi, "transparency", 0.85, 0.0)
		var off := minf(gap, maxf(left - on, 0.0))
		tw.tween_interval(off)
		left -= on + off
		gap = maxf(gap * 0.75, 0.05)
	return tw


## An explosion on the ground: white-hot flash, orange fireball, a shock ring
## at `r`, flying debris and a soot cloud that hangs a moment.
static func boom(at: Vector3, r: float, rec: Dictionary, sc: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.6)
	if root == null:
		return
	AbilityFx.flash(root, Vector3(0, 0.5, 0), HOT, 1.8 * sc, 0.2)
	AbilityFx.nova(root, Vector3(0, 0.4, 0), ORANGE, r * 0.8, 0.35)
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, r, 0.4, 0.1)
	_debris(root, Vector3(0, 0.3, 0), 14 * sc)
	_sparks(root, Vector3(0, 0.4, 0), 16 * sc)
	_smoke(root, Vector3(0, 0.4, 0), sc, int(14 * sc))


## A 90-degree cone blast from `at` along `d` out to `r`: a fan of fire
## streaks, scorch lines on the ground and debris thrown outward.
static func cone(at: Vector3, d: Vector3, r: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.4)
	if root == null:
		return
	AbilityFx.flash(root, Vector3(0, 0.4, 0), HOT, 1.4, 0.2)
	var side := Vector3(d.z, 0.0, -d.x)
	for i in 7:
		var a := deg_to_rad(-45.0 + 15.0 * i)
		var dir := (d * cos(a) + side * sin(a)).normalized()
		AbilityFx._crack_seg(root, Vector3(0, 0.07, 0) + dir * 0.3, Vector3(0, 0.07, 0) + dir * r, rec.accent if i % 2 == 0 else rec.color, 0.08, 0.0)
	AbilityFx.particles(root, {"tex": "spark", "col": ORANGE, "amount": 36, "life": 0.45, "speed": r * 2.6,
		"dir": d, "spread": 45.0, "size": 0.22, "damping": 3.0, "once": true, "explosive": 1.0,
		"pos": Vector3(0, 0.4, 0)})
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(SOOT, 0.55), "amount": 14, "life": 1.0,
		"speed": r * 1.2, "dir": d, "spread": 40.0, "size": 0.6, "grow": 2.0, "damping": 3.0, "once": true,
		"explosive": 1.0, "gravity": Vector3(0, 0.5, 0), "pos": Vector3(0, 0.4, 0)})


## Controlled Demolition planted: a big charge rides the target with a red
## fuse ring under it that closes in as the fuse runs down.
static func demo_plant(t, fuse: float, rec: Dictionary) -> void:
	_clear_demo(t)
	var root := AbilityFx.attach_root(t, fuse + 0.3)
	if root == null:
		return
	var sc := AbilityFx._scale(t)
	var body := AbilityFx.sprite(Color(SOOT, 1.0), 0.55 * sc, "square", Vector3(0, 1.3 * sc, 0))
	root.add_child(body)
	var light := AbilityFx.sprite(RED, 0.6 * sc, "dot", Vector3(0, 1.3 * sc, 0))
	root.add_child(light)
	_blink(light, fuse)
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, Color(RED, 0.8), 1.4 * sc, 0.08)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(0.25, 1.0, 0.25) * sc, maxf(fuse, 0.05))
	_demo[t.get_instance_id()] = {"root": root, "ring": ring, "light": light, "tw": tw, "blink": light.get_meta("blink")}
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.2 * sc, 0.3, 0.08)


## A hit shortened the fuse: the ring flashes and jumps inward to the new
## time left, the light starts blinking at the new pace.
static func demo_tick(t, left: float) -> void:
	var d: Dictionary = _demo.get(t.get_instance_id(), {})
	if d.is_empty() or not is_instance_valid(d.get("ring")):
		return
	var ring: MeshInstance3D = d.ring
	var sc := AbilityFx._scale(t)
	var old: Tween = d.get("tw")
	if old != null and old.is_valid():
		old.kill()
	var now := ring.scale.x
	var tw2 := ring.create_tween()
	tw2.tween_property(ring, "scale", Vector3(now * 0.85, 1.0, now * 0.85), 0.06)
	tw2.tween_property(ring, "scale", Vector3(0.25, 1.0, 0.25) * sc, maxf(left, 0.05))
	d["tw"] = tw2
	var root: Node3D = d.root
	if is_instance_valid(root):
		AbilityFx.flash(root, Vector3(0, 1.3 * sc, 0), RED, 0.9 * sc, 0.15)
	if is_instance_valid(d.get("light")):
		var light: MeshInstance3D = d.light
		var blink: Tween = d.get("blink")
		if blink != null and blink.is_valid():
			blink.kill()
		d["blink"] = _blink(light, maxf(left, 0.05))


static func _clear_demo(t) -> void:
	var id: int = t.get_instance_id()
	var d: Dictionary = _demo.get(id, {})
	_demo.erase(id)
	if not d.is_empty() and is_instance_valid(d.get("root")):
		d.root.queue_free()


# --------------------------------------------------------------- particles

static func _smoke(root: Node3D, pos: Vector3, sc: float, n: int) -> void:
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(SOOT, 0.6), "amount": n, "life": 1.1,
		"speed": 1.6 * sc, "dir": Vector3.UP, "spread": 70.0, "size": 0.55 * sc, "grow": 2.2,
		"damping": 2.5, "gravity": Vector3(0, 0.6, 0), "once": true, "explosive": 1.0, "pos": pos})


static func _sparks(root: Node3D, pos: Vector3, n: float) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": HOT, "amount": maxi(int(n), 1), "life": 0.4,
		"speed": 4.0, "dir": Vector3.UP, "spread": 80.0, "size": 0.12, "gravity": Vector3(0, -9, 0),
		"once": true, "explosive": 1.0, "pos": pos})


static func _debris(root: Node3D, pos: Vector3, n: float) -> void:
	AbilityFx.particles(root, {"tex": "shard", "col": Color(0.35, 0.3, 0.28), "amount": maxi(int(n), 1),
		"life": 0.8, "speed": 4.5, "dir": Vector3.UP, "spread": 60.0, "size": 0.16,
		"gravity": Vector3(0, -12, 0), "once": true, "explosive": 1.0, "pos": pos})
