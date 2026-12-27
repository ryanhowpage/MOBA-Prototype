class_name CompactorKit
extends VoyagerKit
## Compactor's rules. Nothing Wasted heals it when enemies die nearby. Scrap
## Cube leaves its cube on the ground for Compactor to eat. Climb In and Full
## Load hold one Voyager at a time inside it (Carry.INSIDE): an ally until they
## are spat out or climb out, an enemy until the time is up, or until their
## team frees them by controlling Compactor or dealing enough damage to it.

const NOBODY := 0
const ALLY := 1
const ENEMY := 2
## When the press closes on a held enemy, as a share of the hold. Each press
## deals an equal part of the damage.
const PRESSES := [0.4, 0.85]
## How long a wind-up waits for somebody else's knockback to end.
const DRAG_GRACE := 0.25
## How far past its range Full Load still catches someone walking away.
const LEEWAY := 1.25
const BOT_CUBE_RANGE := 5.0

## Who is inside: NOBODY, ALLY or ENEMY.
var holding := NOBODY
## The Voyager Full Load is about to take, and the seconds until it does.
var prey: Champion
var windup := 0.0
## The damage its enemies have dealt to it while it holds one of them, as a
## share of what frees them (0 to 1).
var strain := 0.0
var _hurt := 0.0
var _pressed := 0
var _pressing := false
var _load: AbilityData
## Where the owner pointed for the throw; null throws the way Compactor faces.
var _aim = null
var _next_bite := 0.0
## Enemy Voyagers it has held -> match time they came out (Empty Bin).
var _held_at := {}
var _show: CompactorHoldFx


func held() -> Champion:
	for u in Carry.riders_of(c):
		if u.carry.mode == Carry.INSIDE:
			return u
	return null


# ----------------------------------------------------------------- casting

func can_use(key: String, _a: AbilityData) -> bool:
	if is_guest() and key != "R":
		return true
	match key:
		"W":
			return windup <= 0.0 and holding != ENEMY
		"R":
			return windup <= 0.0 and holding != ALLY
	return true


func playing() -> bool:
	return windup > 0.0 or _drag_wait > 0.0 or holding != NOBODY


func why_not(a: AbilityData, point: Vector3) -> String:
	if a.key == "W" and _pick(a, point, true) == null:
		return "No ally in range"
	if a.key == "R" and _pick(a, point, false) == null:
		return "No enemy Voyager in range"
	return ""


## The Voyager nearest `point` that can go inside.
func _pick(a: AbilityData, point: Vector3, ally: bool) -> Champion:
	var best: Champion = null
	var best_d := INF
	for u in Game.units:
		if not u is Champion or u == c or (u.team == c.team) != ally or not _fits(u) or AirlockKit.blocked(c, u):
			continue
		if not ally and not Game.can_see(c.team, u):
			continue
		if Game.flat_dist(c.global_position, u.global_position) > a.cast_range + u.radius:
			continue
		var d := Game.flat_dist(u.global_position, point)
		if d < best_d:
			best_d = d
			best = u
	return best


func _fits(u) -> bool:
	return is_instance_valid(u) and u.alive and u.targetable and u.carry == null and not u.in_stasis()


func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var shot := CubeShot.new()
			shot.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
			c.get_parent().add_child(shot)
			shot.global_position = c.global_position + Vector3(0, 0.9, 0) + dir * (c.radius + 0.2)
		"W":
			_climb_in(a, _pick(a, point, true))
		"E":
			var cone := SnapCone.new()
			cone.setup(c, dir, AbilityRunner.scaled_damage(c, a), a)
			c.get_parent().add_child(cone)
			cone.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)
		"R":
			prey = _pick(a, point, false)
			_load = a
			windup = a.delay
			if prey != null:
				moment("r_mark", "R", prey, Vector3.INF, {"dur": a.delay})


## W pressed again spits the ally out. R pressed again picks where the enemy
## will land; it doesn't let them out early.
func recast(a: AbilityData, point: Vector3) -> bool:
	var u := held()
	if u == null:
		return false
	_aim = point
	if a.key == "W":
		u.carry.finish("spit")
	return true


# ------------------------------------------------------------ Climb In (W)

func _climb_in(a: AbilityData, u: Champion) -> void:
	if u == null:
		return
	var k := Carry.start(u, c, Carry.INSIDE, a.duration)
	if k == null:
		return
	k.leave_after = a.num("leave_after")
	k.on_end = func(why: String): _climb_out(a, u, why)
	_aim = null
	_set_holding(ALLY)
	open_recast("W", a.duration)
	if a.num("heal_share") > 0.0:
		u.heal(AbilityRunner.ally_amount(c, u, u.max_hp * a.num("heal_share")), c)


func _climb_out(a: AbilityData, u: Champion, why: String) -> void:
	_set_holding(NOBODY)
	close_recast("W")
	if not is_instance_valid(u) or not u.alive:
		return
	u.grant_shield(AbilityRunner.ally_amount(c, u, a.num("shield") + a.num("shield_hp") * c.max_hp), a.num("shield_time"), c)
	Game.emit_fx("shielded", u, null, {"ability": a, "source": c})
	moment("w_out", "W", u)
	_put_out(u, a.num("toss") if why == "spit" else 0.0, a.speed, false)


# ----------------------------------------------------------- Full Load (R)

func _swallow() -> void:
	var u := prey
	prey = null
	windup = 0.0
	if holding != NOBODY:
		return
	if not _fits(u):
		# Someone else took them, or they died: nothing was spent on them.
		if not is_instance_valid(u) or not u.alive or u.carry != null:
			c.cooldowns["R"] = 0.0
			c.mana = minf(c.max_mana, c.mana + _load.mana_cost)
			if is_guest():
				c.kit.put_back(id())
		return
	if u.cc_immune_time > 0.0 or u.dashing or u.knocked or AirlockKit.blocked(c, u) \
			or Game.flat_dist(c.global_position, u.global_position) > _load.cast_range + LEEWAY + u.radius:
		return
	var k := Carry.start(u, c, Carry.INSIDE, _load.duration)
	if k == null:
		return
	k.only_by = c
	k.on_end = func(why: String): _let_go(u, why)
	_hurt = 0.0
	strain = 0.0
	_pressed = 0
	_aim = null
	_set_holding(ENEMY)
	open_recast("R", _load.duration)
	u.mark_cc(c, _load.duration, true)


func _let_go(u: Champion, why: String) -> void:
	if why == "time":
		# A slow frame may have skipped the last press.
		while _pressed < PRESSES.size() and is_instance_valid(u) and u.alive:
			_press(u)
	_set_holding(NOBODY)
	close_recast("R")
	strain = 0.0
	if not is_instance_valid(u):
		return
	_held_at[u] = Game.match_time
	if not u.alive:
		return
	moment("r_rescue" if why == "broken" else "r_out", "R", u)
	if why == "time":
		u.apply_slow(_load.num("out_slow"), _load.num("out_slow_time"))
		_put_out(u, _load.num("toss"), _load.speed, true)
	else:
		if why == "fountain":
			# Set down on the side away from the fountain, not deeper into it.
			var pad: Vector3 = Game.map_info.get(c.team, {}).get("fountain", c.spawn_point)
			_aim = c.global_position * 2.0 - pad
		_put_out(u, 0.0, _load.speed, true)


func _press(u: Champion) -> void:
	_pressed += 1
	moment("r_press", "R", u)
	_pressing = true
	AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, _load) / PRESSES.size(), _load)
	_pressing = false


## Sets `u` down in front of the doors, or throws them up to `far` meters
## toward where the owner pointed.
func _put_out(u: Champion, far: float, speed: float, hostile: bool) -> void:
	var way := Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
	var reach := far
	if _aim is Vector3:
		var to := Vector3(_aim.x - c.global_position.x, 0.0, _aim.z - c.global_position.z)
		if to.length() > 0.2:
			way = to.normalized()
			if far > 0.0:
				reach = clampf(to.length(), minf(1.5, far), far)
	var door := c.radius + u.radius + 0.1
	var at := Game.push_out_of_rocks(Game.clamp_near(c.global_position, c.global_position + way * door), u.radius, c.global_position)
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	u._last_pos = u.global_position
	if reach > door and c.alive:
		u.knock_to(c.global_position + way * reach, speed, 1.0, hostile)


func _set_holding(what: int) -> void:
	holding = what
	c.recalculate_stats()


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	if windup > 0.0:
		windup -= delta
		if windup <= 0.0:
			# Someone being dragged is waited for, briefly.
			if is_instance_valid(prey) and prey.alive and prey.knocked and windup > -DRAG_GRACE:
				_wait_for_drag()
			else:
				_swallow()
	elif _drag_wait > 0.0:
		_drag_wait -= delta
		if not is_instance_valid(prey) or not prey.knocked or _drag_wait <= 0.0:
			_drag_wait = 0.0
			_swallow()
	if holding == ENEMY:
		var u := held()
		if u != null and _pressed < PRESSES.size() and 1.0 - u.carry.left / u.carry.total >= PRESSES[_pressed]:
			_press(u)


var _drag_wait := 0.0


func _wait_for_drag() -> void:
	windup = 0.0
	_drag_wait = DRAG_GRACE


func _drop_windup() -> void:
	prey = null
	windup = 0.0
	_drag_wait = 0.0


func move_mult() -> float:
	return 1.0 - num("R", "hold_slow") if holding == ENEMY else 1.0


## Only the press hurts someone inside.
func outgoing_mult(t) -> float:
	return 0.0 if not _pressing and t is Champion and t.carry != null and t.carry.host == c and t.team != c.team else 1.0


func damaged(amount: float, src) -> void:
	if holding != ENEMY or amount <= 0.0 or src == null or src.team == c.team:
		return
	_hurt += amount
	strain = minf(1.0, _hurt / maxf(1.0, num("R", "break_share") * c.max_hp))
	if strain >= 1.0:
		_break_open()


func controlled(what: String) -> void:
	if what == "root":
		return
	_drop_windup()
	if holding == ENEMY:
		_break_open()


func _break_open() -> void:
	var u := held()
	if u != null:
		u.carry.finish("broken")


func died(_killer) -> void:
	_drop_windup()


func respawned() -> void:
	_held_at.clear()
	_hurt = 0.0
	strain = 0.0


func takedown(victim) -> void:
	var share := num("R", "empty_bin")
	if share > 0.0 and Game.match_time - _held_at.get(victim, -INF) <= num("R", "empty_bin_time"):
		_held_at.erase(victim)
		c.refund_cooldown_share(c.abilities["R"], share)
		Game.emit_fx("cooldown_reset", c, null, {"ability": c.abilities["R"], "source": c, "key": "R"})


## Nothing Wasted.
func unit_died(u, _killer, _by_us: bool) -> void:
	if is_guest() or not c.alive or not is_instance_valid(u) or u.team == c.team or not (u is Minion or u.is_monster or u is Champion):
		return
	if Game.flat_dist(c.global_position, u.global_position) > pnum("reach") + u.radius:
		return
	if u is Champion:
		_eat_scraps(u, pnum("voyager_heal"))
	elif Game.match_time >= _next_bite:
		_next_bite = Game.match_time + pnum("wait")
		_eat_scraps(u, pnum("small_heal"))


func _eat_scraps(u, share: float) -> void:
	c.heal(share * c.max_hp, c)
	moment("passive", "passive", c, Vector3.INF, {"px": u.global_position.x, "pz": u.global_position.z, "n": 2 if u is Champion else 1})


# ----------------------------------------------------------- the scrap cube

func drop_cube(at: Vector3, a: AbilityData) -> void:
	var cube := ScrapCube.new()
	cube.kind = "cube"
	cube.radius = a.num("cube_size")
	cube.place(c, Game.push_out_of_rocks(Game.clamp_to_map(at), 0.4, at), a.num("cube_time"))


func eat_cube(cube: ScrapCube) -> void:
	var a: AbilityData = c.abilities["Q"]
	c.grant_shield(a.num("eat_shield") * c.max_hp, a.num("eat_shield_time"), c)
	Game.emit_fx("shielded", c, null, {"ability": a, "source": c})
	c.refund_cooldown_share(a, a.num("eat_refund"))
	moment("q_eat", "Q", c, Vector3.INF, {"px": cube.global_position.x, "pz": cube.global_position.z})


static func make_zone(_kind: String) -> KitZone:
	return ScrapCube.new()


## Compactor's cubes on the ground.
func cubes() -> Array:
	return KitZone.active.filter(func(z): return z is ScrapCube and z.caster == c and not z.is_queued_for_deletion())


## Scrap Cube in flight: where it stops, the cube stays.
class CubeShot extends Skillshot:
	func _done() -> void:
		if not visual_only and not is_queued_for_deletion() and is_instance_valid(caster) and caster is Champion and caster.kit is CompactorKit:
			caster.kit.drop_cube(global_position, ability)
		super._done()


## The cube on the ground. Only its Compactor can eat it, once it has stopped
## bouncing.
class ScrapCube extends KitZone:
	const SETTLE := 0.5
	var _look: Node3D

	func simulate(_delta: float) -> void:
		if total - left < SETTLE or not is_instance_valid(caster) or not caster.alive or caster.in_stasis() or not caster.kit is CompactorKit:
			return
		if holds(caster):
			caster.kit.eat_cube(self)
			finish()

	func present(_delta: float) -> void:
		if _look == null and AbilityFx.enabled():
			_look = CompactorCubeFx.new()
			_look.by = caster if is_instance_valid(caster) else self
			add_child(_look)
		if _look != null:
			_look.show_at(total - left, left, team, radius)


## Snap Shut: a cone that drags whoever it hits toward the doors.
class SnapCone extends ConeEffect:
	func _strike_at_origin() -> void:
		if not is_instance_valid(caster) or not caster.alive:
			return
		for e in Game.enemies_of(team):
			if e.is_structure or e.is_ward or not covers(global_position, dir, length, angle, e.global_position, e.radius):
				continue
			if AbilityRunner.hit(caster, e, damage, ability) and is_instance_valid(e) and e.alive:
				AbilityRunner.pull(caster, e, ability)


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	if holding == NOBODY:
		return false
	var u := held()
	if u == null:
		return false
	var home: Vector3 = Game.map_info.get(c.team, {}).get("fountain", c.spawn_point)
	var back := c.global_position.direction_to(home)
	if holding == ENEMY:
		# Walk them back toward friends and throw them that way.
		var friend := _nearest_friend(c.global_position)
		if friend != null and Game.flat_dist(friend.global_position, home) < Game.flat_dist(c.global_position, home):
			back = c.global_position.direction_to(friend.global_position)
		if _aim == null and u.carry.left < 0.4:
			c.cast("R", c.global_position + back * 6.0)
		c.order_move(c.global_position + back * 5.0)
		return true
	if u.carry.left < 0.35 or ai._enemies_near(c.global_position, 6.0) == 0:
		c.cast("W", c.global_position + back * 10.0)
	else:
		c.order_move(c.global_position + back * 5.0)
	return true


func bot(ai, _hp_ratio: float) -> bool:
	if windup > 0.0 or _drag_wait > 0.0:
		return false
	if c.can_cast("W"):
		var a: AbilityData = c.abilities["W"]
		for u in Game.units:
			if u is Champion and u != c and u.team == c.team and _fits(u) and u.hp < u.max_hp * 0.3 \
					and Game.flat_dist(c.global_position, u.global_position) <= a.cast_range + u.radius and _voyager_near(u, 4.0) \
					and c.cast("W", u.global_position):
				return true
	if c.can_cast("R") and _friends_near(8.0) >= 2:
		var a: AbilityData = c.abilities["R"]
		var best: Champion = null
		var most := -1.0
		for u in Game.visible_enemies_of(c.team):
			if u is Champion and _fits(u) and Game.flat_dist(c.global_position, u.global_position) <= a.cast_range + u.radius:
				var dealt := _damage_by(u)
				if dealt > most:
					most = dealt
					best = u
		if best != null and c.cast("R", best.global_position):
			return true
	if ai._enemy_valid() and not ai.enemy.is_structure and not ai.enemy.is_ward and ai.enemy.targetable:
		var foe = ai.enemy
		var d := Game.flat_dist(c.global_position, foe.global_position)
		var worth: bool = foe.is_champion or foe.is_monster or c.mana > c.max_mana * 0.6
		if worth and c.can_cast("E") and d <= c.abilities["E"].cast_range + foe.radius - 0.3 and c.cast("E", foe.global_position):
			return true
		if worth and c.can_cast("Q") and d <= c.abilities["Q"].cast_range - 0.5 and c.cast("Q", ai._predict(d / c.abilities["Q"].speed)):
			return true
	return _bot_fetch_cube(ai)


func _bot_fetch_cube(ai) -> bool:
	for z in cubes():
		if Game.flat_dist(c.global_position, z.global_position) <= BOT_CUBE_RANGE and z.left > 1.0 and not ai._in_enemy_tower_range(z.global_position, c.radius):
			c.order_move(z.global_position)
			return true
	return false


func _damage_by(u: Champion) -> float:
	return u.stats.damage_to_champions_total() if u.stats != null else 0.0


func _friends_near(r: float) -> int:
	var n := 0
	for u in Game.units:
		if u is Champion and u != c and u.alive and u.team == c.team and Game.flat_dist(u.global_position, c.global_position) <= r:
			n += 1
	return n


func _nearest_friend(p: Vector3) -> Champion:
	var best: Champion = null
	for u in Game.units:
		if u is Champion and u != c and u.alive and u.team == c.team and (best == null or Game.flat_dist(p, u.global_position) < Game.flat_dist(p, best.global_position)):
			best = u
	return best


func _voyager_near(who: Champion, r: float) -> bool:
	for u in Game.visible_enemies_of(c.team):
		if u is Champion and u.alive and Game.flat_dist(u.global_position, who.global_position) <= r:
			return true
	return false


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	if holding == NOBODY and windup <= 0.0:
		return {}
	return {"h": holding, "s": snappedf(strain, 0.01), "w": snappedf(maxf(windup, 0.0), 0.01)}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	holding = state.get("h", NOBODY)
	strain = state.get("s", 0.0)
	windup = state.get("w", 0.0)


func present(_delta: float) -> void:
	if not AbilityFx.enabled():
		return
	if c.model != null and c.model.has_method("set_holding"):
		c.model.set_holding(holding if c.alive else NOBODY)
	if holding != NOBODY and c.alive and _show == null:
		_show = CompactorHoldFx.new()
		_show.accent = FxCatalog.recipe("compactor:W", "", c).accent
		c.add_child(_show)
	if _show != null and not _show.follow(c, held(), holding, strain):
		_show = null
