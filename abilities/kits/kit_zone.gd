class_name KitZone
extends Node3D
## Something a kit puts on the ground or hangs on a unit: a candle, a ring, a
## cube, a cloud. The kit extends this (or uses it as it is), adds it with
## place(), and it is sent to clients by itself: no lines in the netcode.
##
## Clients build it with the kit's make_zone(kind), then call sync() with each
## snapshot. `visual_only` is true there, so simulate() never runs.

## Every living zone on this machine.
static var active: Array[KitZone] = []
static var _serial := 0

## The Voyager id whose kit this is ("knell") and the zone's name ("candle").
var kit_id := ""
var kind := ""
var serial := 0
var caster = null
var team := 0
var radius := 1.0
## Seconds left, and how long it lives in all.
var left := 1.0
var total := 1.0
## Flat direction, for zones that have one.
var dir := Vector3.ZERO
## The unit it moves with, or null.
var host = null
## Small extra state for the picture (charges left, hits taken).
var info := {}
## Both teams see it wherever it is; else enemies need sight of its center.
var always_seen := false
var visual_only := false
## A cloud of its own (set_veil): how far those inside see.
var inner_sight := 0.0
## True for one that blocks walking for everyone with its walk_circles(), as a
## Blast Wall does. Set it in _init(), so clients' copies block too.
var solid := false
var _solid_row := []


## Puts the zone into the match. Set the fields first, with kit_id for a zone a
## guest kit may place (Wiretap playing a recorded ultimate).
func place(owner: Champion, at: Vector3, seconds: float) -> KitZone:
	caster = owner
	team = owner.team
	if kit_id == "":
		kit_id = owner.data.id()
	left = seconds
	total = seconds
	_serial += 1
	serial = _serial
	owner.get_parent().add_child(self)
	global_position = Vector3(at.x, 0.0, at.z)
	if solid:
		Game.invalidate_walk_obstacles()
	return self


## The rules it follows: its caster's own kit, or the guest that placed it.
func kit() -> VoyagerKit:
	return VoyagerKit.of(caster, kit_id)


## Makes the zone a cloud: Voyagers of every team in it can't be seen from
## outside, and those inside see `sight` meters (the kit caps their sight). Call
## it before the zone is added, on clients too (in _init).
func set_veil(sight: float) -> void:
	inner_sight = sight


func _enter_tree() -> void:
	active.append(self)
	if inner_sight > 0.0:
		VisionDome.veils.append(self)


func _exit_tree() -> void:
	active.erase(self)
	VisionDome.veils.erase(self)
	if solid and Game != null:
		Game.invalidate_walk_obstacles()


## True while the floor of this zone moves `_u` about by itself, so a client
## must not walk ahead of the server on it. Also asked on clients.
func unsteady(_u) -> bool:
	return false


static func shifts(u) -> bool:
	for z in active:
		if z.unsteady(u):
			return true
	return false


func _process(delta: float) -> void:
	if Game.paused:
		return
	if host != null:
		if is_instance_valid(host) and host.alive:
			global_position = Vector3(host.global_position.x, 0.0, host.global_position.z)
		elif not visual_only:
			finish()
			return
	left = maxf(0.0, left - delta)
	if not visual_only and not Game.game_over:
		simulate(delta)
		if left <= 0.0 and not is_queued_for_deletion():
			finish()
	if Game.presentation:
		present(delta)


## The zone's rules. Server and offline only.
func simulate(_delta: float) -> void:
	pass


## `who` cast `a` somewhere in the match. Server and offline only, and also
## while the zone's own Voyager is dead. Called before the cast is carried out.
func voyager_cast(_who: Champion, _a: AbilityData, _point: Vector3) -> void:
	pass


## Its picture, everywhere there is one.
func present(_delta: float) -> void:
	pass


## Ends it. Override to add a last effect, then call super.
func finish() -> void:
	queue_free()
	if solid:
		Game.invalidate_walk_obstacles()


## True when `t` stands in it.
func holds(t) -> bool:
	return Game.flat_dist(global_position, t.global_position) <= radius + t.radius


## solid: the circles (x, z, radius) that block walking. They may read only what
## describe() sends.
func walk_circles() -> PackedVector3Array:
	return PackedVector3Array()


static func solid_circles() -> PackedVector3Array:
	var out := PackedVector3Array()
	for z in active:
		if z.solid and not z.is_queued_for_deletion():
			out.append_array(z.walk_circles())
	return out


## What the interact key does here for `champ`, shown as a prompt ("Take the
## shaft"), or "" for nothing. It also runs on clients.
func use_text(_champ) -> String:
	return ""


## `champ` pressed the interact key while use_text() offered something.
func use(_champ) -> void:
	pass


## The pose it holds `_u`'s body in ("beam", "collapsed"), or "". Also asked on
## clients (see VoyagerKit.held_pose).
func pose_of(_u) -> String:
	return ""


## A bot near it decides. Return true when it used it or walks to it.
func bot(_ai) -> bool:
	return false


## The nearest zone that offers `champ` something, or null.
static func usable_by(champ) -> KitZone:
	var best: KitZone = null
	var best_d := INF
	for z in active:
		if z.is_queued_for_deletion() or z.use_text(champ) == "":
			continue
		var d := Game.flat_dist(z.global_position, champ.global_position)
		if d < best_d:
			best = z
			best_d = d
	return best


## The interact key, before anything else it does. True when a zone took it.
static func use_near(champ) -> bool:
	if active.is_empty() or not champ.can_start_interaction():
		return false
	var z := usable_by(champ)
	if z == null or z.visual_only:
		return false
	z.use(champ)
	return true


static func bots(ai) -> bool:
	for z in active.duplicate():
		if not z.visual_only and not z.is_queued_for_deletion() and z.bot(ai):
			return true
	return false


## True makes `by`'s basic attack on `target` miss, judged as it is fired.
## Say so with a moment() of your own.
func throws_off(_by, _target) -> bool:
	return false


static func attack_lost(by, target) -> bool:
	for z in active:
		if not z.visual_only and not z.is_queued_for_deletion() and z.throws_off(by, target):
			return true
	return false


## True stops an enemy's shot on its way from `from` to `to` this frame: a
## skillshot, or a basic attack in flight (`attack`), never a tower's bolt.
## `damage` is what it carries, before resists. On clients the zone is
## visual_only and only stops the picture of the shot, so change nothing there.
func stops_shot(_from: Vector3, _to: Vector3, _damage: float, _attack: bool) -> bool:
	return false


static func shot_stopped(shot_team: int, from: Vector3, to: Vector3, damage: float, visual: bool, attack := false) -> bool:
	for z in active.duplicate():
		if z.visual_only == visual and z.team != shot_team and not z.is_queued_for_deletion() and z.stops_shot(from, to, damage, attack):
			return true
	return false


## True keeps `u` where it is as an enemy is about to push or pull it ("push") or
## grab and carry it ("carry"). A client is never asked.
func guards(_u, _what: String) -> bool:
	return false


static func guarded(u, what: String) -> bool:
	for z in active.duplicate():
		if not z.visual_only and not z.is_queued_for_deletion() and z.guards(u, what):
			return true
	return false


## True ends enemy Voyager `who`'s dash at `from`, before this frame takes it to
## `to`. What it would have done on arrival is lost, as after a knock.
func stops_dash(_who, _from: Vector3, _to: Vector3) -> bool:
	return false


static func dash_stopped(who, from: Vector3, to: Vector3) -> bool:
	for z in active.duplicate():
		if not z.visual_only and z.team != who.team and not z.is_queued_for_deletion() and z.stops_dash(who, from, to):
			return true
	return false


## `u`, on any team, is about to be knocked out by `killer`. True keeps it alive
## at 1 health.
func saves(_u, _killer) -> bool:
	return false


static func saved(u, killer) -> bool:
	for z in active.duplicate():
		if not z.visual_only and not z.is_queued_for_deletion() and z.saves(u, killer):
			return true
	return false


## True when a hurt ally `u` standing in it does better to stay than to run.
## Bots ask before they retreat.
func shelters(_u) -> bool:
	return false


static func shelter_for(u) -> KitZone:
	for z in active:
		if not z.visual_only and z.team == u.team and not z.is_queued_for_deletion() and z.holds(u) and z.shelters(u):
			return z
	return null


func seen_by(viewer: int) -> bool:
	return viewer < 0 or viewer == team or always_seen or Game.vision == null or Game.vision.point_seen(viewer, Vector2(global_position.x, global_position.z), radius)


## For a zone worn by its host: never a way to see a hidden one.
func host_seen_by(viewer: int) -> bool:
	return viewer < 0 or viewer == team or (is_instance_valid(host) and Game.can_see(viewer, host))


func describe(viewer: int, id_of: Callable) -> Array:
	var on: bool = host != null and is_instance_valid(host) and (viewer < 0 or viewer == host.team or Game.can_see(viewer, host))
	return [kit_id, kind, id_of.call(caster) if is_instance_valid(caster) and (viewer < 0 or viewer == team or Game.can_see(viewer, caster)) else 0, team,
		snappedf(global_position.x, 0.01), snappedf(global_position.z, 0.01), snappedf(radius, 0.01),
		snappedf(left, 0.01), snappedf(total, 0.01), snappedf(dir.x, 0.001), snappedf(dir.z, 0.001),
		id_of.call(host) if on else 0, info_for(viewer)]


## `info` as `viewer` may know it. A copy: a delayed spectator gets the row later,
## and by then the zone has moved on.
func info_for(_viewer: int) -> Dictionary:
	return info.duplicate()


## The client's side of describe().
func sync(row: Array, unit_of: Callable) -> void:
	kit_id = row[0]
	kind = row[1]
	caster = unit_of.call(row[2])
	team = row[3]
	host = unit_of.call(row[11])
	if host == null:
		global_position = Vector3(row[4], 0.0, row[5])
	radius = row[6]
	left = row[7]
	total = row[8]
	dir = Vector3(row[9], 0.0, row[10])
	info = row[12]
	if solid:
		var now := [row[4], row[5], row[9], row[10], info]
		if now != _solid_row:
			_solid_row = now
			Game.invalidate_walk_obstacles()


## Every zone team `viewer` may see, by serial.
static func rows(viewer: int, id_of: Callable) -> Dictionary:
	var out := {}
	for z in active:
		if not z.visual_only and not z.is_queued_for_deletion() and z.serial > 0 and z.seen_by(viewer):
			out[z.serial] = z.describe(viewer, id_of)
	return out


## Brings a client's zones in line with `rows`. New ones go under `parent`.
static func apply_rows(got: Dictionary, parent: Node, unit_of: Callable) -> void:
	var have := {}
	for z in active.duplicate():
		# One on its way out is gone already: jumping back in a replay needs a new one.
		if not z.visual_only or z.serial == 0 or z.is_queued_for_deletion():
			continue
		if got.has(z.serial):
			have[z.serial] = z
		else:
			z.finish()
	for id in got:
		var z: KitZone = have.get(id)
		if z == null:
			var s := VoyagerKit.script_of(got[id][0])
			z = s.call("make_zone", got[id][1]) if s != null else KitZone.new()
			z.visual_only = true
			z.serial = id
			z.kind = got[id][1]
			parent.add_child(z)
		z.sync(got[id], unit_of)
