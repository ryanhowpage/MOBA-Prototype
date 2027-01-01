class_name InfallKit
extends VoyagerKit
## Infall's rules. She has no mana: every ability costs a share of the health
## she has left, never her last point. Hot Disc burns enemies around her and
## heals her for part of it. Tear Off gives its cost back when it hits a
## Voyager. Slow Clock holds back part of each hit and collects it later.
## Point Of No Return is a ring (InfallRing) that hurts who leaves it.

## Seconds between two burns of Hot Disc.
const BURN_STEP := 0.5
## Seconds between two payments of held damage.
const PAY_STEP := 0.25
## Below this share of health her window and the floor under her flash.
const LOW := 0.15

## Seconds of Slow Clock left.
var clock_left := 0.0
## Health she will lose to held damage, after her resists.
var owed := 0.0
## The ring she cast, while it stands.
var ring: InfallRing = null

## Held hits: {src, kind, from, left (before resists), pay (seconds to go, or -1 while
## the clock still runs)}.
var _held: Array[Dictionary] = []
var _paying := false
var _pay_in := 0.0
var _burn_in := 0.0
var _q_cost := 0.0
var _ring_at := -1.0
## Enemy Voyager -> when it last hurt her, for the bots.
var _hurt_by := {}
var _fx: InfallFx = null


# ------------------------------------------------------------------- costs

func pay(a: AbilityData) -> void:
	var cost: float = minf(c.hp * a.num("cost"), maxf(0.0, c.hp - 1.0))
	c.hp -= cost
	if a.key == "Q":
		_q_cost = cost


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			_tear_off(a, dir)
		"W":
			clock_left = a.duration
		"E":
			var from := c.global_position
			var to := Vector3(point.x - from.x, 0.0, point.z - from.z).limit_length(a.cast_range)
			c.start_dash(from + to, a.speed, _land.bind(a))
		"R":
			if _ring_at == Game.match_time:
				return
			_ring_at = Game.match_time
			ring = InfallRing.new()
			ring.kind = "ring"
			ring.radius = a.radius
			ring.always_seen = true
			ring.ability = a
			ring.kit_id = id()
			ring.place(c, c.global_position, a.duration)


func _tear_off(a: AbilityData, dir: Vector3) -> void:
	var met := false
	for u in enemies():
		if not in_arc(u, dir, a):
			continue
		AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
		met = met or u is Champion
	if met and c.alive:
		c.hp = minf(c.max_hp, c.hp + _q_cost)
		c.heal(c.max_hp * a.num("heal"), c)
	_q_cost = 0.0


func in_arc(u, dir: Vector3, a: AbilityData) -> bool:
	var to := Vector3(u.global_position.x - c.global_position.x, 0.0, u.global_position.z - c.global_position.z)
	var d := to.length()
	if d > a.cast_range + u.radius:
		return false
	# A body that reaches into the arc counts, like the other cones.
	var slack := rad_to_deg(asin(clampf(u.radius / maxf(d, u.radius), 0.0, 1.0)))
	return d < 0.1 or rad_to_deg(dir.angle_to(to)) <= a.cone_angle * 0.5 + slack


func _land(a: AbilityData) -> void:
	if not c.alive:
		return
	var at := c.global_position
	moment("e_land", "E", null, at, {"r": a.radius})
	for u in enemies():
		if Game.flat_dist(u.global_position, at) <= a.radius + u.radius:
			AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)


## Everyone her abilities can hurt.
func enemies() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.alive and u.targetable and u.team != c.team and not u.is_structure and not u.is_ward)


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	if not c.alive:
		return
	if clock_left > 0.0:
		clock_left = maxf(0.0, clock_left - delta)
		if clock_left <= 0.0:
			for h in _held:
				if h.pay < 0.0:
					h.pay = num("W", "pay")
	_collect(delta)
	_burn_in -= delta
	if c.alive and _burn_in <= 0.0:
		_burn_in += BURN_STEP
		_burn()
	_count_owed()


## Hot Disc: once for everyone close to her, twice inside her ring. A guest has
## no disc of its own: only the ring burns.
func _burn() -> void:
	if c.in_stasis() or (not c.targetable and not is_guest()):
		return
	var each := (pnum("burn") + pnum("nrg") * c.ability_power) * BURN_STEP
	var reach := pnum("reach")
	var lit: InfallRing = ring if is_instance_valid(ring) and not ring.is_queued_for_deletion() else null
	var back := 0.0
	var was = Unit.pending_source
	Unit.pending_source = "dot"
	for u in enemies():
		var inside := lit != null and lit.holds(u)
		if not inside and (is_guest() or Game.flat_dist(u.global_position, c.global_position) > reach + u.radius):
			continue
		# Drifting past a camp doesn't wake it.
		if u.is_monster and u.attack_target == null and c.attack_target != u:
			continue
		var had: float = u.hp + u.shield
		var dealt: float = u.take_damage_as(passive(), each * (pnum("ring") if inside else 1.0) * LoreBondsT.disc_mult(c, u), c, Unit.DMG_ENERGY)
		back += minf(dealt, had) * pnum("heal" if u is Champion else "heal_others")
		if not c.alive:
			break
	Unit.pending_source = was
	# The disc gives back what her spells cost her. A guest paid in mana.
	if not is_guest():
		c.heal(back, c)


## Slow Clock keeps part of the hit. It is collected before resists again, so
## nothing is counted twice.
func incoming(src, amount: float, kind: int) -> float:
	if _paying or clock_left <= 0.0 or amount <= 0.0 or c.in_stasis() or AirlockKit.blocked(src, c) \
			or (is_instance_valid(src) and c.can_parry_hit(src)):
		return amount
	var kept := amount * num("W", "share")
	var from = Unit.hit_from if Unit.hit_from != null else Unit.pending_source if Unit.pending_source is AbilityData else null
	_held.append({"src": src, "kind": kind, "from": from, "left": kept, "pay": -1.0})
	_count_owed()
	return amount - kept


func _collect(delta: float) -> void:
	_pay_in -= delta
	if _pay_in > 0.0 or _held.is_empty():
		return
	_pay_in = PAY_STEP
	_paying = true
	var was = Unit.pending_source
	Unit.pending_source = "dot"
	for h in _held.duplicate():
		if h.pay < 0.0 or not c.alive:
			continue
		var part: float = h.left if h.pay <= PAY_STEP * 1.01 else h.left * PAY_STEP / h.pay
		h.left -= part
		h.pay -= PAY_STEP
		c.take_damage_as(h.from, part, h.src if is_instance_valid(h.src) else null, h.kind)
	Unit.pending_source = was
	_paying = false
	_held = _held.filter(func(h): return h.left > 0.01)


func _count_owed() -> void:
	owed = 0.0
	for h in _held:
		var hits: float = h.left
		if is_instance_valid(h.src):
			hits = h.src.damage_after_resist(h.left, c, h.kind)
		elif h.kind != Unit.DMG_TRUE:
			hits = Unit.mitigate(h.left, (c.energy_resist if h.kind == Unit.DMG_ENERGY else c.armor) + c.bonus_resist())
		owed += hits


## The dark end of her health bar.
func owed_health() -> float:
	return owed


func damaged(_amount: float, src) -> void:
	if not _paying and is_instance_valid(src) and src is Champion:
		_hurt_by[src] = Game.match_time


func takedown(_victim) -> void:
	# The clock keeps running; only what it held so far is gone.
	if not _held.is_empty():
		moment("wiped", "W", c)
	_held.clear()
	owed = 0.0


func died(_killer) -> void:
	_clear()


func respawned() -> void:
	_clear()


func _clear() -> void:
	clock_left = 0.0
	owed = 0.0
	_held.clear()
	_hurt_by.clear()


# -------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	if not c.alive:
		return false
	var foes := enemies().filter(func(u): return u is Champion and Game.can_see(c.team, u))
	var on_her := foes.filter(func(u): return u.attack_target == c or Game.match_time - float(_hurt_by.get(u, -9.0)) < 1.5)
	if c.can_cast("W") and (on_her.size() >= 2 or (on_her.size() == 1 and hp_ratio < 0.5)):
		return c.cast("W", c.global_position)
	if c.can_cast("R") and hp_ratio > LOW and foes.filter(func(u): return Game.flat_dist(u.global_position, c.global_position) <= 4.0).size() >= 2:
		return c.cast("R", c.global_position)
	if c.can_cast("Q"):
		var at := _best_arc(ai, foes, hp_ratio)
		if at.is_finite():
			return c.cast("Q", at)
	if c.can_cast("E") and hp_ratio > 0.4 and ai._enemy_valid() and ai.enemy is Champion and Game.can_see(c.team, ai.enemy):
		var to: Vector3 = ai._predict(0.35)
		var gap := Game.flat_dist(to, c.global_position)
		if gap > 3.2 and gap <= c.abilities.E.cast_range + 1.0 and not ai._in_enemy_tower_range(to, c.radius) \
				and (ai.enemy.hp < ai.enemy.max_hp * 0.5 or ai._odds_at(to, 10.0, ai.enemy.team) >= 1.1):
			return c.cast("E", to)
	return false


## Where to aim Tear Off: at a Voyager it will hit, or at three or more
## minions or a fighting camp while she has health to spare.
func _best_arc(ai, foes: Array, hp_ratio: float) -> Vector3:
	var a: AbilityData = c.abilities.Q
	for u in foes:
		var at: Vector3 = ai._predict(0.1) if u == ai.enemy else u.global_position
		if Game.flat_dist(at, c.global_position) <= a.cast_range:
			return at
	if hp_ratio < 0.5:
		return Vector3.INF
	var others := enemies().filter(func(u): return not u is Champion and (not u.is_monster or c.attack_target == u) and Game.flat_dist(u.global_position, c.global_position) <= a.cast_range)
	for u in others:
		var dir := AbilityRunner.cast_direction(c, u.global_position)
		if u.is_monster or others.filter(func(o): return in_arc(o, dir, a)).size() >= 3:
			return u.global_position
	return Vector3.INF


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	if clock_left <= 0.0 and owed <= 0.0:
		return {}
	return {"c": snappedf(clock_left, 0.05), "o": ceilf(owed)}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	clock_left = float(state.get("c", 0.0))
	owed = float(state.get("o", 0.0))


func present(delta: float) -> void:
	if is_guest():
		return
	if _fx == null or not is_instance_valid(_fx):
		_fx = InfallFx.new()
		_fx.kit = self
		c.add_child(_fx)
	_fx.update(delta)


static func make_zone(_kind: String) -> KitZone:
	return InfallRing.new()
