class_name LoreBondsA
extends Node
## Star Command, Scions of Time, Solar Tribe and Halcyon kit interactions.
## Runtime state belongs to the formed bond, not to a shared ability resource.

static func _bond(id: String, champ) -> Dictionary:
	if Game.synergies == null or not is_instance_valid(champ) or not champ is Champion or champ.puppet:
		return {}
	return Game.synergies.find_bond(champ, id)


static func _near(a, b, distance: float) -> bool:
	return is_instance_valid(a) and is_instance_valid(b) and a.alive and b.alive and Game.flat_dist(a.global_position, b.global_position) <= distance


static func _fire(b: Dictionary, actor, partner, target = null) -> bool:
	return Game.synergies.fire(b, actor, partner, target)


static func _inside_field(owner, champ, kind: String) -> bool:
	for field in champ.get_tree().get_nodes_in_group(&"lore_bond_fields"):
		if field.caster == owner and field.ability.kind == kind and not field.is_queued_for_deletion() \
				and field._time >= field.ability.delay and Game.flat_dist(field.global_position, champ.global_position) <= field.ability.radius:
			return true
	return false


static func field_ready(field) -> void:
	if not field.visual_only and field.ability != null and field.ability.key == "R" and field.ability.kind in ["field", "full_eclipse"]:
		field.add_to_group(&"lore_bond_fields")


static func landed(c, a: AbilityData) -> void:
	if a == null or a.key != "R":
		return
	if a.kind == "long_jump":
		var b := _bond("beacon_and_camp", c)
		if not b.is_empty() and b.a == c and _fire(b, c, b.b):
			b.beacon = c.global_position
			b.beacon_until = Game.match_time + b.data.params.beacon_time_s
	elif a.kind == "drop":
		var b := _bond("always_racing", c)
		if not b.is_empty() and b.b == c and _near(c, b.a, b.data.params.range_m) and _fire(b, c, b.a):
			Game.synergies.refresh_ability(b.a, "E")


static func _beacon(c) -> Dictionary:
	var b := _bond("beacon_and_camp", c)
	return b if not b.is_empty() and b.b == c and b.get("beacon_until", 0.0) > Game.match_time else {}


static func beacon_bounce(c, point: Vector3, a: AbilityData, preview := false):
	var b := _beacon(c)
	if b.is_empty():
		return null
	var reach: float = b.data.params.bounce_reach_to_beacon_m
	if Game.flat_dist(point, b.beacon) <= a.radius and Game.flat_dist(c.global_position, b.beacon) <= reach:
		if not preview:
			_fire(b, c, b.a)
		return b.beacon
	return null


static func crate_landed(crate) -> void:
	if crate.visual_only or crate.ability == null or crate.ability.key != "Q" or crate.ability.kind != "supply_drop":
		return
	var b := _bond("remote_drive", crate.dropper)
	if not b.is_empty() and b.a == crate.dropper and b.b.alive and Game.flat_dist(crate.global_position, b.b.global_position) <= crate.pickup_radius + b.b.radius and _fire(b, b.a, b.b):
		Game.synergies.arm(b.b, "Q", "remote_drive", b.data.params.window_s)


static func ram_distance(c, dist: float, a: AbilityData) -> float:
	var b := _bond("remote_drive", c)
	if b.is_empty() or c != b.b or not Game.synergies.consume_armed(c, "Q", "remote_drive"):
		return dist
	var reach: float = dist + b.data.params.extra_charge_m
	c.cc_immune_time = maxf(c.cc_immune_time, reach / a.speed)
	return reach


static func second_wind(c) -> void:
	var b := _bond("reined_in", c)
	if not b.is_empty() and c == b.b and _near(c, b.a, b.data.params.range_m) and _fire(b, b.a, c):
		Game.synergies.refresh_ability(b.a, "W")
		Game.synergies.arm(b.a, "W", "reined_in", b.data.params.window_s)
		Game.synergies.rescue_order(b.a, c, "Lifeline", b.data.params.window_s)


static func lifeline_pull(c, target, distance: float, gap: float) -> float:
	var b := _bond("reined_in", c)
	if b.is_empty() or c != b.a or target != b.b or not Game.synergies.consume_armed(c, "W", "reined_in"):
		return distance
	target.apply_haste(b.data.params.summit_move_speed_pct / 100.0, 0.0, b.data.params.window_s)
	return minf(distance + b.data.params.extra_pull_m, gap)


static func buff_target(c, target, a: AbilityData) -> void:
	if a.kind == "ally_shield" and a.key == "Q":
		var b := _bond("model_and_clock", c)
		if not b.is_empty() and b.a == c and b.b == target and _fire(b, c, target):
			Game.synergies.cut_cooldown(target, "E", b.data.params.cooldown_cut_s)
	elif a.kind == "haste" and a.key == "W":
		var b := _bond("marching_beat", c)
		if not b.is_empty() and b.a == c and b.b == target and _fire(b, c, target):
			Game.synergies.arm(target, "E", "marching_beat", b.data.params.window_s)


static func cast_ability(c, a: AbilityData, point: Vector3) -> AbilityData:
	if Game.synergies == null:
		return a
	if a.kind == "dome" and a.dome_hp > 0.0:
		var b := _beacon(c)
		var center: Vector3 = c.global_position.move_toward(point, a.cast_range) if a.cast_range > 0.0 else c.global_position
		if not b.is_empty() and Game.flat_dist(center, b.beacon) <= b.data.params.dome_near_beacon_m and _fire(b, c, b.a):
			var boosted: AbilityData = a.duplicate()
			boosted.dome_hp_mult *= 1.0 + b.data.params.dome_health_bonus_pct / 100.0
			return boosted
	elif a.display_name in ["Supernova", "Sunspot"]:
		var b := _bond("sun_and_eclipse", c)
		if not b.is_empty() and b.a == c and _inside_field(b.b, c, "full_eclipse") and _fire(b, c, b.b):
			var boosted: AbilityData = a.duplicate()
			boosted.radius *= 1.0 + b.data.params.size_bonus_pct / 100.0
			if a.kind == "field":
				boosted.duration += b.data.params.extra_duration_s
			else:
				boosted.stun_duration += b.data.params.extra_duration_s
			return boosted
	elif a.display_name in ["Core Meltdown", "Heat Shield"]:
		var b := _bond("forge_and_reactor", c)
		if not b.is_empty() and b.b == c and _inside_field(b.a, c, "field") and _fire(b, c, b.a):
			var boosted: AbilityData = a.duplicate()
			if a.key == "R":
				boosted.radius *= 1.0 + b.data.params.meltdown_size_pct / 100.0
			else:
				var mult: float = 1.0 + b.data.params.heat_shield_bonus_pct / 100.0
				boosted.damage *= mult
				boosted.ap_ratio *= mult
				boosted.ad_ratio *= mult
			return boosted
	elif a.display_name == "Stand Firm":
		var b := _bond("marching_beat", c)
		if not b.is_empty() and b.b == c and Game.synergies.consume_armed(c, "E", "marching_beat"):
			var boosted: AbilityData = a.duplicate()
			boosted.radius += b.data.params.extra_radius_m
			return boosted
	return a


func _ready() -> void:
	var owner_synergies = get_parent()
	owner_synergies.ability_cast.connect(_on_cast)
	owner_synergies.ability_hit.connect(_on_hit)
	owner_synergies.rescue_ready.connect(_rescue)
	owner_synergies.crossfire.connect(_crossfire)
	owner_synergies.takedown.connect(_takedown)


func _on_cast(c, a: AbilityData) -> void:
	if a == null or a.key != "R":
		return
	if a.kind == "midnight":
		var b := _bond("clock_and_calendar", c)
		if not b.is_empty() and b.a == c and _near(c, b.b, b.data.params.range_m) and _fire(b, c, b.b):
			Game.synergies.timed_stats(b.b, {"ability_haste": b.data.params.ability_haste}, b.data.params.duration_s)
	elif a.kind == "red_alert":
		var b := _bond("doors_shut", c)
		if not b.is_empty() and b.a == c and _near(c, b.b, b.data.params.range_m) and _fire(b, c, b.b):
			Game.synergies.refresh_ability(b.b, "Seal Off")
	elif a.kind == "replay":
		var b := _bond("broken_time", c)
		if not b.is_empty() and b.a == c and _near(c, b.b, b.data.params.range_m) and _fire(b, c, b.b):
			Game.synergies.refresh_ability(b.b, "Q")
			Game.synergies.refresh_ability(b.b, "W")


func _rescue(b: Dictionary, hurt, partner) -> void:
	if b.data.bond_id != "fetch" or hurt != b.a or not _fire(b, partner, hurt):
		return
	var p: Dictionary = b.data.params
	partner.apply_haste(p.companion_move_speed_pct / 100.0, 0.0, p.window_s)
	Game.synergies.arm(partner, "Winch Line", "fetch", p.window_s)
	Game.synergies.rescue_order(partner, hurt, "Winch Line", p.window_s)


func _on_hit(c, target, a: AbilityData) -> void:
	if a == null or not is_instance_valid(c) or not is_instance_valid(target) or target.team == c.team:
		return
	var b: Dictionary
	var follower
	var follow_ability: String
	if a.display_name in ["Safety Tether", "Momentum Shot"] and target.counts_as_voyager():
		b = _bond("trust_your_gut", c)
		if b.is_empty() or c != b.a:
			return
		follower = b.b
		follow_ability = "Comms Burst"
	elif a.display_name == "Provoke" and target.counts_as_voyager():
		b = _bond("stowed_in_the_hold", c)
		if b.is_empty() or c != b.a:
			return
		follower = b.b
		follow_ability = "Jump Ship"
	elif a.display_name == "Swing In":
		b = _bond("elders_favorite", c)
		if b.is_empty() or c != b.b:
			return
		follower = b.a
		follow_ability = "Plasma Bolt"
	else:
		return
	arm_followup(b, c, follower, target, follow_ability)


static func core_drill_stun(c, target) -> void:
	var b := _bond("deep_bore", c)
	if not b.is_empty() and c == b.a and target.counts_as_voyager() and target.alive and target.team != c.team:
		arm_followup(b, c, b.b, target, "Spanner Swing")


static func arm_followup(b: Dictionary, c, follower, target, follow_ability: String) -> void:
	if not _fire(b, c, follower, target):
		return
	var id: String = b.data.bond_id
	b.follow_target = weakref(target)
	Game.synergies.mark(target, id + ":" + str(follower.get_instance_id()), b.data.params.window_s)
	Game.synergies.arm(follower, follow_ability, id, b.data.params.window_s)


## Adjust only this victim's hit; a piercing shot can also strike unmarked units.
static func follow_hit(c, target, a: AbilityData) -> Dictionary:
	if a == null or not is_instance_valid(c):
		return {}
	var id: String
	match a.display_name:
		"Comms Burst": id = "trust_your_gut"
		"Plasma Bolt": id = "elders_favorite"
		"Spanner Swing": id = "deep_bore"
		"Jump Ship": id = "stowed_in_the_hold"
		"Balance Cut": id = "even_light"
		_: return {}
	var b := _bond(id, c)
	if b.is_empty():
		return {}
	if id == "even_light":
		if b.b == c and b.get("even_targets", {}).erase(target.get_instance_id()):
			Game.synergies.bonus_damage(target, c, b.data.params.bonus_true_damage + (c.level - 1) * b.data.params.per_level, Unit.DMG_TRUE)
		return {}
	if not b.has("follow_target") or b.follow_target.get_ref() != target:
		return {}
	if not Game.synergies.has_mark(target, id + ":" + str(c.get_instance_id())) or not Game.synergies.consume_armed(c, a.display_name, id):
		return {}
	b.erase("follow_target")
	return b.data.params


func _crossfire(b: Dictionary, target) -> void:
	if b.data.bond_id == "even_light" and _fire(b, b.a, b.b, target):
		if not b.has("even_targets"):
			b.even_targets = {}
		b.even_targets[target.get_instance_id()] = true


func _takedown(victim, killer, assisters: Array) -> void:
	if not is_instance_valid(victim) or not victim.counts_as_voyager():
		return
	for b in get_parent().bonds:
		if b.data.bond_id == "even_light":
			b.get("even_targets", {}).erase(victim.get_instance_id())
		elif b.data.bond_id == "matched_heat" and victim.team != b.a.team and _near(b.a, b.b, b.data.params.range_m):
			if killer != b.a and killer != b.b and not assisters.has(b.a) and not assisters.has(b.b):
				continue
			if _fire(b, b.a, b.b, victim):
				for c in [b.a, b.b]:
					c.apply_haste(b.data.params.move_speed_pct / 100.0, b.data.params.attack_speed_pct / 100.0, b.data.params.duration_s)


static func crew_support(source, target, amount: float) -> float:
	if not is_instance_valid(source) or source == target or amount <= 0.0 or not target.is_champion:
		return amount
	var b := _bond("wayfinder_crew", source)
	if b.is_empty() or not b.members.has(target) or target.hp >= target.max_hp * b.data.params.health_threshold_pct / 100.0:
		return amount
	# Throttle the cue per recipient, never the healing or shielding.
	var cues: Dictionary = b.get_or_add("crew_cues", {})
	if Game.match_time >= cues.get(target, 0.0) and _fire(b, source, target):
		cues[target] = Game.match_time + 4.0
	return amount * (1.0 + b.data.params.heal_and_shield_bonus_pct / 100.0)


static func fetch_target(c):
	var b := _bond("fetch", c)
	if b.is_empty() or c != b.b or not b.a.alive:
		return null
	return b.a if Game.synergies.consume_armed(c, "Winch Line", "fetch") else null


static func fetch_contact(shot, ally) -> bool:
	var b := _bond("fetch", shot.caster)
	if b.is_empty() or ally != b.a:
		return false
	var stop: float = shot.caster.radius + ally.radius
	var gap := Game.flat_dist(shot.caster.global_position, ally.global_position)
	if gap > stop:
		ally.knock_to(ally.global_position.move_toward(shot.caster.global_position, gap - stop), shot.speed, 1.0, false)
	var p: Dictionary = b.data.params
	ally.grant_shield(p.shield + (shot.caster.level - 1) * p.shield_per_level, p.window_s, shot.caster)
	Game.emit_fx("hooked", ally, null, {"ability": shot.ability, "source": shot.caster})
	return true



## Hard-Light Barrier competes with other non-stacking shields. Track the
## winning grant so unrelated shields cannot reflect damage on its behalf.
static func granted_shield(target, source, ability, before: float, amount: float, duration: float, additive: bool) -> void:
	if additive or amount <= 0.0 or amount < before:
		return
	if target.has_meta(&"mirror_wall_grant"):
		target.remove_meta(&"mirror_wall_grant")
	if not ability is AbilityData or ability.display_name != "Hard-Light Barrier":
		return
	var b := _bond("mirror_wall", source)
	if not b.is_empty() and b.a == source:
		target.set_meta(&"mirror_wall_grant", {"source": weakref(source), "until": Game.match_time + duration, "left": amount})


static var _reflecting := false

static func blocked(target, attacker, lost: float, blocked_damage: float) -> void:
	if lost <= 0.0 or not target.has_meta(&"mirror_wall_grant"):
		return
	var grant: Dictionary = target.get_meta(&"mirror_wall_grant")
	var portion: float = minf(lost, grant.left) / lost
	grant.left -= lost * portion
	if grant.left <= 0.0 or Game.match_time >= grant.until:
		target.remove_meta(&"mirror_wall_grant")
	if _reflecting or Game.match_time >= grant.until or not is_instance_valid(attacker) or attacker.team == target.team:
		return
	var c = grant.source.get_ref()
	var b := _bond("mirror_wall", c)
	if b.is_empty() or not _near(target, b.b, b.data.params.range_m) or not _fire(b, c, b.b, attacker):
		return
	_reflecting = true
	var was_source = Unit.pending_source
	Unit.pending_source = "reflect"
	Game.synergies.bonus_damage(attacker, c, blocked_damage * portion * b.data.params.reflected_pct / 100.0, Unit.DMG_ENERGY)
	Unit.pending_source = was_source
	_reflecting = false


static func bend_laser(beam) -> void:
	var b := _bond("polished_plates", beam.caster)
	if b.is_empty() or beam.caster != b.a or not b.b.alive:
		return
	var plate: Vector3 = b.b.global_position
	if LightBeam.seg_dist(beam.start, beam.end, plate) > beam.width * 0.5 + b.b.radius:
		return
	var nearest = null
	var reach: float = b.data.params.bend_range_m
	for enemy in Game.visible_enemies_of(beam.team):
		if not enemy.alive or not enemy.targetable or not enemy.is_proc_target():
			continue
		var d := Game.flat_dist(plate, enemy.global_position)
		if d <= reach:
			reach = d
			nearest = enemy
	if nearest == null or not _fire(b, beam.caster, b.b, nearest):
		return
	var bent := LightBeam.new()
	bent.caster = beam.caster
	bent.team = beam.team
	bent.ability = beam.ability
	bent.start = Vector3(plate.x, 0.0, plate.z)
	bent.end = Game.clamp_to_map(bent.start + bent.start.direction_to(Vector3(nearest.global_position.x, 0.0, nearest.global_position.z)) * float(b.data.params.bend_range_m))
	bent.width = beam.width
	bent.damage = beam.damage * (1.0 + b.data.params.bonus_damage_pct / 100.0)
	bent.branches = false
	bent.hits = beam.hits
	bent.fx_style = beam.fx_style
	beam.end = bent.start
	Game.world.add_child(bent)


## Photon's attack on `target` passed Albedo while Mirror Plate was up: it
## bounces from his plate to the nearest other enemy for `share` of
## `amount` plus the bond's bonus. Returns true when it bounced.
static func plate_bounce(photon, target, amount: float, reach: float, share: float, radius: float) -> bool:
	var b := _bond("polished_plates", photon)
	if b.is_empty() or photon != b.a or not b.b.alive or b.b.reflect_time <= 0.0:
		return false
	var plate: Vector3 = b.b.global_position
	if LightBeam.seg_dist(photon.global_position, target.global_position, plate) > reach + b.b.radius:
		return false
	var next = photon._bounce_target(plate, radius, [target])
	if next == null or not _fire(b, photon, b.b, next):
		return false
	var style := "passive:" + FxCatalog.champion_id(photon)
	LightBeam.flash_between(photon, photon.global_position, plate, style)
	LightBeam.flash_between(photon, plate, next.global_position, style)
	next.take_damage_as("bond", amount * share * (1.0 + b.data.params.bonus_damage_pct / 100.0), photon, photon.attack_damage_type)
	return true


## The existing bond event is delivered to this presentation hook offline and online.
static func draw_relay(event: Dictionary) -> void:
	var id: String = event.get("bond", "")
	if id not in ["beacon_and_camp", "lit_route"] or not AbilityFx.enabled():
		return
	var actor = event.get("unit")
	if not is_instance_valid(actor) or not Game.viewer_sees_landing(actor.team, actor.global_position):
		return
	if id == "beacon_and_camp" and actor.data == preload("res://data/summit.tres"):
		var life: float = preload("res://data/synergies/beacon_and_camp.tres").params.beacon_time_s
		var col := BondFx.color_of("relay")
		var root := AbilityFx.spawn_root(actor.global_position, life)
		if root != null:
			root.add_child(AbilityFx.sprite(col, 1.2, "star", Vector3.UP))
			AbilityFx.pillar(root, Vector3.ZERO, col, 2.0, 0.12, life)
	elif id == "lit_route":
		var ally = event.get("tgt")
		var partner = event.get("src")
		if is_instance_valid(ally) and is_instance_valid(partner):
			for line in actor.get_tree().get_nodes_in_group(&"bond_route_visuals"):
				if line.caster == actor and line.touches(ally):
					line.light_route(partner)


static func route_bonus(line, ally) -> float:
	if line.ability == null or line.ability.kind != "route_line":
		return 0.0
	var b := _bond("lit_route", line.caster)
	if b.is_empty() or b.a != line.caster or not _near(ally, b.b, b.data.params.range_m):
		return 0.0
	if not line.has_meta(&"lit_route"):
		_fire(b, line.caster, b.b, ally)
		line.set_meta(&"lit_route", true)
	return b.data.params.move_speed_pct / 100.0


static func pass_mirror(shot, from: Vector3, to: Vector3) -> void:
	if shot.has_meta(&"reading_the_light") or shot.ability == null or shot.ability.display_name != "Sail Shot":
		return
	var b := _bond("reading_the_light", shot.caster)
	if b.is_empty() or shot.caster != b.b or Mirror.passed(b.a, from, to, shot.width * 0.5) == null:
		return
	if _fire(b, b.a, shot.caster):
		shot.set_meta(&"reading_the_light", true)
		shot.damage *= 1.0 + b.data.params.bonus_damage_pct / 100.0
		shot.max_range += b.data.params.extra_range_m
