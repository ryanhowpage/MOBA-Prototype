class_name StokerKit
extends VoyagerKit
## Stoker, the Furnace Hand. Kills with Shovel Load (Q) add Coal for the rest
## of the match, and every Coal makes Shovel Load hit harder.
##
## Q Shovel Load:   the next basic attack comes out at once and hits everyone
##                  in a wide arc in front of him.
## W Scatter Coals: a cone of hot coals (CoalBed) burns and slows enemies, and
##                  gives him resists while he stands on it.
## E Full Steam:    drops slows, speeds him up, and the next Shovel Load
##                  reaches farther.
## R Burn The Pile: every attack is a weaker Shovel Load and he takes less
##                  damage. Then the furnace is cold and Q waits.

## A Voyager he hit with Shovel Load this recently pays Coal when he gets a
## kill or an assist on them.
const TAKEDOWN_WINDOW := 10.0
## Bots stay with a wave until they have this much.
const BOT_COAL := 80

## Coal burned so far. Never lost.
var coal := 0
## Seconds left on a loaded shovel, on Full Steam's reach, on Burn The Pile
## and on the cold furnace after it.
var loaded := 0.0
var steam := 0.0
var burning := 0.0
var cold := 0.0
## True while he stands on his own coals.
var on_coals := false

## The swing that is landing now: how strong and how far, or empty.
var _swing := {}
## The fires he wears right now (visuals/fx_kits/stoker.gd).
var worn := {}
## Voyager -> when Shovel Load last hit them.
var _scorched := {}
## Shovel Load as a guest swings it (Wiretap playing Burn The Pile).
var guest_load: AbilityData = null


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, _point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			loaded = a.duration
			c._attack_cooldown = 0.0
		"W":
			var bed := CoalBed.new()
			bed.kind = "coals"
			bed.ability = a
			bed.radius = a.cast_range
			bed.dir = dir
			bed.info = {"a": a.cone_angle}
			bed.place(c, c.global_position, a.duration)
		"E":
			c.slow_time = 0.0
			c.apply_haste(a.move_speed_pct, 0.0, a.duration)
			steam = a.duration
			if a.num("tenacity") > 0.0:
				c.add_timed_stats("open_valve", {"tenacity": a.num("tenacity")}, a.duration)
		"R":
			burning = a.duration
			if is_guest():
				guest_load = c.kit.shovel_load()
	_set_reach()


func playing() -> bool:
	return burning > 0.0


func can_use(key: String, _a: AbilityData) -> bool:
	return key != "Q" or cold <= 0.0


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	if is_guest():
		burning = maxf(0.0, burning - delta)
		return
	_swing = {}
	loaded = maxf(0.0, loaded - delta)
	steam = maxf(0.0, steam - delta)
	cold = maxf(0.0, cold - delta)
	if burning > 0.0:
		burning = maxf(0.0, burning - delta)
		if burning <= 0.0:
			cold = num("R", "cold")
	var standing := c.alive and _stands_on_coals()
	if standing != on_coals:
		on_coals = standing
		c.recalculate_stats()
	_set_reach()


func _stands_on_coals() -> bool:
	return KitZone.active.any(func(z): return z is CoalBed and z.caster == c and not z.visual_only and not z.is_queued_for_deletion() and z.covers(c))


func add_stats(b: Dictionary) -> void:
	if on_coals:
		for stat in ["armor", "energy_resist"]:
			b[stat] = float(b.get(stat, 0.0)) + num("W", "resist")


func incoming(_src, amount: float, _kind: int) -> float:
	return amount * (1.0 - ult().damage_cut_pct) if burning > 0.0 else amount


func died(_killer) -> void:
	loaded = 0.0
	steam = 0.0
	burning = 0.0
	cold = 0.0
	_swing = {}
	_set_reach()


# ------------------------------------------------------------- Shovel Load

## True when the next attack is a Shovel Load.
func hot() -> bool:
	return loaded > 0.0 or burning > 0.0


## How far the arc reaches from him right now.
func reach() -> float:
	return c.abilities["Q"].radius + (num("E", "extra_reach") if steam > 0.0 else 0.0)


## A loaded attack may start as soon as its target is inside the arc.
func _set_reach() -> void:
	if is_guest():
		return
	c.attack_range = maxf(c.data.attack_range, reach() - c.radius) if hot() else c.data.attack_range


## One Shovel Load on `t`, before resists.
func load_damage(t) -> float:
	var a: AbilityData = c.abilities["Q"]
	return AbilityRunner.scaled_damage(c, a) + coal * pnum("per_coal") * (pnum("structure_share") if t.is_structure else 1.0)


func attack_released(t) -> void:
	_swing = {}
	if not hot():
		return
	_swing = {"share": 1.0 if loaded > 0.0 else num("R", "share"), "reach": reach()}
	if t is Champion:
		_scorched[t] = Game.match_time
	loaded = 0.0
	steam = 0.0


func attack_landed(t, _amount: float) -> void:
	if is_guest():
		if burning > 0.0:
			_swing_from_afar(t)
		return
	if _swing.is_empty():
		return
	var a: AbilityData = c.abilities["Q"]
	var far: float = _swing.reach
	# Kept here: a reflected hit can kill him before the arc is through.
	var share: float = _swing.share
	var dir: Vector3 = t.global_position - c.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else c.global_basis.z
	moment("swing", "Q", null, c.global_position, {"r": far, "px": dir.x, "pz": dir.z, "n": share})
	if t.alive and not t.is_ward:
		_burn(t, a, share)
	for u in Game.enemies_of(c.team):
		if u != t and u.alive and u.targetable and u.is_proc_target() and ConeEffect.covers(c.global_position, dir, far, a.cone_angle, u.global_position, u.radius):
			_burn(u, a, share)
	_swing = {}
	_set_reach()


## A guest attacks from range and owns no Coal: the arc starts right in front of
## whoever the attack hit, as if Stoker stood there.
func _swing_from_afar(t) -> void:
	var a := guest_load
	var dir: Vector3 = t.global_position - c.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else c.global_basis.z
	var from: Vector3 = t.global_position - dir * (t.radius + c.radius)
	var share := num("R", "share")
	moment("swing", "Q", null, from, {"r": a.radius, "px": dir.x, "pz": dir.z, "n": share})
	for u in Game.enemies_of(c.team):
		if u.alive and not u.is_ward and (u == t or (u.targetable and u.is_proc_target() and ConeEffect.covers(from, dir, a.radius, a.cone_angle, u.global_position, u.radius))):
			AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a) * share, a)


func _burn(u, a: AbilityData, share: float) -> void:
	if u is Champion:
		_scorched[u] = Game.match_time
	AbilityRunner.hit(c, u, load_damage(u) * share, a)


# -------------------------------------------------------------------- Coal

func unit_died(u, _killer, by_us: bool) -> void:
	if is_guest() or not by_us or _swing.is_empty() or u.team == c.team or not (u is Minion or u.is_monster):
		return
	var big: bool = u.is_lead() if u is Monster else u.is_monster or not u.kind in ["melee", "caster"]
	_gain(int(pnum("large" if big else "small")), u.global_position)
	var back := num("Q", "mana_back")
	if back > 0.0:
		c.mana = minf(c.max_mana, c.mana + back * c.abilities["Q"].mana_cost)


func takedown(victim) -> void:
	if Game.match_time - float(_scorched.get(victim, -INF)) > TAKEDOWN_WINDOW:
		return
	_scorched.erase(victim)
	_gain(int(pnum("voyager")), victim.global_position)


func _gain(n: int, from: Vector3) -> void:
	coal += n
	moment("coal", "passive", null, from, {"n": n})


# -------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	var foe = ai.enemy if ai._enemy_valid() and ai.enemy.is_champion else null
	var gap := Game.flat_dist(c.global_position, foe.global_position) if foe != null else INF
	if foe != null:
		if gap <= 3.0 and hp_ratio > 0.4 and c.can_cast("R"):
			return c.cast("R", foe.global_position)
		var close := 0
		for u in Game.enemies_of(c.team):
			close += int(u.is_champion and u.alive and Game.can_see(c.team, u) and Game.flat_dist(c.global_position, u.global_position) <= 3.5)
		if c.can_cast("W") and (close >= 2 or (gap <= 3.5 and hp_ratio < 0.7)):
			return c.cast("W", foe.global_position)
		var chase: bool = hp_ratio > 0.4 and gap > 3.0 and gap < 7.0 and c.attack_target == foe
		if c.can_cast("E") and (chase or (hp_ratio < 0.3 and gap < 5.0) or (c.slow_time > 0.0 and gap < 5.0)):
			return c.cast("E", foe.global_position)
		if hp_ratio > 0.3 and gap <= reach() + foe.radius and c.can_cast("Q") and c.attack_target == foe:
			return c.cast("Q", foe.global_position)
	return _bot_farm(ai, hp_ratio)


## Last hits with the shovel: it only swings at something it will finish.
func _bot_farm(ai, hp_ratio: float) -> bool:
	if hp_ratio < 0.25 or not (loaded > 0.0 or c.can_cast("Q")):
		return false
	var pick = null
	var worth := 0
	var windup: float = c.windup_fraction / maxf(c.current_attack_speed(), 0.1)
	for u in ai._visible_enemies():
		if u.is_champion or not (u is Minion or u.is_monster) or not u.targetable or not ai._tower_safe(u.global_position, 0.5):
			continue
		var gap: float = Game.flat_dist(c.global_position, u.global_position) - reach() - u.radius
		if gap > 1.5 or (gap > 0.0 and coal >= BOT_COAL):
			continue
		var left: float = ai._hp_after_allied_hits(u, windup) if u is Minion else u.hp
		var dealt: float = c.damage_after_resist(c.attack_damage, u) + c.damage_after_resist(load_damage(u), u, Unit.DMG_ENERGY)
		if left <= 0.0 or left > dealt:
			continue
		var pay := 3 if u.is_monster or u.kind == "cannon" else 1
		if pay > worth:
			worth = pay
			pick = u
	if pick == null:
		return false
	if loaded <= 0.0 and Game.flat_dist(c.global_position, pick.global_position) <= reach() + pick.radius:
		c.cast("Q", pick.global_position)
	c.order_attack(pick)
	return true


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	if is_guest():
		return {"r": snappedf(burning, 0.1)} if burning > 0.0 else {}
	return {"n": coal, "q": snappedf(loaded, 0.1), "e": snappedf(steam, 0.1), "r": snappedf(burning, 0.1), "c": snappedf(cold, 0.1)}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	coal = state.get("n", coal)
	loaded = state.get("q", 0.0)
	steam = state.get("e", 0.0)
	burning = state.get("r", 0.0)
	cold = state.get("c", 0.0)
	_set_reach()


func plate_text() -> String:
	return "%d Coal" % coal if coal > 0 else ""


## The count on his passive icon and on the scoreboard.
func counter_text() -> String:
	return str(coal)


func present(_delta: float) -> void:
	if AbilityFx.enabled() and not is_guest():
		FxKit.script_for({"key": "passive:stoker", "skin": VoyagerSkins.worn(c)}).wear(self)
		SkinKit.painting = null


static func make_zone(_kind: String) -> KitZone:
	return CoalBed.new()


## Scatter Coals on the floor: a cone from where he stood.
class CoalBed extends KitZone:
	const TICK := 0.5

	var ability: AbilityData = null
	var _wait := 0.0
	var _ticks := 0
	var _drawn := false

	func covers(u) -> bool:
		return ConeEffect.covers(global_position, dir, radius, info.get("a", 60.0), u.global_position, u.radius)

	func simulate(delta: float) -> void:
		if not is_instance_valid(caster):
			finish()
			return
		_wait -= delta
		if _wait > 0.0 or _ticks >= roundi(total / TICK):
			return
		_wait += TICK
		_ticks += 1
		var from = AirlockKit.effect_origin
		AirlockKit.effect_origin = global_position
		var dps := AbilityRunner.scaled_damage(caster, ability)
		for u in Game.enemies_of(team):
			if u.alive and u.targetable and u.is_proc_target() and covers(u) and not AirlockKit.separated(global_position, u.global_position):
				AbilityRunner.hit(caster, u, dps * TICK, ability)
		AirlockKit.effect_origin = from

	func present(_delta: float) -> void:
		if not _drawn and AbilityFx.enabled():
			_drawn = true
			FxKit.script_for(FxCatalog.recipe("stoker:W", "", caster if is_instance_valid(caster) else self)).bed(self)
			SkinKit.painting = null
