class_name AirlockKit
extends Node3D
## Authoritative Outer Doors share one boundary calculation. Replicas only draw.
static var doors: Array[AirlockKit] = []
static var effect_origin = null
var caster: Champion
var victim: Unit
var ability: AbilityData
var left := 0.0
var visual_only := false
var lost_primary := false
var countdown: Label3D
var serial := 0

static func belongs(u) -> bool:
	return is_instance_valid(u) and u is Champion and u.data != null and u.data.passive != null and u.data.passive.effect == "cut_off"

static func cut_off(c, t) -> bool:
	if not belongs(c) or not is_instance_valid(t) or not t.alive or not t.is_champion or t.team == c.team:
		return false
	if float(t.airlock_marks.get(c.get_instance_id(), 0.0)) > Game.match_time:
		return true
	for u in Game.units:
		if is_instance_valid(u) and u != t and u.is_champion and u.alive and u.team == t.team and Game.flat_dist(u.global_position, t.global_position) <= c.data.passive.radius:
			return false
	return true

static func damage_mult(c, t) -> float:
	var mult := 1.0
	var hit = Unit.pending_source
	var forced: bool = hit is AbilityData and hit.get_meta("cold_open_target", 0) == t.get_instance_id()
	if forced or cut_off(c, t):
		mult += c.data.passive.amount
	for door in doors:
		if door.active() and door.caster == c and door.victim == t and door.inside(t.global_position):
			return mult * (1.0 + door.ability.airlock_door_bonus)
	return mult

func active() -> bool:
	return not visual_only and not is_queued_for_deletion() and left > 0.0 and is_instance_valid(caster) and caster.alive

func inside(p: Vector3) -> bool:
	return Game.flat_dist(global_position, p) < ability.radius

static func separated(a: Vector3, b: Vector3) -> bool:
	for door in doors:
		if door.active() and door.inside(a) != door.inside(b):
			return true
	return false

## A delayed zone resolves from its center even if its owner moved away.
static func at_origin(point: Vector3, effect: Callable) -> void:
	var previous = effect_origin
	effect_origin = point
	effect.call()
	effect_origin = previous

static func blocked(src, target) -> bool:
	if doors.is_empty() or not is_instance_valid(target):
		return false
	if effect_origin is Vector3:
		return separated(effect_origin, target.global_position)
	return is_instance_valid(src) and src is Node3D and separated(src.global_position, target.global_position)

## First intersection along a horizontal segment, including outside-to-outside
## travel through the circle. Step back toward the starting side at contact.
static func clip(a: Vector3, b: Vector3) -> Vector3:
	if doors.is_empty():
		return b
	var dir := Vector2(b.x - a.x, b.z - a.z)
	var length := dir.length()
	if length < 0.00001:
		return b
	dir /= length
	var closest := INF
	for door in doors:
		if not door.active():
			continue
		var rel := Vector2(a.x - door.global_position.x, a.z - door.global_position.z)
		var along := rel.dot(dir)
		var disc: float = along * along - rel.length_squared() + door.ability.radius * door.ability.radius
		if disc <= 0.0:
			continue
		var t := -along + sqrt(disc) if door.inside(a) else -along - sqrt(disc)
		if t >= -0.00001 and t <= length:
			closest = minf(closest, t)
	return b if closest == INF else a.lerp(b, maxf(0.0, closest - 0.015) / length)

static func pick(c, point: Vector3, reach: float):
	var best = null
	var dist := INF
	for t in Game.enemies_of(c.team):
		if not t.is_champion or not t.alive or not t.targetable or t.in_stasis() or not Game.can_see(c.team, t):
			continue
		if Game.flat_dist(c.global_position, t.global_position) > reach or blocked(c, t):
			continue
		var gap := Game.flat_dist(point, t.global_position)
		if gap < dist:
			best = t
			dist = gap
	return best

static func cast(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	if a.kind == "pressure_cut":
		for t in Game.enemies_of(c.team):
			if not t.alive or not t.targetable or blocked(c, t):
				continue
			var delta: Vector3 = t.global_position - c.global_position
			delta.y = 0.0
			var along := delta.dot(dir)
			if along < 0.0 or along > a.cast_range or (delta - dir * along).length() > a.width * 0.5 + t.radius:
				continue
			var hit: AbilityData = a
			var bonus := LoreBondsV.pressure_cut_bonus(c, t)
			if bonus > 0.0:
				hit = a.duplicate()
				hit.set_meta("cold_open_target", t.get_instance_id())
			elif a.airlock_slow_all <= 0 and not cut_off(c, t):
				hit = a.duplicate()
				hit.slow_pct = 0.0
			AbilityRunner.hit(c, t, AbilityRunner.scaled_damage(c, a) * (1.0 + bonus), hit)
		return
	var t = pick(c, point, a.cast_range)
	if t == null:
		return
	var at: Vector3 = t.global_position
	if a.kind == "vent_drag":
		var forward := AbilityRunner.cast_direction(c, at)
		AbilityRunner.hit(c, t, AbilityRunner.scaled_damage(c, a), a)
		c.start_dash(at + forward * a.dash_distance, a.speed)
		if t.alive:
			t.knock_to(at + forward * a.pull_distance, a.speed)
		Game.emit_fx("passive", c, at, {"effect": "vent_drag", "target": t})
		return
	var zone := AirlockKit.new()
	zone.caster = c
	zone.victim = t
	zone.ability = a
	if a.kind == "outer_door":
		AbilityRunner.hit(c, t, AbilityRunner.scaled_damage(c, a), a)
		var mid: Vector3 = (at + c.global_position) * 0.5
		zone.position = c.global_position if Game.flat_dist(at, mid) > 3.5 else mid
		zone.left = a.duration
		zone.serial = zone.get_instance_id()
		Game.world.add_child(zone)
		Game.emit_fx("passive", c, zone.position, {"effect":"door_close", "px":zone.position.x, "pz":zone.position.z, "r":a.radius, "dur":zone.left})
	else:
		zone.position = at
		zone.left = a.delay
		Game.world.add_child(zone)

func _ready() -> void:
	if ability.kind != "outer_door":
		return
	doors.append(self)
	if AbilityFx.enabled():
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = ability.radius - 0.06
		mesh.outer_radius = ability.radius + 0.06
		ring.mesh = mesh
		ring.position.y = 0.06
		ring.material_override = DarkRelay.glow_mat(Color("#bfe9ff"), 1.4)
		add_child(ring)
		countdown = Label3D.new()
		countdown.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		countdown.position.y = 2.8
		add_child(countdown)
		countdown.text = str(ceili(left))

func _exit_tree() -> void:
	doors.erase(self)

func _process(delta: float) -> void:
	left -= delta
	if ability.kind == "overpressure":
		if not lost_primary and is_instance_valid(victim) and victim.alive and victim.targetable and not victim.in_stasis():
			global_position = victim.global_position
		else:
			lost_primary = true
		if left <= 0.0:
			vent()
			queue_free()
		return
	if countdown != null:
		countdown.text = str(maxi(0, ceili(left)))
	if left <= 0.0 or (not visual_only and not active()):
		if not visual_only and is_instance_valid(caster):
			Game.emit_fx("passive", caster, global_position, {"effect":"door_open", "px":global_position.x, "pz":global_position.z})
		queue_free()

func vent() -> void:
	if not is_instance_valid(caster):
		return
	var primary = victim if not lost_primary and is_instance_valid(victim) and victim.alive and victim.targetable and not victim.in_stasis() else null
	if primary != null and not separated(global_position, primary.global_position):
		primary.airlock_marks[caster.get_instance_id()] = Game.match_time + ability.duration
	Game.emit_fx("passive", caster, global_position, {"effect":"vent_blast", "target":primary})
	var old_origin = effect_origin
	effect_origin = global_position
	for u in Game.enemies_of(caster.team):
		if u == primary or (is_instance_valid(victim) and u == victim) or not u.alive or not u.targetable or blocked(caster, u):
			continue
		if Game.flat_dist(global_position, u.global_position) > ability.radius:
			continue
		var forward: Vector3 = global_position.direction_to(u.global_position)
		if forward.is_zero_approx():
			forward = Vector3.RIGHT
		AbilityRunner.hit(caster, u, AbilityRunner.scaled_damage(caster, ability), ability)
		if u.alive:
			u.knock_to(u.global_position + forward * ability.push_distance, maxf(ability.push_distance / ability.delay, 1.0))
	effect_origin = old_origin

static func marked_for(team: int, t) -> bool:
	if team < 0 or t.team == team or not t.alive or not Game.can_see(team, t):
		return false
	for c in Game.get_tree().get_nodes_in_group("airlock_voyagers"):
		if c.alive and c.team == team and Game.flat_dist(c.global_position, t.global_position) <= 12.0 and cut_off(c, t):
			return true
	return false

static func show_mark(t, on: bool) -> void:
	if not AbilityFx.enabled():
		return
	var ring = t.get_node_or_null("AirlockIsolation")
	if ring == null:
		if not on:
			return
		ring = MeshInstance3D.new()
		ring.name = "AirlockIsolation"
		var mesh := TorusMesh.new()
		mesh.inner_radius = t.radius + 0.12
		mesh.outer_radius = t.radius + 0.2
		ring.mesh = mesh
		ring.material_override = DarkRelay.glow_mat(Color("#bfe9ff"), 1.2)
		ring.position.y = 0.06
		t.add_child(ring)
	ring.visible = on

func describe(owner_id: int) -> Dictionary:
	return {"k":"airlock_door", "id":serial, "src":owner_id, "x":global_position.x, "z":global_position.z, "r":ability.radius, "dur":left}

static func bot_cast(c, foe) -> bool:
	if not is_instance_valid(foe) or not foe.is_champion or not foe.alive:
		return false
	var dir := AbilityRunner.cast_direction(c, foe.global_position)
	var dist := Game.flat_dist(c.global_position, foe.global_position)
	var r: AbilityData = c.abilities.R
	var estimate: float = c.attack_damage * c.attack_speed * 4.0
	for k in ["Q", "E", "R"]:
		if c.can_cast(k):
			estimate += AbilityRunner.scaled_damage(c, c.abilities[k])
	if dist <= r.cast_range and c.hp > c.max_hp * 0.5 and foe.hp <= c.damage_after_resist(estimate, foe) and c.cast("R", foe.global_position):
		return true
	var w: AbilityData = c.abilities.W
	if c.can_cast("W"):
		# Split a grouped carry off first; failing that, the enemy it is fighting.
		var targets: Array = Game.visible_enemies_of(c.team).filter(func(u): return u.is_champion and u.data.champion_class in ["Marksman", "Mage"])
		targets.append(foe)
		for t in targets:
			if Game.flat_dist(c.global_position, t.global_position) > w.cast_range:
				continue
			var allies := 0
			for u in Game.units:
				if is_instance_valid(u) and u != t and u.team == t.team and u.is_champion and u.alive and Game.flat_dist(t.global_position, u.global_position) <= w.radius:
					allies += 1
			if (allies in [1, 2] or (t == foe and allies > 0)) and c.cast("W", t.global_position):
				return true
	var q: AbilityData = c.abilities.Q
	for t in Game.visible_enemies_of(c.team):
		if not cut_off(c, t):
			continue
		var gap := Game.flat_dist(c.global_position, t.global_position)
		var e: AbilityData = c.abilities.E
		if gap <= e.cast_range and c.can_cast("E"):
			var forward := AbilityRunner.cast_direction(c, t.global_position)
			for u in Game.units:
				if is_instance_valid(u) and u.team == c.team and u != c and u.is_champion and u.alive and forward.dot(t.global_position.direction_to(u.global_position)) > 0.0:
					return c.cast("E", t.global_position)
		if gap <= q.cast_range and c.cast("Q", t.global_position):
			return true
	return dist <= q.cast_range and c.cast("Q", c.global_position + dir * dist)
