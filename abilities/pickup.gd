class_name Pickup
extends Node3D
## Something lying on the ground that a Voyager collects by walking over it.
## One shared system so any Voyager can drop things to pick up:
##   "crate_heal", "crate_shield", "crate_speed"  Capcom's supply crates: the
##        first allied Voyager to touch one gets a heal, a shield or a burst
##        of move speed (`amount`, worked out when it was dropped).
##   "debris"  Accretor's Accrete debris: only its `dropper` can collect it,
##        for a shield (see Champion.collect_debris).
## A pickup falls for `delay` seconds (it can't be taken until it lands),
## then lies there for `duration` seconds. Who gets what is decided by
## `apply`, a Callable(collector, pickup) the dropper sets, so a new Voyager
## can reuse this for its own pickups without touching this file.
##
## pull_to(): something drags the pickup across the ground to a unit at
## `speed` (Accretor's Gather). On the way it can hit every enemy it passes
## once (`pull_damage`, with `ability` for its crowd control), and it is
## collected when it arrives.
##
## Online: the server sends one "pick" effect when it is made (DedicatedServer
## ._collect_effects) and a "pickup" effect event when it is taken or pulled
## (act "take" / "pull", with its `pid`). Clients build a visual_only copy
## that never applies anything and is removed by those events (on_event).

const TICK := 0.1
## Debris and crates within this many meters of each other merge their looks
## a little apart so a pile still reads as several pieces.
const SPREAD := 0.45
const KINDS := ["crate_heal", "crate_shield", "crate_speed", "debris"]

## Every pickup in the world right now, server and client: _key() -> Pickup.
static var live := {}
static var _next_pid := 1

var kind := "debris"
var team := 0
## The champion that dropped it (the only one who can take it with only_owner).
var dropper = null
var ability: AbilityData = null
## Heal, shield or speed share for crates; shield for debris. `apply` reads it.
var amount := 0.0
## 2.0 for a doubled crate (Capcom's Resupply): bigger and brighter.
var power := 1.0
var delay := 0.0
var duration := 8.0
var pickup_radius := 1.0
var only_owner := false
## Callable(collector, pickup): what happens when it is taken (server only).
var apply: Callable = Callable()
var homing_target = null
var homing_tag: Construct
var homing_time := 0.0 # Remaining tag duration when a visual copy spawns.
var beacon_bonus := 0.0
var manifest_bonus := false
var aura_amounts := {}
var fx_style := ""
var visual_only := false
var pid := 0
var _time := 0.0
var _next_tick := 0.0
var _landed := false
var _taken := false
var _pull_to = null
var _pull_speed := 0.0
var pull_damage := 0.0
var _pull_hit := {}
var _root: Node3D
var _body: Node3D
var _halo: MeshInstance3D
var _col := Color.WHITE
var _accent := Color.WHITE


func _ready() -> void:
	if pid == 0:
		pid = _next_pid
		_next_pid += 1
	live[_key()] = self
	if fx_style == "" and dropper != null and is_instance_valid(dropper) and ability != null:
		fx_style = FxCatalog.key_for(dropper, ability)
	_build_visual()
	if delay <= 0.0:
		_land()


func _exit_tree() -> void:
	if live.get(_key()) == self:
		live.erase(_key())


## Where it sits in `live`: the server's pid, negated for an online client's
## visual copy (so a test running both in one process never mixes them).
func _key() -> int:
	return -pid if visual_only else pid


func _process(delta: float) -> void:
	_time += delta
	if not _landed and is_instance_valid(homing_target):
		var active := _time <= homing_time if visual_only else is_instance_valid(homing_tag) and not homing_tag.is_queued_for_deletion() and homing_tag.time_left() > 0.0
		if active and homing_target.alive:
			global_position = homing_target.global_position
		else:
			homing_target = null
	if not _landed and _time >= delay:
		_land()
		if _taken:
			return
	_animate(delta)
	if _pull_to != null:
		_tick_pull(delta)
		return
	if _landed and not visual_only:
		while _time >= _next_tick:
			_next_tick += TICK
			_tick()
			if _taken:
				return
	if _time >= delay + duration:
		queue_free()


## Seconds left for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, delay + duration - _time)


func is_landed() -> bool:
	return _landed


func _land() -> void:
	_landed = true
	if not manifest_bonus:
		LoreBondsA.crate_landed(self)
	if not visual_only and not aura_amounts.is_empty() and is_instance_valid(dropper):
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u.is_champion and u.team == team and Game.flat_dist(dropper.global_position, u.global_position) <= ability.aura_radius:
				for effect in aura_amounts:
					AbilityRunner.apply_crate_effect(dropper, u, effect, aura_amounts[effect], ability)
	if not visual_only and is_instance_valid(homing_target) and homing_target.alive:
		amount *= 1.0 + beacon_bonus
		take(homing_target)
	_next_tick = _time
	if _body != null:
		_body.position.y = 0.0
	if _halo != null:
		_halo.visible = true
	if AbilityFx.enabled() and kind.begins_with("crate"):
		var root := AbilityFx.spawn_root(global_position, 0.7)
		if root != null:
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), _col, 1.2 * power, 0.4)
			AbilityFx.flash(root, Vector3(0, 0.4, 0), _accent, 0.8, 0.25)


# ------------------------------------------------------------ logic

## Who can take it: allied Voyagers of `team` (or only the dropper).
func can_take(u) -> bool:
	if u == null or not is_instance_valid(u) or not u.alive or not u.is_champion or u.team != team:
		return false
	if only_owner and u != dropper:
		return false
	return u.targetable or u == dropper


func _tick() -> void:
	for u in Game.units:
		if not can_take(u):
			continue
		if Game.flat_dist(u.global_position, global_position) <= pickup_radius + u.radius:
			take(u)
			return


## `u` collects it: `apply` runs, everyone sees it go, it is gone.
func take(u) -> void:
	if _taken or visual_only:
		return
	_taken = true
	if apply.is_valid():
		apply.call(u, self)
	Game.emit_fx("pickup", u, global_position, {"pid": pid, "act": "take", "pk": kind, "fx_key": fx_style})
	queue_free()


## Drags it toward `u` at `speed`. On the way it hits each enemy it passes
## for `damage` (with `ability`'s crowd control), then `u` collects it if it
## can (or it just disappears).
func pull_to(u, speed: float, damage := 0.0, a: AbilityData = null) -> void:
	if _taken or u == null or not is_instance_valid(u):
		return
	_pull_to = u
	_pull_speed = maxf(speed, 4.0)
	pull_damage = damage
	if a != null:
		ability = a
	_landed = true
	if _body != null:
		_body.position.y = 0.0
	if not visual_only:
		Game.emit_fx("pickup", u, global_position, {"pid": pid, "act": "pull", "pk": kind, "fx_key": fx_style, "spd": _pull_speed})


func _tick_pull(delta: float) -> void:
	if _pull_to == null or not is_instance_valid(_pull_to) or not _pull_to.alive:
		queue_free()
		return
	var to := Vector3(_pull_to.global_position.x - global_position.x, 0.0, _pull_to.global_position.z - global_position.z)
	var step := _pull_speed * delta
	if not visual_only and kind == "debris" and ability != null and ability.display_name == "Gather":
		LoreBondsB.scrap_crossing(self, _pull_to, global_position, global_position + to.limit_length(step))
	if to.length() <= step + 0.3:
		global_position = Vector3(_pull_to.global_position.x, 0.0, _pull_to.global_position.z)
		if visual_only:
			queue_free()
		elif can_take(_pull_to):
			take(_pull_to)
		else:
			queue_free()
		return
	global_position += to.normalized() * step
	if visual_only or pull_damage <= 0.0 or dropper == null or not is_instance_valid(dropper):
		return
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable or _pull_hit.has(e):
			continue
		if Game.flat_dist(e.global_position, global_position) <= 0.6 + e.radius:
			_pull_hit[e] = true
			AbilityRunner.hit(dropper, e, pull_damage, ability)


## Pickups of `kinds` within `r` of `p` that `u` could take (or that belong
## to `u` with only_owner), nearest first. Server side.
static func near(p: Vector3, r: float, kinds: Array = [], u = null) -> Array:
	var out := []
	for id in live:
		var k: Pickup = live[id]
		if not is_instance_valid(k) or k.visual_only or k._taken or k.is_queued_for_deletion() or k._pull_to != null:
			continue
		if not kinds.is_empty() and not k.kind in kinds:
			continue
		if u != null and k.dropper != u and not (k.team == u.team and not k.only_owner):
			continue
		if Game.flat_dist(k.global_position, p) <= r:
			out.append(k)
	out.sort_custom(func(a, b): return Game.flat_dist(a.global_position, p) < Game.flat_dist(b.global_position, p))
	return out


## Every live pickup of `dropper_u` (server side).
static func owned_by(dropper_u, kinds: Array = []) -> Array:
	var out := []
	for id in live:
		var k: Pickup = live[id]
		if is_instance_valid(k) and not k.visual_only and not k._taken and k.dropper == dropper_u \
				and (kinds.is_empty() or k.kind in kinds) and not k.is_queued_for_deletion():
			out.append(k)
	return out


## Online client: a "pickup" effect event from the server. "take" removes the
## visual copy with `pid`; "pull" sends it sliding toward the unit. Offline the
## real pickup handles itself, so this only draws the pop.
static func on_event(ev: Dictionary) -> void:
	var k = live.get(-int(ev.get("pid", 0)))
	var act: String = ev.get("act", "")
	var u = ev.get("unit")
	if k != null and is_instance_valid(k) and k.visual_only:
		if act == "take":
			k.queue_free()
		elif act == "pull" and u != null and is_instance_valid(u):
			k.pull_to(u, float(ev.get("spd", 14.0)))
	if act == "take" and AbilityFx.enabled():
		var rec := FxCatalog.recipe(str(ev.get("st", "")))
		var pos := Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0)))
		var root := AbilityFx.spawn_root(pos, 0.8)
		if root != null:
			var col: Color = Pickup.kind_color(str(ev.get("pk", "")), rec.color)
			AbilityFx.flash(root, Vector3(0, 0.5, 0), col, 0.9, 0.3)
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), col, 0.9, 0.35, 0.08)
			if u != null and is_instance_valid(u):
				AbilityFx.beam(pos + Vector3(0, 0.4, 0), u.global_position + Vector3(0, 1.0, 0), col, 0.25, 0.06)


## The color a crate of `k` glows (green heal, blue shield, gold speed);
## debris keeps `fallback`, its Voyager's own color.
static func kind_color(k: String, fallback: Color) -> Color:
	match k:
		"crate_heal":
			return Color(0.45, 1.0, 0.55)
		"crate_shield":
			return Color(0.5, 0.8, 1.0)
		"crate_speed":
			return Color(1.0, 0.85, 0.35)
	return fallback


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "pickup")
	_col = Pickup.kind_color(kind, rec.color)
	_accent = rec.accent
	var tc := Game.team_color(team)
	_root = Node3D.new()
	add_child(_root)
	_body = Node3D.new()
	_root.add_child(_body)
	var sc := 1.0 + (power - 1.0) * 0.35
	if kind.begins_with("crate"):
		# A drop crate: dark hull box, glowing type-colored bands and a
		# symbol on top, falling in from above with a little chute.
		_box(Vector3(0.7, 0.55, 0.7) * sc, Vector3(0, 0.3 * sc, 0), DarkRelay.hull_mat(Color(0.18, 0.17, 0.14)), _body)
		_box(Vector3(0.74, 0.08, 0.74) * sc, Vector3(0, 0.12 * sc, 0), DarkRelay.glow_mat(_col, 2.2), _body)
		_box(Vector3(0.74, 0.08, 0.74) * sc, Vector3(0, 0.48 * sc, 0), DarkRelay.glow_mat(_col, 2.2), _body)
		_box(Vector3(0.72, 0.04, 0.72) * sc, Vector3(0, 0.6 * sc, 0), DarkRelay.glow_mat(tc, 1.6), _body)
		match kind:
			"crate_heal":
				_box(Vector3(0.36, 0.06, 0.1) * sc, Vector3(0, 0.66 * sc, 0), DarkRelay.glow_mat(_col, 3.0), _body)
				_box(Vector3(0.1, 0.06, 0.36) * sc, Vector3(0, 0.66 * sc, 0), DarkRelay.glow_mat(_col, 3.0), _body)
			"crate_shield":
				var hexm := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.2 * sc
				cm.bottom_radius = 0.2 * sc
				cm.height = 0.06
				cm.radial_segments = 6
				hexm.mesh = cm
				hexm.material_override = DarkRelay.glow_mat(_col, 3.0)
				hexm.position = Vector3(0, 0.66 * sc, 0)
				_body.add_child(hexm)
			_:
				var arrow := _box(Vector3(0.12, 0.06, 0.34) * sc, Vector3(0, 0.66 * sc, 0), DarkRelay.glow_mat(_col, 3.0), _body)
				arrow.rotation_degrees.y = 35.0
				var arrow2 := _box(Vector3(0.12, 0.06, 0.34) * sc, Vector3(0, 0.66 * sc, 0), DarkRelay.glow_mat(_col, 3.0), _body)
				arrow2.rotation_degrees.y = -35.0
		if delay > 0.0:
			_body.position.y = 9.0
	else:
		# Debris: a few jagged hull fragments in the dropper's color, slowly turning.
		for i in 3:
			var shard := _box(Vector3(0.28, 0.16, 0.2) * (1.0 - i * 0.18), Vector3(cos(i * 2.1) * 0.16, 0.12 + i * 0.07, sin(i * 2.1) * 0.16),
				DarkRelay.hull_mat(_col.darkened(0.55)), _body)
			shard.rotation_degrees = Vector3(20 * i, 37 * i, 15)
		_box(Vector3(0.12, 0.12, 0.12), Vector3(0, 0.32, 0), DarkRelay.glow_mat(_col, 3.0), _body)
	_halo = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = pickup_radius * 0.75
	tm.outer_radius = pickup_radius * 0.75 + 0.07
	_halo.mesh = tm
	_halo.material_override = DarkRelay.glow_mat(_col, 1.4)
	_halo.position.y = 0.04
	_halo.visible = delay <= 0.0
	_root.add_child(_halo)


func _animate(delta: float) -> void:
	if _body == null:
		return
	if not _landed and delay > 0.0:
		var f := clampf(_time / delay, 0.0, 1.0)
		_body.position.y = 9.0 * (1.0 - f * f)
	elif kind == "debris":
		_body.rotation.y += delta * 1.5
		_body.position.y = 0.05 + sin(_time * 3.0 + float(pid)) * 0.05
	else:
		_body.position.y = sin(_time * 2.4) * 0.03
	if _halo != null and _landed:
		var left := delay + duration - _time
		# Blinks in its last two seconds so players know it is about to go.
		_halo.visible = left > 2.0 or fmod(_time, 0.3) < 0.18


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
