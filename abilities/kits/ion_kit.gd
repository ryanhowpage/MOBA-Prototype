class_name IonKit
extends VoyagerKit
## Ion: every ability hit leaves a static charge on an enemy Voyager. At a full
## load the next Arc Pulse stuns them and spends it. The charges are marks
## ("static"), so both teams see them; the kit only remembers who was just stunned.

## Unit id -> the match time from which it can be charged again.
var _drained_at := {}
## Sparks carried out of a Static Field: unit id -> {"u", "until", "a": the field's ability}.
var _sparks := {}
## The enemy Voyagers the Static Fan going off right now has hit.
var _fanned: Array = []


## Static Field: hurts and slows like any field. It charges a Voyager as it
## catches them and again for the time they stay, and whoever walks out carries
## a spark.
class Storm extends FieldEffect:
	## Enemy Voyager inside -> seconds since their last charge from it.
	var _in := {}
	var _sparked := {}

	func _process(delta: float) -> void:
		var before := _time
		super(delta)
		if visual_only or not is_instance_valid(caster) or not caster is Champion or not caster.kit is IonKit:
			return
		if _time < ability.delay or before >= ability.delay + ability.duration:
			return
		var kit: IonKit = caster.kit
		var every := ability.num("charge_every")
		for e in Game.enemies_of(team):
			if not e.counts_as_voyager() or not e.is_proc_target():
				continue
			var inside: bool = e.alive and Game.flat_dist(global_position, e.global_position) <= ability.radius + e.radius
			if not inside:
				if _in.has(e):
					_in.erase(e)
					if e.alive and not _sparked.has(e):
						_sparked[e] = true
						kit.give_spark(e, ability)
			elif not _in.has(e):
				_in[e] = 0.0
				if not _sparked.has(e):
					kit.charge(e, 1)
			else:
				_in[e] += delta
				if _in[e] >= every - 0.001:
					_in[e] -= every
					kit.charge(e, 1)


## Static Fan: once everyone in it is hit, the charge runs outward. Whoever
## stands behind a charged Voyager gets as many charges as they have.
class Fan extends ConeEffect:
	func _strike() -> void:
		if not is_instance_valid(caster) or not caster is Champion or not caster.kit is IonKit:
			super()
			return
		var kit: IonKit = caster.kit
		kit._fanned.clear()
		super()
		kit.spread(global_position)


static func make_zone(_what: String) -> KitZone:
	return KitZone.new()


# ---------------------------------------------------------------- the charge

func full() -> int:
	return int(pnum("full"))


func charges(t) -> int:
	return marks_on(t, "static")


func _chargeable(t) -> bool:
	return not c.puppet and not is_guest() and is_instance_valid(t) and t.alive and t.counts_as_voyager() and t.team != c.team \
			and t.is_proc_target() and not t.in_stasis()


func charge(t, n: int) -> void:
	if n > 0:
		charge_to(t, charges(t) + n)


## Brings `t` to `n` charges and starts their time over.
func charge_to(t, n: int) -> void:
	if not _chargeable(t) or Game.match_time < float(_drained_at.get(t.get_instance_id(), 0.0)):
		return
	var had := charges(t)
	n = clampi(n, had, full())
	set_marks(t, "static", n, full(), pnum("lasts"))
	if n == full() and had < n:
		moment("full", "passive", t)


func ability_hit(t) -> void:
	# Static Field's ticks name no ability: Storm counts the time instead.
	var a = Unit.pending_hit_ability
	if is_guest() or a == null or not c.abilities.has(a.key) or c.abilities[a.key].display_name != a.display_name or not _chargeable(t):
		return
	if a.key == "Q" and charges(t) >= full():
		_discharge(t)
		return
	if a.key == "E":
		_fanned.append(t)
	charge(t, 1)


## A full load goes off. If the stun can't take hold, the charges stay.
func _discharge(t) -> void:
	var seconds := pnum("stun")
	if not t.apply_stun(seconds):
		charge(t, 1)
		return
	t.mark_cc(c, seconds, true)
	set_marks(t, "static", 0, 0, 0.0)
	_drained_at[t.get_instance_id()] = Game.match_time + pnum("again")
	Game.emit_fx("stunned", t, null, {"source": c})
	moment("stun", "passive", t, Vector3.INF, {"dur": t.cc_duration(seconds)})


## Everyone the fan hit, from Ion outward: each has at least what those in
## front of them have.
func spread(origin: Vector3) -> void:
	var hit := _fanned.filter(func(e): return is_instance_valid(e) and e.alive)
	_fanned = []
	hit.sort_custom(func(x, y): return Game.flat_dist(origin, x.global_position) < Game.flat_dist(origin, y.global_position))
	var most := 0
	var from = null
	for e in hit:
		var has := charges(e)
		if from != null and most > has:
			charge_to(e, most)
			if charges(e) > has:
				_arc("run", "E", from, e)
		if charges(e) >= most:
			most = charges(e)
			from = e


## A bolt from `a` to `b`, for the effects.
func _arc(what: String, key: String, a, b) -> void:
	var d: Vector3 = a.global_position - b.global_position
	moment(what, key, b, Vector3.INF, {"px": d.x, "pz": d.z})


func unit_died(u, _killer, _by_us: bool) -> void:
	_drained_at.erase(u.get_instance_id())
	_sparks.erase(u.get_instance_id())


# ----------------------------------------------------------------- the spark

func give_spark(t, a: AbilityData) -> void:
	if is_guest() or not _chargeable(t):
		return
	_sparks[t.get_instance_id()] = {"u": t, "until": Game.match_time + a.num("spark_time"), "a": a}
	set_marks(t, "spark", 1, 1, a.num("spark_time"))


func tick(_delta: float) -> void:
	for id in _sparks.keys():
		if not _sparks.has(id):
			continue  # a jump just killed them
		var s: Dictionary = _sparks[id]
		if not is_instance_valid(s.u) or not s.u.alive or s.until <= Game.match_time:
			_sparks.erase(id)
			continue
		var to = _spark_target(s.u, s.a.num("spark_range"))
		if to == null:
			continue
		_sparks.erase(id)
		set_marks(s.u, "spark", 0, 0, 0.0)
		_arc("spark", "W", s.u, to)
		charge(s.u, 1)
		var bolt: AbilityData = s.a.duplicate()
		bolt.damage = s.a.num("spark")
		bolt.ap_ratio = s.a.num("spark_nrg")
		bolt.slow_pct = 0.0
		bolt.silence_duration = 0.0
		AbilityRunner.hit(c, to, AbilityRunner.scaled_damage(c, bolt), bolt)


func _spark_target(from, reach: float):
	var best = null
	for e in Game.enemies_of(c.team):
		if e == from or not _chargeable(e) or not e.targetable:
			continue
		var d := Game.flat_dist(from.global_position, e.global_position)
		if d <= reach:
			reach = d
			best = e
	return best


# ---------------------------------------------------------------- abilities

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var s := Skillshot.new()
			s.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = c.global_position + Vector3(0, 1, 0)
		"W":
			var at := c.global_position + (point - c.global_position).limit_length(a.cast_range)
			var f := Storm.new()
			f.setup(c, AbilityRunner.scaled_damage(c, a), a)
			Game.world.add_child(f)
			f.global_position = Game.clamp_near(c.global_position, Vector3(at.x, 0.0, at.z))
		"E":
			var fan := Fan.new()
			fan.setup(c, dir, AbilityRunner.scaled_damage(c, a), a)
			Game.world.add_child(fan)
			fan.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)


# --------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	if ai._ability_delay > 0.0 or not ai._enemy_valid() or not ai.enemy.counts_as_voyager() or not ai._tower_attack_safe(ai.enemy, hp_ratio):
		return false
	var foes: Array = ai._visible_enemies().filter(func(e): return e.counts_as_voyager() and e.alive and e.targetable)
	if _bot_pulse(foes, true) or _bot_field(ai, foes) or _bot_fan(foes) or _bot_pulse([ai.enemy] if foes.all(func(e): return charges(e) <= 1) else [], false):
		ai._ability_delay = ai._rng.randf_range(0.5, 1.2)
		return true
	return false


## Arc Pulse at the nearest of `foes` it would reach first: one with a full load
## (`loaded`), or anyone.
func _bot_pulse(foes: Array, loaded: bool) -> bool:
	if not c.can_cast("Q"):
		return false
	var a: AbilityData = c.abilities["Q"]
	var best := Vector3.INF
	var least := a.cast_range
	for e in foes:
		var at := _ahead(e, Game.flat_dist(c.global_position, e.global_position) / a.speed)
		var d := Game.flat_dist(c.global_position, at)
		if d <= least and (not loaded or charges(e) >= full()) and (a.pierce or _clear(e, at, a.width * 0.5)):
			least = d
			best = at
	return best.is_finite() and c.cast("Q", best)


## Static Field on the enemy who stands closest to another one, so the spark has
## somewhere to go.
func _bot_field(ai, foes: Array) -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities["W"]
	var pick = null
	var least := INF
	for e in foes:
		if Game.flat_dist(c.global_position, e.global_position) > a.cast_range + 1.0:
			continue
		var gap := 100.0 if e == ai.enemy else 200.0
		for o in foes:
			if o != e:
				gap = minf(gap, Game.flat_dist(e.global_position, o.global_position))
		if gap < least:
			least = gap
			pick = e
	return pick != null and c.cast("W", _ahead(pick, a.delay + 0.1))


## Static Fan where it leaves the most charges: a loaded enemy in front of others.
func _bot_fan(foes: Array) -> bool:
	if not c.can_cast("E"):
		return false
	var a: AbilityData = c.abilities["E"]
	var reach: Array = foes.filter(func(e): return Game.flat_dist(c.global_position, e.global_position) <= a.cast_range + e.radius * 0.5)
	reach.sort_custom(func(x, y): return Game.flat_dist(c.global_position, x.global_position) < Game.flat_dist(c.global_position, y.global_position))
	var best := Vector3.ZERO
	var most := 0
	for i in reach.size():
		for j in range(i, reach.size()):
			var way: Vector3 = (_way(reach[i]) + _way(reach[j])) * 0.5
			if way.length() < 0.1:
				continue
			way = way.normalized()
			var gain := 0
			var front := 0
			for e in reach:
				if ConeEffect.covers(c.global_position, way, a.cast_range, a.cone_angle * 0.9, e.global_position, 0.0):
					front = mini(maxi(front, charges(e) + 1), full())
					gain += 1 + front - charges(e)
			if gain > most:
				most = gain
				best = way
	return most > 0 and c.cast("E", c.global_position + best * a.cast_range)


func _way(e) -> Vector3:
	var d: Vector3 = e.global_position - c.global_position
	return Vector3(d.x, 0.0, d.z).normalized()


func _ahead(e, seconds: float) -> Vector3:
	return Game.clamp_to_map(e.global_position + e.velocity * seconds)


## True if nobody else stands in the shot's way to `e` at `at`.
func _clear(e, at: Vector3, half: float) -> bool:
	var to := Vector3(at.x - c.global_position.x, 0.0, at.z - c.global_position.z)
	var far := to.length()
	if far < 0.1:
		return true
	to /= far
	for o in Game.enemies_of(c.team):
		if o == e or not o.alive or o.is_structure or o.is_ward:
			continue
		var d := Vector3(o.global_position.x - c.global_position.x, 0.0, o.global_position.z - c.global_position.z)
		var along := d.dot(to)
		if along > 0.0 and along < far and (d - to * along).length() <= half + o.radius:
			return false
	return true
