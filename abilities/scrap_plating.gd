class_name ScrapPlating
extends RefCounted
## Salvor's Scrap Plating: each time Salvor or an allied Voyager stuns, roots or
## slows an enemy Voyager within `radius` meters of Salvor, Salvor bolts on a plate
## (Champion.passive_stacks, up to `count`). Each plate gives `amount` Kinetic
## Resist and Energy Resist, and a new one restarts their stack_duration.
## A zone slows its enemies again every tick, so one enemy gives at most one
## plate every plate_gap seconds.


static func owns(c) -> bool:
	return c != null and c.data != null and c.data.passive != null and c.data.passive.effect == "scrap_plating"


## The Kinetic Resist and Energy Resist `c`'s plates give right now.
static func resist(c) -> float:
	return c.passive_stacks * c.data.passive.amount_for(c) if owns(c) else 0.0


## Voyager `src` just landed crowd control on enemy Voyager `victim`
## (Unit.mark_cc). Silences, sight cuts and the like don't count.
static func on_cc(src, victim) -> void:
	if victim.puppet or not (victim.stun_time > 0.0 or victim.is_rooted() or victim.slow_time > 0.0):
		return
	for c in Game.voyagers:
		if not is_instance_valid(c) or c.team != src.team or not c.alive or not owns(c):
			continue
		var p: PassiveData = c.data.passive
		if Game.flat_dist(c.global_position, victim.global_position) > p.radius:
			continue
		var id: int = victim.get_instance_id()
		if c.plate_ready_at.get(id, -INF) > Game.match_time:
			continue
		c.plate_ready_at[id] = Game.match_time + p.plate_gap
		c.passive_stacks = mini(c.passive_stacks + 1, maxi(p.count, 1))
		c.passive_stack_left = p.stack_duration
		Game.emit_fx("passive", c, null, {"target": victim, "effect": "plate"})
