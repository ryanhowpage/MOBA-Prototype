class_name BallastKit
extends VoyagerKit
## Ballast, the hauler who drops real cargo and blows it up. Heave throws a
## crate that hurts where it lands, then stands in the way, and he can haul
## himself to it. Dead Weight sets one down that crushes whoever stays near it.
## Jettison bursts every crate he has out. Ballast Plating and Second Haul run
## by their own kinds. Numbers: data/ballast.tres.

## Haul was pressed while the crate is still in the air: he goes when it lands.
var _hauling: Crate = null
## The crate the open second press of Heave leads to.
var thrown: Crate = null
## Full Throttle: crates that burst lately, and until when they count.
var _bursts := 0
var _bursts_until := 0.0


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			_heave(a, point, dir)
		"E":
			_set_down(a)
			c.apply_haste(a.move_speed_pct, 0.0, a.buff_duration)
		"R":
			_jettison(a)


func _heave(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	var from := c.global_position
	var at := Game.clamp_near(from, from + dir * minf(Game.flat_dist(from, point), a.cast_range))
	var z := Crate.new()
	z.kit_id = id()
	z.kind = "crate"
	z.size = a.num("size")
	z.radius = a.radius
	z.ability = a
	var flight := maxf(Game.flat_dist(from, at) / maxf(a.speed, 0.1), 0.1)
	z.info = {"s": Crate.AIR, "t": flight, "x": snappedf(from.x, 0.01), "z": snappedf(from.z, 0.01), "w": z.size}
	_make_room(a)
	z.place(c, Game.push_out_of_rocks(at, z.size, from), flight + a.num("stands"))
	thrown = z
	_hauling = null
	open_recast("Q", a.num("window"))


## Dead Weight: a crate at his feet that nobody bumps into, so he can walk back
## over it.
func _set_down(a: AbilityData) -> Crate:
	var z := Crate.new()
	z.kit_id = id()
	z.kind = "weight"
	z.size = a.num("size")
	z.radius = a.radius
	z.ability = a
	z.info = {"s": Crate.STANDS, "w": z.size}
	_make_room(c.abilities["Q"])
	z.place(c, c.global_position, a.duration)
	return z


## The oldest crate goes when he has as many as he can.
func _make_room(q: AbilityData) -> void:
	var have := crates().filter(func(z: Crate) -> bool: return not z.lit())
	while have.size() >= maxi(1, int(q.num("crates"))):
		(have.pop_front() as Crate).finish()


func _jettison(a: AbilityData) -> void:
	if crates().is_empty():
		var z := Crate.new()
		z.kit_id = id()
		z.kind = "load"
		z.size = a.num("size")
		z.radius = a.radius
		z.info = {"s": Crate.STANDS, "w": z.size}
		z.place(c, c.global_position, a.num("fuse") + 1.0)
	var hits := {}
	for z in crates():
		if not z.lit():
			z.light(a, hits)


## His crates, oldest first.
func crates() -> Array:
	var out := KitZone.active.filter(func(z) -> bool: return z is Crate and z.caster == c and not z.visual_only and not z.is_queued_for_deletion())
	out.sort_custom(func(x, y) -> bool: return x.serial < y.serial)
	return out


# ------------------------------------------------------- hauling himself in

func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key != "Q" or not _there(thrown):
		return false
	if thrown.flying():
		_hauling = thrown
	else:
		_haul(thrown)
	return true


func _there(z: Crate) -> bool:
	return is_instance_valid(z) and not z.is_queued_for_deletion()


func _haul(z: Crate) -> void:
	_hauling = null
	if not c.alive or not AbilityRunner.can_be_hauled(c):
		return
	var back := z.global_position.direction_to(c.global_position)
	back.y = 0.0
	if back.is_zero_approx():
		back = Vector3.BACK
	moment("haul", "Q", c)
	c.start_dash(z.global_position + back.normalized() * (z.size + c.radius + 0.05), c.abilities["Q"].speed)


## A thrown crate came down.
func landed(z: Crate) -> void:
	if z == _hauling:
		_haul(z)


## A crate is gone, one way or another.
func lost(z: Crate) -> void:
	if z == _hauling:
		_hauling = null
	if z == thrown:
		thrown = null
		close_recast("Q")


## Dead Weight picked back up.
func picked_up(z: Crate) -> void:
	c.refund_cooldown_share(z.ability, z.ability.num("refund"))
	moment("pickup", "E", c, z.global_position)
	z.finish()


## Full Throttle: he runs lighter for each crate that bursts.
func burst(z: Crate) -> void:
	var share := z.charge.num("throttle")
	if share <= 0.0 or not c.alive:
		return
	_bursts = _bursts + 1 if Game.match_time < _bursts_until else 1
	_bursts_until = Game.match_time + z.charge.num("throttle_seconds")
	c.apply_haste(minf(share * _bursts, z.charge.num("throttle_cap")), 0.0, z.charge.num("throttle_seconds"))


func died(_killer) -> void:
	_hauling = null


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	# Chased while hurt: the load stays behind in their way.
	return c.can_cast("E") and c.hp < c.max_hp * 0.4 and ai._enemy_champion_count_near(c.global_position, 3.5) > 0 \
			and not c.at_fountain() and c.cast("E", c.global_position)


func bot(ai, hp_ratio: float) -> bool:
	return _bot_jettison(ai) or _bot_haul(ai, hp_ratio) or _bot_heave(ai) or _bot_set_down(ai) or _bot_pick_up(ai, hp_ratio)


func _bot_jettison(ai) -> bool:
	if not c.can_cast("R"):
		return false
	var spots := crates().filter(func(z: Crate) -> bool: return not z.lit()).map(func(z: Crate) -> Vector3: return z.global_position)
	if spots.is_empty():
		spots = [c.global_position]
	var reach: float = c.abilities["R"].radius
	var caught := 0
	var weak := false
	for e in ai._visible_enemies():
		if not e.counts_as_voyager() or not e.targetable:
			continue
		if spots.any(func(p: Vector3) -> bool: return Game.flat_dist(p, e.global_position) <= reach):
			caught += 1
			weak = weak or e.hp < e.max_hp * 0.4
	return (caught >= 2 or weak) and c.cast("R", c.global_position)


## Over to the crate he threw only when it is worth being there.
func _bot_haul(ai, hp_ratio: float) -> bool:
	if c._recast_until.get("Q", 0.0) <= Game.match_time or not _there(thrown) or not c.can_cast("Q"):
		return false
	var at := thrown.global_position
	return hp_ratio > 0.5 and ai._enemy_valid() and ai.enemy.counts_as_voyager() and Game.flat_dist(ai.enemy.global_position, at) <= 3.5 \
			and Game.flat_dist(c.global_position, at) > 2.5 and ai._numbers_advantage() >= 0 and not ai._in_enemy_tower_range(at, 0.5) \
			and c.cast("Q", at)


func _bot_heave(ai) -> bool:
	if c._recast_until.get("Q", 0.0) > Game.match_time or not c.can_cast("Q") or not ai._enemy_valid() or not ai.enemy.counts_as_voyager():
		return false
	var a: AbilityData = c.abilities["Q"]
	var at: Vector3 = ai._predict(Game.flat_dist(c.global_position, ai.enemy.global_position) / maxf(a.speed, 0.1))
	return Game.flat_dist(c.global_position, at) <= a.cast_range + a.radius * 0.5 and c.cast("Q", at)


func _bot_set_down(ai) -> bool:
	if not c.can_cast("E"):
		return false
	var a: AbilityData = c.abilities["E"]
	var here := c.global_position
	if ai._enemy_champion_count_near(here, a.radius) > 0:
		return c.cast("E", here)
	# A wave around him, with mana to spare.
	var wave := 0
	for m in ai._visible_enemies():
		if (m is Minion or m.is_monster) and Game.flat_dist(m.global_position, here) <= a.radius:
			wave += 1
	return wave >= 3 and c.mana > c.max_mana * 0.5 and c.cast("E", here)


## Back over a set-down crate when nobody is near enough to mind.
func _bot_pick_up(ai, hp_ratio: float) -> bool:
	if hp_ratio < 0.35 or c.cooldowns.get("E", 0.0) < 3.0 or ai._enemy_champion_count_near(c.global_position, 6.0) > 0:
		return false
	for z in crates():
		if z.kind == "weight" and not z.lit() and z.left > 1.5 and Game.flat_dist(z.global_position, c.global_position) <= 5.0 \
				and ai._enemy_champion_count_near(z.global_position, 6.0) == 0 and not ai._in_enemy_tower_range(z.global_position, 0.5):
			c.order_move(z.global_position if z.left_behind else z.global_position + Vector3(-1.5 if c.team == 0 else 1.5, 0, 0))
			return true
	return false


# -------------------------------------------------------- shown on clients

static func make_zone(_kind: String) -> KitZone:
	return Crate.new()


## One crate: "crate" (Heave: flies, hits, then blocks the way), "weight" (Dead
## Weight: hurts and slows around it, can be picked up) or "load" (Jettison
## with nothing standing). `info`: s = AIR, STANDS or LIT; t, x and z = how
## long it flies and from where; w = its size; b = how far it will burst.
class Crate extends KitZone:
	const AIR := 0
	const STANDS := 1
	const LIT := 2
	const TICK := 0.5

	var ability: AbilityData = null
	## Jettison's copy once it is lit, the enemies it has hit so far (shared by
	## every crate of one press), and seconds to the burst.
	var charge: AbilityData = null
	var hits := {}
	var fuse := 0.0
	## Half its width: how close walkers get to its center.
	var size := 0.5
	## He has stepped off it since he set it down.
	var left_behind := false
	var looks = null
	var _pending := false
	var _age := 0.0
	var _ticks := 0
	var _light: AbilityData = null

	func _init() -> void:
		solid = true

	func walk_circles() -> PackedVector3Array:
		if kind != "crate" or flying():
			return PackedVector3Array()
		return PackedVector3Array([Vector3(global_position.x, global_position.z, float(info.get("w", size)))])

	func flying() -> bool:
		return int(info.get("s", STANDS)) == AIR

	func lit() -> bool:
		return charge != null

	## Jettison: it blinks, then bursts. One in the air lands first.
	func light(a: AbilityData, shared: Dictionary) -> void:
		charge = a
		hits = shared
		fuse = a.num("fuse")
		_pending = flying()
		if not _pending:
			_blink()

	func _blink() -> void:
		_pending = false
		info["s"] = LIT
		info["b"] = charge.radius
		left = maxf(left, fuse + 0.1)

	func _foes(reach: float) -> Array:
		return Game.enemies_of(team).filter(func(u) -> bool: return is_instance_valid(u) and u.alive and u.targetable and u.is_proc_target() and Game.flat_dist(u.global_position, global_position) <= reach + u.radius)

	func simulate(delta: float) -> void:
		if not is_instance_valid(caster) or kit() == null:
			finish()
			return
		_age += delta
		if flying():
			if total - left >= float(info.t):
				_land()
			return
		if lit():
			fuse -= delta
			if fuse <= 0.0:
				_burst()
				return
		if kind == "weight":
			_press()
			_wait_for_him()

	## Thrown out of the fog, it comes into sight where the viewer's sight begins:
	## where he stood is not for them to know.
	func info_for(viewer: int) -> Dictionary:
		var out := super(viewer)
		if not flying() or viewer < 0 or viewer == team or Game.vision == null:
			return out
		var here := Vector2(global_position.x, global_position.z)
		var from := Vector2(float(info.x), float(info.z))
		var steps := maxi(1, ceili(here.distance_to(from) / 0.5))
		var seen := here
		for i in range(1, steps + 1):
			var p := here.lerp(from, float(i) / steps)
			if not Game.vision.point_seen(viewer, p):
				break
			seen = p
		out.x = snappedf(seen.x, 0.01)
		out.z = snappedf(seen.y, 0.01)
		return out

	func _land() -> void:
		info["s"] = STANDS
		for k in ["t", "x", "z"]:
			info.erase(k)
		Game.invalidate_walk_obstacles()
		kit().moment("q_land", "Q", null, global_position, {"r": radius})
		var amount := AbilityRunner.scaled_damage(caster, ability)
		for u in _foes(radius):
			AbilityRunner.hit(caster, u, amount, ability)
		# Whoever it came down on ends up beside it.
		for u in Game.units:
			if is_instance_valid(u) and u.alive and not u.is_structure and not u.is_ward and not u.knocked and u.get("dashing") != true \
					and Game.flat_dist(u.global_position, global_position) < size + u.radius:
				u.global_position = Game.push_out_of_rocks(u.global_position, u.radius, u.global_position)
		kit().landed(self)
		if _pending:
			_blink()

	## Dead Weight: half a second's damage at a time, and the slow only at first.
	func _press() -> void:
		if _age < _ticks * TICK or _ticks >= roundi(total / TICK):
			return
		var a := ability
		if _ticks * TICK >= ability.num("slow_seconds"):
			if _light == null:
				_light = ability.duplicate()
				_light.slow_pct = 0.0
			a = _light
		_ticks += 1
		var amount := AbilityRunner.scaled_damage(caster, ability) * TICK
		for u in _foes(radius):
			AbilityRunner.hit(caster, u, amount, a)

	func _wait_for_him() -> void:
		if not caster.alive or lit():
			return
		var on_it: bool = Game.flat_dist(caster.global_position, global_position) <= size + caster.radius
		if not on_it:
			left_behind = true
		elif left_behind:
			kit().picked_up(self)

	func _burst() -> void:
		var amount := AbilityRunner.scaled_damage(caster, charge)
		# Several go off at once: only the first is heard.
		kit().moment("r_more" if hits.has("heard") else "r_land", "R", null, global_position, {"r": charge.radius})
		hits["heard"] = true
		for u in _foes(charge.radius):
			var again: bool = hits.has(u)
			hits[u] = true
			AbilityRunner.hit(caster, u, amount * (charge.num("again") if again else 1.0), charge)
		kit().burst(self)
		finish()

	func finish() -> void:
		if not visual_only and is_instance_valid(caster) and kit() != null and not is_queued_for_deletion():
			kit().lost(self)
		super.finish()

	func present(delta: float) -> void:
		if not AbilityFx.enabled():
			return
		if looks == null:
			looks = FxKit.script_for(FxCatalog.recipe("ballast:E" if kind == "weight" else "ballast:Q", "", caster if is_instance_valid(caster) else self)).crate(self)
			SkinKit.painting = null
		looks.follow(self, delta)
