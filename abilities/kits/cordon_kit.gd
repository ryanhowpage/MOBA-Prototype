class_name CordonKit
extends VoyagerKit
## Cordon, the station security officer. Drag Line marks the spot its target
## stands on and yanks them back if they walk away from it; Bastion Protocol
## draws a ring that shields allies inside and stuns enemies who cross its edge.
## Hard-Light Barrier, Stand Firm and Sworn Guard are plain. Numbers:
## data/cordon.tres.


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var s := Skillshot.new()
			s.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = c.global_position + Vector3(0, 0.9, 0)
		"R":
			_draw_ring(a, point)


func ability_hit(t) -> void:
	var a = Unit.pending_hit_ability
	if a is AbilityData and a.is_kit() and a.key == "Q" and t.alive and t.team != c.team:
		_hold(a, t)


## Marks the spot `t` stands on. A new line replaces an old one on them.
func _hold(a: AbilityData, t) -> void:
	for z in lines():
		if z.victim == t:
			z.finish()
	var z := Line.new()
	z.kind = "line"
	z.radius = a.num("leash")
	z.victim = t
	z.reach = a.num("snap")
	z.pull = a.num("pull_speed")
	z.slow = a.num("yank_slow")
	z.slow_seconds = a.num("yank_slow_seconds")
	z.place(c, t.global_position, a.num("hold"))
	# Nothing to see or hear of its own: he braces against the line.
	moment("hooked", "Q", t)


## The Drag Lines that hold someone now.
func lines() -> Array:
	return KitZone.active.filter(func(z): return z is Line and not z.visual_only and z.caster == c and not z.is_queued_for_deletion())


func holds(t) -> bool:
	return lines().any(func(z): return z.victim == t)


func _draw_ring(a: AbilityData, point: Vector3) -> void:
	Relics.on_ally_spell(c)
	var to := point - c.global_position
	to.y = 0.0
	var z := Ring.new()
	z.kind = "ring"
	z.radius = a.radius
	z.order = a
	z.stun = a.num("stun")
	z.amount = AbilityRunner.scaled_damage(c, a)
	z.shield_seconds = a.num("shield_seconds")
	z.place(c, Game.clamp_near(c.global_position, c.global_position + to.limit_length(a.cast_range)), a.duration)


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	_bot_ring(ai)
	return false


func bot(ai, _hp_ratio: float) -> bool:
	return _bot_line(ai) or _bot_wait(ai)


## Catches an enemy Voyager on the way out of a fight first, then whoever is in
## reach.
func _bot_line(ai) -> bool:
	if not c.can_cast("Q"):
		return false
	var a: AbilityData = c.abilities.Q
	var best = Vector3.INF
	var best_score := 0.0
	for e in ai._visible_enemies():
		if not e.counts_as_voyager() or holds(e):
			continue
		var v: Vector3 = e.get("velocity") if e.get("velocity") is Vector3 else Vector3.ZERO
		var spot: Vector3 = Game.clamp_to_map(e.global_position + v * Game.flat_dist(c.global_position, e.global_position) / maxf(a.speed, 1.0))
		var d := Game.flat_dist(c.global_position, spot)
		if d > a.cast_range - 0.3 or _blocked(ai, e, spot, d, a.width):
			continue
		var score: float = 1.0 + (1.0 - e.hp / e.max_hp)
		if v.dot(c.global_position.direction_to(e.global_position)) > 1.0:
			score += 1.5
		if e == ai.enemy:
			score += 0.5
		if score > best_score:
			best_score = score
			best = spot
	return best_score > 0.0 and c.cast("Q", best)


func _blocked(ai, target, spot: Vector3, d: float, width: float) -> bool:
	for e in ai._visible_enemies():
		if e == target or e.is_structure or e.is_ward or Game.flat_dist(c.global_position, e.global_position) >= d:
			continue
		if AbilityRunner._seg_dist(c.global_position, spot, e.global_position) <= width * 0.5 + e.radius:
			return true
	return false


## No chasing while the line holds: it brings them back.
func _bot_wait(ai) -> bool:
	if not ai._enemy_valid() or not holds(ai.enemy) or c.in_attack_range(ai.enemy) or ai._shot_incoming(4.0):
		return false
	c.stop()
	return true


## Around two or more allies in a fight (or one nearly dead), pushed back so the
## edge lies between them and the enemy.
func _bot_ring(ai) -> bool:
	if not c.can_cast("R"):
		return false
	var a: AbilityData = c.abilities.R
	var hurt := []
	var dying := false
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.team == c.team and Game.flat_dist(u.global_position, c.global_position) <= a.cast_range + a.radius * 0.7 and ai._under_fire(u):
			hurt.append(u)
			dying = dying or u.hp < u.max_hp * 0.35
	if hurt.is_empty() or (hurt.size() < 2 and not dying):
		return false
	var mid := Vector3.ZERO
	for u in hurt:
		mid += u.global_position / hurt.size()
	var threat = null
	for e in ai._visible_enemies():
		if e.counts_as_voyager() and (threat == null or Game.flat_dist(e.global_position, mid) < Game.flat_dist(threat.global_position, mid)):
			threat = e
	if threat == null or Game.flat_dist(threat.global_position, mid) > 12.0:
		return false
	var gap := Game.flat_dist(threat.global_position, mid)
	var back: Vector3 = threat.global_position.direction_to(mid) if gap > 0.1 else Vector3.ZERO
	# As far back as keeps the enemy out, but never so far that the allies are.
	var at := mid + back * clampf(a.radius + 0.8 - gap, 0.0, a.radius * 0.65)
	return c.cast("R", at)


static func make_zone(what: String) -> KitZone:
	return Line.new() if what == "line" else Ring.new()


# ----------------------------------------------------- things on the ground

## Drag Line's mark: `victim` is yanked back to it once if they get more than
## `radius` away. A dash or blink that ends more than `reach` m off breaks it.
class Line extends KitZone:
	var victim = null
	var reach := 8.0
	var pull := 18.0
	var slow := 0.0
	var slow_seconds := 0.0

	func simulate(delta: float) -> void:
		if not is_instance_valid(victim) or not victim.alive:
			finish()
			return
		if victim.in_stasis() or victim.knocked or victim.get("dashing") == true or float(victim.get("jump_time") if victim.get("jump_time") != null else 0.0) > 0.0:
			# Judged where they come down.
			left = maxf(left, delta + 0.05)
			return
		var d := Game.flat_dist(global_position, victim.global_position)
		if d <= radius:
			return
		if d <= reach:
			_yank()
		else:
			_say("snap")
		finish()

	func _yank() -> void:
		var tied: bool = not victim is Champion or not victim.moved_by_others()
		if not tied or victim.cc_immune_time > 0.0 or victim.belay_time > 0.0:
			_say("snap")
			return
		_say("yank")
		victim.knock_to(global_position, pull)
		victim.apply_slow(slow, slow_seconds)
		if is_instance_valid(caster):
			victim.mark_cc(caster, slow_seconds, false)

	func _say(what: String) -> void:
		if is_instance_valid(caster):
			caster.kit.moment(what, "Q", victim, Vector3.INF, {"px": snappedf(global_position.x, 0.01), "pz": snappedf(global_position.z, 0.01)})

	func describe(viewer: int, id_of: Callable) -> Array:
		info = {"v": id_of.call(victim) if is_instance_valid(victim) and (viewer < 0 or victim.team == viewer or Game.can_see(viewer, victim)) else 0}
		return super.describe(viewer, id_of)

	func sync(row: Array, unit_of: Callable) -> void:
		super.sync(row, unit_of)
		victim = unit_of.call(info.get("v", 0))

	func present(delta: float) -> void:
		var rec := FxCatalog.recipe("cordon:Q", "", self)
		FxKit.script_for(rec).line_look(self, rec, delta)
		SkinKit.painting = null


## Bastion Protocol: shields each allied Voyager the first time they are in it,
## and stuns each enemy Voyager the first time they cross its edge.
class Ring extends KitZone:
	## Farther than anyone goes in one step: a recall or a respawn, not a crossing.
	const JUMP := 14.0

	var order: AbilityData = null
	var amount := 0.0
	var shield_seconds := 4.0
	var stun := 0.0
	var _shielded := {}
	var _stunned := {}
	var _was := {}

	func simulate(_delta: float) -> void:
		if not is_instance_valid(caster):
			finish()
			return
		for u in Game.voyager_likes().duplicate():
			if not is_instance_valid(u):
				continue
			if not u.alive or u.in_stasis():
				_was.erase(u)
				continue
			if u.team == team:
				if not _shielded.has(u) and holds(u):
					_shield(u)
				continue
			var now: Vector3 = u.global_position
			if _was.has(u) and not _stunned.has(u) and _crossed(_was[u], now) and u.targetable and u.apply_stun(stun):
				_stunned[u] = true
				u.mark_cc(caster, stun, true)
				Game.emit_fx("stunned", u, null, {"ability": order})
				caster.kit.moment("crossed", "R", u, now, {"px": snappedf(global_position.x, 0.01), "pz": snappedf(global_position.z, 0.01), "r": radius})
			_was[u] = now

	func _crossed(a: Vector3, b: Vector3) -> bool:
		if Game.flat_dist(a, b) > JUMP:
			return false
		var was_in := Game.flat_dist(a, global_position) <= radius
		if was_in != (Game.flat_dist(b, global_position) <= radius):
			return true
		return not was_in and AbilityRunner._seg_dist(a, b, global_position) < radius

	func _shield(u) -> void:
		_shielded[u] = true
		if order.cleanses:
			u.cleanse(0.0)
		AbilityRunner._give_shield(u, AbilityRunner.ally_amount(caster, u, amount), shield_seconds, caster)
		Game.emit_fx("shielded", u, null, {"ability": order, "source": caster})

	func present(delta: float) -> void:
		var rec := FxCatalog.recipe("cordon:R", "", self)
		FxKit.script_for(rec).ring_look(self, rec, delta)
		SkinKit.painting = null
