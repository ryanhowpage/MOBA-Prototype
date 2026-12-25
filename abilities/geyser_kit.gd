class_name GeyserKit
extends RefCounted

var pending: Array[Dictionary] = []
var mantle_left := 0.0
var scald_in := 0.0
var landing: AbilityData
var recent := {}
var crust_at := {}
var next_prune := 0.0

func try_knockup(c, target: Unit, duration: float, source: String, ring_hits := {}) -> bool:
	if c.puppet or duration <= 0.0:
		return false
	var id := target.get_instance_id()
	var now := Game.match_time
	var caps = c.rules()
	if source == "crust" and now - float(crust_at.get(id, -INF)) < caps.crust_cap_s:
		return false
	if source == "ring" and ring_hits.get(id, 0) >= caps.ring_cap:
		return false
	var history: Array = recent.get(id, [])
	var remaining: float = caps.window_max_s
	while not history.is_empty() and now - float(history.front().at) >= caps.window_s:
		history.pop_front()
	for event in history:
		remaining -= float(event.duration)
	if remaining < 0.1:
		return false
	var raw := minf(duration, remaining / target.cc_duration(1.0))
	if not target.apply_knockup(raw):
		return false
	var seconds := target.cc_duration(raw)
	target.mark_cc(c, seconds, true)
	var event := {"at": now, "target": id, "duration": seconds, "source": source}
	history.append(event)
	recent[id] = history
	if source == "crust":
		crust_at[id] = now
	if source == "ring":
		ring_hits[id] = int(ring_hits.get(id, 0)) + 1
	if c.stats != null:
		c.stats.knockup_applied_s += seconds
		c.stats.geyser_knockups.append(event)
		if history.size() >= 2:
			c.stats.geyser_repeat_knockups[id] = int(c.stats.geyser_repeat_knockups.get(id, 0)) + 1
	fx(c, "knockup", target.global_position, {"target": target, "dur": seconds})
	return true

func fx(c, kind: String, pos: Vector3, info: Dictionary) -> void:
	info.effect = kind
	Game.emit_fx("passive", c, pos, info)

func queue_event(kind: String, at: float, pos: Vector3, extra := {}) -> void:
	var event := {"kind": kind, "due": Game.match_time + at, "pos": pos}
	event.merge(extra)
	pending.append(event)
	# Process simultaneous overdue eruptions in cast-time order after a long frame.
	pending.sort_custom(func(left, right): return left.due < right.due)

func warning(c, pos: Vector3, radius: float, delay: float, style: String) -> void:
	var area := AreaEffect.new()
	area.setup(c, 0.0, radius, delay)
	area.visual_only = true
	area.fx_style = style
	area.position = pos
	Game.world.add_child(area)

func crack(c, pos: Vector3) -> void:
	if c.is_borrower():
		return
	var delay: float = c.passive_value("crack_delay")
	var r: float = c.data.passive.crust_radius
	warning(c, pos, r, delay, "passive:geyser")
	queue_event("crust", delay, pos)
	fx(c, "crack", pos, {"dur": delay, "r": r})

func cast(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	var origin: Vector3 = c.global_position
	point.y = origin.y
	var pos := origin + (point - origin).limit_length(a.cast_range)
	match a.kind:
		"crackline":
			pos = AirlockKit.clip(origin, origin + dir * a.cast_range)
			queue_event("line", a.delay, pos, {"start": origin, "ability": a})
			fx(c, "line", pos, {"dur": a.delay, "r": a.width, "sx": origin.x, "sz": origin.z})
		"steam_mantle":
			pos = origin
			mantle_left = a.duration
			scald_in = 1.0
			c.grant_shield(a.self_shield + a.bonus_hp_ratio * c.bonus_health(), a.duration, c)
		"blowhole":
			landing = a
			c.start_long_jump(pos, a.duration)
			fx(c, "jet", c.jump_dest, {"dur": a.duration})
			return
		"cryovolcano":
			var hits := {}
			for i in range(1, 4):
				warning(c, pos, i * a.radius / 3.0, i * a.delay, "geyser:R")
				queue_event("ring", i * a.delay, pos, {"i": i, "hits": hits, "ability": a})
			fx(c, "volcano", pos, {"r": a.radius, "dur": a.delay * 3})
	crack(c, pos)

func landed(c) -> void:
	if landing == null:
		return
	var a := landing
	landing = null
	var pos: Vector3 = c.global_position
	fx(c, "land", pos, {"r": a.radius})
	for u in nearby(c, pos, a.radius):
		if damage(c, u, a):
			try_knockup(c, u, a.geyser_landing_knockup, "landing")
	crack(c, pos)

func nearby(c, pos: Vector3, radius: float) -> Array:
	var out := []
	for u in Game.enemies_of(c.team):
		if u.targetable and not u.is_structure and not u.is_ward and not AirlockKit.separated(pos, u.global_position) and Game.flat_dist(u.global_position, pos) <= radius:
			out.append(u)
	return out

func damage(c, u, a: AbilityData, mult := 1.0) -> bool:
	var amount := AbilityRunner.scaled_damage(c, a) * mult
	if u.can_parry_hit(c):
		u.take_damage_as(a, amount, c, AbilityRunner.damage_type_of(a))
		return false
	AbilityRunner.hit(c, u, amount, a)
	return true

func prune_history(c) -> void:
	var now := Game.match_time
	var caps = c.rules()
	for id in recent.keys():
		if recent[id].is_empty() or now - float(recent[id].back().at) >= caps.window_s:
			recent.erase(id)
	for id in crust_at.keys():
		if now - float(crust_at[id]) >= caps.crust_cap_s:
			crust_at.erase(id)
	next_prune = now + maxf(caps.window_s, caps.crust_cap_s)

func tick(c, delta: float) -> void:
	if Game.match_time >= next_prune:
		prune_history(c)
	# Steam Mantle holds while he rides Blowhole's jet (stasis freezes the
	# shield's timer too); placed eruptions below still go off on time.
	if mantle_left > 0.0 and (c.in_stasis() or c.jump_time > 0.0):
		pass
	elif mantle_left > 0.0:
		if c.shield <= 0.0:
			mantle_left = 0.0
		else:
			scald_in -= minf(delta, mantle_left)
			mantle_left = maxf(0.0, mantle_left - delta)
			while scald_in <= 0.00001:
				scald_in += 1.0
				var a: AbilityData = c.abilities.W
				for u in nearby(c, c.global_position, a.radius):
					damage(c, u, a, 1.0 + a.damage_amp_pct)
	while not pending.is_empty():
		var event: Dictionary = pending.front()
		if Game.match_time + 0.00001 < event.due:
			break
		pending.pop_front()
		resolve(c, event)

func resolve(c, event: Dictionary) -> void:
	var origin: Vector3 = event.get("start", event.pos)
	AirlockKit.at_origin(origin, _erupt.bind(c, event))

func _erupt(c, event: Dictionary) -> void:
	var pos: Vector3 = event.pos
	var a: AbilityData = event.get("ability")
	match event.kind:
		"crust":
			var p = c.data.passive
			fx(c, "erupt", pos, {"r": p.crust_radius})
			var spring := LoreBondsD.eruption(c, pos)
			var amount: float = p.crust_damage + p.crust_damage_per_level * c.level + p.crust_bonus_hp * c.bonus_health()
			amount *= 1.0 + float(spring.get("bonus_damage_pct", 0.0)) / 100.0
			for u in nearby(c, pos, p.crust_radius):
				var parried: bool = u.can_parry_hit(c)
				u.take_damage_as(p, amount, c, Unit.DMG_ENERGY)
				if parried:
					continue
				if not spring.is_empty():
					u.apply_slow(spring.slow_pct / 100.0, spring.slow_time_s)
				try_knockup(c, u, p.crust_knockup, "crust")
		"line":
			fx(c, "line_erupt", pos, {"r": a.width, "sx": event.start.x, "sz": event.start.z})
			var end := AirlockKit.clip(event.start, pos)
			var axis: Vector3 = event.start.direction_to(end)
			var length := Game.flat_dist(event.start, end)
			for u in nearby(c, event.start, length + a.width):
				var p: Vector3 = u.global_position
				p.y = pos.y
				var along := axis.dot(p - Vector3(event.start))
				if along >= 0.0 and along <= length and p.distance_to(event.start + axis * along) <= a.width * 0.5:
					if damage(c, u, a):
						try_knockup(c, u, a.geyser_knockup, "line")
		"ring":
			var i: int = event.i
			var r0 := (i - 1) * a.radius / 3.0
			var r1 := i * a.radius / 3.0
			fx(c, "ring", pos, {"n": i, "r": r1})
			for u in nearby(c, pos, r1):
				var parried := false
				if i == 1 or Game.flat_dist(u.global_position, pos) > r0:
					parried = not damage(c, u, a)
					if not parried:
						try_knockup(c, u, a.geyser_knockup, "ring", event.hits)
				if i == 3 and not parried and a.field_slow_pct > 0.0:
					u.apply_slow(a.field_slow_pct, a.slow_field_duration)
