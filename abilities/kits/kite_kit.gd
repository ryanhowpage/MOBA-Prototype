class_name KiteKit
extends VoyagerKit
## Kite, the drone handler. Drone Volley sends a drone that stays where it hits
## and hovers there, slowing whoever is under it; a second press calls the
## oldest one back to her through whatever is in the way. Boost Pack sends her
## drones ahead to draw a line of thrust she and her allies run along. Recoil
## Blast and Swarm Barrage are plain abilities. Numbers: data/kite.tres.


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var out := hovering()
			if out.size() >= int(a.num("drones")):
				call_back(out[0])
			_launch(a, dir)
		"W":
			_boost(a, point, dir)


func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key != "Q":
		return false
	var out := hovering()
	if out.is_empty():
		return false
	c.face_point(out[0].global_position)
	call_back(out[0], true)
	return true


func _launch(a: AbilityData, dir: Vector3) -> void:
	var s := Shot.new()
	s.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
	Game.world.add_child(s)
	s.global_position = c.global_position + Vector3(0, 0.9, 0)


## The drones that hold their place or fly to one, oldest first. Those on their
## way home don't count.
func hovering() -> Array:
	return KitZone.active.filter(func(z): return z is Drone and not z.visual_only and z.caster == c and z.state != Drone.BACK and not z.is_queued_for_deletion())


func _new_drone(at: Vector3, seconds: float) -> Drone:
	var q: AbilityData = c.abilities.Q
	var z := Drone.new()
	z.kind = "drone"
	z.radius = q.num("hover_radius")
	z.slow = q.num("slow")
	z.speed = q.speed
	z.width = q.width
	z.place(c, at, seconds)
	return z


## A volley's drone stopped at `at`: it stays there.
func settle(at: Vector3) -> void:
	if not c.alive:
		return
	_new_drone(at, num("Q", "hover"))
	var out := hovering()
	if out.size() > int(num("Q", "drones")):
		call_back(out[0])


## Sends `z` home, hitting enemies on the way. `asked` when Kite called it: only
## then does she beckon.
func call_back(z: Drone, asked := false) -> void:
	var q: AbilityData = c.abilities.Q
	z.state = Drone.BACK
	z.follow = null
	z.volley = q
	z.damage = AbilityRunner.scaled_damage(c, q) * q.num("recall_share")
	z.left = 10.0
	moment("recall" if asked else "home", "Q", null, z.global_position)


func _boost(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	Relics.on_ally_spell(c)
	var from := c.global_position
	var ally = ally_at(a, point)
	var spot: Vector3 = ally.global_position if ally != null else Game.clamp_near(from, from + dir * minf(a.cast_range, Game.flat_dist(from, point)))
	var out := hovering()
	if out.is_empty():
		out = [_new_drone(from, a.duration)]
	for z: Drone in out:
		z.state = Drone.GO
		z.goal = spot
		z.follow = ally
		z.left = maxf(z.left, a.duration)
	var t := Thrust.new()
	t.kind = "thrust"
	t.radius = a.width * 0.5
	t.reach = a.cast_range
	t.move = a.num("move")
	t.attack = a.num("attack")
	t.end = spot
	t.follow = ally
	t.place(c, from, a.duration)
	t.aim()


## The ally Boost Pack aimed at `point` goes to, or null for the spot itself.
func ally_at(a: AbilityData, point: Vector3):
	var best = null
	var nearest := a.num("ally_snap")
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or u.team != c.team or u == c or Game.flat_dist(u.global_position, c.global_position) > a.cast_range:
			continue
		var d := Game.flat_dist(u.global_position, point)
		if d <= nearest:
			best = u
			nearest = d
	return best


# -------------------------------------------------------------- simulation

## Q calls a drone back while its own cooldown runs; once a new volley is
## ready, Q fires that instead.
func tick(_delta: float) -> void:
	if not c.alive or c.ranks.get("Q", 0) <= 0:
		return
	var a: AbilityData = c.abilities.Q
	var until := 0.0
	if c.cooldowns.Q > 0.0 or c.mana < a.mana_cost:
		var out := hovering()
		if not out.is_empty() and out[0].age() >= a.num("recall_delay"):
			until = out[0].left
	if until > 0.0:
		open_recast("Q", until)
	else:
		close_recast("Q")


func died(_killer) -> void:
	close_recast("Q")
	for z in KitZone.active.duplicate():
		if not z.visual_only and z.caster == c and z is Drone:
			z.finish()


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	_bot_recall(ai)
	# Running for it: the line goes the way she runs.
	if c.hp < c.max_hp * 0.35 and c.can_cast("W") and ai._enemy_champion_near(c, 7.0):
		var home: Vector3 = c.global_position.direction_to(c.spawn_point)
		c.cast("W", c.global_position + home * c.abilities.W.cast_range)
	return false


func bot(ai, _hp_ratio: float) -> bool:
	return _bot_volley(ai) or _bot_boost(ai)


## Calls the oldest drone home when an enemy Voyager stands in its way back, or
## anything at all does just before it would go out.
func _bot_recall(ai) -> void:
	if c._recast_until.get("Q", 0.0) <= Game.match_time or not c.can_cast("Q"):
		return
	var out := hovering()
	if out.is_empty():
		return
	var z: Drone = out[0]
	for e in ai._visible_enemies():
		if e.is_structure or e.is_ward or not (e.counts_as_voyager() or z.left < 0.5):
			continue
		if AbilityRunner._seg_dist(z.global_position, c.global_position, e.global_position) <= z.width * 0.5 + e.radius:
			c.cast("Q", z.global_position)
			return


func _bot_volley(ai) -> bool:
	if not c.can_cast("Q") or c._recast_until.get("Q", 0.0) > Game.match_time or not ai._enemy_valid() or not ai.enemy.counts_as_voyager() or not Game.can_see(c.team, ai.enemy):
		return false
	var a: AbilityData = c.abilities.Q
	var spot: Vector3 = ai._predict(Game.flat_dist(c.global_position, ai.enemy.global_position) / maxf(a.speed, 1.0))
	var d := Game.flat_dist(c.global_position, spot)
	if d > a.cast_range - 0.3:
		return false
	if not a.pierce:
		for e in ai._visible_enemies():
			if e == ai.enemy or e.is_structure or e.is_ward or Game.flat_dist(c.global_position, e.global_position) >= d:
				continue
			if AbilityRunner._seg_dist(c.global_position, spot, e.global_position) <= a.width * 0.5 + e.radius:
				return false
	return c.cast("Q", spot)


## Away from an enemy on top of her, or toward a fight her side is winning.
func _bot_boost(ai) -> bool:
	if not c.can_cast("W") or not ai._enemy_valid() or not ai.enemy.counts_as_voyager():
		return false
	var foe = ai.enemy
	var a: AbilityData = c.abilities.W
	var d := Game.flat_dist(c.global_position, foe.global_position)
	var way: Vector3 = c.global_position.direction_to(foe.global_position)
	if d < 3.2 and foe.attack_range < c.attack_range:
		return c.cast("W", Game.clamp_near(c.global_position, c.global_position - way * a.cast_range))
	if d <= a.cast_range + 2.0 and foe.hp < foe.max_hp * 0.6 and c.hp > c.max_hp * 0.4 and not ai._in_enemy_tower_range(foe.global_position, 0.0) \
			and ai._ally_champions_near(foe.global_position, 9.0) + 1 >= ai._enemy_champion_count_near(foe.global_position, 7.0):
		return c.cast("W", foe.global_position)
	return false


static func make_zone(what: String) -> KitZone:
	return Drone.new() if what == "drone" else Thrust.new()


# ----------------------------------------------------- things in the field

## Drone Volley on its way out: an ordinary skillshot whose drone stays where
## it ends. With Piercing Volley that is at the last enemy in its way.
class Shot extends Skillshot:
	func _process(delta: float) -> void:
		super._process(delta)
		if ability.pierce and not _hit.is_empty() and not is_queued_for_deletion() and not _more_ahead():
			_done()

	func _more_ahead() -> bool:
		var end := global_position + dir * (max_range - _traveled)
		return Game.enemies_of(team).any(func(e): return not e.is_structure and not e.is_ward and not _hit.has(e) \
			and AbilityRunner._seg_dist(global_position, end, e.global_position) <= width * 0.5 + e.radius)

	func _done() -> void:
		if not is_queued_for_deletion() and is_instance_valid(caster) and caster.kit is KiteKit:
			var at := global_position
			if not _hit.is_empty() and is_instance_valid(_hit.keys().back()):
				at = _hit.keys().back().global_position
			caster.kit.settle(at)
		super._done()


## A drone that is out: it hovers and slows enemies under it, flies where Boost
## Pack sends it, or comes home hitting what it passes.
class Drone extends KitZone:
	const HOVER := 0
	const GO := 1
	const BACK := 2
	const TICK := 0.2

	var state := HOVER
	var speed := 1.0
	var width := 0.6
	var slow := 0.0
	## Where Boost Pack sent it, and the ally it stays with there.
	var goal := Vector3.ZERO
	var follow = null
	## Set on the way home.
	var volley: AbilityData = null
	var damage := 0.0
	var _hit := {}
	var _next := 0.0
	var _out := 0.0

	## Seconds since it was sent out.
	func age() -> float:
		return _out

	func simulate(delta: float) -> void:
		_out += delta
		if not is_instance_valid(caster):
			finish()
			return
		match state:
			BACK:
				_fly_home(delta)
				return
			GO:
				if is_instance_valid(follow) and follow.alive:
					goal = follow.global_position
				elif follow != null:
					follow = null
				_step(goal, delta)
				if Game.flat_dist(global_position, goal) < 0.05 and follow == null:
					state = HOVER
		_next -= delta
		if _next <= 0.0:
			_next = TICK
			for e in Game.enemies_of(team):
				if e.is_structure or e.is_ward or not e.targetable or not holds(e):
					continue
				e.apply_slow(slow, TICK + 0.1)
				if e.counts_as_voyager():
					e.mark_cc(caster, TICK, false)

	func _step(to: Vector3, delta: float) -> void:
		var at := global_position.move_toward(Vector3(to.x, 0.0, to.z), speed * delta)
		if at != global_position:
			dir = global_position.direction_to(at)
		global_position = at

	func _fly_home(delta: float) -> void:
		var before := global_position
		_step(caster.global_position, delta)
		if not Construct.barriers.is_empty() and Construct.blocks(team, before, global_position):
			finish()
			return
		for e in Game.enemies_of(team).duplicate():
			if not is_instance_valid(e) or not e.alive or not e.targetable or e.is_structure or e.is_ward or _hit.has(e):
				continue
			if e.get("ghost_time") != null and e.ghost_time > 0.0:
				continue
			if AbilityRunner._seg_dist(before, global_position, e.global_position) <= width * 0.5 + e.radius:
				_hit[e] = true
				AbilityRunner.hit(caster, e, damage, volley)
		if not is_queued_for_deletion() and Game.flat_dist(global_position, caster.global_position) <= 0.3:
			finish()

	func describe(viewer: int, id_of: Callable) -> Array:
		info = {"s": state}
		return super.describe(viewer, id_of)

	func sync(row: Array, unit_of: Callable) -> void:
		super.sync(row, unit_of)
		state = info.get("s", HOVER)

	func present(delta: float) -> void:
		var rec := FxCatalog.recipe("kite:Q", "", self)
		FxKit.script_for(rec).drone_look(self, rec, delta)
		SkinKit.painting = null


## Boost Pack's line of thrust, from where she stood to where the drones went
## (`end`, or the ally `follow` as they move). Its dir and info.l say how it lies.
class Thrust extends KitZone:
	const TICK := 0.1

	var end := Vector3.ZERO
	var follow = null
	var reach := 9.0
	var move := 0.0
	var attack := 0.0
	var _next := 0.0

	func aim() -> void:
		var way := Vector3(end.x - global_position.x, 0.0, end.z - global_position.z).limit_length(reach)
		if way.length() > 0.05:
			dir = way.normalized()
		info = {"l": snappedf(way.length(), 0.01)}

	func length() -> float:
		return info.get("l", 0.0)

	func on_line(u) -> bool:
		return AbilityRunner._seg_dist(global_position, global_position + dir * length(), u.global_position) <= radius + u.radius

	func simulate(delta: float) -> void:
		if is_instance_valid(follow) and follow.alive:
			end = follow.global_position
			aim()
		_next -= delta
		if _next > 0.0:
			return
		_next = TICK
		for u in Game.voyagers:
			if is_instance_valid(u) and u.alive and u.team == team and on_line(u):
				u.apply_haste(move, attack if u == caster else 0.0, TICK + 0.1)
				if u != caster and is_instance_valid(caster):
					u.note_assist(caster)

	func seen_by(viewer: int) -> bool:
		if super.seen_by(viewer):
			return true
		for k in [0.5, 1.0]:
			var p: Vector3 = global_position + dir * length() * k
			if Game.vision.point_seen(viewer, Vector2(p.x, p.z), radius):
				return true
		return false

	func present(delta: float) -> void:
		var rec := FxCatalog.recipe("kite:W", "", self)
		FxKit.script_for(rec).thrust_look(self, rec, delta)
		SkinKit.painting = null
