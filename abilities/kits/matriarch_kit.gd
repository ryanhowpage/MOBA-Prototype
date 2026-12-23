class_name MatriarchKit
extends VoyagerKit
## Matriarch, Tank (Vael). Fright makes enemies run, Run Them Down makes her
## fast behind them, and Ride Along brings a friend.

## Seconds a target still counts as running away after it stops, so a turn or
## a short stop doesn't break the chase.
const FLEE_GRACE := 0.5
## A target runs away when it gains at least this much (m/s) on her.
const FLEE_SPEED := 0.6
## Where Ride Along's riders sit (z is forward).
const SEATS: Array[Vector3] = [Vector3(0, 0, -0.05), Vector3(0, 0, -0.6)]
## How far behind her the herd starts running.
const HERD_BACK := 2.5

## True while Run Them Down speeds her up (sent to clients).
var chasing := false
## Enemy Voyager -> match time until which it counts as running away.
var _fleeing := {}
## Trumpet: the ability while she rears up, and the seconds left.
var _trumpet: AbilityData = null
var _trumpet_left := 0.0
## Trumpet's targets still running, for Ringing Ears: [unit, ability].
var _ringing := []
## Enemies Stampede frightened (Blind Panic).
var _panicked := {}
## Ride Along: the ability while she runs, who she hit, who she carries, and
## where she was a frame ago.
var _run: AbilityData = null
var _run_damage := 0.0
var _run_hit := []
var _riders: Array[Champion] = []
var _run_from := Vector3.ZERO
## Riders whose bodies are lifted onto the seat on this screen.
var _lifted: Array[Champion] = []


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, _point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			_kick(a, -dir)
		"W":
			_trumpet = a
			_trumpet_left = a.delay
			c.stop()
		"E":
			_run = a
			_run_damage = AbilityRunner.scaled_damage(c, a)
			_run_hit.clear()
			_riders.clear()
			_run_from = c.global_position
			c.start_dash(c.global_position + dir * a.cast_range, a.speed)
		"R":
			var herd := Herd.new()
			herd.kind = "herd"
			herd.ability = a
			herd.damage = AbilityRunner.scaled_damage(c, a)
			herd.dir = dir
			herd.radius = a.cast_range * 0.5
			herd.info = {"w": a.width, "s": a.speed, "d": a.delay}
			herd.place(c, c.global_position + dir * a.cast_range * 0.5, a.delay + (a.cast_range + HERD_BACK) / a.speed)


## She rears up for Trumpet and can do nothing else.
func move_locked() -> bool:
	return _trumpet != null


## Hind Kick: `back` points away from where she faces.
func _kick(a: AbilityData, back: Vector3) -> void:
	var from := c.global_position
	var dmg := AbilityRunner.scaled_damage(c, a)
	moment("kick", "Q", null, from, {"r": a.cast_range, "px": from.x + back.x, "pz": from.z + back.z})
	for u in _foes():
		if not ConeEffect.covers(from, back, a.cast_range, a.cone_angle, u.global_position, u.radius):
			continue
		if AbilityRunner.hit(c, u, dmg, a) and u.alive:
			var away: Vector3 = u.global_position - from
			away.y = 0.0
			away = away.normalized() if away.length() > 0.05 else back
			u.knock_to(u.global_position + away * a.knockback, 12.0)


func _stamp() -> void:
	var a := _trumpet
	_trumpet = null
	var dmg := AbilityRunner.scaled_damage(c, a)
	moment("call", "W", null, c.global_position, {"r": a.radius})
	for u in _foes():
		if Game.flat_dist(u.global_position, c.global_position) > a.radius + u.radius:
			continue
		if AbilityRunner.hit(c, u, dmg, a) and u.alive and u.is_champion and u.apply_fright(c, a.num("fright")) and a.num("ringing") > 0.0:
			_ringing.append([u, a])


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	_track_prey()
	_tick_ringing()
	for u in _panicked.keys():
		if not is_instance_valid(u) or not u.alive or not u.is_frightened():
			_panicked.erase(u)
	if _trumpet != null:
		if AbilityRunner.windup_broken(c):
			_trumpet = null
		else:
			_trumpet_left -= delta
			if _trumpet_left <= 0.0:
				_stamp()
	if _run != null:
		_tick_run()


## Who is running away from her, and whether she is after one of them.
func _track_prey() -> void:
	var was := chasing
	var reach := pnum("reach")
	chasing = false
	for u in Game.units:
		if not (u is Champion) or u.team == c.team:
			continue
		var out: Vector3 = u.global_position - c.global_position
		out.y = 0.0
		var d := out.length()
		if not c.alive or not u.alive or not u.targetable or d > reach + u.radius or not Game.can_see(c.team, u):
			_fleeing.erase(u)
			continue
		var way := out / maxf(d, 0.01)
		if not u.knocked and u.velocity.dot(way) > FLEE_SPEED:
			_fleeing[u] = Game.match_time + FLEE_GRACE
		if _runs_away(u) and (c.attack_target == u or c.velocity.dot(way) > FLEE_SPEED):
			chasing = true
	for u in _fleeing.keys():
		if not is_instance_valid(u) or _fleeing[u] < Game.match_time:
			_fleeing.erase(u)
	if chasing and not was:
		Game.emit_fx("passive", c, null, {"effect": "run_them_down"})


func _runs_away(u) -> bool:
	return _fleeing.get(u, -1.0) >= Game.match_time


func move_mult() -> float:
	return 1.0 + pnum("speed") if chasing else 1.0


func attack_landed(t, amount: float) -> void:
	if amount <= 0.0 or not t is Champion or not t.alive or not _runs_away(t):
		return
	t.take_damage_as(c.data.passive, pnum("bonus") + pnum("health") * c.max_hp, c, Unit.DMG_ENERGY)
	moment("ram", "passive", t)


## Ringing Ears: the slow starts once the fright is over.
func _tick_ringing() -> void:
	for row in _ringing.duplicate():
		var u = row[0]
		if is_instance_valid(u) and u.alive and u.is_frightened():
			continue
		_ringing.erase(row)
		if is_instance_valid(u) and u.alive:
			u.apply_slow(row[1].num("ringing"), row[1].num("ringing_time"))


## Ride Along: one frame of the run.
func _tick_run() -> void:
	var here := c.global_position
	for u in Game.units.duplicate():
		if not is_instance_valid(u) or u == c or not u.alive or u.is_structure or u.is_ward or u in _run_hit:
			continue
		var near := Geometry3D.get_closest_point_to_segment(u.global_position, _run_from, here)
		if Game.flat_dist(near, u.global_position) > _run.width * 0.5 + u.radius:
			continue
		if u.team != c.team:
			if u.targetable:
				_run_hit.append(u)
				AbilityRunner.hit(c, u, _run_damage, _run)
		elif u is Champion:
			_lift(u)
		if _run == null:
			return
	_run_from = here
	if not c.dashing:
		_end_run()


func _lift(ally: Champion) -> void:
	if _riders.size() >= int(_run.num("riders")) or ally in _riders or ally.dashing or ally.knocked or ally.is_recalling() or ally.is_channeling():
		return
	var k := Carry.start(ally, c, Carry.RIDE, 3.0, SEATS[_riders.size()])
	if k == null:
		return
	k.leave_after = 0.2
	var speed: float = _run.num("ally_speed")
	var seconds: float = _run.num("ally_speed_time")
	k.on_end = func(_why): _put_down(ally, speed, seconds)
	_riders.append(ally)
	moment("lift", "E", ally)


## A rider is off: beside her, not inside her, and quick on their feet.
func _put_down(ally: Champion, speed: float, seconds: float) -> void:
	if not is_instance_valid(ally) or not ally.alive:
		return
	if c.alive and not ally.dashing:
		var side := 1.0 if _riders.find(ally) != 1 else -1.0
		var spot := c.global_position + Vector3(side * (c.radius + ally.radius), 0, 0.3).rotated(Vector3.UP, c.rotation.y)
		spot = Game.push_out_of_rocks(Game.clamp_near(c.global_position, spot), ally.radius, c.global_position)
		ally.global_position = Vector3(spot.x, ally.global_position.y, spot.z)
		ally._last_pos = ally.global_position
	ally.apply_haste(speed, 0.0, seconds)
	Game.emit_fx("buffed", ally, null, {"ability": c.abilities["E"], "source": c})


func _end_run() -> void:
	_run = null
	for ally in _riders.duplicate():
		if is_instance_valid(ally) and ally.carry != null and ally.carry.host == c:
			ally.carry.finish("time")
	_riders.clear()


func outgoing_mult(t) -> float:
	return 1.0 + _panicked[t] if _panicked.has(t) and t.is_frightened() else 1.0


func controlled(_what: String) -> void:
	if _what != "root":
		_trumpet = null


func died(_killer) -> void:
	_trumpet = null
	chasing = false
	if _run != null:
		_end_run()


func _foes() -> Array:
	return Game.enemies_of(c.team).filter(func(u): return not (u.is_structure or u.is_ward))


# -------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	if not ai._enemy_valid():
		return false
	if _bot_stampede(ai, hp_ratio) or _bot_trumpet(ai) or _bot_kick(ai, hp_ratio) or _bot_ride(ai, hp_ratio):
		return true
	return false


## Along the line that hits the most enemy Voyagers. Between equal lines, the
## one that sends them toward her own towers.
func _bot_stampede(ai, hp_ratio: float) -> bool:
	if not c.can_cast("R") or not ai.enemy.is_champion:
		return false
	var a: AbilityData = c.abilities["R"]
	var foes: Array = ai._visible_enemies().filter(func(u): return u.is_champion)
	var home = ai._nearest_allied_tower()
	var best := Vector3.ZERO
	var most := 0.0
	for aim in foes:
		var dir: Vector3 = AbilityRunner.cast_direction(c, aim.global_position + aim.velocity * 0.9)
		var score := 0.0
		for u in foes:
			var at: Vector3 = u.global_position + u.velocity * 0.9 - c.global_position
			if at.dot(dir) > 0.0 and at.dot(dir) < a.cast_range - 1.0 and absf(at.dot(Vector3(-dir.z, 0, dir.x))) < a.width * 0.5:
				score += 1.0
		if score > 0.0 and home != null:
			score += 0.4 * dir.dot(c.global_position.direction_to(home.global_position))
		if score > most:
			most = score
			best = dir
	var alone: bool = foes.size() == 1 and (hp_ratio < 0.35 or ai.enemy.hp < ai.enemy.max_hp * 0.55)
	if most >= 1.6 or (most > 0.0 and alone):
		return c.cast("R", c.global_position + best * a.cast_range)
	return false


## When it would send an enemy off an allied Marksman or Mage, catch two, or
## keep one off her while she is losing.
func _bot_trumpet(ai) -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities["W"]
	var caught := 0
	for u in ai._visible_enemies():
		if not u.is_champion or Game.flat_dist(u.global_position + u.velocity * 0.3, c.global_position) > a.radius:
			continue
		caught += 1
		for ally in Game.units:
			if ally is Champion and ally != c and ally.team == c.team and ally.alive and ally.data.champion_class in ["Marksman", "Mage", "Enchanter"] \
					and Game.flat_dist(ally.global_position, u.global_position) <= 3.0:
				return c.cast("W", u.global_position)
	return (caught >= 2 or (caught == 1 and not ai.enemy.is_frightened())) and c.cast("W", c.global_position)


## The kick lands behind her, so she turns her back on the enemy first. She
## uses it to throw them toward her allies, or off her when she is hurt.
func _bot_kick(ai, hp_ratio: float) -> bool:
	var a: AbilityData = c.abilities["Q"]
	var to: Vector3 = ai.enemy.global_position - c.global_position
	to.y = 0.0
	if not c.can_cast("Q") or to.length() > a.cast_range or ai.enemy.is_structure:
		return false
	if ai.enemy.is_champion and hp_ratio > 0.35 and not ai.enemy.is_frightened():
		# Healthy and chasing: don't send them away, unless a friend is there.
		var past: Vector3 = ai.enemy.global_position + to.normalized() * a.knockback
		if ai._ally_champions_near(past, 4.0) == 0 and ai.enemy.hp > AbilityRunner.scaled_damage(c, a) * 1.2:
			return false
	return c.cast("Q", c.global_position - to)


## Through a friend who can use the lift into a fight she wants, or away
## from one she is losing.
func _bot_ride(ai, hp_ratio: float) -> bool:
	if not c.can_cast("E") or not ai.enemy.is_champion:
		return false
	var a: AbilityData = c.abilities["E"]
	var here := c.global_position
	var d := Game.flat_dist(here, ai.enemy.global_position)
	if hp_ratio < 0.3:
		return d < 6.0 and c.cast("E", here + here.direction_to(c.spawn_point) * a.cast_range)
	var dir := here.direction_to(ai._predict(0.4))
	var end: Vector3 = here + dir * a.cast_range
	if hp_ratio < 0.5 or ai._in_enemy_tower_range(end, 0.0) or ai._enemy_champions_near(end, 6.0) > ai._ally_champions_near(end, 9.0) + 1:
		return false
	for ally in Game.units:
		if ally is Champion and ally != c and ally.team == c.team and ally.alive and ally.hp > ally.max_hp * 0.5 and ally.attack_range <= 3.0:
			var near := Geometry3D.get_closest_point_to_segment(ally.global_position, here, end)
			if Game.flat_dist(near, ally.global_position) < 1.0 and d > 4.0 and d < a.cast_range + 3.0:
				return c.cast("E", end)
	return d > 3.0 and d < a.cast_range and c.cast("E", end)


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {"c": 1} if chasing else {}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	chasing = state.has("c")


func present(_delta: float) -> void:
	if c.model == null:
		return
	if "chasing" in c.model:
		c.model.chasing = chasing
	var up := Carry.riders_of(c)
	for ally in _lifted.duplicate():
		if not is_instance_valid(ally):
			_lifted.erase(ally)
		elif not ally in up:
			_lifted.erase(ally)
			if ally.model != null:
				ally.model.position = Vector3.ZERO
	if not c.model.has_method("seat_xform"):
		return
	for i in up.size():
		var ally: Champion = up[i]
		if ally.model == null:
			continue
		if not ally in _lifted:
			_lifted.append(ally)
		var seat: Vector3 = (c.model.global_transform * c.model.seat_xform()).origin
		ally.model.global_position = seat - c.global_basis.z * 0.45 * i


static func make_zone(kind: String) -> KitZone:
	return Herd.new() if kind == "herd" else KitZone.new()


# ------------------------------------------------------------ Stampede

## Thirteen dust elephants running down the lane. `dir` is the way they run,
## and the zone's place is the middle of the lane. `info`: "w" how wide it is,
## "s" how fast they run, "d" how long they wait.
class Herd extends KitZone:
	var ability: AbilityData = null
	var damage := 0.0
	var _hit := []
	var _look: Node3D = null

	## How far the first elephants are past where she stood (below 0 before that).
	func front() -> float:
		return (total - left - float(info.get("d", 0.6))) * float(info.get("s", 14.0)) - HERD_BACK

	func simulate(_delta: float) -> void:
		var f := front()
		if f <= -HERD_BACK or not is_instance_valid(caster):
			return
		for u in Game.enemies_of(team):
			if u.is_structure or u.is_ward or u in _hit:
				continue
			var at: Vector3 = u.global_position - global_position
			var along := at.dot(dir) + radius
			if along < -u.radius or along > radius * 2.0 + u.radius or along > f + u.radius or absf(at.dot(Vector3(-dir.z, 0, dir.x))) > float(info.w) * 0.5 + u.radius:
				continue
			_hit.append(u)
			if AbilityRunner.hit(caster, u, damage, ability) and u.alive and u.apply_fright(caster, ability.num("fright"), dir) and ability.num("panic") > 0.0 and caster.kit is MatriarchKit:
				caster.kit._panicked[u] = ability.num("panic")

	func present(_delta: float) -> void:
		if _look == null and AbilityFx.enabled():
			_look = FxKit.of("matriarch:R").herd(self)
