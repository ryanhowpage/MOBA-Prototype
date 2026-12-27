extends "res://visuals/fx_kits/gemini.gd"
## What Gemini's own-effects skins share: when each of his casts and events is
## drawn, and where. A skin's kit extends this and fills in the functions under
## "what a skin draws". Near is `far` = false, Far is true, and `_f` is the form
## of a Flagship (1 to 3).

const Harbor := preload("res://visuals/fx_kits/skins/harbor.gd")

var _f := 1


func _begin(rec: Dictionary) -> void:
	SkinKit.painting = null
	_f = Harbor.form(rec)


# --------------------------------------------------- what a skin draws

## The three colors of one pilot's light.
func _light(far: bool) -> Array:
	return colors(far)

## Splitter and Rendezvous leaving the deck, before anything is aimed.
func _start(_root: Node3D, _sc: float) -> void:
	pass

## Far's weapon going off along +Z of `f`.
func _shot(_at: Node3D, _big: float) -> void:
	pass

## Near's lunge: `ride` flies with him, facing the way he goes.
func _spear(_ride: Node3D, _sc: float) -> void:
	pass

## What that leaves every half meter.
func _trail(_root: Node3D, _n: int, _sc: float) -> void:
	pass

## Far's hop: `from` faces the way he looks, and he flies backward.
func _leap(_from: Node3D, _sc: float) -> void:
	pass

## Near's shield, riding on him for `secs`; it goes when the shield does.
func _ward(_on: Node3D, _secs: float, _sc: float) -> void:
	pass

func _ward_breaks(_root: Node3D, _sc: float) -> void:
	pass

## The two change places; `far` flies from now on.
func _cross(_root: Node3D, _far: bool, _sc: float) -> void:
	pass

## Undock, and the two locking together again.
func _part(_root: Node3D, _sc: float) -> void:
	pass

func _join(_root: Node3D, _sc: float) -> void:
	pass

## What ties them together while they are apart: a StrandFx.Cord or null.
func _tie(_u, _half, _secs: float) -> Variant:
	return null

## Co-Pilot: Far leans out and fires to `to`, or Near dives through (`at` faces
## the way he comes, at the target's feet).
func _aside(_root: Node3D, _way: Vector3, _to: Vector3, _sc: float) -> void:
	pass

func _dive(_at: Node3D, _sc: float) -> void:
	pass

## A blow landing on a chest: +Z is the way it came.
func _lands(_at: Node3D, _far: bool, _sc: float) -> void:
	pass

## The attack after Crossover, at the target's feet. Near's cleaves `reach` m.
func _follow(_root: Node3D, _far: bool, _reach: float, _sc: float) -> void:
	pass

## Near's healing from it.
func _heals(_root: Node3D, _sc: float) -> void:
	pass


# ------------------------------------------------------ when and where

func own(ev: Dictionary, u, rec: Dictionary) -> bool:
	_begin(rec)
	var t = ev.get("tgt")
	match str(ev.get("st", "")):
		"gemini:E":
			var on: Node3D = AbilityFx.attach_root(u, 1.2) if AbilityFx._ok(u) else null
			if on != null:
				_cross(on, int(ev.get("n", 1)) == 1, AbilityFx._scale(u))
			return true
		"gemini:R":
			var root: Node3D = AbilityFx.spawn_root(u.global_position, 1.5) if AbilityFx._ok(u) else null
			if root != null:
				_part(root, AbilityFx._scale(u))
				_floor(root, "gemini:R", u, float(ev.get("ar", 5.0)), Color(_light(true)[1]), "dock", 0.9, 0.55)
			return true
	match str(ev.get("pe", "")):
		"copilot":
			_copilot(u, t, int(ev.get("n", 0)) == 1)
		"handoff":
			_handoff(u, t, int(ev.get("n", 0)) == 1)
		"undock":
			if AbilityFx._ok(u) and AbilityFx._ok(t):
				GeminiFx._let_go(u)
				var line = _tie(u, t, float(ev.get("dur", GeminiFx.UNDOCK_SECS)))
				if line != null:
					GeminiFx._tethers[u.get_instance_id()] = line
		"rejoin":
			_rejoin(ev, u)
		"twin_shot":
			_twin(ev, u, t)
		_:
			return false
	return true


## The ground mark that shows how far something reaches.
func _floor(root: Node3D, key: String, u, reach: float, col: Color, pattern: String, secs: float, strong: float) -> void:
	if reach <= 0.0:
		return
	var deck := AbilityFx.ground_decal(root, Vector3.ZERO, FxCatalog.recipe(key, "", u), reach, col, pattern)
	deck.set_shader_parameter("spin", 0.0)
	deck.set_shader_parameter("intensity", strong)
	deck.set_shader_parameter("edge_width", 0.024)
	root.create_tween().tween_method(func(v: float) -> void: deck.set_shader_parameter("fade", v), 0.8, 0.0, secs).set_ease(Tween.EASE_IN)


func _copilot(u, t, far: bool) -> void:
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(t) or t == u:
		return
	var way := GeminiFx._way(u, t)
	var sc := AbilityFx._scale(t)
	if far:
		var root := AbilityFx.spawn_root(t.global_position, 0.9)
		if root != null:
			_dive(PilotFx.aimed(root, way), sc)
		return
	if not AbilityFx.viewer_sees(u):
		return
	var chest: Vector3 = t.global_position + Vector3(0, sc, 0)
	var from := AbilityFx.spawn_root(u.global_position, 0.9)
	if from != null:
		_aside(from, way, chest - from.global_position, AbilityFx._scale(u))
	var on := AbilityFx.spawn_root(chest, 0.9)
	if on != null:
		_lands(PilotFx.aimed(on, way), true, sc * 0.85)


func _handoff(u, t, far: bool) -> void:
	if not AbilityFx.viewer_sees(t):
		return
	var reach := 2.0
	if AbilityFx._ok(u):
		reach = AbilityFx._ability_radius(u, "E", reach)
		if not far:
			var on := AbilityFx.attach_root(u, 1.0)
			if on != null:
				_heals(on, AbilityFx._scale(u))
	var root := AbilityFx.spawn_root(t.global_position, 1.0)
	if root != null:
		_follow(root, far, reach, AbilityFx._scale(t))
		if not far:
			_floor(root, "gemini:E", u, reach, Color(_light(false)[1]), "cross", 0.45, 0.6)


func _rejoin(ev: Dictionary, u) -> void:
	var at := Vector3.ZERO
	if ev.has("px"):
		at = Vector3(float(ev.px), 0.0, float(ev.pz))
	elif AbilityFx._ok(u):
		at = u.global_position
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.3)
	if AbilityFx._ok(u):
		var line = GeminiFx._tethers.get(u.get_instance_id())
		if root != null and is_instance_valid(line) and line.visible:
			var from: Vector3 = line.global_position - root.global_position
			var way := Vector3(0, 0.85, 0) - from
			if way.length() > 1.0:
				for far in [false, true]:
					RayFx.light(root, _light(far), [[from + Vector3(0, 0.25 if far else 0.0, 0), way, 0.3 if far else 0.45, 0.0]], 0.24, {"flow": -20.0, "foot": 0.6, "tip": 0.05})
		GeminiFx._let_go(u)
	if root != null:
		_join(root, AbilityFx._scale(u) if AbilityFx._ok(u) else 1.0)


func _twin(ev: Dictionary, u, t) -> void:
	if not AbilityFx._ok(t):
		return
	var half = u.gemini.half if AbilityFx._ok(u) and u.get("gemini") != null else null
	if AbilityFx._ok(half):
		if not AbilityFx.viewer_sees(half):
			return
		var root := AbilityFx.spawn_root(half.global_position, 0.8)
		if root != null:
			GunShots.at_muzzle(half, root, GeminiFx._way(half, t), Vector3(0.2, 0.95, 0.75), 0.0, func(f: Node3D) -> void: _shot(f, 0.8))
		if half.get("model") != null and is_instance_valid(half.model):
			half.model.on_attack()
	elif ev.has("x") and ev.has("z"):
		var from := AbilityFx.spawn_root(Vector3(float(ev.x), 0.95, float(ev.z)), 0.8)
		if from != null:
			var way: Vector3 = t.global_position - from.global_position
			way.y = 0.0
			_shot(PilotFx.aimed(from, way), 0.8)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_begin(rec)
	match rec.key:
		"gemini:Q", "gemini:W":
			_start(root, sc)
		"gemini:E":
			_cross(root, true, sc)
		"gemini:R":
			_part(root, sc)
		"passive:gemini":
			_aside(root, Vector3(0, 0, 1), Vector3(0, 1.0, 3.0), sc)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_begin(rec)
	var way := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	match rec.key:
		"gemini:Q":
			if _is_far(u):
				GunShots.at_muzzle(u, root, way, Vector3(0, 1.1, 0.9) * sc, 0.05, func(f: Node3D) -> void: _shot(f, 1.15))
				return
			var ride := PilotFx.dash(u, sc)
			if ride != null:
				_spear(ride, sc)
				PilotFx.path(ride, 0.55, func(at: Node3D, _way: Vector3, n: int) -> void: _trail(at, n, sc), 0.9)
		"gemini:W":
			if _is_far(u):
				_leap(PilotFx.aimed(root, way), sc)
				return
			var secs := float(ev.get("dur", 2.5))
			var on := PilotFx.held(u, secs + 0.4)
			if on != null:
				var w := Watch.new()
				w.unit = u
				w.left = secs
				w.breaks = _ward_breaks.bind(sc)
				on.add_child(w)
				_ward(w, secs, sc)


## Holds what a skin's shield looks like until the shield itself is gone.
class Watch extends Node3D:
	var unit
	var left := 2.5
	var breaks := Callable()
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		# Online the shield itself can arrive a moment after the cast.
		var gone: bool = _t > 0.35 and (not AbilityFx._ok(unit) or float(unit.get("shield")) <= 0.0)
		if _t < left and not gone:
			return
		if gone and _t < left and AbilityFx._ok(unit):
			var bits := AbilityFx.attach_root(unit, 0.9)
			if bits != null:
				breaks.call(bits)
		queue_free()


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_begin(rec)
	if rec.key != "gemini:Q":
		return
	var way := Vector3(0, 0, 1)
	var far := false
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
		far = _is_far(src)
	_lands(PilotFx.aimed(root, way), far, sc)


func shot_landed(root: Node3D, rec: Dictionary, _u) -> bool:
	_begin(rec)
	_lands(root, true, 0.6)
	return true
