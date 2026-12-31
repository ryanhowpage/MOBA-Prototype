class_name LaunchpadTrenchKit
extends VoyagerKit
## Launchpad's Flame Trench: a strip of burning deck in front of him. Whoever he
## launches over it comes down in a burst of flame. His other abilities and his
## passive are in abilities/launchpad_kit.gd (Champion.launchpad), whose flights
## report here. Numbers: data/launchpad.tres.

const TICK := 0.5


func cast(a: AbilityData, _point: Vector3, dir: Vector3) -> void:
	if a.key != "Q":
		return
	var z := Trench.new()
	z.kind = "trench"
	z.dir = dir
	z.radius = a.cast_range * 0.5
	z.info = {"w": a.width, "h": a.num("burn") > 0.0}
	z.fuel = a
	z.place(c, c.global_position + dir * (c.radius + z.radius), a.duration)
	for u in z.enemies():
		AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
	z.simulate(0.0)


## His trenches that burn now.
func trenches() -> Array:
	return KitZone.active.filter(func(z): return z is Trench and not z.visual_only and z.caster == c and not z.is_queued_for_deletion())


# ----------------------------------------------------------------- flights

## A flight `f` moved `u` from `was` to where they are now. Remembers the first
## of its launcher's trenches it passes over.
static func flew(f: Dictionary, u, was: Vector3) -> void:
	if f.has("fuel") or not is_instance_valid(f.caster) or not f.caster.kit is LaunchpadTrenchKit:
		return
	for z in f.caster.kit.trenches():
		if z.crossed(was, u.global_position, u.radius):
			f["fuel"] = z.fuel
			f.caster.kit.moment("caught", "Q", u)
			return


## The end of a flight: whoever took fire along lands with it.
static func landed(f: Dictionary, u) -> void:
	if not f.has("fuel") or not is_instance_valid(f.caster) or not u.alive:
		return
	var by: Champion = f.caster
	var a: AbilityData = f.fuel
	var at: Vector3 = u.global_position
	by.kit.moment("burst", "Q", null, at, {"r": a.radius})
	for e in Game.enemies_of(by.team):
		if e.is_proc_target() and Game.flat_dist(at, e.global_position) <= a.radius + e.radius:
			AbilityRunner.hit(by, e, a.num("burst") + a.num("burst_health") * by.bonus_health(), a)


# -------------------------------------------------------------------- bots

## Before a launch with `next` toward `at`: burns the way there first. True
## when it did.
func bot_lay(at: Vector3, next: String) -> bool:
	var q: AbilityData = c.abilities.Q
	if not c.can_cast("Q") or not c.can_cast(next) or c.mana < q.mana_cost + c.abilities[next].mana_cost:
		return false
	if Game.flat_dist(c.global_position, at) < c.radius + 1.0:
		return false
	for z in trenches():
		if z.crossed(c.global_position, at, c.radius):
			return false
	return c.cast("Q", at)


static func make_zone(_what: String) -> KitZone:
	return Trench.new()


## The burning strip: `radius` is half its length, info.w its width, and `dir`
## runs along it. info.h: it burns whoever stands on it (Hot Trench).
class Trench extends KitZone:
	var fuel: AbilityData
	var _slowed: Array = []
	var _next := TICK

	func width() -> float:
		return info.get("w", 1.5)

	## True when a circle of `r` at `at` touches the strip.
	func touches(at: Vector3, r: float) -> bool:
		var off := at - global_position
		var along := absf(off.x * dir.x + off.z * dir.z) - radius
		var across := absf(off.x * dir.z - off.z * dir.x) - width() * 0.5
		return Vector2(maxf(along, 0.0), maxf(across, 0.0)).length() <= r

	## True when moving from `from` to `to` passes over it.
	func crossed(from: Vector3, to: Vector3, r: float) -> bool:
		var steps := maxi(1, ceili(Game.flat_dist(from, to) / 0.5))
		for i in steps + 1:
			if touches(from.lerp(to, float(i) / steps), r):
				return true
		return false

	func enemies() -> Array:
		return Game.enemies_of(team).filter(func(u): return u.is_proc_target() and touches(u.global_position, u.radius))

	func simulate(delta: float) -> void:
		var on := enemies()
		for u in _slowed:
			if is_instance_valid(u) and not on.has(u):
				u.proximity_slows.erase(self)
		for u in on:
			u.proximity_slows[self] = fuel.num("slow")
		_slowed = on
		_next -= delta
		if _next <= 0.0:
			_next += TICK
			if fuel.num("burn") > 0.0:
				for u in on:
					u.take_damage(fuel.num("burn") * TICK, caster if is_instance_valid(caster) else null, Unit.DMG_KINETIC)

	func _exit_tree() -> void:
		super._exit_tree()
		for u in _slowed:
			if is_instance_valid(u):
				u.proximity_slows.erase(self)

	func present(delta: float) -> void:
		preload("res://visuals/fx_kits/launchpad.gd").trench_zone(self, delta)
