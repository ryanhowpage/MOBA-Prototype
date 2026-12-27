class_name BroadsideKit
extends VoyagerKit
## Broadside: a rack of five shells. Every attack fires one and it bursts; the
## last one in the rack bursts widest, and then she has to reload.
##
## The rack is spent as an attack leaves, and the burst happens as it lands.
## Rolling Barrage is a zone (Barrage) that lands one row after another; she
## stands still beside it until it ends or she lets go.

## Seconds a fired shell may take to land before it counts as lost.
const SHELL_LOST := 1.2

## Shells in the rack now, and how many it holds (clients are told both).
var shells := 5
var holds := 5
## Seconds left of a reload, or 0 when she isn't reloading.
var reload_left := 0.0
## Shells that still fire faster (Fresh Rack).
var quick := 0
## Seconds since her last attack, for the reload she does by herself.
var _idle := 0.0
## Shells in the air: [target, true for the last one in the rack, fired at].
var _flying := []
var _barrage: Barrage
## Clients: a barrage is running (it decides what her keys do).
var _calling := false
var _walks := false
## Where she faced on the last frame. Casting turns her to the cursor, and her
## slide still goes to the left or right of how she stood.
var _facing := 0.0


# ---------------------------------------------------------------- the rack

func rack_size() -> int:
	return int(pnum("shells"))


## Puts `n` shells in the rack and ends a reload.
func load_shells(n: int) -> void:
	shells = clampi(shells + n, 0, rack_size())
	reload_left = 0.0
	_idle = 0.0


func start_reload() -> void:
	if reload_left <= 0.0:
		reload_left = pnum("reload")
		moment("reload", "passive", c, Vector3.INF, {"dur": reload_left})


func can_attack(_t) -> bool:
	return (shells > 0 or is_guest()) and not calling()


func attack_released(t) -> void:
	_flying = _flying.filter(func(f): return Game.match_time - f[2] < SHELL_LOST)
	_flying.append([t, shells <= 1, Game.match_time])
	shells = maxi(0, shells - 1)
	reload_left = 0.0
	_idle = 0.0
	if quick > 0:
		quick -= 1
		if quick == 0:
			c.recalculate_stats()
	if shells == 0:
		start_reload()


func attack_landed(t, _amount: float) -> void:
	for i in _flying.size():
		if _flying[i][0] == t:
			var last: bool = _flying[i][1]
			_flying.remove_at(i)
			_burst(t, last)
			return


## The area part of a shell: everyone near `t`, but not `t` itself. It can't
## crit and sets off nothing that attacks do.
func _burst(t, last: bool) -> void:
	var p: PassiveData = c.data.passive
	var r := pnum("last_blast") if last else pnum("blast")
	r = maxf(r, pnum("blast"))
	var amount := c.attack_damage * (pnum("last_share") if last else pnum("share"))
	moment("last_shell" if last else "shell", "passive", t, Vector3.INF, {"r": r})
	var slow := pnum("heavy_slow") if last else 0.0
	for u in Game.enemies_of(c.team):
		if u.is_ward or Game.flat_dist(u.global_position, t.global_position) > r + u.radius:
			continue
		if u != t:
			var was = Unit.pending_source
			Unit.pending_source = p
			u.take_damage_as(p, amount * (pnum("structure_share") if u.is_structure else 1.0), c, Unit.DMG_KINETIC)
			Unit.pending_source = was
		if slow > 0.0 and is_instance_valid(u) and u.alive and not u.is_structure:
			u.apply_slow(slow, pnum("heavy_time"))
			u.mark_cc(c, pnum("heavy_time"), false)


func add_stats(b: Dictionary) -> void:
	if quick > 0 and c.abilities.has("W"):
		b["attack_speed_pct"] = float(b.get("attack_speed_pct", 0.0)) + c.abilities["W"].attack_speed_pct


# --------------------------------------------------------------- abilities

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			_both_sides(a, dir)
		"W":
			load_shells(rack_size())
			quick = rack_size()
			c.recalculate_stats()
		"E":
			_slide(a, point)
		"R":
			_barrage = Barrage.new()
			_barrage.kit_id = id()
			_barrage.fire(c, a, dir)
			open_recast("R", a.duration)


## Two shots straight across the aim. They share one list of who was hit, so
## nobody standing against her takes both.
func _both_sides(a: AbilityData, dir: Vector3) -> void:
	var dmg := AbilityRunner.scaled_damage(c, a)
	var hit := {}
	for side in [1.0, -1.0]:
		var shot := Skillshot.new()
		shot.setup(c, Vector3(dir.z, 0.0, -dir.x) * side, dmg, a.speed, a.cast_range, a.width, a)
		shot._hit = hit
		c.get_parent().add_child(shot)
		shot.global_position = Vector3(c.global_position.x, 0.9, c.global_position.z)


## Left or right of the way she faces, whichever side the cursor is on.
func _slide(a: AbilityData, point: Vector3) -> void:
	load_shells(int(a.num("loads")))
	var target = c.attack_target
	var yaw := _facing
	if target != null and is_instance_valid(target):
		var to: Vector3 = target.global_position - c.global_position
		yaw = atan2(to.x, to.z)
	c.rotation.y = yaw
	var left := Vector3(cos(yaw), 0.0, -sin(yaw))
	var side := 1.0 if (point - c.global_position).dot(left) >= 0.0 else -1.0
	# She keeps facing the way she was: the slide itself would turn her.
	c.dash_step = func(): c.rotation.y = yaw
	c.start_dash(c.global_position + left * side * a.cast_range, a.speed, func():
		c.dash_step = Callable()
		if target != null and is_instance_valid(target) and target.alive and c.attack_target == null and c.move_target == null:
			c.order_attack(target))


func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key == "R" and calling():
		stop_barrage()
		return true
	return false


func playing() -> bool:
	return calling()


## True while Rolling Barrage lands.
func calling() -> bool:
	return _calling if c.puppet else is_instance_valid(_barrage) and not _barrage.is_queued_for_deletion()


func stop_barrage() -> void:
	if calling() and not c.puppet:
		_barrage.finish()
		moment("ceasefire", "R", c)
	_barrage = null
	close_recast("R")


## Walking Fire lets her walk during the barrage; without it she is planted.
func _on_foot() -> bool:
	return _walks if c.puppet else is_instance_valid(_barrage) and _barrage.walk > 0.0


func move_locked() -> bool:
	return calling() and not _on_foot()


func can_use(key: String, _a: AbilityData) -> bool:
	return key == "R" or not calling()


func move_mult() -> float:
	return _barrage.walk if not c.puppet and calling() and _on_foot() else 1.0


# -------------------------------------------------------------- every frame

func tick(delta: float) -> void:
	holds = rack_size()
	_facing = c.rotation.y
	if not c.alive:
		return
	if calling() and (AbilityRunner.windup_broken(c) or c.is_frightened() or c.is_taunted()):
		stop_barrage()
	if is_guest():
		return
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
		if reload_left <= 0.0:
			shells = holds
			moment("loaded", "passive", c)
	elif shells < holds:
		_idle += delta
		if shells <= 0 or _idle >= pnum("idle_reload"):
			start_reload()


func controlled(what: String) -> void:
	if what != "root":
		stop_barrage()


func died(_killer) -> void:
	stop_barrage()


func respawned() -> void:
	if is_guest():
		return
	_flying.clear()
	quick = 0
	shells = rack_size()
	reload_left = 0.0
	_idle = 0.0
	c.recalculate_stats()


# ---------------------------------------------------------- what others see

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	if is_guest():
		return {"b": 2 if _on_foot() else 1} if calling() else {}
	return {"n": shells, "m": holds, "r": snappedf(reload_left / maxf(pnum("reload"), 0.01), 0.02),
		"q": quick, "b": 0 if not calling() else 2 if _on_foot() else 1}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	holds = state.get("m", 5)
	shells = state.get("n", holds)
	reload_left = float(state.get("r", 0.0)) * pnum("reload")
	quick = state.get("q", 0)
	_calling = int(state.get("b", 0)) > 0
	_walks = int(state.get("b", 0)) == 2


## The reload from 0 to 1, or -1 when she isn't reloading.
func reload_share() -> float:
	return 1.0 - clampf(reload_left / maxf(pnum("reload"), 0.01), 0.0, 1.0) if reload_left > 0.0 else -1.0


func plate_text() -> String:
	return "Reloading" if shells <= 0 else "%d/%d" % [shells, holds]


func present(_delta: float) -> void:
	if c.model == null or not c.model.has_method("show_rack"):
		return
	c.model.show_rack(shells, reload_share(), quick > 0)
	if calling():
		c.model.row_time = c.abilities["R"].duration / maxf(num("R", "rows"), 1.0)
	elif c.model.cast_key == "R":
		c.model.stop_calling()


static func make_zone(_kind: String) -> KitZone:
	return Barrage.new()


## What the aim shows (visuals/ability_range_preview.gd): Both Sides goes out
## to the sides, Rolling Barrage starts a little way out.
static func aim_shapes(a: AbilityData) -> Array:
	match a.key:
		"Q":
			var size := Vector2(a.width, a.cast_range)
			return [{"shape": "strip", "size": size, "yaw": PI * 0.5, "at": 0.0}, {"shape": "strip", "size": size, "yaw": -PI * 0.5, "at": 0.0}]
		"R":
			return [{"shape": "strip", "size": Vector2(a.width, a.cast_range - a.num("starts")), "yaw": 0.0, "at": a.num("starts")}]
	return []


# -------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	if not ai._enemy_valid():
		return false
	var foe = ai.enemy
	var me := c.global_position
	var dist := Game.flat_dist(me, foe.global_position)
	var melee = null
	for u in ai._visible_enemies():
		if u.is_champion and u.attack_range <= 3.0 and Game.flat_dist(me, u.global_position) < 3.2:
			melee = u
	if melee != null and c.can_cast("E"):
		var spot := _slide_from(ai, melee)
		if spot.is_finite():
			return c.cast("E", spot)
	if c.can_cast("R") and foe.is_champion and hp_ratio > 0.3 and melee == null and _barrage_worth(foe, dist):
		return c.cast("R", ai._predict(0.5))
	if c.can_cast("Q"):
		var aim := _side_aim(ai)
		if aim.is_finite():
			return c.cast("Q", aim)
	if c.can_cast("W") and shells <= 1 and dist <= c.attack_range + 1.5 and (foe.is_champion or foe.is_structure or foe.is_monster):
		return c.cast("W", foe.global_position)
	return _aim_last_shell()


## Rows land one after another, so it takes slowed enemies or two in a line.
func _barrage_worth(foe, dist: float) -> bool:
	var a: AbilityData = c.abilities["R"]
	if dist < a.num("starts") - 0.5 or dist > a.cast_range - 3.0:
		return false
	var dir := c.global_position.direction_to(foe.global_position)
	var caught := 0
	var held := false
	for u in Game.enemies_of(c.team):
		if not u.is_champion or not Game.can_see(c.team, u) or not Barrage.strip_holds(a, c.global_position, dir, u):
			continue
		caught += 1
		held = held or u.is_slowed() or u.is_stunned() or u.is_rooted()
	return caught >= 2 or held or (foe.hp < foe.max_hp * 0.35 and dist < 8.0)


## Where to aim Both Sides so an enemy Voyager (or three others) stands in one
## of its two lines, or INF. It turns side-on to the target when it is close
## enough to reach, which is the whole trick of the ability.
func _side_aim(ai) -> Vector3:
	var a: AbilityData = c.abilities["Q"]
	var foe = ai.enemy
	if Game.flat_dist(c.global_position, foe.global_position) > a.cast_range - 0.5:
		return Vector3.INF
	var at: Vector3 = ai._predict(0.2)
	var to := c.global_position.direction_to(Vector3(at.x, c.global_position.y, at.z))
	var across := Vector3(to.z, 0.0, -to.x)
	var caught := 0
	for u in Game.enemies_of(c.team):
		if u.is_structure or u.is_ward or not Game.can_see(c.team, u):
			continue
		var off: Vector3 = u.global_position - c.global_position
		if absf(off.dot(across)) <= a.width * 0.5 + u.radius and absf(off.dot(to)) <= a.cast_range:
			caught += 1
	if not foe.is_champion and caught < 3:
		return Vector3.INF
	return c.global_position + across * 4.0


## A side to slide to that gets away from `melee` and not under a tower.
func _slide_from(ai, melee) -> Vector3:
	var a: AbilityData = c.abilities["E"]
	var yaw := _facing
	if c.attack_target != null and is_instance_valid(c.attack_target):
		var to: Vector3 = c.attack_target.global_position - c.global_position
		yaw = atan2(to.x, to.z)
	var left := Vector3(cos(yaw), 0.0, -sin(yaw))
	var best := Vector3.INF
	var far := Game.flat_dist(c.global_position, melee.global_position) + 0.4
	for side in [1.0, -1.0]:
		var land: Vector3 = AbilityRunner.dash_landing(c, c.global_position + left * side * a.cast_range)
		var d := Game.flat_dist(land, melee.global_position)
		if d > far and not ai._in_enemy_tower_range(land, 0.5):
			far = d
			best = land
	return best


## The last shell in the rack goes to whoever stands in a crowd.
func _aim_last_shell() -> bool:
	if shells != 1 or c.attack_target == null or not is_instance_valid(c.attack_target) or not c.attack_target.is_champion:
		return false
	var r := pnum("last_blast")
	var best = c.attack_target
	var most := _crowd(best, r)
	for u in Game.enemies_of(c.team):
		if u.is_champion and u != best and Game.can_see(c.team, u) and c.in_attack_range(u) and _crowd(u, r) > most:
			best = u
			most = _crowd(u, r)
	if best == c.attack_target:
		return false
	c.order_attack(best)
	return true


func _crowd(at, r: float) -> int:
	var n := 0
	for u in Game.enemies_of(c.team):
		if u.is_champion and Game.flat_dist(u.global_position, at.global_position) <= r + u.radius:
			n += 1
	return n


## Rolling Barrage: rows of shells across a strip that starts `starts` meters
## in front of her, landing one after another away from her.
class Barrage extends KitZone:
	var ability: AbilityData
	var damage := 0.0
	var walk := 0.0
	var _hits := {}


	func fire(owner: Champion, a: AbilityData, toward: Vector3) -> void:
		ability = a
		damage = AbilityRunner.scaled_damage(owner, a)
		walk = a.num("walk")
		kind = "barrage"
		dir = toward
		radius = (a.cast_range - a.num("starts")) * 0.5 + a.num("depth") * 0.5
		# The warning is there for everyone, like every ultimate's.
		always_seen = true
		info = {"n": int(a.num("rows")), "w": a.width, "d": a.num("depth"), "done": 0,
			"x": snappedf(owner.global_position.x, 0.01), "z": snappedf(owner.global_position.z, 0.01),
			"a": a.num("starts"), "b": a.cast_range}
		place(owner, owner.global_position + toward * (a.num("starts") + a.cast_range) * 0.5, a.duration)


	func rows_in_all() -> int:
		return int(info.get("n", 6))


	## The middle of row `i`.
	func row_at(i: int) -> Vector3:
		var along := lerpf(float(info.a), float(info.b), float(i) / maxf(rows_in_all() - 1, 1))
		return Vector3(float(info.x), 0.0, float(info.z)) + dir * along


	## Seconds from the cast until row `i` lands.
	func row_time(i: int) -> float:
		return total * (i + 1) / rows_in_all()


	func simulate(_delta: float) -> void:
		while info.done < rows_in_all() and total - left >= row_time(info.done) - 0.0001:
			_land(info.done)
			info.done += 1


	func _land(i: int) -> void:
		if not is_instance_valid(caster):
			return
		var mid := row_at(i)
		var across := Vector3(dir.z, 0.0, -dir.x)
		for u in Game.enemies_of(team):
			if u.is_structure or u.is_ward or _hits.get(u, 0) >= int(ability.num("max_rows")):
				continue
			var off: Vector3 = u.global_position - mid
			if absf(off.dot(dir)) <= info.d * 0.5 + u.radius and absf(off.dot(across)) <= info.w * 0.5 + u.radius:
				_hits[u] = _hits.get(u, 0) + 1
				AbilityRunner.hit(caster, u, damage, ability)
		kit().moment("row", "R", null, mid, {"n": i, "r": info.w * 0.5, "px": dir.x, "pz": dir.z})


	## Whether `u` stands in the strip of `a` cast from `from` along `toward`.
	static func strip_holds(a: AbilityData, from: Vector3, toward: Vector3, u) -> bool:
		var off: Vector3 = u.global_position - from
		var along := off.dot(toward)
		return along >= a.num("starts") - a.num("depth") * 0.5 and along <= a.cast_range and absf(off.dot(Vector3(toward.z, 0.0, -toward.x))) <= a.width * 0.5


	func present(_delta: float) -> void:
		if not AbilityFx.enabled():
			return
		var fx: FxKit = FxKit.script_for(FxCatalog.recipe("broadside:R", "", self))
		if fx != null:
			fx.show_barrage(self)
		SkinKit.painting = null
