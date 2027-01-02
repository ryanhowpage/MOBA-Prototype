class_name CrucibleKit
extends VoyagerKit
## Crucible, the foundry warden. Ladle Sweep pours a strip of metal no enemy
## can dash through, and Forge Ward throws back the first enemy Voyager who
## dashes or blinks to the ally who wears it. Heat Sink, Quench and Crucible
## are plain. Numbers: data/crucible.tres.


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var z := Strip.new()
			z.kind = "strip"
			z.radius = a.width * 0.5
			z.dir = dir
			z.order = a
			z.damage = AbilityRunner.scaled_damage(c, a)
			z.slow = a.num("slow")
			z.info = {"l": snappedf(a.cast_range, 0.01), "d": a.delay}
			z.place(c, c.global_position, a.delay + a.duration)
		"W":
			_ward(a, point)


func _ward(a: AbilityData, point: Vector3) -> void:
	var t = AbilityRunner.ally_target(c, point, a.cast_range)
	var amount := AbilityRunner.scaled_damage(c, a)
	for u in AbilityRunner.ally_recipients(c, t, a):
		AbilityRunner._give_shield(u, AbilityRunner.ally_amount(c, u, amount), a.duration, c)
		c.note_ally_shield(u)
		Game.emit_fx("shielded", u, null, {"ability": a, "source": c})
	for z in KitZone.active:
		if z is Guard and not z.visual_only and z.caster == c and z.host == t:
			z.finish()
	var w := Guard.new()
	w.kind = "ward"
	w.host = t
	w.radius = a.num("ward_radius")
	w.order = a
	w.damage = a.num("throw_damage") + a.num("throw_nrg") * c.ability_power
	w.back = a.num("throw")
	w.speed = a.num("throw_speed")
	w.remember()
	w.place(c, t.global_position, a.duration)


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	return _bot_ward(ai) or _bot_wall(ai)


func bot(ai, _hp_ratio: float) -> bool:
	return _bot_pour(ai)


## Wards a Marksman or Mage while an enemy who can dash is near them, and
## anyone hurt who is being hit.
func _bot_ward(ai) -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities.W
	var best = null
	var best_score := 0.0
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or u.team != c.team or Game.flat_dist(u.global_position, c.global_position) > a.cast_range:
			continue
		var score := 0.0
		if u.data.champion_class in ["Marksman", "Mage"] and _diver_near(ai, u, a.num("bot_range")) != null:
			score = 2.0
		if ai._under_fire(u) and u.hp < u.max_hp * 0.6:
			score += 1.0 + (1.0 - u.hp / u.max_hp)
		if score > best_score:
			best = u
			best_score = score
	return best != null and c.cast("W", best.global_position)


## The nearest enemy Voyager within `reach` of `u` with a dash or blink ready.
func _diver_near(ai, u, reach: float):
	var best = null
	for e in ai._visible_enemies():
		if not e.is_champion or e.is_grounded() or Game.flat_dist(e.global_position, u.global_position) > reach or not _can_dash(e):
			continue
		if best == null or Game.flat_dist(e.global_position, u.global_position) < Game.flat_dist(best.global_position, u.global_position):
			best = e
	return best


static func _can_dash(e) -> bool:
	for k in e.ability_order:
		var a: AbilityData = e.abilities.get(k)
		if a != null and a.is_mobility() and e.ranks.get(k, 0) > 0 and e.cooldowns.get(k, 0.0) <= 0.0:
			return true
	return false


## Pours between a diver and the ally they want: the strip runs out from her,
## so it has to cross the line between the two.
func _bot_wall(ai) -> bool:
	if not c.can_cast("Q"):
		return false
	var a: AbilityData = c.abilities.Q
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or u.team != c.team or Game.flat_dist(u.global_position, c.global_position) > a.cast_range + 2.0:
			continue
		if u != c and not u.data.champion_class in ["Marksman", "Mage", "Enchanter"]:
			continue
		var e = _diver_near(ai, u, a.num("bot_range"))
		if e == null or Game.flat_dist(e.global_position, u.global_position) < 2.5:
			continue
		var spot: Vector3 = u.global_position.lerp(e.global_position, 0.5)
		var d := Game.flat_dist(spot, c.global_position)
		if d > a.cast_range or d < 0.5:
			continue
		if u != c:
			var across: Vector3 = AbilityRunner.cast_direction(c, spot)
			if absf(across.dot(u.global_position.direction_to(e.global_position))) > 0.8:
				continue
		return c.cast("Q", spot)
	return false


## Otherwise it is damage and a slow on whoever is in front of her.
func _bot_pour(ai) -> bool:
	if not c.can_cast("Q") or not ai._enemy_valid() or not ai.enemy.counts_as_voyager():
		return false
	var a: AbilityData = c.abilities.Q
	var e = ai.enemy
	var v: Vector3 = e.get("velocity") if e.get("velocity") is Vector3 else Vector3.ZERO
	var spot: Vector3 = e.global_position + v * a.delay
	if Game.flat_dist(c.global_position, spot) > a.cast_range:
		return false
	return c.cast("Q", spot)


static func make_zone(what: String) -> KitZone:
	return Strip.new() if what == "strip" else Guard.new()


# ----------------------------------------------------- things on the ground

## Ladle Sweep's metal, from where she stood along `dir`. It lands after
## info.d seconds, hits once, then slows enemies on it and stops their dashes at
## its edge. Blinks and long jumps go over it.
class Strip extends KitZone:
	const TICK := 0.1

	var order: AbilityData = null
	var damage := 0.0
	var slow := 0.0
	var _landed := false
	var _next := 0.0

	func length() -> float:
		return info.get("l", 5.0)

	## True once the metal lies on the deck.
	func down() -> bool:
		return left <= total - float(info.get("d", 0.0))

	## Where `at` lies on it: x across, y along.
	func _on(at: Vector3) -> Vector2:
		var way := Vector3(at.x - global_position.x, 0.0, at.z - global_position.z)
		return Vector2(way.dot(Vector3(dir.z, 0.0, -dir.x)), way.dot(dir))

	func _from(p: Vector2) -> Vector3:
		return global_position + Vector3(dir.z, 0.0, -dir.x) * p.x + dir * p.y

	## Overrides the circle: true when any of `t` is on it.
	func holds(t) -> bool:
		var p := _on(t.global_position)
		return Vector2(maxf(absf(p.x) - radius, 0.0), maxf(maxf(-p.y, p.y - length()), 0.0)).length() <= t.radius

	func simulate(delta: float) -> void:
		if not down():
			return
		if not _landed:
			_landed = true
			for e in Game.enemies_of(team):
				if not e.is_structure and not e.is_ward and e.alive and e.targetable and holds(e) and is_instance_valid(caster):
					AbilityRunner.hit(caster, e, damage, order)
		for u in Game.voyagers:
			if is_instance_valid(u) and u.alive and u.team != team and u.dashing:
				_stop(u)
		_next -= delta
		if _next > 0.0:
			return
		_next = TICK
		for e in Game.enemies_of(team):
			if not e.is_structure and not e.is_ward and e.alive and e.targetable and holds(e):
				e.apply_slow(slow, TICK + 0.15)
				if e.counts_as_voyager() and is_instance_valid(caster):
					e.mark_cc(caster, TICK, false)

	## Ends the dash of `u` at the edge if it leads onto the metal. One that
	## began on the metal is free to leave it.
	func _stop(u) -> void:
		var a := _on(u._dash_from)
		var b := _on(u._dash_target)
		var room: float = u.radius
		var body := Rect2(-radius, 0.0, radius * 2.0, length())
		if body.has_point(a):
			return
		var at := _enters(a, b, body.grow(room))
		if at < 0.0:
			return
		var edge := _from(a.lerp(b, at))
		if edge.distance_to(Vector3(u._dash_target.x, edge.y, u._dash_target.z)) < 0.05:
			return
		# Past it already in this frame's step, or passed before it landed?
		if _on(u.global_position).distance_to(a) > a.distance_to(b) * at:
			if not body.grow(room).has_point(_on(u.global_position)):
				return
			u.global_position = Vector3(edge.x, u.global_position.y, edge.z)
		u._dash_target = Vector3(edge.x, u._dash_target.y, edge.z)
		if is_instance_valid(caster):
			caster.kit.moment("stopped", "Q", u, edge)

	## How far from `a` to `b` (0 to 1) the line first meets `box`, or -1.
	static func _enters(a: Vector2, b: Vector2, box: Rect2) -> float:
		var t0 := 0.0
		var t1 := 1.0
		for i in 2:
			var d := b[i] - a[i]
			if absf(d) < 0.0001:
				if a[i] < box.position[i] or a[i] > box.end[i]:
					return -1.0
				continue
			var p := (box.position[i] - a[i]) / d
			var q := (box.end[i] - a[i]) / d
			t0 = maxf(t0, minf(p, q))
			t1 = minf(t1, maxf(p, q))
		return t0 if t0 <= t1 else -1.0

	func seen_by(viewer: int) -> bool:
		return super.seen_by(viewer) or Game.vision.point_seen(viewer, Vector2(global_position.x, global_position.z) + Vector2(dir.x, dir.z) * length(), radius)

	func present(delta: float) -> void:
		var rec := FxCatalog.recipe("crucible:Q", "", self)
		FxKit.script_for(rec).strip_look(self, rec, delta)
		SkinKit.painting = null


## Forge Ward on `host`: the first enemy Voyager whose dash or blink ends
## within `radius` of them is thrown `back` m, and the ward is spent.
class Guard extends KitZone:
	var order: AbilityData = null
	var damage := 0.0
	var back := 3.0
	var speed := 14.0
	var _seen := {}
	var _moving := {}

	## Dashes made before the ward went up don't count, unless still under way.
	func remember() -> void:
		for u in Game.voyagers:
			if is_instance_valid(u):
				_seen[u] = u.last_dash_at

	func simulate(_delta: float) -> void:
		for u in Game.voyagers.duplicate():
			if not is_instance_valid(u) or u.team == team:
				continue
			if u.dashing or u.jump_time > 0.0 or u.last_dash_at > _seen.get(u, -INF):
				_moving[u] = true
				_seen[u] = u.last_dash_at
			if not _moving.has(u) or u.dashing or u.jump_time > 0.0:
				continue
			_moving.erase(u)
			if u.alive and u.targetable and not u.in_stasis() and holds(u):
				_throw(u)
				return

	func _throw(u) -> void:
		var out: Vector3 = u.global_position - global_position
		out.y = 0.0
		if out.length() < 0.05:
			out = -Vector3(sin(u.rotation.y), 0.0, cos(u.rotation.y))
		out = out.normalized()
		if is_instance_valid(caster):
			caster.kit.moment("thrown", "W", u, u.global_position, {"dx": snappedf(out.x, 0.01), "dz": snappedf(out.z, 0.01)})
			if not AbilityRunner.hit(caster, u, damage, order):
				finish()
				return
		if u.alive:
			u.knock_to(u.global_position + out * back, speed)
			if is_instance_valid(caster):
				u.mark_cc(caster, back / speed, false)
		finish()

	func finish() -> void:
		if Game.presentation and is_instance_valid(host) and left > 0.15:
			OrbitFx.take_off(host, "ForgeWard")
		super.finish()

	func seen_by(viewer: int) -> bool:
		return host_seen_by(viewer)

	func present(delta: float) -> void:
		var rec := FxCatalog.recipe("crucible:W", "", self)
		FxKit.script_for(rec).ward_look(self, rec, delta)
		SkinKit.painting = null
