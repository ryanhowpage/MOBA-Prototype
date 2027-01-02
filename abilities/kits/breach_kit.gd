class_name BreachKit
extends VoyagerKit
## Breach, the battering ram: he needs a run-up, carries a door and goes
## through walls. Momentum builds while he walks straight and makes his next
## charge longer and harder. Assault Plating is a door that stops shots from
## the front. Hull Breach carries the first enemy Voyager he meets through any
## wall thin enough. Breaching Charge and Shockwave run by their own kinds.
## Numbers: data/breach.tres.

## The glow and the numbers move in this many steps, so little is sent.
const STEPS := 10
const CHARGES := ["Q", "R"]

## 0 to 1.
var momentum := 0.0
## Momentum in STEPS, as everyone sees it.
var shown := 0
var door: Door = null
var _was := Vector3.INF
var _heading := Vector3.ZERO
var _off_course := 0.0
var _still := 0.0

## Hull Breach: the copy being cast, seconds of wind-up left, its direction.
var _charge: AbilityData = null
var _wind := 0.0
var _way := Vector3.ZERO
var _running := false
var _carried: Carry = null
## The same for a Holdout boss or Raider, who is pushed along ahead of him.
var _pushed: Unit = null
## Where along the charge he breaks a wall, nearest first, and where it began.
var _walls: Array = []
var _start := Vector3.ZERO

var _look = null


# ---------------------------------------------------------------- momentum

func tick(delta: float) -> void:
	_tick_momentum(delta)
	_tick_breach(delta)


func _tick_momentum(delta: float) -> void:
	var here := c.global_position
	var step := here - _was if _was.is_finite() else Vector3.ZERO
	step.y = 0.0
	_was = here
	if not c.alive or c.dashing or c.knocked or c.carry != null or c.is_slowed() or c.is_stunned() or c.is_rooted() or is_guest():
		_lose()
		return
	if step.length() > maxf(c.move_speed, c.current_move_speed()) * 4.0 * delta + 0.1:
		# A blink or a teleport isn't walking.
		_lose()
		return
	if step.length() < c.move_speed * 0.3 * delta:
		_still += delta
		if _still > pnum("grace"):
			_lose()
		return
	_still = 0.0
	var way := step.normalized()
	if _heading == Vector3.ZERO:
		_heading = way
	# A gentle curve is still a straight line; a corner isn't.
	if rad_to_deg(_heading.angle_to(way)) > pnum("turn"):
		_off_course += delta
		if _off_course > pnum("grace") * 0.5:
			_lose()
			_heading = way
		return
	_off_course = 0.0
	_heading = _heading.lerp(way, minf(1.0, delta * 3.0)).normalized()
	if not _braced() or num("E", "builds") > 0.0:
		var before := momentum
		_set_momentum(minf(1.0, momentum + delta / maxf(pnum("full"), 0.1)))
		if momentum >= 1.0 and before < 1.0:
			moment("passive", "passive", c)


func _lose() -> void:
	_still = 0.0
	_off_course = 0.0
	_heading = Vector3.ZERO
	_set_momentum(0.0)


func _set_momentum(to: float) -> void:
	momentum = to
	_show(int(to * STEPS + 0.001))


func _show(steps: int) -> void:
	if steps == shown:
		return
	shown = steps
	for key in CHARGES:
		c._refresh_ability(key)


## His charges as they are right now, so the aim and the tooltip show it too.
func tune(a: AbilityData) -> void:
	if a.key not in CHARGES or shown <= 0 or is_guest():
		return
	var more := 1.0 + pnum("bonus") * shown / STEPS
	a.cast_range *= more
	a.damage *= more
	a.ap_ratio *= more


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, _point: Vector3, dir: Vector3) -> void:
	match a.key:
		"E":
			_brace(a, dir)
		"R":
			_wind_up(a, dir)


func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key != "E" or not _braced():
		return false
	_shove(a)
	return true


func _braced() -> bool:
	return is_instance_valid(door) and not door.is_queued_for_deletion()


func _brace(a: AbilityData, dir: Vector3) -> void:
	if _braced():
		door.finish()
	door = Door.new()
	door.kit_id = id()
	door.kind = "door"
	door.dir = dir
	door.host = c
	door.radius = a.radius
	door.full = AbilityRunner.scaled_damage(c, a)
	door.soak = door.full
	door.info = {"hp": 1.0, "arc": a.num("arc")}
	door.place(c, c.global_position, a.duration)
	open_recast("E", a.duration)


## The door slams forward and is gone.
func _shove(a: AbilityData) -> void:
	var from := c.global_position
	var way := door.dir
	var push := a.duplicate() as AbilityData
	push.damage = a.num("shove")
	push.ap_ratio = a.num("shove_ratio")
	var amount := AbilityRunner.scaled_damage(c, push)
	var wide := door.half_width()
	var deep := door.radius + a.num("shove_range")
	moment("shove", "E", c, from, {"r": wide, "n": deep, "px": snappedf(way.x, 0.001), "pz": snappedf(way.z, 0.001)})
	door.finish()
	for e in Game.enemies_of(c.team):
		if not is_instance_valid(e) or not e.alive or not e.targetable or not e.is_proc_target():
			continue
		var off: Vector3 = e.global_position - from
		off.y = 0.0
		var ahead := off.dot(way)
		if ahead > -e.radius and ahead <= deep + e.radius and absf(off.dot(way.cross(Vector3.UP))) <= wide + e.radius:
			AbilityRunner.hit(c, e, amount, push)


## The door is gone, one way or another.
func door_gone(z: Door) -> void:
	if z == door:
		door = null
		close_recast("E")


func move_mult() -> float:
	return 1.0 - num("E", "walk_slow") if _braced() else 1.0


# ------------------------------------------------------------- Hull Breach

func _wind_up(a: AbilityData, dir: Vector3) -> void:
	_charge = a
	_wind = a.num("windup")
	_way = dir
	_running = false
	c.stop_motion()
	c.face_point(c.global_position + dir)
	_lose()


func playing() -> bool:
	return _charge != null


func move_locked() -> bool:
	return _charge != null and not _running


func controlled(what: String) -> void:
	# Knocked out of the wind-up. Once he runs, only a shove or a grab stops him.
	if _charge != null and (not _running or what in ["knock", "carry", "stasis"]):
		_end_charge()


func died(_killer) -> void:
	_end_charge()
	_lose()


func _end_charge() -> void:
	_charge = null
	_wind = 0.0
	_running = false
	_walls.clear()
	if _carried != null:
		var held := _carried
		_carried = null
		held.finish("host")
	if is_instance_valid(_pushed):
		_pushed.knocked = false
	_pushed = null


func _tick_breach(delta: float) -> void:
	if _charge == null:
		return
	if not c.alive:
		_end_charge()
	elif not _running:
		c.face_point(c.global_position + _way)
		_wind -= delta
		if _wind <= 0.0:
			_run()
	elif not c.dashing:
		_end_charge()
	else:
		_along_the_way()


func _run() -> void:
	_start = c.global_position
	var path := run_of(c, _start, _way, _charge.cast_range, _charge.num("wall"))
	_walls = path.walls
	_running = true
	moment("charge", "R", c)
	c.start_dash(_start + _way * float(path.length), _charge.speed, _arrive)


## How far a charge from `from` along `way` gets, and where it breaks walls:
## {"length", "walls"}. A wall up to `thick` meters is run through, also when the
## charge would end inside it. A thicker one, the edge of the map, a tower or a
## gate stops it.
static func run_of(who, from: Vector3, way: Vector3, reach: float, thick: float) -> Dictionary:
	const STEP := 0.1
	var towers := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and Game.is_walk_structure(u):
			if u.has_method("walk_circles"):
				towers.append_array(Array(u.walk_circles()))
			else:
				towers.append(Vector3(u.global_position.x, u.global_position.z, u.radius))
	towers = towers.filter(func(t: Vector3) -> bool: return Geometry2D.segment_intersects_circle(Vector2(from.x, from.z), Vector2(from.x, from.z) + Vector2(way.x, way.z) * (reach + thick + 2.0), Vector2(t.x, t.y), t.z + who.radius) >= 0.0)
	var best := 0.0
	var walls := []
	var inside := -1.0
	var room_by := reach
	var d := 0.0
	while d < reach + thick + 2.0:
		var last := from + way * d
		d += STEP
		var p := from + way * d
		if not Game.clamp_near(from, p).is_equal_approx(p):
			break
		if towers.any(func(t: Vector3) -> bool: return Vector2(p.x - t.x, p.z - t.y).length() < t.z + who.radius and Vector2(p.x - t.x, p.z - t.y).length() < Vector2(last.x - t.x, last.z - t.y).length()):
			break
		if _solid(p):
			if inside < 0.0:
				inside = d
				walls.append(d)
			elif d - inside > thick:
				break
		else:
			if inside >= 0.0:
				# Out the far side: a step more until there is room to stand.
				room_by = maxf(reach, d + 1.5)
				inside = -1.0
			if Game.spot_clear(p, who.radius):
				best = d
		if d >= reach and inside < 0.0 and (is_equal_approx(best, d) or d >= room_by):
			break
	return {"length": best, "walls": walls.filter(func(w: float) -> bool: return w < best)}


static func _solid(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if Game.walls != null and not Game.walls.is_empty() and not Game.walls.disk_clear(q, 0.05):
		return true
	for o in Game.obstacles:
		if Vector2(o.x, o.y).distance_to(q) < o.z:
			return true
	return false


func _along_the_way() -> void:
	var gone := Game.flat_dist(_start, c.global_position)
	while not _walls.is_empty() and gone >= float(_walls[0]):
		moment("crash", "R", null, _start + _way * float(_walls.pop_front()))
	if _carried != null or _pushed != null:
		return
	for e in Game.enemies_of(c.team):
		if e.counts_as_voyager() and is_instance_valid(e) and e.alive and e.targetable and e.cc_immune_time <= 0.0 \
				and Game.flat_dist(e.global_position, c.global_position) <= c.radius + e.radius + _charge.num("grab"):
			_grab(e)
			if _carried != null or _pushed != null:
				return


## Pinned to the ram until he stops.
func _grab(e: Unit) -> void:
	var seat := _way * (c.radius + e.radius)
	var to := c._dash_target + seat
	var seconds := maxf(Game.flat_dist(c.global_position, c._dash_target) / maxf(_charge.speed, 0.1), 0.05)
	if not e is Champion:
		e.knock_to(to, Game.flat_dist(e.global_position, to) / seconds)
		if e.knocked:
			_pushed = e
			moment("grab", "R", e)
		return
	_carried = Carry.walk(e as Champion, c, PackedVector3Array([c.global_position + seat, to]), seconds)
	if _carried != null:
		moment("grab", "R", e)


func _arrive() -> void:
	var a := _charge
	_end_charge()
	if a != null and c.alive:
		AbilityRunner._engage_land(c, a)


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	if not c.can_cast("E"):
		return false
	if not _braced():
		return _bot_brace(ai)
	# Slam it into somebody before it gives way.
	var a: AbilityData = c.abilities["E"]
	if door.soak > door.full * 0.35 and door.left > 0.6:
		return false
	for e in ai._visible_enemies():
		var off: Vector3 = e.global_position - c.global_position
		if e.counts_as_voyager() and off.dot(door.dir) > 0.0 and off.length() <= door.radius + a.num("shove_range") and off.normalized().dot(door.dir) > 0.6:
			return c.cast("E", e.global_position)
	return false


## Breaching Charge waits for a run-up, unless there is no room left for one or
## it would finish somebody.
func bot_keeps(ai, key: String) -> bool:
	return key == "Q" and shown < STEPS * 0.6 and ai._enemy_valid() and ai.enemy.counts_as_voyager() and ai.enemy.hp > ai.enemy.max_hp * 0.25 \
			and Game.flat_dist(c.global_position, ai.enemy.global_position) > 3.5


func bot(ai, hp_ratio: float) -> bool:
	return _bot_breach(ai, hp_ratio) or _bot_run_up(ai, hp_ratio)


## Where the ram would end: near friends, or under a tower of theirs.
func _bot_breach(ai, hp_ratio: float) -> bool:
	if hp_ratio < 0.35 or not c.can_cast("R") or not ai._enemy_valid() or not ai.enemy.counts_as_voyager():
		return false
	var a: AbilityData = c.abilities["R"]
	var from := c.global_position
	var at: Vector3 = ai._predict(a.num("windup") + Game.flat_dist(from, ai.enemy.global_position) / maxf(a.speed, 0.1))
	if Game.flat_dist(from, at) > a.cast_range - 1.0 or Game.flat_dist(from, at) < 0.5:
		return false
	var way := from.direction_to(at)
	way.y = 0.0
	way = way.normalized()
	var length := float(run_of(c, from, way, a.cast_range, a.num("wall")).length)
	var end := from + way * length
	if length < Game.flat_dist(from, at) - 0.5 or ai._in_enemy_tower_range(end, 0.5):
		return false
	var friends: int = ai._ally_champions_near(end, 6.0)
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_structure and u.team == c.team and u is Tower and Game.flat_dist(u.global_position, end) <= u.attack_range:
			friends += 1
	return friends > 0 and c.cast("R", at)


## The door goes up toward whoever is shooting at him or at a friend behind him.
func _bot_brace(ai) -> bool:
	var coming: bool = ai._shot_incoming(7.0)
	for e in ai._visible_enemies():
		if not e.counts_as_voyager() or e.attack_range < 3.0 and not coming or Game.flat_dist(e.global_position, c.global_position) > 11.0:
			continue
		var to: Vector3 = c.global_position.direction_to(e.global_position)
		var at_me: bool = coming or e.attack_target == c or (c.last_hit_by == e and Game.match_time - c.last_hit_taken_at < 1.0)
		var victim = e.attack_target if is_instance_valid(e.attack_target) else null
		var at_friend: bool = victim is Champion and victim != c and victim.team == c.team and Game.flat_dist(victim.global_position, c.global_position) <= 5.0 \
				and c.global_position.direction_to(victim.global_position).dot(to) < -0.7
		if at_me or at_friend:
			return c.cast("E", e.global_position)
	return false


## He starts his walk to a fight from far out and keeps it straight.
func _bot_run_up(ai, hp_ratio: float) -> bool:
	if shown >= STEPS * 0.6 or hp_ratio < 0.5 or not c.can_cast("Q") or not ai._enemy_valid() or not ai.enemy.counts_as_voyager() or c.is_slowed():
		return false
	var at: Vector3 = ai.enemy.global_position
	var d := Game.flat_dist(c.global_position, at)
	if d < 5.0 or d > 16.0 or ai._numbers_advantage() < 0 or ai._in_enemy_tower_range(at, 0.5):
		return false
	c.order_move(at)
	return true


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {"m": shown} if shown > 0 else {}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	_show(int(state.get("m", 0)))


func counter_text() -> String:
	return "%d%%" % (shown * 100 / STEPS) if shown > 0 else ""


func present(delta: float) -> void:
	if is_guest() or not AbilityFx.enabled():
		return
	if _look == null and shown > 0:
		_look = FxKit.script_for(FxCatalog.recipe("passive:breach", "", c)).run_up(c)
		SkinKit.painting = null
	if _look != null:
		_look.follow(float(shown) / STEPS if c.alive else 0.0, delta)


static func aim_shapes(a: AbilityData) -> Array:
	if a.key == "E":
		return [{"shape": "fan", "size": Vector2(a.num("arc"), a.radius), "yaw": 0.0, "at": 0.0}]
	if a.key == "R":
		return [{"shape": "strip", "size": Vector2(1.6, a.cast_range), "yaw": 0.0, "at": 0.0},
				{"shape": "disc", "size": Vector2(a.radius, 0.0), "yaw": 0.0, "at": a.cast_range}]
	return []


static func make_zone(_kind: String) -> KitZone:
	return Door.new()


## Assault Plating's door. It keeps facing the way it was braced while he walks
## behind it. `info`: hp = how much of it is left (0 to 1), arc = degrees it covers.
class Door extends KitZone:
	var full := 1.0
	var soak := 1.0
	var looks = null

	func pose_of(u) -> String:
		return "door" if u == caster else ""

	func half_width() -> float:
		return radius * sin(deg_to_rad(float(info.get("arc", 100.0)) * 0.5))

	func simulate(_delta: float) -> void:
		# He walks backward and sideways behind it.
		if is_instance_valid(host) and host is Champion and not host.dashing and not host.knocked and host.attack_target == null and not host.is_stunned():
			host.rotation.y = atan2(dir.x, dir.z)

	func stops_shot(from: Vector3, to: Vector3, damage: float, _attack: bool) -> bool:
		var a := Vector2(from.x - global_position.x, from.z - global_position.z)
		var b := Vector2(to.x - global_position.x, to.z - global_position.z)
		# Whoever stands closer than the door shoots past it.
		if a.length() < radius - 0.35:
			return false
		var at := a
		if a.length() > radius:
			var t := Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, radius)
			if t < 0.0:
				return false
			at = a.lerp(b, t)
		if (b - a).dot(at) >= 0.0 or absf(at.angle_to(Vector2(dir.x, dir.z))) > deg_to_rad(float(info.get("arc", 100.0)) * 0.5):
			return false
		if not visual_only:
			_soak(damage, global_position + Vector3(at.x, 0.0, at.y))
		return true

	func _soak(damage: float, at: Vector3) -> void:
		soak -= maxf(damage, 0.0)
		info["hp"] = snappedf(clampf(soak / maxf(full, 1.0), 0.0, 1.0), 0.05)
		kit().moment("block" if soak > 0.0 else "broken", "E", caster, at)
		if soak <= 0.0:
			finish()

	func finish() -> void:
		if not visual_only and is_instance_valid(caster) and kit() != null and not is_queued_for_deletion():
			kit().door_gone(self)
		super.finish()

	func present(delta: float) -> void:
		if not AbilityFx.enabled():
			return
		if looks == null:
			looks = FxKit.script_for(FxCatalog.recipe("breach:E", "", caster if is_instance_valid(caster) else self)).door(self)
			SkinKit.painting = null
		looks.follow(self, delta)
