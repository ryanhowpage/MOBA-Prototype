class_name TorporKit
extends VoyagerKit
## Torpor, The Winter Moth. Her attacks and abilities leave dust on enemy
## Voyagers; the third dust slows them and a second later they fall asleep.
## Wingbeat (Q) is a plain cone. Cocoon (W) is a shield that heals for part of
## what is left of it. Drift (E) dusts whoever she glides over. Long Winter (R)
## is snow that puts to sleep everyone who stays in it.

## Dust on enemy Voyagers: unit -> {n, until}.
var dust := {}
## Fully dusted, slowed, about to fall asleep: unit -> match time it happens.
var drowsy := {}
## Match time until which a unit takes no more dust.
var rested := {}
## Cocoons holding: ally -> {left, until, mend}.
var cocoons := {}
## Everyone this glide already dusted. Null when she isn't gliding.
var glide = null

## Clients: unit -> [dusts, seconds left], from apply_public.
var _shown := {}
## unit -> the dust drawn on it.
var _drawn := {}


# --------------------------------------------------------------- Wing Dust

func attack_landed(t, amount: float) -> void:
	if amount > 0.0:
		add_dust(t)


func ability_hit(t) -> void:
	add_dust(t)
	# A second dust only where it can still count: not on someone who just took
	# the last one, or whose last one has to wait.
	var full := int(pnum("hits"))
	if dust.has(t) and (int(dust[t].n) < full - 1 or t.sleep_immune_until <= Game.match_time + pnum("slow_time")) and LoreBondsT.second_dust(c, t):
		add_dust(t)


func add_dust(t) -> void:
	if not is_instance_valid(t) or not t.is_champion or not t.alive or t.team == c.team:
		return
	var now := Game.match_time
	if now < rested.get(t, 0.0) or drowsy.has(t):
		return
	var full := int(pnum("hits"))
	var n := 1 + (int(dust[t].n) if dust.has(t) and dust[t].until > now else 0)
	var nap := pnum("slow_time")
	# Still rested from the last sleep: the last dust waits until it can work.
	if n >= full and t.sleep_immune_until > now + nap:
		n = full - 1
	if n < full:
		dust[t] = {"n": n, "until": now + pnum("lasts")}
		return
	dust.erase(t)
	rested[t] = now + pnum("rest")
	drowsy[t] = now + nap
	t.apply_slow(pnum("slow"), nap)
	moment("passive", "passive", t)


func _tick_dust() -> void:
	var now := Game.match_time
	for t in dust.keys():
		if not is_instance_valid(t) or not t.alive or dust[t].until <= now:
			dust.erase(t)
	for t in rested.keys():
		if not is_instance_valid(t) or rested[t] <= now:
			rested.erase(t)
	for t in drowsy.keys():
		if not is_instance_valid(t) or not t.alive:
			drowsy.erase(t)
		elif drowsy[t] <= now:
			drowsy.erase(t)
			t.apply_sleep(c, pnum("sleep"), _woke.bind("passive"))


## The hit that woke `t` deals more. `key`: whose sleep it was.
func _woke(t, _by, key: String) -> void:
	if not is_instance_valid(t) or not t.alive:
		return
	var amount := 0.0
	if key == "R":
		amount = num("R", "wake") + num("R", "wake_ratio") * c.ability_power
	else:
		amount = pnum("wake") + pnum("wake_ratio") * c.ability_power
	moment("wake", key, t)
	var was = Unit.pending_source
	Unit.pending_source = ult() if key == "R" else c.data.passive
	t.take_damage(amount, c, Unit.DMG_ENERGY)
	Unit.pending_source = was


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"W":
			_cocoon(a, point)
		"E":
			_drift(a, point)
		"R":
			var at := point
			if Game.flat_dist(c.global_position, point) > a.cast_range:
				at = c.global_position + dir * a.cast_range
			var z := SnowZone.new()
			z.kind = "snow"
			z.kit_id = id()
			z.radius = a.radius
			z.delay = a.delay
			z.rules = a
			z.place(c, at, a.delay + a.duration)


func _cocoon(a: AbilityData, point: Vector3) -> void:
	var first = CrewPassives.prefer_link(c, AbilityRunner.ally_target(c, point, a.cast_range), a)
	LoreBondsA.buff_target(c, first, a)
	var targets: Array = [first]
	targets.append_array(CrewPassives.broadcast_allies(c, targets))
	for u in targets:
		var amount: float = AbilityRunner.ally_amount(c, u, AbilityRunner.scaled_damage(c, a))
		AbilityRunner._give_shield(u, amount, a.duration, c)
		c.note_ally_shield(u)
		c.note_buffed(u, a.duration)
		CrewPassives.on_buff(c, u, a)
		Game.emit_fx("buffed", u, null, {"ability": a, "source": c})
		if u.shield > 0.0:
			cocoons[u] = {"left": minf(u.shield, amount), "until": Game.match_time + a.duration, "mend": a.num("mend")}


## The cocoon's own share is what its unit's shield holds, never more than it
## had: later shields from others don't raise what it heals.
func _tick_cocoons() -> void:
	for u in cocoons.keys():
		if not is_instance_valid(u) or not u.alive:
			cocoons.erase(u)
			continue
		var it: Dictionary = cocoons[u]
		if Game.match_time >= it.until - 0.001:
			cocoons.erase(u)
			u.heal(it.left * it.mend, c)
			Relics.on_support(c, u, "heal")
			moment("w_mend", "W", u)
		elif u.shield > 0.0:
			it.left = minf(it.left, u.shield)
		elif it.until - Game.match_time > 0.05:
			cocoons.erase(u)
			moment("w_break", "W", u)


func _drift(a: AbilityData, point: Vector3) -> void:
	glide = {}
	c.start_dash(AbilityRunner.forward_dash(c, a, point), a.speed, _landed.bind(a))
	moment("glide", "E", c)


func _landed(a: AbilityData) -> void:
	if glide == null:
		glide = {}
	_dust_below()
	glide = null
	var best = null
	var best_d := INF
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == c.team) or u == c:
			continue
		var d: float = Game.flat_dist(u.global_position, c.global_position)
		if d <= a.radius + u.radius and d < best_d:
			best = u
			best_d = d
	if best == null:
		return
	best.apply_haste(a.move_speed_pct, 0.0, a.duration)
	c.note_buffed(best, a.duration)
	CrewPassives.on_buff(c, best, a)
	Game.emit_fx("buffed", best, null, {"ability": a, "source": c})


func _dust_below() -> void:
	var reach := num("E", "reach") + c.radius
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u.is_champion and u.alive and u.targetable and u.team != c.team and not glide.has(u) \
				and Game.flat_dist(u.global_position, c.global_position) <= reach + u.radius:
			glide[u] = true
			add_dust(u)
			moment("dust", "E", u)


# -------------------------------------------------------------- simulation

func tick(_delta: float) -> void:
	if glide != null:
		if c.alive and c.dashing:
			_dust_below()
		else:
			glide = null
	_tick_dust()
	_tick_cocoons()


func died(_killer) -> void:
	glide = null


# -------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	if c.can_cast("W"):
		var friend = ai._ally_shield_pick(c.abilities["W"])
		if friend != null and c.cast("W", friend.global_position):
			return true
	var foes: Array = ai._visible_enemies().filter(func(e): return e.is_champion and e.alive and e.targetable)
	if foes.is_empty():
		return false
	if c.can_cast("R") and _bot_winter(foes):
		return true
	if c.can_cast("Q"):
		var t = _bot_gust_target(foes)
		if t != null and c.cast("Q", t.global_position):
			return true
	return c.can_cast("E") and _bot_drift(foes, hp_ratio)


## Long Winter where the most enemies who can't walk out of it stand: slowed,
## stunned or rooted ones count double.
func _bot_winter(foes: Array) -> bool:
	var a: AbilityData = c.abilities["R"]
	var best = null
	var best_score := 0
	for t in foes:
		if Game.flat_dist(t.global_position, c.global_position) > a.cast_range:
			continue
		var held := false
		var score := 0
		for e in foes:
			if Game.flat_dist(t.global_position, e.global_position) > a.radius - 0.5:
				continue
			var stuck: bool = e.is_stunned() or e.is_rooted() or e.is_slowed() or drowsy.has(e)
			held = held or stuck
			score += 2 if stuck else 1
		if (held or score >= 3) and score > best_score:
			best_score = score
			best = t
	return best_score >= 2 and c.cast("R", best.global_position)


## Wingbeat goes to whoever is closest to an allied Marksman, or else to the
## closest enemy. A sleeper is left alone until just before they would wake
## anyway: then the gust pays the bonus for waking them.
func _bot_gust_target(foes: Array):
	var a: AbilityData = c.abilities["Q"]
	var guard = c
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and u.alive and u.team == c.team and u.data.champion_class == "Marksman" \
				and Game.flat_dist(u.global_position, c.global_position) <= a.cast_range + 4.0:
			guard = u
	var best = null
	var best_d := INF
	for e in foes:
		if e.sleep_time > 0.35 or Game.flat_dist(e.global_position, c.global_position) > a.cast_range - 0.5:
			continue
		var d: float = Game.flat_dist(e.global_position, guard.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## Drift away from a diver when hurt, or over an enemy whose last dust it is.
func _bot_drift(foes: Array, hp_ratio: float) -> bool:
	var a: AbilityData = c.abilities["E"]
	var here: Vector3 = c.global_position
	for e in foes:
		var d: float = Game.flat_dist(e.global_position, here)
		if hp_ratio < 0.45 and d < 3.5:
			var away: Vector3 = e.global_position.direction_to(here)
			away.y = 0.0
			return c.cast("E", Game.clamp_to_map(here + away.normalized() * a.cast_range))
		if hp_ratio > 0.6 and foes.size() == 1 and d < a.cast_range - 1.0 and dust.has(e) and int(dust[e].n) == int(pnum("hits")) - 1 and not e.is_asleep():
			return c.cast("E", here + here.direction_to(e.global_position) * (d + 1.0))
	return false


# -------------------------------------------------------- shown on clients

## How many dusts each enemy this viewer sees carries, and how long they last.
## A full set (about to fall asleep) counts as the full number.
func marks(team := -1) -> Dictionary:
	if c.puppet:
		return _shown
	var out := {}
	for t in dust:
		if is_instance_valid(t) and (team < 0 or t.team == team or Game.can_see(team, t)):
			out[t] = [int(dust[t].n), maxf(0.0, dust[t].until - Game.match_time)]
	for t in drowsy:
		if is_instance_valid(t) and (team < 0 or t.team == team or Game.can_see(team, t)):
			out[t] = [int(pnum("hits")), maxf(0.0, drowsy[t] - Game.match_time)]
	return out


func public_state(team: int, id_of: Callable) -> Dictionary:
	var out := {}
	var on := marks(team)
	for t in on:
		out[id_of.call(t)] = [on[t][0], snappedf(on[t][1], 0.1)]
	return out


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	_shown.clear()
	for id in state:
		var t = unit_of.call(id)
		if t != null:
			_shown[t] = state[id]


func present(_delta: float) -> void:
	if not AbilityFx.enabled():
		return
	var on := marks()
	for t in _drawn.keys():
		if not is_instance_valid(t) or not on.has(t) or not AbilityFx.viewer_sees(t):
			if is_instance_valid(_drawn[t]):
				_drawn[t].queue_free()
			_drawn.erase(t)
	for t in on:
		if not is_instance_valid(t) or not AbilityFx.viewer_sees(t):
			continue
		if not _drawn.has(t) or not is_instance_valid(_drawn[t]):
			_drawn[t] = DustMarks.new()
			_drawn[t].rec = FxCatalog.recipe("passive:torpor", "", c)
			t.add_child(_drawn[t])
		_drawn[t].show_dust(on[t][0], on[t][1])


static func make_zone(_kind: String) -> KitZone:
	return SnowZone.new()


## The moths that settle on a dusted enemy: one for each dust, turning slowly
## around their shoulders. They stutter when the dust is about to wear off.
class DustMarks extends Node3D:
	const WARN := 1.5
	var _moths: Array[Node3D] = []
	var _left := 0.0
	## The dust in the skin of the Torpor who laid it.
	var rec := {}

	func show_dust(n: int, left: float) -> void:
		_left = left
		while _moths.size() < n:
			var m: Node3D = FxKit.script_for(rec).settled(rec)
			SkinKit.painting = null
			add_child(m)
			_moths.append(m)
		while _moths.size() > n:
			_moths.pop_back().queue_free()

	func _process(_delta: float) -> void:
		var now := Time.get_ticks_msec() * 0.001
		var sc := AbilityFx._scale(get_parent())
		for i in _moths.size():
			var turn := now * 0.9 + TAU * i / 3.0
			var out := Vector3(sin(turn), 0, cos(turn))
			_moths[i].position = out * 0.85 * sc + Vector3(0, (1.55 + 0.1 * sin(now * 2.3 + i * 2.0)) * sc, 0)
			_moths[i].rotation = Vector3(0, turn + PI * 0.5, 0)
			_moths[i].visible = _left > WARN or _moths.size() >= 3 or fmod(now, 0.3) < 0.2


## Long Winter on the ground. After a short warning it snows: enemies inside
## are slowed, and an enemy Voyager who has been in it long enough falls asleep.
class SnowZone extends KitZone:
	## How often the slow is laid on again, and how long it stays after leaving.
	const SLOW_FOR := 0.25
	var delay := 0.75
	var rules: AbilityData = null
	## Enemy Voyager -> seconds spent in the snow.
	var inside := {}
	## Clients: enemy Voyager -> 0..1, how close to sleep.
	var _sleepy := {}
	var _fell := false
	var _mat: ShaderMaterial = null
	var _rings := {}

	func snowing() -> bool:
		return total - left >= delay - 0.001

	func simulate(delta: float) -> void:
		if not snowing() or not is_instance_valid(caster):
			return
		if not _fell:
			_fell = true
			kit().moment("r_land", "R", null, global_position, {"r": radius})
		var enough := rules.num("sleep_after")
		for u in Game.units.duplicate():
			if not is_instance_valid(u) or not u.alive or not u.targetable or u.team == team or u.is_structure or not holds(u):
				continue
			u.apply_slow(rules.slow_pct, SLOW_FOR)
			if not u.is_champion or u.is_asleep():
				continue
			inside[u] = inside.get(u, 0.0) + delta
			if inside[u] >= enough - 0.001 and u.apply_sleep(caster, rules.num("sleep"), kit()._woke.bind("R")):
				inside[u] = 0.0

	## Enemy Voyagers in the snow and how close to sleep each is.
	func sleepy() -> Dictionary:
		if visual_only:
			return _sleepy
		var out := {}
		var enough := rules.num("sleep_after")
		for u in inside:
			if is_instance_valid(u) and u.alive and inside[u] > 0.0 and holds(u):
				out[u] = clampf(inside[u] / enough, 0.0, 1.0)
		return out

	func describe(viewer: int, id_of: Callable) -> Array:
		var on := {}
		var all := sleepy()
		for u in all:
			if viewer < 0 or u.team == viewer or Game.can_see(viewer, u):
				on[id_of.call(u)] = snappedf(all[u], 0.05)
		info = {"d": delay, "s": on}
		return super(viewer, id_of)

	func sync(row: Array, unit_of: Callable) -> void:
		super(row, unit_of)
		delay = info.d
		_sleepy.clear()
		for id in info.s:
			var u = unit_of.call(id)
			if u != null:
				_sleepy[u] = info.s[id]

	func present(_delta: float) -> void:
		if not AbilityFx.enabled():
			return
		visible = Game.viewer_sees_landing(team, global_position)
		var rec := FxCatalog.recipe("torpor:R", "", self)
		if _mat == null:
			_mat = AbilityFx.ground_decal(self, Vector3.ZERO, rec, radius, AbilityFx.STUN_EDGE, rec.ground)
			var rim := AbilityData.new()
			rim.stun_duration = 1.0
			AbilityFx.mark_zone(_mat, team, rim)
			FxKit.script_for(rec).gather(self, radius, delay - (total - left))
			SkinKit.painting = null
		_mat.set_shader_parameter("progress", clampf((total - left) / maxf(delay, 0.01), 0.0, 1.0))
		_mat.set_shader_parameter("fade", clampf(left / 0.4, 0.0, 1.0))
		if snowing() and not has_node("Snowfall"):
			var fall := Node3D.new()
			fall.name = "Snowfall"
			add_child(fall)
			FxKit.script_for(rec).fall(fall, radius, left)
			SkinKit.painting = null
		_show_rings(rec)

	## A pale ring under each enemy inside, brighter the sleepier they get.
	func _show_rings(rec: Dictionary) -> void:
		var on := sleepy()
		for u in _rings.keys():
			if not is_instance_valid(u) or not on.has(u):
				_rings[u][0].queue_free()
				_rings.erase(u)
		for u in on:
			if not is_instance_valid(u) or not AbilityFx.viewer_sees(u):
				continue
			if not _rings.has(u):
				var spot := Node3D.new()
				add_child(spot)
				_rings[u] = [spot, AbilityFx.ground_decal(spot, Vector3(0, 0.03, 0), rec, 1.25 * AbilityFx._scale(u), AbilityFx.STUN_EDGE, "wing_dust")]
			_rings[u][0].global_position = Vector3(u.global_position.x, 0.0, u.global_position.z)
			_rings[u][1].set_shader_parameter("progress", on[u])
			_rings[u][1].set_shader_parameter("intensity", 0.3 + 1.7 * on[u])

	func finish() -> void:
		set_process(false)
		super()
