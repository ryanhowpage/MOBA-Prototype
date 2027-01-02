class_name RimeKit
extends VoyagerKit
## Rime: everything adds a step of cold. Chilled, slowed, frozen. The steps are
## Frostbite's; the abilities only say how many they add.

const CHILLED := 1
const SLOWED := 2
const FROZEN := 3

## The cold on each enemy: unit id -> {"u", "n": its step, "until"}.
var _cold := {}
## Unit id -> the match time from which it can be frozen again.
var _warm_at := {}
## Seconds of Frost Shell left, and the block it is drawn as.
var _shell := 0.0
var _shell_on := 0.0
var _block: Block = null


## Ice Lance. Where it stops, a pillar stands: behind the enemy it hit, as Rime
## sees them, so it cuts off their way out.
class Lance extends Skillshot:
	func _done() -> void:
		if not visual_only and not is_queued_for_deletion() and is_instance_valid(caster) and caster is Champion and caster.kit is RimeKit:
			var at := global_position
			var wide: float = ability.num("pillar_width") * 0.5
			if not ability.pierce:
				for e in _hit:
					if is_instance_valid(e):
						at = e.global_position + dir * (e.radius + wide + 0.05)
			var p := Pillar.new()
			p.radius = wide
			p.place(caster, Game.clamp_near(caster.global_position, at), ability.num("pillar_time"))
		super()


## The ice pillar: nobody walks through it.
class Pillar extends KitZone:
	func _init() -> void:
		kind = "pillar"
		solid = true

	func walk_circles() -> PackedVector3Array:
		return PackedVector3Array([Vector3(global_position.x, global_position.z, radius)])

	func present(_delta: float) -> void:
		RimeKit._look(self, "rime:Q", "pillar_look")

	func finish() -> void:
		if Game.presentation:
			RimeKit._look(self, "rime:Q", "pillar_gone")
		super()


## Cryo Field: hurts like any field, and adds cold for the time spent on it. The
## sliding is a SlickFloor on the same spot.
class Ice extends FieldEffect:
	## Enemy -> seconds on the ice since its last step of cold.
	var _on := {}

	func _process(delta: float) -> void:
		var before := _time
		super(delta)
		if visual_only or not is_instance_valid(caster) or not caster is Champion or not caster.kit is RimeKit:
			return
		var on := minf(_time, ability.delay + ability.duration) - maxf(before, ability.delay)
		if on <= 0.0:
			return
		var every := ability.num("cold_every")
		for e in Game.enemies_of(team):
			if e.is_structure or e.is_ward or not e.alive or Game.flat_dist(global_position, e.global_position) > ability.radius + e.radius:
				continue
			_on[e] = float(_on.get(e, 0.0)) + on
			if _on[e] >= every - 0.02:
				_on[e] -= every
				caster.kit.chill(e, 1)


## Frost Shell's block of ice, with the ring it will shatter in.
class Block extends KitZone:
	func pose_of(u) -> String:
		return "block" if u == host else ""

	func _init() -> void:
		kind = "block"

	func present(_delta: float) -> void:
		if host != null and is_instance_valid(host):
			host.set_meta(StatusFx.OWN_SHELL, true)
		RimeKit._look(self, "rime:E", "block_look")

	func finish() -> void:
		if host != null and is_instance_valid(host):
			host.remove_meta(StatusFx.OWN_SHELL)
		super()


## Has the effects of the skin Rime wears draw `z`.
static func _look(z: KitZone, key: String, what: String) -> void:
	if not z.has_meta("rec"):
		z.set_meta("rec", FxCatalog.recipe(key, "", z))
	var fx := FxKit.script_for(z.get_meta("rec"))
	if fx != null and fx.has_method(what):
		fx.call(what, z, z.get_meta("rec"))
	SkinKit.painting = null


static func make_zone(what: String) -> KitZone:
	match what:
		"pillar":
			return Pillar.new()
		"block":
			return Block.new()
	return SlickFloor.new()


# ----------------------------------------------------------------- the cold

## Adds `steps` of cold to `t`. Too soon after a freeze it stops at slowed.
func chill(t, steps: int) -> void:
	if steps <= 0 or c.puppet or is_guest() or not is_instance_valid(t) or not t.alive or t.team == c.team or t.is_structure or t.is_ward or t.in_stasis():
		return
	var id: int = t.get_instance_id()
	var n := step_of(t) + steps
	if n >= FROZEN:
		if Game.match_time >= float(_warm_at.get(id, 0.0)) and t.apply_stun(pnum("freeze")):
			_warm_at[id] = Game.match_time + pnum("freeze") + pnum("again")
			t.mark_cc(c, pnum("freeze"), true)
			_thaw(id)
			Game.emit_fx("stunned", t, null, {"source": c})
			moment("freeze", "passive", t, Vector3.INF, {"dur": t.cc_duration(pnum("freeze"))})
			return
		n = SLOWED
	var seconds: float = t.cc_duration(pnum("lasts")) if n >= SLOWED else pnum("lasts")
	_cold[id] = {"u": t, "n": n, "until": Game.match_time + seconds}
	set_marks(t, "cold", n, FROZEN - 1, seconds)
	if n >= SLOWED:
		_slow(t)
		t.mark_cc(c, seconds, false)


func step_of(t) -> int:
	var on: Dictionary = _cold.get(t.get_instance_id(), {})
	return int(on.n) if not on.is_empty() and on.until > Game.match_time else 0


## Kept up a moment at a time, so the slow is over when the cold is.
func _slow(t) -> void:
	t.apply_slow(pnum("slow"), pnum("slow_beat"))


func _thaw(id: int) -> void:
	if not _cold.has(id):
		return
	var u = _cold[id].u
	_cold.erase(id)
	if is_instance_valid(u):
		set_marks(u, "cold", 0, 0, 0.0)


func passive_fired(t) -> void:
	chill(t, 1)


func ability_hit(t) -> void:
	# Cryo Field's ticks name no ability: Ice counts the time instead.
	var a = Unit.pending_hit_ability
	if is_guest() or a == null or not c.abilities.has(a.key) or c.abilities[a.key].display_name != a.display_name:
		return
	chill(t, int(a.num("cold_steps", 1.0)))


func unit_died(u, _killer, _by_us: bool) -> void:
	var id: int = u.get_instance_id()
	_thaw(id)
	_warm_at.erase(id)


func tick(delta: float) -> void:
	for id in _cold.keys():
		var on: Dictionary = _cold[id]
		if not is_instance_valid(on.u) or on.until <= Game.match_time:
			_thaw(id)
		elif on.n >= SLOWED:
			_slow(on.u)
	if _shell > 0.0:
		_shell_on += delta
		_shell -= delta
		if _shell <= 0.0:
			shatter()


# ---------------------------------------------------------------- abilities

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var s := Lance.new()
			s.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
			Game.world.add_child(s)
			s.global_position = c.global_position + Vector3(0, 1, 0)
		"W":
			var at := c.global_position + (point - c.global_position).limit_length(a.cast_range)
			at = Game.clamp_near(c.global_position, Vector3(at.x, 0.0, at.z))
			var ice := Ice.new()
			ice.setup(c, AbilityRunner.scaled_damage(c, a), a)
			Game.world.add_child(ice)
			ice.global_position = at
			SlickFloor.new().lay(c, at, a.radius, a.num("grip"), a.delay, a.duration)
		"E":
			_shell = a.num("hold")
			_shell_on = 0.0
			# A little longer than it holds: shatter() ends it.
			c.enter_stasis(_shell + 0.5)
			open_recast("E", _shell)
			_block = Block.new()
			_block.host = c
			_block.radius = a.radius
			_block.place(c, c.global_position, _shell + 0.1)


func recast(a: AbilityData, _point: Vector3) -> bool:
	# A double press isn't meant to break it at once.
	if a.key != "E" or _shell <= 0.0 or _shell_on < a.num("press_after"):
		return false
	shatter()
	return true


func recast_in_stasis(key: String) -> bool:
	return key == "E"


func shatter() -> void:
	_drop_shell()
	if not c.alive:
		return
	c.stasis_time = 0.0
	c.targetable = c.may_be_targeted()
	var a: AbilityData = c.abilities["E"]
	moment("shatter", "E", null, c.global_position, {"r": a.radius})
	var dmg := AbilityRunner.scaled_damage(c, a)
	for e in Game.enemies_of(c.team).duplicate():
		if is_instance_valid(e) and e.alive and e.targetable and not e.is_structure and not e.is_ward \
				and Game.flat_dist(c.global_position, e.global_position) <= a.radius + e.radius:
			AbilityRunner.hit(c, e, dmg, a)
	if not c.alive:
		return
	c.grant_shield(a.num("shield") + a.num("shield_nrg") * c.ability_power, a.num("shield_time"), c)
	Relics.on_support(c, c, "shield")
	Game.emit_fx("shielded", c, null, {"ability": a, "source": c})
	if a.num("skates") > 0.0:
		c.apply_haste(a.num("skates"), 0.0, a.num("skates_time"))


func _drop_shell() -> void:
	_shell = 0.0
	close_recast("E")
	if is_instance_valid(_block):
		_block.finish()
	_block = null


func died(_killer) -> void:
	_drop_shell()


# --------------------------------------------------------------------- bots

## Frost Shell answers a big hit on its way, or a crowd of enemy Voyagers. It
## breaks the shell early on the last of them about to step out of reach.
func bot_urgent(ai) -> bool:
	var a: AbilityData = c.abilities["E"]
	if _shell > 0.0:
		var near: int = ai._enemy_champion_count_near(c.global_position, a.radius)
		return near > 0 and ai._enemy_champion_count_near(c.global_position, a.radius * 0.7) == 0 and c.cast("E", c.global_position)
	if not c.can_cast("E") or c.is_recalling() or c.at_fountain():
		return false
	if ai._enemy_champion_count_near(c.global_position, a.radius * 0.85) >= 2 or _big_hit_coming(ai):
		return c.cast("E", c.global_position)
	return false


## An enemy shot about to land, or a blast it stands in, for a tenth of its
## health or more.
func _big_hit_coming(ai) -> bool:
	for s in Skillshot.live:
		if not is_instance_valid(s) or s.team == c.team or s.damage < c.max_hp * 0.1 or not ai._point_visible(s.global_position):
			continue
		var to := Vector3(c.global_position.x - s.global_position.x, 0.0, c.global_position.z - s.global_position.z)
		var along: float = to.dot(s.dir)
		if along > 0.0 and along <= s.speed * 0.45 and along <= s.max_range - s._traveled and (to - s.dir * along).length() <= s.width * 0.5 + c.radius:
			return true
	if ai._enemy_champion_count_near(c.global_position, 14.0) == 0:
		return false
	for n in Game.world.get_children():
		if n is AreaEffect and n.team != c.team and n.damage >= c.max_hp * 0.1 and n.delay - n._time <= c.abilities["E"].num("hold") * 0.7 \
				and Game.flat_dist(n.global_position, c.global_position) <= n.radius + c.radius:
			return true
	return false


func bot(ai, hp_ratio: float) -> bool:
	if ai._ability_delay > 0.0 or not ai._enemy_valid() or not ai.enemy.counts_as_voyager() or not ai._tower_attack_safe(ai.enemy, hp_ratio):
		return false
	var e = ai.enemy
	var dist := Game.flat_dist(c.global_position, e.global_position)
	var a: AbilityData = c.abilities["W"]
	if c.can_cast("W") and dist <= a.cast_range + 1.0:
		# Where it will be a moment after the ice forms, so it runs onto it.
		var at: Vector3 = ai._predict(a.delay + 0.3)
		at = c.global_position + (at - c.global_position).limit_length(a.cast_range)
		if not _trips_ally(at, a.radius, e) and c.cast("W", at):
			ai._ability_delay = ai._rng.randf_range(0.6, 1.4)
			return true
	a = c.abilities["Q"]
	if c.can_cast("Q") and dist <= a.cast_range and c.cast("Q", ai._predict(dist / a.speed)):
		ai._ability_delay = ai._rng.randf_range(0.8, 2.0)
		return true
	a = c.abilities["E"]
	# Hurt in a brawl: the block takes the next second, and the shield follows.
	if c.can_cast("E") and hp_ratio < 0.5 and dist <= a.radius and e.attack_target == c and c.cast("E", c.global_position):
		return true
	return false


## True if an ally on the run from `e` would slip on ice at `at`.
func _trips_ally(at: Vector3, r: float, e) -> bool:
	for u in Game.units:
		if u is Champion and u != c and u.alive and u.team == c.team and Game.flat_dist(u.global_position, at) <= r + 1.5 \
				and u.velocity.dot(u.global_position - e.global_position) > 1.0:
			return true
	return false
