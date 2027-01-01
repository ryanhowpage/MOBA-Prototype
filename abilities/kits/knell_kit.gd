class_name KnellKit
extends VoyagerKit
## Knell, the Bell Keeper. Allies who fall near her leave a light (Light Left
## On); she rings them back to life over it (Call Back). Toll is a ring of sound
## that spreads out from her, Candle a small flame allies are safer beside.
## Carry Them is a shield that lasts for as long as whoever wears it stands in
## one of those lights. Numbers: data/knell.tres.

## How close to the cursor a light has to be for Call Back to mean it, and not
## the living ally standing a little farther away.
const PICK := 3.0
## Strokes of the bell in one Call Back; each sounds louder than the last.
const STROKES := 5

## Seconds of ringing left (0: she isn't ringing), out of how many.
var ring_left := 0.0
var ring_total := 1.0
var _over: Light = null
var _ringing: AbilityData = null
var _strokes := 0
## When each ally may be called back again (match time).
var _again := {}
## Second Toll: when it rings, and the Toll it repeats.
var _echo_at := INF
var _echo: AbilityData = null
## Carry Them: ally -> Held (on clients too, for the picture).
var held := {}


## One ally under Carry Them.
class Held:
	var a: AbilityData
	## What is left of her shield, and what it was.
	var own := 0.0
	var full := 1.0
	## When it ends even in the light (match time).
	var ends := 0.0
	## When the shield they already had would have ended.
	var older := 0.0
	var lit := false


func is_ringing() -> bool:
	return ring_left > 0.0


func playing() -> bool:
	return is_ringing()


func move_locked() -> bool:
	return is_ringing()


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	match a.key:
		"Q":
			_toll(a, 1.0)
			if a.num("echo") > 0.0:
				_echo = a
				_echo_at = Game.match_time + a.num("echo_delay")
		"W":
			_set_candle(a, point)
		"E":
			_carry(a, point)
		"R":
			var at := light_at(point)
			if at != null:
				_start_ringing(a, at)
			else:
				_ring_for_the_living(a, point)


func why_not(a: AbilityData, point: Vector3) -> String:
	if a.key != "R":
		return ""
	var at := light_at(point)
	if at == null:
		return ""
	if Game.flat_dist(c.global_position, at.global_position) > a.cast_range:
		return "Too far from the light"
	if at.rested:
		return "Called back too recently"
	return ""


func _toll(a: AbilityData, share: float) -> void:
	var z := Ring.new()
	z.kind = "toll"
	z.radius = a.radius
	z.toll = a.duplicate()
	z.toll.zone_radius = a.radius  # spell drain counts it as an area hit
	z.damage = AbilityRunner.scaled_damage(c, a) * share
	z.heal = (a.num("heal") + a.num("heal_nrg") * c.ability_power) * share
	z.info = {"share": share}
	z.place(c, c.global_position, a.radius / maxf(a.num("ring_speed"), 0.1))


func _set_candle(a: AbilityData, point: Vector3) -> void:
	var to := point - c.global_position
	to.y = 0.0
	var at := Game.clamp_near(c.global_position, c.global_position + to.limit_length(a.cast_range))
	var z := Candle.new()
	z.kind = "candle"
	z.info = {"r": a.radius}
	z.cut = a.num("cut")
	z.warmth = a.num("warmth")
	z.place(c, at, a.duration, int(a.num("hits")))


# -------------------------------------------------------------- Carry Them

func _carry(a: AbilityData, point: Vector3) -> void:
	var main = AbilityRunner.ally_target(c, point, a.cast_range)
	LoreBondsA.buff_target(c, main, a)
	LoreBondsT.patched(c, main, a)
	var who := AbilityRunner.ally_recipients(c, main, a)
	who.append_array(CrewPassives.broadcast_allies(c, who))
	for u in who:
		_shed(u)
		var before: float = u.shield
		var h := Held.new()
		h.older = Game.match_time + (u.shield_time if before > 0.0 else 0.0)
		AbilityRunner._give_shield(u, AbilityRunner.ally_amount(c, u, AbilityRunner.scaled_damage(c, a)), a.duration, c)
		h.a = a
		h.own = u.shield - before
		h.full = maxf(h.own, 1.0)
		h.ends = Game.match_time + a.duration
		h.lit = in_light(u, a.num("light"))
		if h.own > 0.0:
			held[u] = h
		c.note_ally_shield(u)
		c.note_buffed(u, a.duration)
		AbilityRunner._ally_extras(u, a)
		CrewPassives.on_buff(c, u, a)
		Game.emit_fx("buffed", u, null, {"ability": a, "source": c})


## True beside her Candle, or within `near` of a light an ally left.
func in_light(u, near: float) -> bool:
	return lit_at(u.global_position, u.radius, near)


func lit_at(at: Vector3, r: float, near: float) -> bool:
	for z in lights():
		if Game.flat_dist(at, z.global_position) <= near + r:
			return true
	for k in Game.units:
		if is_instance_valid(k) and k is Candle and k.alive and k.owner_champ == c and Game.flat_dist(at, k.global_position) <= k.reach() + r:
			return true
	return false


## Her shields fade on everyone who stands in the dark.
func _tick_held(delta: float) -> void:
	for u in held.keys():
		if not is_instance_valid(u) or not u.alive:
			held.erase(u)
			continue
		var h: Held = held[u]
		# What enemies broke is gone; another shield on top isn't hers.
		h.own = minf(h.own, maxf(0.0, u.shield - u.rescue_shield))
		h.lit = in_light(u, h.a.num("light"))
		if not h.lit:
			var gone := minf(h.own, h.full / maxf(h.a.num("fade"), 0.01) * delta)
			h.own -= gone
			u.shield -= gone
		if h.own <= 0.001 or Game.match_time >= h.ends:
			_shed(u)


## Her part of the shield on `u` ends. What they had before it runs out when it
## would have.
func _shed(u) -> void:
	var h: Held = held.get(u)
	if h == null:
		return
	held.erase(u)
	u.shield = maxf(0.0, u.shield - h.own)
	# A longer time than hers came with another shield, given since.
	if u.shield_time > 0.0 and u.shield_time <= h.ends - Game.match_time + 0.1:
		u.shield_time = maxf(0.001, h.older - Game.match_time)


# --------------------------------------------------------------- Call Back

## The light Call Back means when the cursor is on `point`: the nearest one
## within PICK of it, unless a living ally in reach is nearer. With only
## herself to heal, any light in reach comes first.
func light_at(point: Vector3) -> Light:
	var best: Light = null
	var best_d := INF
	for z in lights():
		var d := Game.flat_dist(z.global_position, point)
		if d < best_d:
			best = z
			best_d = d
	if best == null:
		return null
	var reach: float = ult().cast_range
	var ally = AbilityRunner.ally_target(c, point, reach)
	if ally == c:
		return best if best_d <= PICK or Game.flat_dist(c.global_position, best.global_position) <= reach else null
	return best if best_d <= PICK and best_d <= Game.flat_dist(ally.global_position, point) else null


## Her lights that still burn, on the server and on clients. Wiretap leaves its
## own while it holds this recording.
func lights() -> Array:
	return KitZone.active.filter(func(z): return z is Light and z.team == c.team and z.caster == c and not z.is_queued_for_deletion())


func _start_ringing(a: AbilityData, at: Light) -> void:
	c.stop_motion()
	c.cancel_attack()
	ring_total = maxf(a.num("ring"), 0.1)
	ring_left = ring_total
	_ringing = a
	_over = at
	_strokes = 0
	c.face_point(at.global_position)


func _ring_for_the_living(a: AbilityData, point: Vector3) -> void:
	var t = AbilityRunner.ally_target(c, point, a.cast_range)
	t.heal(AbilityRunner.ally_amount(c, t, a.num("heal") + a.num("heal_nrg") * c.ability_power), c)
	Relics.on_support(c, t, "heal")
	Game.emit_fx("buffed", t, null, {"ability": a, "source": c})
	if not is_guest():
		c.refund_cooldown_share(a, 1.0 - a.num("heal_cooldown"))


func _ring_on(delta: float) -> void:
	if c.is_stunned() or c.is_silenced() or not is_instance_valid(_over) or _over.is_queued_for_deletion() or not _over.waiting():
		_stop_ringing()
		return
	ring_left = maxf(0.0, ring_left - delta)
	_over.rung = 1.0 - ring_left / ring_total
	# The strokes are spread so that the last one lands as the ally stands up.
	while _strokes < STROKES - 1 and _over.rung >= float(_strokes) / (STROKES - 1):
		_strokes += 1
		moment("stroke%d" % _strokes, "R", null, _over.global_position, {"n": _strokes, "dur": ring_total / (STROKES - 1)})
	if ring_left <= 0.0:
		_call_back()


func _call_back() -> void:
	var a := _ringing
	var at := _over
	var who: Champion = at.fallen
	_over = null
	_ringing = null
	who.revive_at(at.global_position, a.num("health"), a.num("mana"), a.num("safe"))
	who.worth_share = a.num("worth")
	who.worth_until = Game.match_time + a.num("worth_seconds")
	if a.num("boost") > 0.0:
		who.apply_damage_boost(a.num("boost"), a.num("boost_seconds"))
	_again[who] = Game.match_time + a.num("again")
	Relics.on_support(c, who, "heal")
	moment("stroke%d" % STROKES, "R", who, at.global_position, {"n": STROKES})
	at.finish()


## The bell is stopped, or there is nobody left to ring for: part of the
## cooldown comes back.
func _stop_ringing() -> void:
	if _ringing == null:
		return
	ring_left = 0.0
	if not is_guest():
		c.refund_cooldown_share(_ringing, _ringing.num("refund"))
	if is_instance_valid(_over):
		_over.rung = 0.0
		moment("broken", "R", null, _over.global_position)
	_ringing = null
	_over = null


func controlled(what: String) -> void:
	# A root holds her where she already stands.
	if what != "root":
		_stop_ringing()


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	_tick_held(delta)
	if not c.alive:
		return
	if is_ringing():
		_ring_on(delta)
	if Game.match_time >= _echo_at:
		_echo_at = INF
		moment("echo", "Q", c)
		_toll(_echo, _echo.num("echo"))


func died(_killer) -> void:
	_stop_ringing()
	_echo_at = INF


## Light Left On: an ally falls near her.
func unit_died(u, _killer, _by_us: bool) -> void:
	if not c.alive or not u is Champion or u.team != c.team or Game.game_over or Game.is_eliminated(c.team):
		return
	if Game.flat_dist(u.global_position, c.global_position) > pnum("near"):
		return
	for old in lights():
		if old.fallen == u:
			old.finish()
	var z := Light.new()
	z.kind = "light"
	z.kit_id = id()
	# Touching a light is Knell's own; for a guest it only marks the spot.
	z.touched = is_guest()
	z.radius = pnum("touch")
	z.fallen = u
	z.always_seen = true
	z.rested = Game.match_time < _again.get(u, 0.0)
	z.place(c, u.global_position, pnum("seconds"))


## She stepped into the light over `z.fallen`.
func touch(z: Light) -> void:
	var u: Champion = z.fallen
	u.respawn_left = maxf(0.05, u.respawn_left - z.wait * pnum("sooner"))
	c.mana = minf(c.max_mana, c.mana + pnum("mana"))
	moment("touch", "passive", c, z.global_position)


# -------------------------------------------------------------------- bots

func bot_urgent(_ai) -> bool:
	return is_ringing()


func bot(ai, hp_ratio: float) -> bool:
	return _bot_call_back(ai) or _bot_candle() or _bot_carry(ai) or _bot_toll(ai, hp_ratio) or _bot_heal(ai) or _bot_touch(ai, hp_ratio)


## Rings when nobody can stop her (no enemy Voyager within 8 m of the light) or
## two allies hold the spot, and walks there first when it can still make it.
func _bot_call_back(ai) -> bool:
	if not c.can_cast("R"):
		return false
	var a: AbilityData = c.abilities.R
	for z in lights():
		var at: Vector3 = z.global_position
		if z.rested or z.fallen.respawn_left < a.num("ring") + 1.0:
			continue
		if ai._enemy_champion_count_near(at, 8.0) > 0 and _allies_near(at, 3.0) < 2:
			continue
		var way := Game.flat_dist(c.global_position, at) - a.cast_range
		if way <= 0.0:
			return c.cast("R", at)
		if way / maxf(c.current_move_speed(), 0.1) < z.left - 0.3 and _safe_to_walk(ai, at):
			c.order_move(at)
			return true
	return false


func _bot_touch(ai, hp_ratio: float) -> bool:
	if hp_ratio < 0.3:
		return false
	for z in lights():
		var way := Game.flat_dist(c.global_position, z.global_position)
		if not z.touched and way <= 12.0 and way / maxf(c.current_move_speed(), 0.1) < z.left and _safe_to_walk(ai, z.global_position):
			c.order_move(z.global_position)
			return true
	return false


## Never into three or more enemies for a light.
func _safe_to_walk(ai, at: Vector3) -> bool:
	return ai._enemy_champion_count_near(at, 8.0) < 3 and not ai._in_enemy_tower_range(at, 0.5)


func _bot_candle() -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities.W
	var best := Vector3.INF
	var most := 0
	for u in _allies():
		if Game.flat_dist(u.global_position, c.global_position) > a.cast_range or not _in_a_fight(u):
			continue
		var n := _allies_near(u.global_position, a.radius)
		if n > most:
			most = n
			best = u.global_position
	return most > 0 and c.cast("W", best)


## Shields an ally under fire: first one standing in a light, then one with a
## light within reach of a short run, then whoever needs it most.
func _bot_carry(ai) -> bool:
	if not c.can_cast("E"):
		return false
	var a: AbilityData = c.abilities.E
	var near := a.num("light")
	for more in [0.0, c.move_speed * a.num("fade") * 0.6]:
		var best: Champion = null
		for u in _allies():
			if Game.flat_dist(u.global_position, c.global_position) <= a.cast_range + u.radius and (best == null or u.hp / u.max_hp < best.hp / best.max_hp) \
					and u.hp < u.max_hp * 0.85 and ai._under_fire(u) and lit_at(u.global_position, u.radius + more, near):
				best = u
		if best != null:
			return c.cast("E", best.global_position)
	var any = ai._ally_shield_pick(a)
	return any != null and c.cast("E", any.global_position)


func _bot_toll(ai, hp_ratio: float) -> bool:
	if not c.can_cast("Q"):
		return false
	var reach: float = c.abilities.Q.radius - 0.5
	var hurt := 1 if hp_ratio < 0.7 else 0
	for u in _allies():
		if u != c and u.hp < u.max_hp * 0.8 and Game.flat_dist(u.global_position, c.global_position) <= reach:
			hurt += 1
	var foes: int = ai._enemy_champion_count_near(c.global_position, reach)
	return (foes > 0 or (hurt > 0 and c.mana > c.max_mana * 0.4) or hurt > 1) and c.cast("Q", c.global_position)


## With nobody to call back, the bell saves someone about to fall.
func _bot_heal(ai) -> bool:
	if not c.can_cast("R") or not lights().is_empty():
		return false
	for u in _allies():
		if u.hp < u.max_hp * 0.25 and Game.flat_dist(u.global_position, c.global_position) <= c.abilities.R.cast_range and ai._enemy_champion_near(u, 7.0):
			return c.cast("R", u.global_position)
	return false


func _allies() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u is Champion and u.alive and u.team == c.team)


func _allies_near(at: Vector3, r: float) -> int:
	return _allies().filter(func(u): return Game.flat_dist(u.global_position, at) <= r + u.radius).size()


func _in_a_fight(u: Champion) -> bool:
	return u.last_hit_by != null and is_instance_valid(u.last_hit_by) and u.last_hit_by.is_champion and Game.match_time - u.last_hit_at < 1.5


# -------------------------------------------------------- shown on clients

func public_state(team: int, id_of: Callable) -> Dictionary:
	var out := {"l": snappedf(ring_left, 0.01), "t": ring_total} if is_ringing() else {}
	var row := []
	for u in held:
		if is_instance_valid(u) and (team < 0 or u.team == team or Game.can_see(team, u)):
			row.append_array([id_of.call(u), snappedf(held[u].own / held[u].full, 0.02), int(held[u].lit)])
	if not row.is_empty():
		out["h"] = row
	return out


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	ring_left = state.get("l", 0.0)
	ring_total = state.get("t", 1.0)
	var row: Array = state.get("h", [])
	held.clear()
	for i in range(0, row.size(), 3):
		var u = unit_of.call(row[i])
		if u != null:
			var h := Held.new()
			h.own = row[i + 1]
			h.lit = row[i + 2] == 1
			held[u] = h


func present(delta: float) -> void:
	if c.model != null and "ringing" in c.model:
		c.model.ringing = is_ringing()
	KnellFx.carried(self, delta)


static func make_zone(what: String) -> KitZone:
	match what:
		"light":
			return Light.new()
	return Ring.new()


static func make_prop(_what: String) -> KitProp:
	return Candle.new()


# ----------------------------------------------------- things on the ground

## The light over a fallen ally. Both teams see it, and the ring around it
## while Knell rings.
class Light extends KitZone:
	## Who fell here.
	var fallen: Champion = null
	## Their whole respawn time.
	var wait := 0.0
	## Knell has touched it. It stays for Call Back.
	var touched := false
	## Its ally was called back too recently to be called again.
	var rested := false
	## How far along the ringing is, 0 to 1.
	var rung := 0.0

	## Still dead, and still waiting for the fountain.
	func waiting() -> bool:
		return is_instance_valid(fallen) and not fallen.alive and fallen.respawn_left > 0.0

	func simulate(delta: float) -> void:
		if not waiting():
			finish()
			return
		if wait <= 0.0:
			wait = fallen.respawn_left
		if rung > 0.0:
			# It doesn't go out under the bell.
			left = maxf(left, delta + 0.1)
		if not is_instance_valid(caster):
			return
		if not touched and caster.alive and holds(caster):
			touched = true
			kit().touch(self)
		rested = Game.match_time < kit()._again.get(fallen, 0.0)

	func describe(viewer: int, id_of: Callable) -> Array:
		info = {"w": id_of.call(fallen) if is_instance_valid(fallen) else 0, "t": touched, "s": rested, "r": snappedf(rung, 0.01)}
		return super.describe(viewer, id_of)

	func sync(row: Array, unit_of: Callable) -> void:
		super.sync(row, unit_of)
		fallen = unit_of.call(info.w)
		touched = info.t
		rested = info.s
		rung = info.r

	func present(delta: float) -> void:
		KnellFx.light(self, delta)


## Toll's ring of sound, spreading to `radius` and reaching everyone once.
class Ring extends KitZone:
	var toll: AbilityData
	var damage := 0.0
	var heal := 0.0
	var _reached := {}

	## How far the sound has come.
	func front() -> float:
		return radius * clampf(1.0 - left / maxf(total, 0.01), 0.0, 1.0)

	func simulate(_delta: float) -> void:
		var out := front()
		for u in Game.units.duplicate():
			if not is_instance_valid(u) or not u.alive or _reached.has(u) or Game.flat_dist(global_position, u.global_position) > out + u.radius:
				continue
			if u.team == team:
				if u.is_champion:
					_reached[u] = true
					u.heal(AbilityRunner.ally_amount(caster, u, heal), caster)
					Relics.on_support(caster, u, "heal")
					Game.emit_fx("buffed", u, null, {"ability": toll, "source": caster})
			elif u.targetable and not AirlockKit.blocked(null, u):
				_reached[u] = true
				AbilityRunner.hit(caster, u, damage, toll)

	func present(delta: float) -> void:
		KnellFx.toll(self, delta)


## Allies beside it take less damage. Enemy Voyagers put it out with basic
## attacks.
class Candle extends KitProp:
	const TICK := 0.25
	var cut := 0.0
	var warmth := 0.0
	var _next := 0.0

	func _init() -> void:
		unit_name = "Candle"

	## How far its light reaches.
	func reach() -> float:
		return info.get("r", 3.0)

	func simulate(delta: float) -> void:
		_next -= delta
		if _next > 0.0:
			return
		_next += TICK
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u.is_champion and u.team == team and Game.flat_dist(global_position, u.global_position) <= reach() + u.radius:
				u.apply_damage_cut(cut, TICK + 0.15)
				if warmth > 0.0:
					u.heal(u.max_hp * warmth * TICK, owner_champ if is_instance_valid(owner_champ) else null)

	func ended(killer) -> void:
		if is_instance_valid(owner_champ):
			owner_champ.kit.moment("snuffed" if killer != null else "burnt_out", "W", null, global_position)

	func build() -> void:
		add_child(KnellFx.candle_model())

	func present(delta: float) -> void:
		KnellFx.candle(self, delta)
