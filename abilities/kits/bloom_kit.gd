class_name BloomKit
extends VoyagerKit
## Bloom, the hydroponics botanist. Graft sets a bud on an ally that opens a few
## seconds later, or early when they are nearly down. Bark Weave grows a hedge
## that soaks enemy shots and that everyone can walk through. Verdant Ring
## plants a healing bed that an enemy can trample at its heart. Spore Cloud is a
## plain field. Numbers: data/bloom.tres.

## Half as thick as the hedge is to walk through, in meters.
const HEDGE_DEPTH := 0.35
## A longer step than this in one frame is a blink, which goes over the hedge.
const BLINK_STEP := 2.0


func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var t = AbilityRunner.ally_target(c, point, a.cast_range)
			_plant_bud(a, t)
			if a.also_caster and t != c:
				_plant_bud(a, c)
		"E":
			_grow_hedge(a, point, dir)
		"R":
			_plant_ring(a)


func _plant_bud(a: AbilityData, on: Champion) -> void:
	var z := Bud.new()
	z.kind = "bud"
	z.radius = on.radius
	z.graft = a
	z.host = on
	z.place(c, on.global_position, a.num("wait"))


func _grow_hedge(a: AbilityData, point: Vector3, aim: Vector3) -> void:
	var to := point - c.global_position
	to.y = 0.0
	var z := Hedge.new()
	z.kind = "hedge"
	z.weave = a
	z.radius = a.wall_length * 0.5
	z.dir = aim
	z.soak = a.num("soak") + a.num("soak_nrg") * c.ability_power
	z.soak_full = z.soak
	z.place(c, Game.clamp_near(c.global_position, c.global_position + to.limit_length(a.cast_range)), a.duration)


func _plant_ring(a: AbilityData) -> void:
	var z := Ring.new()
	z.kit_id = id()
	z.kind = "ring"
	z.verdant = a
	z.radius = a.ally_radius
	z.info = {"c": a.num("heart"), "e": a.num("evergreen") > 0.0}
	z.place(c, c.global_position, a.duration)
	var inside := _allies().filter(func(u): return z.holds(u))
	z.mult = LoreBondsC.heal_cast(c, a, c, inside, 1.0)
	if a.cleanses:
		for u in inside:
			u.cleanse(0.0)
			Game.emit_fx("buffed", u, null, {"ability": a, "source": c})


## Heals `u` for `amount` and tells everything that listens to Bloom's heals.
func give(u: Champion, amount: float) -> void:
	u.heal(AbilityRunner.ally_amount(c, u, amount), c)
	Relics.on_support(c, u, "heal")


func _allies() -> Array:
	return Game.voyagers.filter(func(u): return is_instance_valid(u) and u.alive and u.is_champion and u.team == c.team)


# -------------------------------------------------------------------- bots

func bot_support(ai) -> bool:
	return _bot_ring(ai) or _bot_hedge(ai) or _bot_graft(ai)


## Two hurt allies close by in a fight (Bloom counts as one of them).
func _bot_ring(ai) -> bool:
	if not c.can_cast("R") or not ai._enemy_champion_near(c, 11.0):
		return false
	var hurt := _allies().filter(func(u): return u.hp < u.max_hp * 0.6 and Game.flat_dist(u.global_position, c.global_position) <= 5.0 + u.radius)
	return hurt.size() >= 2 and c.cast("R", c.global_position)


## Between an ally below 70% health and the enemy shooting at them.
func _bot_hedge(ai) -> bool:
	if not c.can_cast("E"):
		return false
	var a: AbilityData = c.abilities.E
	for u in _allies():
		if u.hp >= u.max_hp * 0.7:
			continue
		var foe = _shooter_at(ai, u)
		if foe == null:
			continue
		var way: Vector3 = u.global_position.direction_to(foe.global_position)
		var at: Vector3 = u.global_position + way * minf(1.5, Game.flat_dist(u.global_position, foe.global_position) * 0.5)
		if Game.flat_dist(at, c.global_position) > a.cast_range:
			continue
		# The hedge stands across the aim, so it only covers a shot that comes
		# roughly along it.
		var aim: Vector3 = c.global_position.direction_to(at) if Game.flat_dist(at, c.global_position) > 0.3 else way
		if absf(aim.dot(way)) > 0.5:
			return c.cast("E", at)
	return false


## The ranged enemy Voyager that is after `u`, or null.
func _shooter_at(ai, u: Champion):
	for e in ai._visible_enemies():
		if e.counts_as_voyager() and e.attack_range > 3.5 and (e.attack_target == u or (u.last_hit_by == e and Game.match_time - u.last_hit_at < 1.5)) \
				and Game.flat_dist(e.global_position, u.global_position) <= e.attack_range + 3.0:
			return e
	return null


## A bud takes a while, so it goes on before the ally is in trouble: anyone in
## or near a fight below 90% health, the one under fire first, never two at once.
func _bot_graft(ai) -> bool:
	if not c.can_cast("Q"):
		return false
	var best: Champion = null
	var least := INF
	for u in _allies():
		var share: float = u.hp / u.max_hp
		if share >= 0.9 or has_bud(u) or Game.flat_dist(u.global_position, c.global_position) > c.abilities.Q.cast_range + u.radius:
			continue
		var hit: bool = ai._under_fire(u)
		if not hit and not ai._enemy_champion_near(u, 10.0) and (share > 0.6 or c.mana < c.max_mana * 0.5):
			continue
		var score := share - (0.3 if hit else 0.0) - (0.1 if ai._is_carry(u) else 0.0)
		if score < least:
			least = score
			best = u
	return best != null and c.cast("Q", best.global_position)


func has_bud(u) -> bool:
	return KitZone.active.any(func(z): return z is Bud and z.host == u and z.team == c.team and not z.is_queued_for_deletion())


# -------------------------------------------------------- shown on clients

static func aim_shapes(a: AbilityData) -> Array:
	match a.key:
		"E":
			return [{"shape": "strip", "size": Vector2(a.wall_length, HEDGE_DEPTH * 2.0), "at": -1.0}]
		"R":
			return [{"shape": "disc", "size": Vector2(a.ally_radius, 0)}, {"shape": "disc", "size": Vector2(a.num("heart"), 0)}]
	return []


static func make_zone(what: String) -> KitZone:
	match what:
		"bud":
			return Bud.new()
		"hedge":
			return Hedge.new()
	return Ring.new()


# ----------------------------------------------------- what Bloom grows

## Graft's bud on an ally. It opens when its time is up, or at once when they
## fall below a share of their health, for less.
class Bud extends KitZone:
	var graft: AbilityData

	func simulate(_delta: float) -> void:
		var early: bool = host.hp < host.max_hp * graft.num("early_below")
		if not early and left > 0.0:
			return
		var k := kit() as BloomKit
		if k != null:
			var amount: float = graft.num("heal") + graft.num("heal_nrg") * k.c.ability_power
			if early:
				amount *= graft.num("early_share")
			k.give(host, LoreBondsC.heal_cast(k.c, graft, host, [host], amount))
			k.moment("open", "Q", host, Vector3.INF, {"n": 1 if early else 0})
			Game.emit_fx("buffed", host, null, {"ability": graft, "source": k.c})
		finish()

	## Never a way to see a hidden ally.
	func seen_by(viewer: int) -> bool:
		return viewer < 0 or viewer == team or (is_instance_valid(host) and Game.can_see(viewer, host))

	func present(delta: float) -> void:
		BloomFx.bud(self, delta)


## Bark Weave's hedge: a line across `dir`, `radius` to either side.
class Hedge extends KitZone:
	var weave: AbilityData
	## Damage it can still stop, out of how much.
	var soak := 1.0
	var soak_full := 1.0
	## Where each unit was last frame, when it was last caught, when that last
	## counted as crowd control, and who was rooted.
	var _was := {}
	var _caught := {}
	var _counted := {}
	var _rooted := {}

	func ends() -> Array:
		var across := Vector3(dir.z, 0.0, -dir.x) * radius
		return [global_position - across, global_position + across]

	## True when the step from `from` to `to` goes through it.
	func crossed(from: Vector3, to: Vector3) -> bool:
		var e := ends()
		var p := Vector2(from.x, from.z)
		var q := Vector2(to.x, to.z)
		return Geometry2D.segment_intersects_segment(p, q, Vector2(e[0].x, e[0].z), Vector2(e[1].x, e[1].z)) != null

	func stops_shot(from: Vector3, to: Vector3, damage: float, _attack: bool) -> bool:
		if not crossed(from, to):
			return false
		if not visual_only:
			soak = maxf(0.0, soak - damage)
			info = {"s": snappedf(soak / soak_full, 0.01)}
			if soak <= 0.0:
				var k := kit()
				if k != null:
					k.moment("hedge_break", "E", null, global_position, {"r": radius, "px": dir.x, "pz": dir.z})
				finish()
		return true

	func simulate(_delta: float) -> void:
		var now := {}
		var e := ends()
		for u in Game.units:
			if not is_instance_valid(u) or not u.alive or u.is_structure or u.is_ward or Game.flat_dist(u.global_position, global_position) > radius + BLINK_STEP + 1.0:
				continue
			var at: Vector3 = u.global_position
			now[u] = at
			var from: Vector3 = _was.get(u, at)
			if AbilityRunner._seg_dist(e[0], e[1], at) <= HEDGE_DEPTH or (Game.flat_dist(from, at) <= BLINK_STEP and crossed(from, at)):
				_brush(u)
		_was = now

	func _brush(u) -> void:
		var time: float = Game.match_time
		if time - float(_caught.get(u, -INF)) < 0.25:
			return
		_caught[u] = time
		if u.team == team:
			if weave.move_speed_pct > 0.0 and u.counts_as_voyager():
				u.apply_haste(weave.move_speed_pct, 0.0, weave.buff_duration)
			return
		if not u.targetable or not u.is_proc_target() or (u is Champion and u.ghost_time > 0.0):
			return
		var src = caster if is_instance_valid(caster) else null
		u.apply_slow(weave.slow_pct, weave.slow_duration)
		if time - float(_counted.get(u, -INF)) >= weave.slow_duration:
			_counted[u] = time
			u.mark_cc(src, weave.slow_duration, false)
		if weave.root_duration > 0.0 and not _rooted.has(u):
			_rooted[u] = true
			if u.apply_root(weave.root_duration):
				u.mark_cc(src, weave.root_duration, false)
				Game.emit_fx("rooted", u, null, {"ability": weave, "source": src})

	func present(delta: float) -> void:
		BloomFx.hedge(self, delta)


## Verdant Ring's bed: heals allied Voyagers in it every second. An enemy
## Voyager who stands at its heart unhurt for long enough tramples it.
class Ring extends KitZone:
	const TICK := 1.0
	var verdant: AbilityData
	var mult := 1.0
	var _ticks := 0
	var _greeted := {}
	## Enemy Voyager -> seconds at the heart since they were last hit.
	var _standing := {}

	## How wide the heart is, and how far it is trampled (0 to 1).
	func heart() -> float:
		return info.get("c", 1.0)

	func trampled() -> float:
		return info.get("t", 0.0)

	func simulate(delta: float) -> void:
		var k := kit() as BloomKit
		if k == null:
			finish()
			return
		while total - left >= TICK * (_ticks + 1) - 0.0001:
			_ticks += 1
			_heal(k)
		if not info.get("e", false):
			_tread(k, delta)

	func _heal(k: BloomKit) -> void:
		var amount: float = (verdant.num("heal") + verdant.num("heal_nrg") * k.c.ability_power) * mult
		for u in k._allies():
			if holds(u):
				k.give(u, amount)
				if not _greeted.has(u):
					_greeted[u] = true
					Game.emit_fx("buffed", u, null, {"ability": verdant, "source": k.c})

	func _tread(k: BloomKit, delta: float) -> void:
		var most := 0.0
		for u in Game.voyagers:
			if not is_instance_valid(u) or u.team == team or not u.is_champion:
				continue
			var on: bool = u.alive and u.targetable and Game.flat_dist(u.global_position, global_position) <= heart() + u.radius
			if not on or Game.match_time - u.last_hit_at <= delta * 1.5:
				_standing.erase(u)
				continue
			_standing[u] = float(_standing.get(u, 0.0)) + delta
			most = maxf(most, _standing[u])
		var need: float = verdant.num("trample")
		info["t"] = snappedf(clampf(most / need, 0.0, 1.0), 0.01)
		if most >= need:
			k.moment("trampled", "R", null, global_position, {"r": radius})
			finish()

	func shelters(u) -> bool:
		return u.hp < u.max_hp * 0.85 and left > 0.5

	func present(delta: float) -> void:
		BloomFx.ring(self, delta)
