class_name CouplerKit
extends RefCounted

const LINK_LIMIT := 3
const LINK_TIME := 4.0
const BREAK_RANGE := 7.0
var links: Array = []
var train: AbilityData
var train_dir := Vector3.ZERO
var grabbed: Array = []
var blocked := {}
var draw_target: Unit

static func links_of(c) -> Array:
	if not is_instance_valid(c) or not c is Champion or c.coupler == null:
		return []
	return c.coupler.links

static func eligible(u) -> bool:
	return is_instance_valid(u) and u.is_champion and u.alive and u.targetable and not u.in_stasis() and u.cc_immune_time <= 0.0

static func valid_pair(a, b) -> bool:
	return eligible(a) and eligible(b) and Game.flat_dist(a.global_position, b.global_position) <= BREAK_RANGE

static func add_link(c, a, b, duration := LINK_TIME) -> void:
	if c.puppet or a == b or not valid_pair(a, b) or a.team == c.team or b.team == c.team:
		return
	var kit: CouplerKit = c.coupler
	kit.prune(c, 0.0)
	for link in kit.links:
		if (link.a == a and link.b == b) or (link.a == b and link.b == a):
			link.left = maxf(link.left, duration)
			return
	if kit.links.size() >= LINK_LIMIT:
		kit.remove(c, kit.links.front())
	kit.links.append({"a": a, "b": b, "left": duration})
	for u in [a, b]:
		if not u.coupler_owners.has(c):
			u.coupler_owners.append(c)

func remove(c, link: Dictionary) -> void:
	links.erase(link)
	for u in [link.a, link.b]:
		if is_instance_valid(u) and not links.any(func(other): return other.a == u or other.b == u):
			u.coupler_owners.erase(c)

func prune(c, delta: float) -> void:
	for i in range(links.size() - 1, -1, -1):
		var link: Dictionary = links[i]
		link.left -= delta
		if link.left <= 0.0 or not c.alive or not valid_pair(link.a, link.b):
			remove(c, link)

static func direct_owners(u) -> Dictionary:
	var by_partner := {}
	for c in u.coupler_owners.duplicate():
		if not is_instance_valid(c) or c.coupler == null:
			u.coupler_owners.erase(c)
			continue
		c.coupler.prune(c, 0.0)
		for link in links_of(c):
			var partner = link.b if link.a == u else (link.a if link.b == u else null)
			if partner != null and (not by_partner.has(partner) or share_of(c) > share_of(by_partner[partner])):
				by_partner[partner] = c
	return by_partner

## Share of a stun's, root's, slow's or knock-up's duration that jumps along
## `c`'s links: Hitch Chain's at its rank (rank 1 before it is learned).
## A Runaway Train on Wiretap's tape comes without Hitch Chain, so it links at rank 1.
static func share_of(c) -> float:
	if c.is_borrower():
		return load("res://data/coupler.tres").abilities[0].cc_share
	return c.abilities.Q.cc_share

static func partners_of(u) -> Array:
	return direct_owners(u).keys()

static func spread(u, effect: String, seconds: float, strength := 0.0) -> void:
	if u.puppet or u.coupler_copying or u.coupler_owners.is_empty():
		return
	var owners := direct_owners(u)
	for partner in owners.keys():
		var c = owners[partner]
		if not eligible(partner) or not is_instance_valid(c):
			continue
		var duration: float = seconds * share_of(c)
		var applied := true
		partner.coupler_copying = true
		match effect:
			"root": applied = partner.apply_root(duration)
			"knockup": applied = partner.apply_knockup(duration)
			"stun": partner.apply_stun(duration)
			"slow":
				# Torque's Redline makes him immune to slows.
				applied = partner.redline_time <= 0.0
				if applied:
					partner.apply_slow(strength, duration)
		partner.coupler_copying = false
		if applied:
			partner.mark_cc(c, duration, effect in ["stun", "knockup"])
			Game.emit_fx("passive", c, partner.global_position, {"effect": "slack", "target": partner})

static func hitch(c, target) -> void:
	if not eligible(target):
		return
	var partner = null
	var dist := 5.0
	for u in Game.enemies_of(c.team):
		if u == target or not eligible(u):
			continue
		var gap := Game.flat_dist(target.global_position, u.global_position)
		if gap <= dist:
			dist = gap
			partner = u
	if partner != null and not c.puppet and target.team != c.team:
		var bonus := LoreBondsD.follow_params(c, target, "escort_chain", "Hitch Chain")
		if bonus.is_empty():
			bonus = LoreBondsD.follow_params(c, partner, "escort_chain", "Hitch Chain")
		add_link(c, target, partner, LINK_TIME + float(bonus.get("extra_link_s", 0.0)))

func linked_near(c, radius: float) -> Array:
	var out := []
	for link in links:
		if not valid_pair(link.a, link.b):
			continue
		for u in [link.a, link.b]:
			if not out.has(u) and Game.flat_dist(c.global_position, u.global_position) <= radius:
				out.append(u)
	return out

func draw_pick(c, point: Vector3):
	var targets := linked_near(c, c.abilities.E.cast_range)
	targets.sort_custom(func(a, b): return Game.flat_dist(point, a.global_position) < Game.flat_dist(point, b.global_position))
	return null if targets.is_empty() else targets.front()

func cast(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"hitch_chain":
			var shot := Skillshot.new()
			shot.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(shot)
			shot.global_position = c.global_position + Vector3.UP
		"buffer":
			var hp: float = c.bonus_health()
			var shield := a.self_shield + a.buffer_bonus_health_ratio * hp
			shield += linked_near(c, BREAK_RANGE).size() * (a.self_shield_per_target + a.bonus_hp_ratio * hp)
			c.add_shield(shield, a.duration, c)
			if a.self_shield_share > 0.0:
				for u in Game.units:
					if is_instance_valid(u) and u != c and u.team == c.team and u.is_champion and u.alive and Game.flat_dist(c.global_position, u.global_position) <= a.radius:
						u.add_shield(AbilityRunner.ally_amount(c, u, shield * a.self_shield_share), a.duration, c)
						Relics.on_support(c, u, "shield")
		"drawbar":
			draw_target = draw_pick(c, point)
			if draw_target != null:
				c.start_dash(HawserKit.clear_destination(c, draw_target.global_position), a.speed, draw_arrive.bind(c, a))
		"runaway_train":
			grabbed.clear()
			blocked.clear()
			for u in Game.enemies_of(c.team):
				if eligible(u) and u.belay_time <= 0 and Game.flat_dist(c.global_position, u.global_position) <= a.radius:
					grabbed.append(u)
			grabbed.sort_custom(func(u, v): return Game.flat_dist(c.global_position, u.global_position) < Game.flat_dist(c.global_position, v.global_position))
			if grabbed.size() > a.max_hits:
				grabbed.resize(a.max_hits)
			for u in grabbed.duplicate():
				if u.can_parry_hit(c):
					grabbed.erase(u)
					u.take_damage_as(a, 0.0, c)
					if c.is_stunned():
						grabbed.clear()
						return
			# A parry can stun the driver synchronously. Only an active train
			# should finish and hit its passengers when the driver is stunned.
			train = a
			train_dir = dir
			for u in grabbed:
				Game.emit_fx("passive", c, null, {"effect":"train_grab", "target":u, "dur":a.duration})
			var dest: Vector3 = c.global_position + dir * a.cast_range
			c.start_dash(HawserKit.clear_destination(c, dest), a.cast_range / a.duration, finish_train.bind(c))
			c.dash_step = drag.bind(c)

func draw_arrive(c, a: AbilityData) -> void:
	var target = draw_target
	draw_target = null
	if not eligible(target) or Game.flat_dist(c.global_position, target.global_position) > c.radius + target.radius + 0.5:
		return
	# The stun on the primary target spreads down the chain after the pulls.
	var splash := a.duplicate() as AbilityData
	splash.stun_duration = 0.0
	for u in partners_of(target):
		if u.team == c.team:
			continue
		if u.belay_time <= 0.0 and not u.can_parry_hit(c):
			var dest: Vector3 = u.global_position.move_toward(target.global_position, a.pull_distance)
			u.knock_to(HawserKit.clear_destination(u, dest), a.speed)
			Game.emit_fx("passive", c, u.global_position, {"effect":"drawbar_pull", "target":u})
		AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), splash)
	AbilityRunner.hit(c, target, AbilityRunner.scaled_damage(c, a), a)

func drag(c) -> void:
	for i in grabbed.size():
		var u = grabbed[i]
		if not eligible(u) or u.belay_time > 0.0 or blocked.has(i):
			continue
		var dest: Vector3 = c.global_position - train_dir * (i + 1) * 1.2
		var end := HawserKit.clear_destination(u, dest)
		if Game.flat_dist(end, dest) > 0.05:
			blocked[i] = true
		u.knock_to(end, 30.0)

func finish_train(c) -> void:
	if train == null:
		return
	drag(c)
	var a := train
	train = null
	c.cancel_dash()
	var survivors := []
	for i in grabbed.size():
		var u = grabbed[i]
		if not eligible(u):
			continue
		AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
		Game.emit_fx("passive", c, u.global_position, {"effect":"train_end", "target":u, "wall":blocked.has(i)})
		if eligible(u):
			survivors.append(u)
	for i in range(1, survivors.size()):
		add_link(c, survivors[i - 1], survivors[i])
	grabbed.clear()
	blocked.clear()

func tick(c, delta: float) -> void:
	prune(c, delta)
	if is_instance_valid(draw_target):
		if c.dashing and c.alive and eligible(draw_target):
			c._dash_target = HawserKit.clear_destination(c, draw_target.global_position)
		else:
			draw_target = null
			c.cancel_dash()
	if not c.alive:
		train = null
		grabbed.clear()
		blocked.clear()
		return
	if train != null and not c.dashing:
		finish_train(c)
