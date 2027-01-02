class_name LumenKit
extends VoyagerKit
## Lumen, the medical drone. Glint is a shot that mends the allies it passes and
## bounces off terrain once. Nanite Mend holds a beam on an ally that an enemy
## can cut by standing in it. Mass Reboot puts a clock on every ally near Lumen:
## while it runs, whoever would be knocked out only collapses, and gets back up
## when it ends. Halo Field is a plain shield. Numbers: data/lumen.tres.

## How finely the bot traces where a Glint would go, in meters.
const TRACE_STEP := 0.4

## Mass Reboot: seconds until it covers everyone, seconds until it ends, the
## ability as it was cast, and the clocks out.
var _boot := -1.0
var _cover := -1.0
var _reboot: AbilityData = null
var _clocks: Array = []


func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var s := Glint.new()
			s.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = c.global_position + Vector3(0, 1.0, 0)
		"W":
			_hold_beam(a, AbilityRunner.ally_target(c, point, a.cast_range))
		"R":
			_reboot = a
			_boot = a.delay


func tick(delta: float) -> void:
	if _boot >= 0.0:
		_boot -= delta
		if not c.alive:
			_boot = -1.0
		elif _boot <= 0.0:
			_boot = -1.0
			_start_clocks()
	if _cover >= 0.0:
		_cover -= delta
		if _cover <= 0.0:
			_cover = -1.0
			_end_clocks()


func _allies() -> Array:
	return Game.voyagers.filter(func(u): return is_instance_valid(u) and u.alive and u.is_champion and u.team == c.team)


## Heals `u` for `amount` and tells everything that listens to Lumen's heals.
func give(u: Champion, amount: float) -> void:
	u.heal(AbilityRunner.ally_amount(c, u, amount), c)
	Relics.on_support(c, u, "heal")


# ----------------------------------------------------------- Nanite Mend

## The beam Lumen is holding, or null. Clients have a copy of it.
func beam() -> Beam:
	for z in KitZone.active:
		if z is Beam and z.caster == c and z.visual_only == c.puppet and not z.is_queued_for_deletion():
			return z
	return null


func _hold_beam(a: AbilityData, on: Champion) -> void:
	var z := Beam.new()
	z.kit_id = id()
	z.kind = "beam"
	z.radius = a.width * 0.5
	z.mend = a
	z.host = on
	z.place(c, on.global_position, a.duration)
	open_recast("W", a.duration)


func recast(a: AbilityData, point: Vector3) -> bool:
	var z := beam()
	if z == null:
		return true
	if not z.hop(point):
		z.finish()
	return true


## The beam closes the window itself when it ends.
func keeps_recast(_a: AbilityData) -> bool:
	return beam() != null


func why_not(a: AbilityData, point: Vector3) -> String:
	if a.key == "W" and beam() == null:
		var t = AbilityRunner.ally_target(c, point, a.cast_range)
		if t != c and cut_by(t, a.width * 0.5) != null:
			return "An enemy Voyager is in the way"
	return ""


## The enemy Voyager standing between Lumen and `on`, or null. Only one
## Lumen's team can see.
func cut_by(on, half: float):
	for e in Game.voyager_likes():
		if is_instance_valid(e) and e.alive and e.team != c.team and e.targetable and not (e is Champion and e.ghost_time > 0.0) and Game.can_see(c.team, e) \
				and AbilityRunner._seg_dist(c.global_position, on.global_position, e.global_position) <= half + e.radius:
			return e
	return null


func can_attack(_t) -> bool:
	return beam() == null


func move_mult() -> float:
	return num("W", "walk") if beam() != null else 1.0


func controlled(what: String) -> void:
	if what != "root":
		_drop_beam()


func died(_killer) -> void:
	_drop_beam()


func _drop_beam() -> void:
	var z := beam()
	if z != null:
		z.finish()


# ----------------------------------------------------------- Mass Reboot

func playing() -> bool:
	return _boot >= 0.0 or _cover >= 0.0


func _start_clocks() -> void:
	_clocks.clear()
	_cover = _reboot.duration
	for u in _allies():
		if Game.flat_dist(u.global_position, c.global_position) > _reboot.ally_radius + u.radius or Game.in_arena(u.global_position) != Game.in_arena(c.global_position):
			continue
		var z := Clock.new()
		z.kit_id = id()
		z.kind = "clock"
		z.radius = u.radius
		z.host = u
		z.place(c, u.global_position, _reboot.duration + 0.1)
		_clocks.append(z)
		if _reboot.cleanses:
			u.cleanse(0.0)
	LoreBondsC.hold_hum(c, _reboot.duration)


## Everyone who collapsed gets back up, and everyone still standing is healed.
func _end_clocks() -> void:
	var standing := []
	var middle := Vector3.ZERO
	var n := 0
	for z in _clocks:
		if not is_instance_valid(z) or z.is_queued_for_deletion() or not is_instance_valid(z.host) or not z.host.alive:
			continue
		var u: Champion = z.host
		middle += u.global_position
		n += 1
		if z.fallen:
			u.stasis_time = 0.0
			u.targetable = u.may_be_targeted()
			u.hp = maxf(u.hp, u.max_hp * _reboot.num("back"))
			Game.emit_fx("buffed", u, null, {"ability": _reboot, "source": c})
		else:
			standing.append(u)
		z.finish()
	_clocks.clear()
	if n == 0:
		return
	var amount := LoreBondsC.heal_cast(c, _reboot, c, standing, _reboot.num("heal") + _reboot.num("heal_nrg") * c.ability_power)
	for u in standing:
		give(u, amount)
		Game.emit_fx("buffed", u, null, {"ability": _reboot, "source": c})
	moment("reboot", "R", null, middle / n)


# -------------------------------------------------------------------- bots

## While the beam is out: step aside from an enemy about to cut it, stay near
## enough, and let go when it has nothing left to mend.
func bot_urgent(ai) -> bool:
	var z := beam()
	if z == null or z.host == c or not is_instance_valid(z.host):
		return false
	var on: Champion = z.host
	if on.hp >= on.max_hp - 1.0 and not ai._enemy_champion_near(on, 8.0):
		return c.cast("W", c.global_position)
	if z.can_hop() and on.hp >= on.max_hp * 0.9:
		for u in _allies():
			if u != on and u != c and u.hp < u.max_hp * 0.6 and Game.flat_dist(u.global_position, on.global_position) <= z.mend.num("hop") + u.radius:
				return c.cast("W", u.global_position)
	var me := c.global_position
	var way: Vector3 = me.direction_to(on.global_position)
	for e in ai._visible_enemies():
		if not e.counts_as_voyager() or not e.alive:
			continue
		var to: Vector3 = e.global_position - me
		var side := to - way * to.dot(way)
		side.y = 0.0
		if AbilityRunner._seg_dist(me, on.global_position, e.global_position) <= z.radius + e.radius + 0.9:
			var off: Vector3 = -side.normalized() if side.length() > 0.05 else Vector3(way.z, 0, -way.x)
			var spot: Vector3 = Game.push_out_of_rocks(me + off * 2.0, c.radius)
			if not ai._in_enemy_tower_range(spot, 0.0):
				c.order_move(spot)
				return true
	if Game.flat_dist(me, on.global_position) > z.mend.num("leash") - 1.5:
		c.order_move(on.global_position - way * 4.0)
		return true
	return false


func bot_support(ai) -> bool:
	return _bot_reboot(ai) or _bot_beam(ai) or _bot_mending_glint(ai)


## Two allies below 35% health, or one below 20% with an enemy close.
func _bot_reboot(ai) -> bool:
	if not c.can_cast("R") or playing():
		return false
	var a: AbilityData = c.abilities.R
	var low := 0
	var worst := false
	for u in _allies():
		# Leave some room: they move while it starts.
		if Game.flat_dist(u.global_position, c.global_position) > a.ally_radius - 1.0 or not ai._enemy_champion_near(u, 9.0):
			continue
		low += int(u.hp < u.max_hp * 0.35)
		worst = worst or u.hp < u.max_hp * 0.2
	return (low >= 2 or worst) and c.cast("R", c.global_position)


## The most hurt ally in reach, sooner when they are being hit. Itself only
## when nobody else needs it.
func _bot_beam(ai) -> bool:
	if not c.can_cast("W") or beam() != null:
		return false
	var a: AbilityData = c.abilities.W
	var best: Champion = null
	for u in _allies():
		if u == c or u.in_stasis() or Game.flat_dist(u.global_position, c.global_position) > a.cast_range:
			continue
		if u.hp >= u.max_hp * (0.8 if ai._under_fire(u) else 0.65) or cut_by(u, a.width * 0.5) != null:
			continue
		if best == null or u.hp / u.max_hp < best.hp / best.max_hp:
			best = u
	if best == null and c.hp < c.max_hp * 0.4 and not ai._enemy_champion_near(c, 6.0):
		best = c
	return best != null and c.cast("W", best.global_position)


## Out of a fight's reach, a Glint through a hurt ally is still a heal.
func _bot_mending_glint(ai) -> bool:
	return c.can_cast("Q") and beam() == null and _bot_glint(ai, 0.9)


func bot(ai, _hp_ratio: float) -> bool:
	return c.can_cast("Q") and _bot_glint(ai, 1.0)


## Fires the best Glint in reach if it is worth `least`: an enemy Voyager it
## would hit first counts 1, every hurt ally it passes up to 0.9. It looks at
## the straight shots, and at the bounces off any wall close by.
func _bot_glint(ai, least: float) -> bool:
	var a: AbilityData = c.abilities.Q
	var me := c.global_position
	var foes: Array = ai._visible_enemies().filter(func(e): return not e.is_structure and not e.is_ward and Game.flat_dist(e.global_position, me) <= a.cast_range + a.num("bounce"))
	var hurt := _allies().filter(func(u): return u != c and u.hp < u.max_hp * 0.85 and Game.flat_dist(u.global_position, me) <= a.cast_range)
	var aims := []
	if ai._enemy_valid() and ai.enemy.counts_as_voyager():
		aims.append(ai._predict(Game.flat_dist(ai.enemy.global_position, me) / a.speed))
	for u in hurt:
		aims.append(u.global_position)
	if aims.is_empty():
		return false
	for i in 12:
		aims.append(me + Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0)) * 3.0)
	var best := least - 0.001
	var pick = null
	for aim: Vector3 in aims:
		var worth := _glint_worth(a, me, me.direction_to(Vector3(aim.x, me.y, aim.z)), foes, hurt)
		if worth > best:
			best = worth
			pick = aim
	return pick != null and c.cast("Q", pick)


func _glint_worth(a: AbilityData, from: Vector3, way: Vector3, foes: Array, hurt: Array) -> float:
	var worth := 0.0
	var passed := {}
	var half := a.width * 0.5
	var at := from
	var left := a.cast_range
	var bounced := false
	while left > 0.0:
		var next := at + way * TRACE_STEP
		left -= TRACE_STEP
		for u in hurt:
			if not passed.has(u) and AbilityRunner._seg_dist(at, next, u.global_position) <= half + u.radius:
				passed[u] = true
				worth += minf(0.9, 1.5 * (1.0 - u.hp / u.max_hp))
		for e in foes:
			if not passed.has(e) and AbilityRunner._seg_dist(at, next, e.global_position) <= half + e.radius:
				passed[e] = true
				worth += 1.0 if e.counts_as_voyager() else 0.0
				if not a.pierce:
					return worth
		at = next
		if not bounced:
			var out := Glint.wall_way(at, way, half)
			if out != Vector3.ZERO:
				bounced = true
				way = way.bounce(out)
				left = a.num("bounce")
	return worth


# ----------------------------------------------------- what it leaves behind

static func make_zone(what: String) -> KitZone:
	match what:
		"beam":
			return Beam.new()
		"clock":
			return Clock.new()
	return KitZone.new()


## Glint: a shot that heals allied Voyagers on its way. The first terrain it
## touches turns it round once, as a second shot with what is left of the first
## (whom it hit, whom it healed).
class Glint extends Skillshot:
	var bounced := false
	var _mended := {}

	func _process(delta: float) -> void:
		var before := global_position
		super(delta)
		if visual_only or ability == null:
			return
		_mend(before)
		if bounced or is_queued_for_deletion():
			return
		var out := wall_way(global_position, dir, width * 0.5)
		if out != Vector3.ZERO:
			_bounce(out)

	func _mend(before: Vector3) -> void:
		var k := VoyagerKit.of(caster, "lumen") as LumenKit
		if k == null or _reflected:
			return
		for u in k._allies():
			if u == caster or _mended.has(u) or AbilityRunner._seg_dist(before, global_position, u.global_position) > width * 0.5 + u.radius:
				continue
			_mended[u] = true
			k.give(u, ability.num("heal") + ability.num("heal_nrg") * caster.ability_power)
			Game.emit_fx("buffed", u, null, {"ability": ability, "source": caster})

	func _bounce(out: Vector3) -> void:
		var s := Glint.new()
		s.setup(caster, dir.bounce(out).normalized(), damage, speed, ability.num("bounce"), width, ability)
		s.fx_style = fx_style
		s.talent_pierce = talent_pierce
		s.bounced = true
		s._hit = _hit
		s._mended = _mended
		get_parent().add_child(s)
		s.global_position = global_position
		var k := VoyagerKit.of(caster, "lumen")
		if k != null:
			k.moment("bounce", "Q", null, global_position, {"px": s.dir.x, "pz": s.dir.z})
		_done()

	## The way out of the terrain a shot of half-width `r` touches at `p` while
	## it flies along `way`, or zero when it touches none or already leaves it.
	static func wall_way(p: Vector3, way: Vector3, r: float) -> Vector3:
		var flat := Vector3(p.x, 0.0, p.z)
		var free: Vector3 = Game.clamp_to_map(flat)
		if Game.flat_dist(free, flat) <= 0.01:
			free = flat.clamp(Vector3(r - Game.map_half.x, 0, r - Game.map_half.y), Vector3(Game.map_half.x - r, 0, Game.map_half.y - r))
		if Game.flat_dist(free, flat) <= 0.01:
			free = Game.push_out_of_rocks(flat, r, null, false)
		var out := Vector3(free.x - flat.x, 0.0, free.z - flat.z)
		if out.length() <= 0.01:
			return Vector3.ZERO
		out = out.normalized()
		return out if out.dot(way) < -0.02 else Vector3.ZERO


## Nanite Mend's beam, from Lumen to `host`. It heals in steps of TICK, a share
## of the healing per second each time.
class Beam extends KitZone:
	const TICK := 0.5
	var mend: AbilityData
	var _ticks := 0
	var _hopped := false

	func pose_of(u) -> String:
		return "beam" if u == caster else ""

	func simulate(_delta: float) -> void:
		var k := kit() as LumenKit
		if k == null:
			finish()
			return
		if host != caster:
			if Game.flat_dist(host.global_position, caster.global_position) > mend.num("leash") + host.radius or Game.in_arena(host.global_position) != Game.in_arena(caster.global_position):
				_snap(k, host.global_position)
				return
			var e = k.cut_by(host, radius)
			if e != null:
				_snap(k, e.global_position)
				return
		while total - left >= TICK * (_ticks + 1) - 0.0001:
			_ticks += 1
			_heal(k)

	func _heal(k: LumenKit) -> void:
		var amount: float = (mend.num("heal") + mend.num("heal_nrg") * caster.ability_power) * TICK
		var got := [host]
		if mend.ally_radius > 0.0:
			for u in k._allies():
				if u != host and Game.flat_dist(u.global_position, host.global_position) <= mend.ally_radius + u.radius:
					got.append(u)
		for u in got:
			k.give(u, amount * (mend.num("self_share") if u == caster else 1.0))
		LoreBondsC.heal_cast(caster, mend, host, got, amount)
		if _ticks % 2 == 1:
			for u in got:
				Game.emit_fx("buffed", u, null, {"ability": mend, "source": caster})

	func can_hop() -> bool:
		return mend != null and mend.num("hop") > 0.0 and not _hopped

	## Rapid Mend: moves the beam to the other ally `point` is on. False when the
	## press means to stop it.
	func hop(point: Vector3) -> bool:
		if not can_hop():
			return false
		var best: Champion = null
		var least: float = Game.flat_dist(host.global_position, point)
		for u in (kit() as LumenKit)._allies():
			var d := Game.flat_dist(u.global_position, point)
			if u != host and u != caster and d < least and Game.flat_dist(u.global_position, host.global_position) <= mend.num("hop") + u.radius \
					and Game.flat_dist(u.global_position, caster.global_position) <= mend.num("leash") + u.radius:
				least = d
				best = u
		if best == null:
			return false
		_hopped = true
		host = best
		global_position = Vector3(best.global_position.x, 0.0, best.global_position.z)
		Game.emit_fx("buffed", best, null, {"ability": mend, "source": caster})
		return true

	func _snap(k: LumenKit, at: Vector3) -> void:
		k.moment("snap", "W", null, at)
		finish()

	func finish() -> void:
		if not visual_only and is_instance_valid(caster) and caster.kit != null:
			caster.kit.close_recast("W")
		super()

	## Never a way to see a hidden ally.
	func seen_by(viewer: int) -> bool:
		return viewer < 0 or viewer == team or (is_instance_valid(host) and Game.can_see(viewer, host))

	func present(delta: float) -> void:
		LumenFx.beam(self, delta)


## Mass Reboot's clock on `host`: they can't be knocked out while it runs.
class Clock extends KitZone:
	var fallen := false

	func pose_of(u) -> String:
		return "collapsed" if u == host and info.get("d", 0) == 1 else ""

	func saves(u, _killer) -> bool:
		if u != host:
			return false
		if not fallen:
			fallen = true
			info = {"d": 1}
			u.enter_stasis(left)
			var k := kit()
			if k != null:
				k.moment("collapse", "R", u)
		return true

	func seen_by(viewer: int) -> bool:
		return viewer < 0 or viewer == team or (is_instance_valid(host) and Game.can_see(viewer, host))

	func present(delta: float) -> void:
		LumenFx.clock(self, delta)
