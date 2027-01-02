class_name LoreBondsB
extends Node
## Kit interactions for Castellan, Kestrel, Ouros and Nivalis.
var syn: Synergies


func _ready() -> void:
	syn = get_parent()
	syn.rescue_ready.connect(_rescue)
	syn.crossfire.connect(_crossfire)
	syn.takedown.connect(_takedown)


static func bond(c, id: String) -> Dictionary:
	if not is_instance_valid(Game.synergies) or not is_instance_valid(c):
		return {}
	return Game.synergies.find_bond(c, id)


func _rescue(b: Dictionary, hurt, rescuer) -> void:
	var id: String = b.data.bond_id
	if id not in ["resupply_run", "hauled_out", "seal_the_seam", "found_her", "everyone_out"] or hurt != b.b:
		return
	if not syn.fire(b, rescuer, hurt):
		return
	var p: Dictionary = b.data.params
	if id == "found_her":
		var capacity: float = p.shard_shield + p.per_level * (rescuer.level - 1)
		hurt.set_meta("oort_shards", [capacity, capacity])
		return
	var name_: String = {"resupply_run": "Tow Cable", "hauled_out": "Tow Line", "seal_the_seam": "Seal Off", "everyone_out": "All Hands"}[id]
	var window := float(p.get("window_s", INF))
	if id != "hauled_out":
		syn.refresh_ability(rescuer, name_)
	syn.arm(rescuer, name_, id, window)
	syn.rescue_order(rescuer, hurt, name_, window, p.range_m if id == "everyone_out" else 0.0)


## Each shard absorbs its own capacity. Carry overflow into the second.
static func absorb_shards(u, dmg: float) -> float:
	if not u.has_meta("oort_shards") or dmg <= 0.0:
		return dmg
	var shards: Array = u.get_meta("oort_shards")
	while dmg > 0.0 and not shards.is_empty():
		var used := minf(shards[0], dmg)
		shards[0] -= used
		dmg -= used
		if shards[0] <= 0.0:
			shards.pop_front()
	if shards.is_empty():
		u.remove_meta("oort_shards")
	return dmg


func _crossfire(b, target) -> void:
	if b.data.bond_id == "same_shift" and syn.fire(b, b.a, b.b, target):
		var p: Dictionary = b.data.params
		target.set_meta("riveted_multiplier", 1.0 + p.damage_taken_pct / 100.0)
		syn.mark(target, "riveted", p.duration_s)


func _takedown(victim, killer, _helpers) -> void:
	if victim.has_meta("oort_shards"):
		victim.remove_meta("oort_shards")
	var finisher = victim.get("death_finisher")
	if is_instance_valid(finisher) and finisher != killer:
		return
	var b := bond(killer, "kill_count")
	if b.is_empty():
		return
	for c in [b.a, b.b]:
		if not syn.has_mark(victim, "kill_count:" + str(c.get_instance_id())):
			return
	if syn.fire(b, killer, b.b if b.a == killer else b.a, victim):
		syn.gold(killer, b.data.params.bonus_gold)
		for c in [b.a, b.b]:
			victim.get_meta("bond_marks").erase("kill_count:" + str(c.get_instance_id()))


static func allied_spell(c, target, a: AbilityData) -> float:
	var id := "resupply_run" if a.display_name == "Tow Cable" else "seal_the_seam"
	var b := bond(c, id)
	if b.is_empty() or b.b != target or not Game.synergies.consume_armed(c, a.display_name, id):
		return a.duration
	if id == "resupply_run":
		target.grant_shield(b.data.params.shield + b.data.params.shield_per_level * (c.level - 1), a.duration, c)
		return a.duration
	return a.duration + b.data.params.extra_duration_s


static func tow_friend(shot, start: Vector3, end: Vector3) -> bool:
	var b := bond(shot.caster, "hauled_out")
	if b.is_empty() or not b.b.alive or AbilityRunner._seg_dist(start, end, b.b.global_position) > b.b.radius + shot.width * 0.5:
		return false
	if not Game.synergies.consume_armed(shot.caster, "Tow Line", "hauled_out"):
		return false
	var friend = b.b
	friend.knock_to(shot.caster.global_position, shot.ability.speed, 1.0, false)
	friend.grant_shield(b.data.params.shield + b.data.params.shield_per_level * (shot.caster.level - 1), b.data.params.window_s, shot.caster)
	return true


static func setup_target(c, target, id: String) -> void:
	var b := bond(c, id)
	if b.is_empty() or not target.alive or target.in_stasis() or target.cc_immune_time > 0.0:
		return
	var follower = b.b if c == b.a else b.a
	if not Game.synergies.fire(b, c, follower, target):
		return
	Game.synergies.mark(target, id + ":" + str(follower.get_instance_id()), b.data.params.window_s)
	Game.synergies.arm(follower, "Breaching Charge" if id == "crack_and_go" else "Heave", id, b.data.params.window_s)
	if id == "crack_and_go":
		Game.synergies.refresh_ability(follower, "Breaching Charge")


static func hit_bonus(c, target, a: AbilityData, base: float) -> float:
	var charge := a.display_name == "Breaching Charge"
	var id := "crack_and_go" if charge else "hook_and_haul"
	var b := bond(c, id)
	if b.is_empty() or not Game.synergies.has_mark(target, id + ":" + str(c.get_instance_id())) or not Game.synergies.consume_armed(c, a.display_name, id):
		return base
	if charge:
		target.apply_stun(a.stun_duration + b.data.params.extra_stun_s)
		return base
	var dir: Vector3 = c.global_position.direction_to(target.global_position)
	if dir.is_zero_approx():
		dir = Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
	target.knock_to(target.global_position + dir * float(b.data.params.extra_carry_m), a.speed)
	return base * (1.0 + b.data.params.bonus_damage_pct / 100.0)


static func zone_at(owner, kind: String, pos: Vector3):
	if not is_instance_valid(Game.world):
		return null
	for zone in Game.world.get_children():
		if not (zone is FieldEffect or zone is AreaEffect) or zone.caster != owner or zone.ability == null or zone.visual_only or zone.is_queued_for_deletion():
			continue
		if zone is AreaEffect and zone._fired:
			continue
		if zone is FieldEffect and zone._time < zone.ability.delay:
			continue
		if zone.ability.display_name == kind and Game.flat_dist(zone.global_position, pos) <= zone.ability.radius:
			return zone
	return null


static func anchor_drop(c, pos: Vector3, a: AbilityData) -> AbilityData:
	var b := bond(c, "still_point")
	if b.is_empty() or zone_at(b.a, "Lock Point", pos) == null or not Game.synergies.fire(b, c, b.a):
		return a
	var copy: AbilityData = a.duplicate()
	copy.stun_duration += b.data.params.extra_stun_s
	return copy


static func attract(c, pulled: Array) -> void:
	var b := bond(c, "scholar_and_core")
	if b.is_empty() or c != b.a:
		return
	var inside := pulled.filter(func(target): return zone_at(b.b, "Grav Well", target._knock_target) != null)
	if inside.is_empty() or not Game.synergies.fire(b, c, b.b, inside[0]):
		return
	for target in inside:
		target.apply_root(b.data.params.root_s)


static func collapse_destination(c):
	var b := bond(c, "immovable")
	if b.is_empty() or not b.b.alive or Game.flat_dist(c.global_position, b.b.global_position) > b.data.params.range_m:
		return null
	if Game.synergies.fire(b, c, b.b):
		b.b.apply_damage_cut(-b.data.params.damage_taken_pct / 100.0, b.data.params.duration_s)
	return b.b


static func scrap_crossing(piece, c, start: Vector3, end: Vector3) -> void:
	if piece.has_meta("debris_rights"):
		return
	var b := bond(c, "debris_rights")
	if b.is_empty():
		return
	for z in Game.world.get_children():
		if z is FieldEffect and not z.visual_only and z.caster == b.b and z.ability != null and z.ability.display_name == "Scrap Field" and z._time >= z.ability.delay and AbilityRunner._seg_dist(start, end, z.global_position) <= z.ability.radius:
			piece.set_meta("debris_rights", true)
			if Game.synergies.fire(b, c, b.b):
				c.add_shield(b.data.params.shield_per_piece, z.ability.duration, b.b)
				b.b.mana = minf(b.b.max_mana, b.b.mana + b.data.params.mana_refund_per_piece)
			return


static func beam_heal(c, target, amount: float) -> void:
	var b := bond(c, "feeding_ground")
	if b.is_empty() or b.a.roche_tether != target or not Game.synergies.has_mark(target, "feeding_ground:" + str(b.a.get_instance_id())):
		return
	if Game.synergies.fire(b, c, b.a, target):
		c.heal(amount * b.data.params.heal_pct_of_damage / 100.0, c)


static func long_burn(c, a: AbilityData) -> AbilityData:
	var b := bond(c, "apprentices_tail")
	if b.is_empty() or b.a.belt == null or b.a.belt.current_host() != c or not Game.synergies.fire(b, c, b.a):
		return a
	var copy: AbilityData = a.duplicate()
	copy.trail_duration *= 1.0 + b.data.params.long_burn_duration_pct / 100.0
	return copy


static func storm_crossing(storm) -> void:
	var b := bond(storm.caster, "through_the_storm")
	if b.is_empty():
		return
	var comet = b.b
	var inside: bool = comet.alive and Game.flat_dist(storm.global_position, comet.global_position) <= storm.radius
	if inside and not storm.get_meta("comet_inside", false) and Game.synergies.fire(b, comet, storm.caster):
		comet.apply_haste(b.data.params.move_speed_pct / 100.0, 0.0, b.data.params.duration_s)
	storm.set_meta("comet_inside", inside)


static func dock_repair(ring, delta: float) -> void:
	var b := bond(ring.caster, "yard_and_builder")
	if b.is_empty():
		return
	for turret in TrussBuild.of(b.b, "turret"):
		if turret.alive and Game.flat_dist(ring.global_position, turret.global_position) <= ring.radius:
			turret.set_meta("dock_ring_at", Game.match_time)
			_yard_tick(b, turret, ring.get_instance_id(), ring.caster, delta)


## Yard and Builder without the ultimate: when Drydock comes within
## yard_range_m of Truss's turrets (bond off cooldown), each turret in range
## gets burst_s of the same repair; the Dry Dock ring still covers its own.
func _process(delta: float) -> void:
	for b in syn.bonds:
		if b.data.bond_id != "yard_and_builder" or not is_instance_valid(b.a) or not is_instance_valid(b.b):
			continue
		var p: Dictionary = b.data.params
		var near := []
		for turret in TrussBuild.of(b.b, "turret"):
			if not turret.alive:
				continue
			if b.a.alive and Game.flat_dist(b.a.global_position, turret.global_position) <= float(p.get("yard_range_m", 0.0)) + turret.radius:
				near.append(turret)
		if not near.is_empty() and Game.synergies.fire(b, b.a, b.b, near[0]):
			for turret in near:
				turret.set_meta("yard_until", Game.match_time + float(p.get("burst_s", 0.0)))
		for turret in TrussBuild.of(b.b, "turret"):
			# A Dry Dock ring is repairing it (it ticks on its own clock).
			if float(turret.get_meta("dock_ring_at", -1.0)) >= Game.match_time - 0.1:
				continue
			if turret.alive and Game.match_time < float(turret.get_meta("yard_until", -1.0)):
				_repair(b, turret, delta)


static func _repair(b: Dictionary, turret, delta: float) -> void:
	turret.hp = minf(turret.max_hp, turret.hp + turret.max_hp * b.data.params.repair_pct_max_health_per_s / 100.0 * delta)
	turret.apply_damage_cut(-b.data.params.damage_taken_pct / 100.0, delta + 0.1)


## One frame of Dry Dock repair and protection for `turret`; the bond fires
## the first frame a given ring (by `source_id`) covers it.
static func _yard_tick(b: Dictionary, turret, source_id: int, drydock, delta: float) -> void:
	turret.hp = minf(turret.max_hp, turret.hp + turret.max_hp * b.data.params.repair_pct_max_health_per_s / 100.0 * delta)
	if not turret.has_meta("dock_ring") or turret.get_meta("dock_ring") != source_id:
		Game.synergies.fire(b, drydock, b.b, turret)
		turret.set_meta("dock_ring", source_id)
	turret.apply_damage_cut(-b.data.params.damage_taken_pct / 100.0, delta + 0.1)
