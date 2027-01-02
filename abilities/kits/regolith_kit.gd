class_name RegolithKit
extends VoyagerKit
## Regolith, the asteroid drill rig. Abilities break ore out of the ground (Ore
## Reserves); picking it up shields them and is stored for Ore Wall. Burrow and
## Core Drill go underground, and Core Drill's shaft stays open for allies.
## Seismic Charges lie where Regolith stood until the key is held. Numbers:
## data/regolith.tres.

## How far a piece of ore flies from where it broke loose.
const SCATTER := 1.8
## Digs this short and this long take Burrow's shortest and longest time.
const DIG_SHORT := 1.0
## The start of a dig, in which the body is still seen going head first into
## the deck. Nothing can hit it any more.
const DIVE := 0.22
const DIG_LONG := 7.0
const WALL_THICK := 0.42
const GOLDEN_ANGLE := 2.4

## Pieces stored for the next Ore Wall.
var ore := 0
## Which ability pose the model plays outside of a cast, and how many so far.
var _pose_key := ""
var _poses := 0
var _broken := 0
## Client: the first state only says how many poses there were so far.
var _told := false


func cap() -> int:
	return int(pnum("cap"))


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q", "R":
			_dig(a, point, dir)
		"W":
			_plant(a)
		"E":
			_raise(a, point, dir)


## Goes underground toward `point` and comes up there.
func _dig(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	var from := c.global_position
	var to := Game.push_out_of_rocks(Game.clamp_near(from, from + dir * clampf(Game.flat_dist(from, point), DIG_SHORT, a.cast_range)), c.radius, from)
	var seconds := a.num("under")
	if a.num("under_far") > 0.0:
		seconds = lerpf(seconds, a.num("under_far"), clampf(inverse_lerp(DIG_SHORT, DIG_LONG, Game.flat_dist(from, to)), 0.0, 1.0))
	var way := Carry.tunnel(c, PackedVector3Array([from, to]), seconds, DIVE)
	if way == null:
		return
	way.on_end = func(why: String) -> void:
		if why == "time":
			_surface(a, from)
	c.note_dash()
	_mound(a.key, from, to, seconds, a.radius, DIVE)


func _mound(key: String, from: Vector3, to: Vector3, seconds: float, burst: float, dive := 0.0) -> void:
	var z := Mound.new()
	z.kind = "mound"
	z.kit_id = id()
	z.radius = burst
	z.always_seen = true
	z.info = {"x": snappedf(to.x, 0.01), "z": snappedf(to.z, 0.01), "k": key, "d": dive}
	z.place(c, from, seconds)


func _surface(a: AbilityData, from: Vector3) -> void:
	var at := c.global_position
	var hit := false
	for u in Game.enemies_of(c.team).duplicate():
		if is_instance_valid(u) and u.alive and not u.is_structure and not u.is_ward and Game.flat_dist(at, u.global_position) <= a.radius + u.radius:
			if AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a) and u.counts_as_voyager():
				hit = true
	moment("surface" if a.key == "Q" else "breakout", a.key, null, at, {"r": a.radius})
	_strike_pose("R")
	_break_ore(at, 2 if hit else 1)
	ReactorPage.on_self_moved(c, Game.flat_dist(from, at))
	if a.num("shaft") > 0.0:
		var z := Shaft.new()
		z.kind = "shaft"
		z.kit_id = id()
		z.radius = a.num("shaft_reach")
		z.ride = a.num("shaft_ride")
		z.always_seen = true
		z.info = {"x": snappedf(from.x, 0.01), "z": snappedf(from.z, 0.01)}
		z.place(c, at, a.num("shaft"))


# ----------------------------------------------------------- Seismic Charge

## Charges in the ground, oldest first, on the server and on clients.
func planted_charges() -> Array:
	return KitZone.active.filter(func(z): return z is Charge and z.caster == c and not z.is_queued_for_deletion())


func _plant(a: AbilityData) -> void:
	var have := planted_charges()
	while have.size() >= int(a.num("most")):
		have.pop_front().finish()
	var z := Charge.new()
	z.kind = "charge"
	z.kit_id = id()
	z.radius = a.radius
	z.place(c, c.global_position, a.duration)
	_break_ore(c.global_position, 1)


func hold_ready(key: String) -> bool:
	return key == "W" and not planted_charges().is_empty()


## Sets off every charge at once. Whoever stands in two or more is stunned.
func hold_done(a: AbilityData, _point: Vector3) -> void:
	var caught := {}
	var lucky := Vector3.INF
	for z in planted_charges():
		z.radius = a.radius
		for u in Game.enemies_of(c.team):
			if is_instance_valid(u) and u.alive and not u.is_structure and not u.is_ward and z.holds(u):
				caught[u] = int(caught.get(u, 0)) + 1
				if u.counts_as_voyager() and not lucky.is_finite():
					lucky = z.global_position
		moment("blast", "W", null, z.global_position, {"r": a.radius})
		z.finish()
	var stunning: AbilityData = a.duplicate()
	stunning.stun_duration = a.num("stun")
	var damage := AbilityRunner.scaled_damage(c, a)
	for u in caught:
		for i in caught[u]:
			if is_instance_valid(u) and u.alive:
				AbilityRunner.hit(c, u, damage, stunning if i > 0 and i == caught[u] - 1 else a)
	_strike_pose("W")
	if lucky.is_finite():
		_break_ore(lucky, 1)


# ----------------------------------------------------------------- Ore Wall

func tune(a: AbilityData) -> void:
	if a.key == "E" and a.is_kit():
		a.width = a.num("wide") + a.num("wide_ore") * ore


func _raise(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	var at := c.global_position + dir * clampf(Game.flat_dist(c.global_position, point), 1.0, a.cast_range)
	var z := Wall.new()
	z.kind = "wall"
	z.kit_id = id()
	z.dir = dir
	z.radius = a.width * 0.5
	z.place(c, at, a.duration + a.num("last_ore") * ore)
	z.shove()
	_store(0)
	c.grant_shield(AbilityRunner.scaled_damage(c, a), a.num("shield_time"), c)
	Relics.on_support(c, c, "shield")
	if a.move_speed_pct > 0.0:
		c.apply_haste(a.move_speed_pct, 0.0, a.buff_duration)
	_break_ore(c.global_position, 1)


static func aim_shapes(a: AbilityData) -> Array:
	return [{"shape": "strip", "size": Vector2(a.width, WALL_THICK * 2.0), "at": -1.0}] if a.key == "E" else []


# ------------------------------------------------------------- Ore Reserves

func _store(n: int) -> void:
	ore = n
	c._refresh_ability("E")


func _break_ore(at: Vector3, count: int) -> void:
	if is_guest() or not c.alive:
		return
	for i in count:
		_broken += 1
		var z := Piece.new()
		z.kind = "ore"
		z.radius = pnum("touch")
		z.place(c, Game.push_out_of_rocks(Game.clamp_near(at, at + Vector3(SCATTER, 0, 0).rotated(Vector3.UP, GOLDEN_ANGLE * _broken)), 0.3, at), pnum("seconds"))


func pieces() -> Array:
	return KitZone.active.filter(func(z): return z is Piece and z.caster == c and not z.is_queued_for_deletion())


## Regolith walked over `z`.
func pick(z: Piece) -> void:
	c.add_shield(pnum("shield") + pnum("shield_health") * c.max_hp, pnum("shield_time"), c)
	_store(mini(ore + 1, cap()))
	moment("ore", "passive", c, z.global_position, {"n": ore})
	z.finish()


# -------------------------------------------------------------- simulation

## Shows ability `key`'s pose when it isn't a cast (coming up, setting off).
func _strike_pose(key: String) -> void:
	_poses += 1
	_pose_key = key
	_play_pose()


func _play_pose() -> void:
	if c.model != null and Game.presentation:
		c.model.cast_key = _pose_key
		c.model.on_cast("kit")


func died(_killer) -> void:
	for z in planted_charges():
		z.finish()


# -------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	return _bot_wall(ai) or _bot_set_off(ai) or _bot_drill(ai, hp_ratio) or _bot_burrow(ai, hp_ratio) or _bot_plant(ai) or _bot_ore(ai)


func _foe(ai):
	return ai.enemy if ai._enemy_valid() and ai.enemy.counts_as_voyager() and Game.can_see(c.team, ai.enemy) else null


## Healthy, not outnumbered, and the spot isn't under an enemy tower.
func _may_go_in(ai, at: Vector3, hp_ratio: float) -> bool:
	return hp_ratio > 0.5 and ai._numbers_advantage() >= 0 and not ai._in_enemy_tower_range(at, 0.5)


func _bot_drill(ai, hp_ratio: float) -> bool:
	var foe = _foe(ai)
	if foe == null or not c.can_cast("R"):
		return false
	var a: AbilityData = c.abilities.R
	var d := Game.flat_dist(c.global_position, foe.global_position)
	if d < 3.0 or d > a.cast_range or not _may_go_in(ai, foe.global_position, hp_ratio):
		return false
	# With two allies to follow through the shaft, or to finish someone off.
	if ai._ally_champions_near(c.global_position, 5.0) < 2 and foe.hp > AbilityRunner.scaled_damage(c, a) * 0.8:
		return false
	return c.cast("R", ai._predict(a.num("under") * 0.7))


func _bot_burrow(ai, hp_ratio: float) -> bool:
	var foe = _foe(ai)
	if foe == null or not c.can_cast("Q"):
		return false
	var d := Game.flat_dist(c.global_position, foe.global_position)
	if d <= 2.0 or d > c.abilities.Q.cast_range or not _may_go_in(ai, foe.global_position, hp_ratio):
		return false
	# A charge here first: coming up beside them leaves room for the second.
	if d < 4.5 and c.can_spend("W") and c.mana >= c.abilities.W.mana_cost + c.abilities.Q.mana_cost and _tap_charge():
		return true
	return c.cast("Q", ai._predict(0.7))


## Plants with a tap, also while others lie in the ground.
func _tap_charge() -> bool:
	return c.can_spend("W") and (c.begin_charge("W", c.global_position, 0.0) if hold_ready("W") else c.cast("W", c.global_position))


func _bot_plant(ai) -> bool:
	if not c.can_cast("W") or not c.can_spend("W"):
		return false
	var reach: float = c.abilities.W.radius
	var foe = _foe(ai)
	if foe != null and Game.flat_dist(c.global_position, foe.global_position) <= reach:
		return _tap_charge()
	return c.mana > c.max_mana * 0.6 and ai._enemies_near(c.global_position, reach) >= 3 and _tap_charge()


## Two circles on a Voyager, one that is about to run out, or a minion wave
## with nobody to save the charge for.
func _bot_set_off(ai) -> bool:
	if not c.can_cast("W") or not hold_ready("W"):
		return false
	var in_two := {}
	for z in planted_charges():
		for u in Game.enemies_of(c.team):
			if not is_instance_valid(u) or not u.alive or not u.counts_as_voyager() or not Game.can_see(c.team, u) or not z.holds(u):
				continue
			in_two[u] = int(in_two.get(u, 0)) + 1
			if in_two[u] > 1 or z.left < 1.5 or u.hp <= AbilityRunner.scaled_damage(c, c.abilities.W):
				return c.begin_charge("W", c.global_position)
		if ai._enemy_champion_count_near(z.global_position, 9.0) == 0 and ai._enemies_near(z.global_position, z.radius) >= 3:
			return c.begin_charge("W", c.global_position)
	return false


## Behind a hurt enemy who runs, or between a hurt ally and their chaser.
func _bot_wall(ai) -> bool:
	if not c.can_cast("E"):
		return false
	var here := c.global_position
	var reach: float = c.abilities.E.cast_range
	var foe = _foe(ai)
	if foe != null and foe.hp < foe.max_hp * 0.45:
		var out: Vector3 = here.direction_to(foe.global_position)
		var gap := Game.flat_dist(here, foe.global_position)
		var far := minf(reach, Game.flat_dist(here, ai._predict(0.3)) + 1.3)
		if foe.velocity.dot(out) > 1.0 and far > gap + 0.9:
			return c.cast("E", here + out * far)
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or u.team != c.team or u.hp > u.max_hp * 0.45:
			continue
		for e in Game.enemies_of(c.team):
			if not is_instance_valid(e) or not e.alive or not e.counts_as_voyager() or not Game.can_see(c.team, e):
				continue
			var gap := Game.flat_dist(e.global_position, u.global_position)
			var at: Vector3 = u.global_position.lerp(e.global_position, 0.6)
			if gap > 2.0 and gap < 6.0 and Game.flat_dist(here, at) <= reach and Game.flat_dist(here, at) > 0.8 \
					and (e.attack_target == u or e.velocity.dot(e.global_position.direction_to(u.global_position)) > 1.0):
				return c.cast("E", at)
	return false


## Steps onto ore within 3 m while a fight is near, between its own attacks.
func _bot_ore(ai) -> bool:
	if ai._enemy_champion_count_near(c.global_position, 9.0) == 0 or c.is_winding_up():
		return false
	var foe = _foe(ai)
	if foe != null and c.in_attack_range(foe) and c._attack_cooldown <= 0.2:
		return false
	for z in pieces():
		if Game.flat_dist(c.global_position, z.global_position) <= 3.0 and not ai._in_enemy_tower_range(z.global_position, 0.5):
			c.order_move(z.global_position)
			return true
	return false


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {} if is_guest() else {"o": ore, "p": _poses, "k": _pose_key}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	if state.is_empty():
		_told = false
		return
	if state.o != ore:
		_store(state.o)
	_pose_key = state.k
	if state.p != _poses:
		# Joining late or jumping in a replay plays nothing.
		var fresh: bool = _told and state.p > _poses
		_poses = state.p
		if fresh:
			_play_pose()
	_told = true


func rewound() -> void:
	_told = false


func plate_text() -> String:
	return "%d/%d" % [ore, cap()] if ore > 0 and not is_guest() else ""


func counter_text() -> String:
	return str(ore)


static func make_zone(what: String) -> KitZone:
	match what:
		"ore":
			return Piece.new()
		"charge":
			return Charge.new()
		"wall":
			return Wall.new()
		"shaft":
			return Shaft.new()
	return Mound.new()


# ----------------------------------------------------- things on the ground

## A piece of ore. Only the Regolith who broke it loose can take it.
class Piece extends KitZone:
	func simulate(_delta: float) -> void:
		if is_instance_valid(caster) and caster.alive and caster.carry == null and holds(caster):
			kit().pick(self)

	func present(delta: float) -> void:
		RegolithFx.piece(self, delta)


## A Seismic Charge waiting to be set off.
class Charge extends KitZone:
	func present(delta: float) -> void:
		RegolithFx.charge(self, delta)


## The earth that moves over whoever is digging, from where they went down to
## (info.x, info.z). Its radius is what the burst there will reach.
class Mound extends KitZone:
	func exit() -> Vector3:
		return Vector3(info.x, 0.0, info.z)

	## Where the digger is now.
	func front() -> Vector3:
		return global_position.lerp(exit(), clampf(1.0 - left / maxf(total - info.get("d", 0.0), 0.01), 0.0, 1.0))

	func present(delta: float) -> void:
		RegolithFx.mound(self, delta)


## Rock across `dir`, `radius` to each side. Nobody walks through it.
class Wall extends KitZone:
	func _init() -> void:
		solid = true

	func side() -> Vector3:
		return Vector3(-dir.z, 0.0, dir.x)

	func walk_circles() -> PackedVector3Array:
		var out := PackedVector3Array()
		var half := maxf(radius - WALL_THICK, 0.1)
		var n := maxi(2, ceili(half * 2.0 / 0.5) + 1)
		for i in n:
			var p := global_position + side() * lerpf(-half, half, float(i) / (n - 1))
			out.append(Vector3(p.x, p.z, WALL_THICK))
		return out

	## Puts everyone standing in it on the nearer side.
	func shove() -> void:
		for u in Game.units.duplicate():
			if not is_instance_valid(u) or not u.alive or u.is_structure or u.is_ward or not u.targetable or u.move_speed <= 0.0 or u.in_stasis():
				continue
			var to: Vector3 = u.global_position - global_position
			var deep := to.dot(dir)
			var clear: float = WALL_THICK + u.radius + 0.1
			if absf(deep) < clear and absf(to.dot(side())) < radius + u.radius:
				var way := -1.0 if deep < 0.0 else 1.0
				u.knock_to(u.global_position + dir * (way * clear - deep), 14.0, 1.0, u.team != team)

	func present(delta: float) -> void:
		RegolithFx.wall(self, delta)


## Core Drill's open shaft, from (info.x, info.z) to where it stands. Allies
## travel through it with the interact key.
class Shaft extends KitZone:
	var ride := 0.6

	func mouth() -> Vector3:
		return Vector3(info.x, 0.0, info.z)

	## The end `who` stands at, or INF.
	func end_near(who) -> Vector3:
		var best := Vector3.INF
		for p in [global_position, mouth()]:
			var d := Game.flat_dist(p, who.global_position)
			if d <= radius + who.radius and (not best.is_finite() or d < Game.flat_dist(best, who.global_position)):
				best = p
		return best

	func use_text(who) -> String:
		if not who is Champion or who.team != team or who == caster or left <= 0.0 or who.is_grounded() or who.root_held() or not end_near(who).is_finite():
			return ""
		return "Core Drill: take the shaft"

	func use(who) -> void:
		var other := mouth() if end_near(who) == global_position else global_position
		var from: Vector3 = who.global_position
		var way := Carry.tunnel(who, PackedVector3Array([from, other]), ride)
		if way == null:
			return
		who.note_dash()
		if is_instance_valid(caster):
			kit()._mound("passive", from, other, ride, 0.0)
			kit().moment("shaft", "R", null, from)

	## Allied bots follow while someone is there to fight and the odds are fair.
	func bot(ai) -> bool:
		var who: Champion = ai.champ
		if who.team != team or who == caster or who.hp < who.max_hp * 0.5:
			return false
		var d := Game.flat_dist(who.global_position, mouth())
		if d > 5.0 or Game.flat_dist(who.global_position, global_position) < d:
			return false
		var foes: int = ai._enemy_champion_count_near(global_position, 8.0)
		if foes == 0 or foes > ai._ally_champions_near(global_position, 8.0) + 1 or ai._in_enemy_tower_range(global_position, 0.0):
			return false
		if use_text(who) != "":
			use(who)
			return true
		if d / maxf(who.current_move_speed(), 0.1) > left - 0.2:
			return false
		who.order_move(mouth())
		return true

	func present(delta: float) -> void:
		RegolithFx.shaft(self, delta)
