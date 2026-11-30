class_name CrewPassives
extends RefCounted
## The passives of the signal and orbit Voyagers, and the hooks the ability
## runner calls when an ability buffs an ally:
##   paired        Ansible: the last ally she buffs is Linked (both see
##                 farther; a share of the heals and shields she gets echo to
##                 them).
##   planet_model  Orrery: each ally she buffs gets one of her planets
##                 (abilities/planet_orbiter.gd).
##   harmony       Cadence: two different Cadence abilities on an ally within the
##                 window give it attack and move speed
##                 (abilities/combo_tracker.gd).
## Also Cadence's Broadcast reach (broadcast_allies) and Ansible's linked-ally
## helpers. Simulation only (server side online); looks come from the
## "passive" effect events and the linked / harmony status flags.


static func _passive(c) -> PassiveData:
	if c == null or not is_instance_valid(c):
		return null
	var d = c.get("data")
	if d == null or d.get("passive") == null:
		return null
	return d.passive


static func has_effect(c, effect: String) -> bool:
	var p := _passive(c)
	return p != null and p.effect == effect


## Called by AbilityRunner for every allied unit `u` one of `caster`'s
## abilities `a` just shielded, healed, sped up or otherwise helped.
static func on_buff(caster, u, a: AbilityData) -> void:
	if caster == null or u == null or not is_instance_valid(caster) or not is_instance_valid(u) or not u.alive:
		return
	if not u.is_champion or u.team != caster.team:
		return
	var p := _passive(caster)
	if p == null:
		return
	match p.effect:
		"paired":
			if u != caster:
				set_link(caster, u)
		"planet_model":
			PlanetOrbiter.grant(caster, u, 1, maxf(p.duration, 1.0), a)
			Game.emit_fx("passive", caster, null, {"target": u, "effect": p.effect})
		"harmony":
			if a != null and ComboTracker.note(caster, u, a.key, p.combo_window):
				u.apply_haste(p.move_speed_pct, p.attack_speed_pct, p.duration)
				u.harmony_time = maxf(u.harmony_time, p.duration)
				Game.emit_fx("passive", caster, null, {"target": u, "effect": p.effect})


# ------------------------------------------------------------ Ansible

## Paired: `ally` becomes `caster`'s Linked ally.
static func set_link(caster, ally) -> void:
	if caster.get("link_partner") == ally:
		return
	caster.link_partner = ally
	Game.emit_fx("passive", caster, null, {"target": ally, "effect": "paired"})


## `c`'s Linked ally, if it is alive (null otherwise).
static func link_of(c):
	if c == null or not is_instance_valid(c):
		return null
	var t = c.get("link_partner")
	if t != null and is_instance_valid(t) and t.alive and t.team == c.team:
		return t
	return null


## A few times a second for a champion with paired: keeps the Linked status
## on both ends while the link holds, and drops a dead partner.
static func tick_paired(c) -> void:
	var t = link_of(c)
	if t == null:
		c.link_partner = null
		return
	c.linked_time = maxf(c.linked_time, 0.4)
	t.linked_time = maxf(t.linked_time, 0.4)


## Paired: `amount` of heal or shield `kind` that `receiver` just got. If
## the receiver has the paired passive, link_share of it goes to its Linked
## ally too (credited to the receiver).
static func echo(receiver, amount: float, kind: String) -> void:
	if amount <= 0.0 or receiver.get("puppet") == true:
		return
	var p := _passive(receiver)
	if p == null or p.effect != "paired" or p.link_share <= 0.0:
		return
	var t = link_of(receiver)
	if t == null:
		return
	var share := amount * p.link_share
	if kind == "heal":
		t.heal(share, receiver)
	else:
		t.grant_shield(t.shield + share if t.shield > 0.0 else share, maxf(t.shield_time, 2.5), receiver)


## Ansible's Ping (link_heal_share): heals the caster's Linked ally for a
## share of what the hit dealt.
static func on_ability_damage(src, target, a: AbilityData, dealt: float) -> void:
	if a == null or src == null or not is_instance_valid(src):
		return
	if a.reveal_on_hit > 0.0 and target != null and is_instance_valid(target) and target.is_champion:
		target.revealed_until = maxf(target.revealed_until, Game.match_time + a.reveal_on_hit)
	if a.link_heal_share > 0.0 and dealt > 0.0:
		var t = link_of(src)
		if t != null:
			t.heal(dealt * a.link_heal_share, src)
			Game.emit_fx("buffed", t, null, {"ability": a, "source": src})


## The ally a "Linked ally first" ability lands on: the chosen ally, or the
## Linked one when the cursor picked only the caster.
static func prefer_link(caster, chosen, a: AbilityData):
	if chosen != caster:
		return chosen
	var t = link_of(caster)
	if t != null and Game.flat_dist(caster.global_position, t.global_position) <= a.cast_range + t.radius:
		return t
	return chosen


## Quantum Pair's partner: the Linked ally if in range, else the ally nearest
## `point`. Null if there is none.
static func pair_target(caster, point: Vector3, a: AbilityData):
	var t = link_of(caster)
	if t != null and Game.flat_dist(caster.global_position, t.global_position) <= a.cast_range + t.radius:
		return t
	var near = AbilityRunner.ally_target(caster, point, a.cast_range)
	return near if near != caster else null


# ------------------------------------------------------------ Cadence

## Broadcast: while the caster broadcasts, every other allied Voyager within
## its broadcast reach (not already in `have`).
static func broadcast_allies(caster, have: Array) -> Array:
	var out := []
	if caster == null or not is_instance_valid(caster) or caster.broadcast_time <= 0.0:
		return out
	var r: float = caster.get_meta("broadcast_radius", 10.0)
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team) or have.has(u):
			continue
		if Game.flat_dist(u.global_position, caster.global_position) <= r + u.radius:
			out.append(u)
	return out
