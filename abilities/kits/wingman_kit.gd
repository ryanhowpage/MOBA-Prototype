class_name WingmanKit
extends VoyagerKit
## Wingman, the second seat. Cover Fire answers whoever hurts an ally near him,
## Marker Burst marks an enemy for an ally's next attack, Foil Cloud throws off
## basic attacks from range, Form Up puts him on an ally's wing, and Scramble
## gives every ally a small fighter with a shield and Cover Fire of its own.
## All numbers are in data/wingman.tres. Pictures: visuals/fx_kits/wingman.gd.

## Where he sits on an ally's wing, in the ally's own directions (z is ahead).
const SEAT := Vector3(-1.25, 0.0, -0.55)
## How fast the seat swings round when the ally turns.
const SWING := 7.0
## How far ahead of its ally (m) a fighter reaches to stop a skillshot.
const BLOCK_REACH := 0.6
## The unit meta with the match time an enemy was last hit by Cover Fire.
const COVERED := &"cover_fire_at"
## Bots leave a wing below this share of health when enemies are close.
const BOT_BREAK_HP := 0.25

## Match time Wingman's own Cover Fire is ready again.
var _cover_at := 0.0
## Shots on their way: [target, seconds left].
var _shots := []
## Marker Burst's shots in the air.
var _bursts := []
## Enemies marked by Marker Burst -> match time the mark ends.
var marks := {}
## Allies with a fighter -> {"left", "ready", "blocks"}.
var escorts := {}
## The flight to an ally's wing: seconds done, seconds in all, the side he came
## from, and which way the ally faces, smoothed.
var _flown := 0.0
var _flight := 0.0
var _from := Vector3.ZERO
var _yaw := 0.0
## What visuals/fx_kits/wingman.gd keeps up in the air for him.
var looks := {}
var line = null
## The ring round him that shows Cover Fire's reach, and the match time his own
## last shot was seen. Pictures only: clients never learn _cover_at.
var reach_ring = null
var cover_shown := -INF


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var s := Skillshot.new()
			s.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = c.global_position + Vector3(0, 1.0, 0)
			_bursts.append(s)
		"W":
			var on: Champion = AbilityRunner.ally_target(c, point, a.cast_range)
			var foil := FoilCloud.new()
			foil.kind = "foil"
			foil.radius = a.radius
			foil.safe_range = a.num("safe_range")
			foil.host = on
			foil.place(c, on.global_position, a.duration)
			Relics.on_ally_spell(c)
			CrewPassives.on_buff(c, on, a)
		"E":
			_form_up(a, _wing_for(a, point))
		"R":
			for u in _allies_within(a.radius):
				_shield(u, a, a.duration)
				escorts[u] = {"left": a.duration, "ready": 0.0, "blocks": int(a.num("blocks"))}


func recast(_a: AbilityData, _point: Vector3) -> bool:
	# A nervous second tap right after the first doesn't throw him off.
	if c.carry == null or c.carry.total - c.carry.left < num("E", "hold"):
		return false
	c.carry.finish("leave")
	return true


func playing() -> bool:
	return not escorts.is_empty()


func why_not(a: AbilityData, point: Vector3) -> String:
	if a.key == "E" and _wing_for(a, point) == null:
		return "No allied Voyager in range"
	if a.key == "R" and _allies_within(a.radius).is_empty():
		return "No allied Voyager in range"
	return ""


func _allies_within(reach: float) -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u is Champion and u != c and u.alive and u.team == c.team \
			and not AirlockKit.blocked(c, u) and Game.flat_dist(u.global_position, c.global_position) <= reach + u.radius)


## The ally nearest the cursor whose wing is free, or null.
func _wing_for(a: AbilityData, point: Vector3) -> Champion:
	var best: Champion = null
	var gap := INF
	for u in _allies_within(a.cast_range):
		var d := Game.flat_dist(u.global_position, point)
		if d < gap and u.carry == null and not u.in_stasis() and not u.pad_locked() and not u.at_fountain() and not _wing_taken(u):
			best = u
			gap = d
	return best


## One Wingman to a wing.
static func _wing_taken(u: Champion) -> bool:
	return Carry.riders_of(u).any(func(r): return r.kit is WingmanKit)


func _shield(u: Champion, a: AbilityData, seconds: float) -> void:
	var amount := a.num("shield") + a.num("shield_nrg") * c.ability_power
	AbilityRunner._give_shield(u, AbilityRunner.ally_amount(c, u, amount), seconds, c)
	c.note_ally_shield(u)
	c.note_buffed(u, seconds)
	CrewPassives.on_buff(c, u, a)
	Game.emit_fx("shielded", u, null, {"ability": a, "source": c})


# ----------------------------------------------------------------- Form Up

func _form_up(a: AbilityData, on: Champion) -> void:
	if on == null:
		return
	var away := c.global_position - on.global_position
	_yaw = on.rotation.y
	_from = Vector3(away.x, 0.0, away.z)
	_flown = 0.0
	_flight = _from.distance_to(SEAT.rotated(Vector3.UP, _yaw)) / a.speed
	var k := Carry.start(c, on, Carry.CLING, a.duration + _flight, _seat())
	if k == null:
		return
	k.max_jump = a.num("max_jump")
	k.on_end = _broke_off
	open_recast("E", k.left)


func _broke_off(_why: String) -> void:
	close_recast("E")
	if c.alive:
		moment("e_break", "E", c)


## Where he is now, in the ally's directions: between where he came from and
## the ally's wing, and swinging smoothly with every turn.
func _seat() -> Vector3:
	var w := smoothstep(0.0, 1.0, _flown / _flight) if _flight > 0.0 else 1.0
	return _from.lerp(SEAT.rotated(Vector3.UP, _yaw), w)


func _fly(delta: float) -> void:
	var k := c.carry
	var on: Champion = k.host
	if not is_instance_valid(on) or not on.alive:
		return
	if on.at_fountain():
		k.finish("fountain")
		return
	_yaw = lerp_angle(_yaw, on.rotation.y, 1.0 - exp(-SWING * delta))
	var landing := _flown < _flight and _flown + delta >= _flight
	_flown += delta
	k.seat = _seat().rotated(Vector3.UP, -on.rotation.y)
	var a: AbilityData = c.abilities.E
	if landing or _flight <= 0.0:
		_flight = minf(_flight, _flown)
		if landing:
			_shield(on, a, a.num("shield_time"))
			moment("e_land", "E", on)
	if _flown < _flight:
		return
	if c.attack_target == null:
		c.rotation.y = lerp_angle(c.rotation.y, _yaw, 1.0 - exp(-SWING * delta))
	# Both are topped up every frame, so they end with the ride. A stronger
	# damage cut from someone else is left alone, or this would stretch it.
	var cut := a.num("ally_cut")
	if cut > 0.0 and (on.damage_cut_time <= 0.0 or on.damage_cut <= cut):
		on.apply_damage_cut(cut, 0.2)
	if a.num("ally_speed") > 0.0:
		on.apply_haste(a.num("ally_speed"), 0.0, 0.2)


## True while he is on (or on his way to) an ally's wing.
func on_wing() -> bool:
	return not is_guest() and c.carry != null and c.carry.mode == Carry.CLING


func controlled(what: String) -> void:
	if on_wing():
		c.carry.finish(what)


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	if on_wing() and not is_guest():
		_fly(delta)
	for s in _shots.duplicate():
		s[1] -= delta
		if s[1] <= 0.0:
			_shots.erase(s)
			_hit_with_cover(s[0])
	for u in marks.keys():
		if not is_instance_valid(u) or not u.alive or Game.match_time >= marks[u]:
			marks.erase(u)
	for u in escorts.keys():
		if not is_instance_valid(u) or not u.alive:
			escorts.erase(u)
			continue
		escorts[u].left -= delta
		if escorts[u].left <= 0.0:
			escorts.erase(u)
		elif escorts[u].blocks > 0:
			_guard(u, delta)


func died(_killer) -> void:
	marks.clear()
	escorts.clear()
	_shots.clear()


## Ace Pilots: the fighter flies into the first enemy skillshot about to hit
## its ally.
func _guard(u: Champion, delta: float) -> void:
	for s in Game.world.get_children():
		if not s is Skillshot or s.visual_only or s.team == u.team or s.is_queued_for_deletion():
			continue
		var ahead: Vector3 = s.global_position + s.dir * minf(s.speed * delta * 2.0 + BLOCK_REACH, s.max_range - s._traveled)
		if AbilityRunner._seg_dist(s.global_position, ahead, u.global_position) <= s.width * 0.5 + u.radius:
			escorts[u].blocks -= 1
			moment("block", "R", u, s.global_position)
			s._done()
			return


# -------------------------------------------------------------- Cover Fire

func ally_hit(ally: Champion, by: Champion, _amount: float) -> void:
	if not by.alive or not by.targetable or by.team == c.team or not Game.can_see(c.team, by):
		return
	if Game.match_time < _next_cover(by):
		return
	if not is_guest() and Game.match_time >= _cover_at and _can_shoot() and Game.flat_dist(ally.global_position, c.global_position) <= pnum("reach") + ally.radius \
			and _in_shot(c, by):
		_cover_at = Game.match_time + pnum("every")
		_shoot(c, by)
	elif escorts.has(ally) and Game.match_time >= escorts[ally].ready and _in_shot(ally, by):
		escorts[ally].ready = Game.match_time + pnum("every")
		_shoot(ally, by)


## Cover Fire at `t` without waiting for them to hurt anyone, from `ally`'s wing
## (bond The Empty Wing). It counts against the same limits.
func cover_from_wing(ally: Champion, t: Champion) -> bool:
	if not on_wing() or c.carry.host != ally or _flown < _flight or not t.targetable or not Game.can_see(c.team, t) \
			or Game.match_time < maxf(_cover_at, _next_cover(t)) or not _can_shoot() or not _in_shot(c, t):
		return false
	_cover_at = Game.match_time + pnum("every")
	_shoot(c, t)
	return true


func _can_shoot() -> bool:
	return not (c.is_stunned() or c.in_stasis() or c.knocked or c.is_frightened() or c.pad_locked())


func _in_shot(from: Champion, t: Champion) -> bool:
	return Game.flat_dist(from.global_position, t.global_position) <= pnum("range") + t.radius


## When Cover Fire may hit `t` again, whoever fires it.
func _next_cover(t: Champion) -> float:
	var last: float = t.get_meta(COVERED, -INF)
	# A stamp from an earlier match lies in the future.
	return last + pnum("gap") if last <= Game.match_time else -INF


func _shoot(from: Champion, t: Champion) -> void:
	t.set_meta(COVERED, Game.match_time)
	_shots.append([t, pnum("flight")])
	moment("passive", "passive", t, Vector3.INF, {"px": from.global_position.x, "pz": from.global_position.z, "n": 0 if from == c else 1})


func _hit_with_cover(t) -> void:
	if is_instance_valid(t) and t.alive and t.targetable:
		t.take_damage_as(passive(), pnum("damage") + pnum("nrg") * c.ability_power, c, Unit.DMG_ENERGY)


# ------------------------------------------------------------ Marker Burst

func ability_hit(t) -> void:
	if not (t is Unit) or not t.alive or t.team == c.team or t.is_structure:
		return
	# Only the burst itself marks, not an item that hits like an ability.
	_bursts = _bursts.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())
	if _bursts.any(func(s): return Game.flat_dist(s.global_position, t.global_position) <= s.width * 0.5 + t.radius + 0.5):
		marks[t] = Game.match_time + num("Q", "mark_time")


## An ally's basic attack landed: a mark pays out, once.
func ally_attack_landed(ally: Champion, t, amount: float) -> void:
	if amount <= 0.0 or not marks.has(t):
		return
	marks.erase(t)
	ally.apply_haste(num("Q", "ally_speed"), 0.0, num("Q", "ally_speed_time"))
	moment("paid", "Q", t)
	if t.alive:
		var a: AbilityData = c.abilities.Q
		t.take_damage_as(a, a.num("ally_bonus") + a.num("ally_nrg") * c.ability_power, ally, Unit.DMG_ENERGY)


# -------------------------------------------------------------- Foil Cloud

static func make_zone(_kind: String) -> KitZone:
	return FoilCloud.new()


class FoilCloud extends KitZone:
	## Attackers closer than this (m) see through the foil.
	var safe_range := 3.0
	var _look: Node3D

	func throws_off(by, target) -> bool:
		if not (target is Champion) or target.team != team or by.team == team or by.is_structure or not holds(target) \
				or Game.flat_dist(by.global_position, target.global_position) <= safe_range + target.radius:
			return false
		if is_instance_valid(caster) and caster.kit != null:
			caster.kit.moment("miss", "W", target)
		return true

	func present(delta: float) -> void:
		if _look == null and not AbilityFx.enabled():
			return
		# Drawn in the skin he wears.
		var fx := FxKit.script_for(FxCatalog.recipe("wingman:W", "", self))
		if _look == null:
			_look = fx.foil(self)
		if _look != null:
			fx.turn_foil(self, _look, delta)
		SkinKit.painting = null


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	# Badly hurt with enemies on top of them: he leaves the wing and runs.
	if on_wing() and c.hp < c.max_hp * BOT_BREAK_HP and ai._enemy_champion_near(c, 4.0) and c.can_cast("E"):
		return c.cast("E", c.global_position)
	return false


func bot(ai, _hp_ratio: float) -> bool:
	if c.can_cast("R") and _bot_scramble():
		return c.cast("R", c.global_position)
	if c.can_cast("W"):
		var on = _bot_foil_target()
		if on != null:
			return c.cast("W", on.global_position)
	if c.can_cast("E") and not on_wing():
		var leader = _bot_leader()
		if leader != null:
			return c.cast("E", leader.global_position)
	if c.can_cast("Q") and ai._enemy_valid() and ai.enemy.is_champion:
		var a: AbilityData = c.abilities.Q
		var d := Game.flat_dist(c.global_position, ai.enemy.global_position)
		if d <= a.cast_range and _clear_line(ai.enemy, a):
			return c.cast("Q", ai._predict(d / a.speed))
	return false


## Three Voyagers of his team, him included, close to a group of enemies.
func _bot_scramble() -> bool:
	var near := func(u): return Game.visible_enemies_of(c.team).filter(func(e): return e.is_champion and Game.flat_dist(e.global_position, u.global_position) <= 10.0).size() >= 2
	return near.call(c) and _allies_within(c.abilities.R.radius).filter(near).size() >= 2


## An ally in range that two or more ranged enemies are attacking.
func _bot_foil_target():
	var a: AbilityData = c.abilities.W
	for u in [c] + _allies_within(a.cast_range):
		var shooters := 0
		for e in Game.visible_enemies_of(c.team):
			if e.is_champion and e.attack_target == u and e.projectile_speed > 0.0 \
					and Game.flat_dist(e.global_position, u.global_position) > a.num("safe_range") + u.radius:
				shooters += 1
		if shooters >= 2:
			return u
	return null


## The allied Marksman or Mage with the most gold that he can reach.
func _bot_leader():
	var a: AbilityData = c.abilities.E
	var best = null
	var most := -1.0
	for u in _allies_within(a.cast_range):
		if not u.data.champion_class in ["Marksman", "Mage"] or _wing_for(a, u.global_position) != u:
			continue
		var worth: float = u.stats.gold_earned if u.stats != null else 0.0
		if worth > most:
			most = worth
			best = u
	return best


## No minion or monster in the way of Marker Burst.
func _clear_line(t: Champion, a: AbilityData) -> bool:
	var from := c.global_position
	var far := Game.flat_dist(from, t.global_position)
	for u in Game.visible_enemies_of(c.team):
		if u != t and not u.is_structure and not u.is_ward and Game.flat_dist(from, u.global_position) < far \
				and AbilityRunner._seg_dist(from, t.global_position, u.global_position) <= a.width * 0.5 + u.radius:
			return false
	return true


# -------------------------------------------------------- shown on clients

func public_state(team: int, id_of: Callable) -> Dictionary:
	var out := {}
	var on_marks := []
	for u in marks:
		if is_instance_valid(u) and (team < 0 or Game.can_see(team, u)):
			on_marks.append([id_of.call(u), snappedf(marks[u] - Game.match_time, 0.1)])
	var fighters := []
	for u in escorts:
		if is_instance_valid(u) and (team < 0 or Game.can_see(team, u)):
			fighters.append([id_of.call(u), snappedf(escorts[u].left, 0.1), escorts[u].blocks])
	if not on_marks.is_empty():
		out["m"] = on_marks
	if not fighters.is_empty():
		out["f"] = fighters
	return out


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	marks.clear()
	for row in state.get("m", []):
		var u = unit_of.call(row[0])
		if u != null:
			marks[u] = Game.match_time + row[1]
	escorts.clear()
	for row in state.get("f", []):
		var u = unit_of.call(row[0])
		if u != null:
			escorts[u] = {"left": row[1], "ready": 0.0, "blocks": row[2]}


func present(delta: float) -> void:
	if AbilityFx.enabled():
		FxKit.script_for(FxCatalog.recipe("wingman:R", "", c)).present(self, delta)
		SkinKit.painting = null
