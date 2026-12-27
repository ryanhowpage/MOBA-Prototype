class_name GeminiFx
extends RefCounted
## When and where Gemini's own effects go off (Star Command, Voyager Test).
## What they look like is in his kit, visuals/fx_kits/gemini.gd: gold is the
## Near pilot's blade, pale starlight the Far pilot's launcher.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "gemini"):
##   AbilityFx.cast     cast() for gemini:E ("n" = the new form, 0 Near, 1 Far)
##                      and gemini:R; Q and W go straight to the kit
##   AbilityFx.passive  on_passive() for the kit's events (abilities/gemini_kit.gd):
##                      copilot (n 0 bolt / 1 cut), handoff (n), undock,
##                      rejoin (px/pz), twin_shot (target = "tgt"; the Far
##                      half's shots may arrive as passive:twin)

const Kit := preload("res://visuals/fx_kits/gemini.gd")
const UNDOCK_SECS := 6.0

## Gemini's instance id -> the tether to his Far half.
static var _tethers := {}


## True for a unit built from data/gemini.tres.
static func is_gemini(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "gemini"


# ------------------------------------------------------------------ casts

## Draws gemini:E and gemini:R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, _rec: Dictionary) -> bool:
	if not AbilityFx._ok(u):
		return false
	match str(ev.get("st", "")):
		"gemini:E":
			var on := AbilityFx.attach_root(u, 1.1)
			if on != null:
				Kit.crossover(on, int(ev.get("n", 1)) == 1, AbilityFx._scale(u))
			return true
		"gemini:R":
			var root := AbilityFx.spawn_root(u.global_position, 1.3)
			if root != null:
				Kit.undock(root, float(ev.get("ar", 5.0)), AbilityFx._scale(u))
			return true
	return false


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	var st := str(ev.get("st", ""))
	if st != "passive:gemini" and st != "passive:twin":
		return false
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"copilot":
			_copilot(u, t, int(ev.get("n", 0)) == 1)
		"handoff":
			_handoff(u, t, int(ev.get("n", 0)) == 1)
		"undock":
			if AbilityFx._ok(u) and AbilityFx._ok(t):
				_undock(u, t, float(ev.get("dur", UNDOCK_SECS)))
		"rejoin":
			_rejoin(ev, u)
		"twin_shot":
			_twin_shot(ev, u, t)
		_:
			return false
	return true


## From `u` to `t` over the deck.
static func _way(u, t) -> Vector3:
	var way: Vector3 = t.global_position - u.global_position
	way.y = 0.0
	return way if way.length() > 0.05 else u.global_basis.z


static func _copilot(u, t, far: bool) -> void:
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(t) or t == u:
		return
	var way := _way(u, t)
	if far:
		var root := AbilityFx.spawn_root(t.global_position, 0.8)
		if root != null:
			Kit.cut(root, way, AbilityFx._scale(t))
		return
	if not AbilityFx.viewer_sees(u):
		return
	var from := AbilityFx.spawn_root(u.global_position, 0.8)
	if from == null:
		return
	var chest: Vector3 = t.global_position + Vector3(0, 1.0 * AbilityFx._scale(t), 0)
	Kit.shoot(from, way, chest - from.global_position, AbilityFx._scale(u))
	var on := AbilityFx.spawn_root(chest, 0.8)
	if on != null:
		Kit.pop(PilotFx.aimed(on, way), AbilityFx._scale(t) * 0.85)


static func _handoff(u, t, far: bool) -> void:
	if not AbilityFx.viewer_sees(t):
		return
	var reach := 2.0
	if AbilityFx._ok(u):
		reach = AbilityFx._ability_radius(u, "E", reach)
		if not far:
			var on := AbilityFx.attach_root(u, 0.9)
			if on != null:
				Kit.mend(on, AbilityFx._scale(u))
	var root := AbilityFx.spawn_root(t.global_position, 0.9)
	if root != null:
		Kit.handoff(root, far, reach, AbilityFx._scale(t))


## The Far half stands on its own: a braided tether with a live core holds the
## two together for as long as they are apart.
static func _undock(u, half, secs: float) -> void:
	_let_go(u)
	var line := StrandFx.cord(u, half, secs, Kit.PALE, ["6E5A2C", "D9B45A", "FFF0C8"], 0.24)
	if line == null:
		return
	line.from_up = 0.85
	line.to_up = 0.75
	line.pay_out = 0.15
	line.sag = 0.35
	_tethers[u.get_instance_id()] = line


## The half's launcher fires. The bolt itself is the projectile's own.
static func _twin_shot(ev: Dictionary, u, t) -> void:
	if not AbilityFx._ok(t):
		return
	var half = u.gemini.half if AbilityFx._ok(u) and u.get("gemini") != null else null
	if AbilityFx._ok(half):
		if not AbilityFx.viewer_sees(half):
			return
		var root := AbilityFx.spawn_root(half.global_position, 0.7)
		if root != null:
			GunShots.at_muzzle(half, root, _way(half, t), Vector3(0.2, 0.95, 0.75), 0.0, func(f: Node3D) -> void: Kit.muzzle(f, 0.8))
		# The half's launcher kicks with each shot (offline and online).
		if half.get("model") != null and is_instance_valid(half.model):
			half.model.on_attack()
	elif ev.has("x") and ev.has("z"):
		var from := AbilityFx.spawn_root(Vector3(float(ev.x), 0.95, float(ev.z)), 0.7)
		if from != null:
			var way: Vector3 = t.global_position - from.global_position
			way.y = 0.0
			Kit.muzzle(PilotFx.aimed(from, way), 0.8)


## Rejoin: the tether snaps him over to the half and the two lock together.
static func _rejoin(ev: Dictionary, u) -> void:
	var at := Vector3.ZERO
	if ev.has("px"):
		at = Vector3(float(ev.px), 0.0, float(ev.pz))
	elif AbilityFx._ok(u):
		at = u.global_position
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.2)
	if AbilityFx._ok(u):
		var line = _tethers.get(u.get_instance_id())
		if root != null and is_instance_valid(line) and line.visible:
			# It still runs from where he stood.
			var from: Vector3 = line.global_position - root.global_position
			var way := Vector3(0, 0.85, 0) - from
			if way.length() > 1.0:
				RayFx.light(root, Kit.GOLD, [[from, way, 0.5, 0.0]], 0.24, {"flow": -20.0, "foot": 0.6, "tip": 0.05})
				RayFx.light(root, Kit.PALE, [[from + Vector3(0, 0.25, 0), way, 0.3, 0.02]], 0.24, {"flow": -20.0, "foot": 0.6, "tip": 0.05})
		_let_go(u)
	if root != null:
		Kit.redock(root, AbilityFx._scale(u) if AbilityFx._ok(u) else 1.0)


static func _let_go(u) -> void:
	var line = _tethers.get(u.get_instance_id())
	_tethers.erase(u.get_instance_id())
	if is_instance_valid(line):
		line.queue_free()
