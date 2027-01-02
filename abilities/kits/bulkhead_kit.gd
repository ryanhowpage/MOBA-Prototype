class_name BulkheadKit
extends VoyagerKit
## Bulkhead, the living door that decides who gets through. Seal Off shields an
## ally and stops the next dash, pull or push at them. Decompression turns him
## into a wide blast door only his team and their shots pass, that he slides
## forward and back and can throw open. Blast Door, Pressure Leak and Reinforced
## run by their own kinds. Numbers: data/bulkhead.tres.

const HOOKS := ["hook", "ally_pull", "pin_shot", "whipcrack", "snag", "drawbar", "mooring_line", "gather", "belay", "repulse"]

var door: Door = null


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"W":
			_seal(a, point)
		"R":
			_shut(a, dir)


func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key != "R" or not shut():
		return false
	_open(ult())
	return true


## The same shield as every other ally shield, for bonds, relics and items.
func _seal(a: AbilityData, point: Vector3) -> void:
	var u = AbilityRunner.ally_target(c, point, a.cast_range)
	LoreBondsA.buff_target(c, u, a)
	var seconds := LoreBondsB.allied_spell(c, u, a)
	AbilityRunner._give_shield(u, AbilityRunner.ally_amount(c, u, AbilityRunner.scaled_damage(c, a)), seconds, c)
	c.note_ally_shield(u)
	c.note_buffed(u, seconds)
	AbilityRunner._ally_extras(u, a)
	CrewPassives.on_buff(c, u, a)
	Game.emit_fx("buffed", u, null, {"ability": a, "source": c})
	for z in KitZone.active.duplicate():
		if z is Seal and z.host == u and not z.visual_only:
			z.finish()
	var z := Seal.new()
	z.kit_id = id()
	z.kind = "seal"
	z.host = u
	z.radius = u.radius + a.num("reach")
	z.ability = a
	z.info = {"n": int(a.num("guards"))}
	z.place(c, u.global_position, seconds)


func shut() -> bool:
	return is_instance_valid(door) and not door.is_queued_for_deletion()


func _shut(a: AbilityData, dir: Vector3) -> void:
	if shut():
		door.finish()
	c.stop()
	door = Door.new()
	door.kit_id = id()
	door.kind = "door"
	door.host = c
	door.dir = dir
	door.radius = a.num("width") * 0.5
	door.place(c, c.global_position, a.duration)
	open_recast("R", a.duration)


## Thrown open: whoever stands before it is blown back.
func _open(a: AbilityData) -> void:
	var from := c.global_position
	var way := door.dir
	var half := door.radius
	moment("open", "R", c, from, {"r": half, "n": a.num("reach"), "px": snappedf(way.x, 0.001), "pz": snappedf(way.z, 0.001)})
	door.finish()
	var amount := AbilityRunner.scaled_damage(c, a)
	for e in Game.enemies_of(c.team):
		if not is_instance_valid(e) or not e.alive or not e.targetable or not e.is_proc_target() or not in_front(e, from, way, half, a.num("reach")):
			continue
		AbilityRunner.hit(c, e, amount, a)
		if is_instance_valid(e) and e.alive and not e.is_structure:
			e.knock_to(e.global_position + way * a.knockback, a.speed)


static func in_front(e, from: Vector3, way: Vector3, half: float, reach: float) -> bool:
	var off: Vector3 = e.global_position - from
	off.y = 0.0
	var ahead := off.dot(way)
	return ahead > 0.0 and ahead <= reach + e.radius and absf(off.dot(way.cross(Vector3.UP))) <= half + e.radius


func door_gone(z: Door) -> void:
	if z == door:
		door = null
		close_recast("R")


func playing() -> bool:
	return shut()


# ----------------------------------------------------------- being a door

## Set on clients by public_state.
var _shown_shut := false


## True while tick() asks how fast he would walk if he weren't a door.
var _asking := false


func planted() -> bool:
	return not _asking and (shut() or _shown_shut)


func held_pose() -> String:
	return "door" if shut() or _shown_shut else ""


func can_attack(_t) -> bool:
	return not planted()


func incoming(_src, amount: float, _kind: int) -> float:
	return amount * (1.0 - ult().num("cut")) if shut() else amount


## A move order slides the whole door along its rail: forward or back only.
func tick(delta: float) -> void:
	if not shut() or not c.alive or c.move_target == null or c.dashing or c.knocked or c.is_stunned() or c.root_held() or c.moved_by_others():
		return
	var to: Vector3 = c.move_target - c.global_position
	var along := to.dot(door.dir)
	if absf(along) < 0.1:
		c.move_target = null
		return
	_asking = true
	var pace := c.current_move_speed()
	_asking = false
	var step := minf(absf(along), pace * ult().num("slide") * delta)
	var next := c.global_position + door.dir * signf(along) * step
	if Game.spot_clear(next, c.radius):
		c.global_position = next


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	if not shut() or not c.can_cast("R"):
		return false
	var a := ult()
	var near := 0
	var weak := false
	for e in ai._visible_enemies():
		if e.counts_as_voyager() and e.targetable and in_front(e, c.global_position, door.dir, door.radius, a.num("reach")):
			near += 1
			weak = weak or e.hp < e.max_hp * 0.25
	# Held shut as long as it helps, thrown open in their faces at the end.
	return (weak or (near > 0 and door.left < 0.5)) and c.cast("R", c.global_position + door.dir)


func bot_support(ai) -> bool:
	if _bot_shut(ai):
		return true
	if not c.can_cast("W"):
		return false
	var reach: float = c.abilities["W"].cast_range
	var best = null
	for u in Game.units:
		if not (u is Champion and is_instance_valid(u) and u.alive and u.team == c.team) or Game.flat_dist(u.global_position, c.global_position) > reach:
			continue
		if not _hunted(ai, u) or (best != null and best.hp / best.max_hp <= u.hp / u.max_hp):
			continue
		best = u
	if best == null:
		best = ai._shield_target(reach)
	return best != null and c.cast("W", best.global_position)


## An enemy with a dash or a hook ready is within 8 m of `u`.
func _hunted(ai, u) -> bool:
	for e in ai._visible_enemies():
		if not e is Champion or Game.flat_dist(e.global_position, u.global_position) > 8.0:
			continue
		for key in e.abilities:
			var a: AbilityData = e.abilities[key]
			if (a.is_mobility() or a.kind in HOOKS or a.knockback != 0.0) and e.ranks.get(key, 0) > 0 and e.cooldowns.get(key, 0.0) <= 0.0:
				return true
	return false


func bot(ai, _hp_ratio: float) -> bool:
	return _bot_shut(ai)


## Between the biggest group of enemies and friends who are hurt: two of them,
## or one when two or more enemies come together.
func _bot_shut(ai) -> bool:
	if shut() or not c.can_cast("R"):
		return false
	var here := c.global_position
	var foes: Array = ai._visible_enemies().filter(func(e) -> bool: return e.counts_as_voyager() and Game.flat_dist(e.global_position, here) <= 10.0)
	var most := 0
	var at := Vector3.ZERO
	for e in foes:
		var group := foes.filter(func(o) -> bool: return Game.flat_dist(o.global_position, e.global_position) <= 4.0)
		if group.size() > most:
			most = group.size()
			at = Vector3.ZERO
			for o in group:
				at += o.global_position / group.size()
	if most == 0 or Game.flat_dist(at, here) < 0.5:
		return false
	var way := here.direction_to(at)
	var hurt := 0
	for u in Game.units:
		if u is Champion and is_instance_valid(u) and u != c and u.alive and u.team == c.team and u.hp < u.max_hp * 0.6 \
				and Game.flat_dist(u.global_position, here) <= 9.0 and (u.global_position - here).dot(way) < 1.0:
			hurt += 1
	return hurt >= (1 if most > 1 else 2) and c.cast("R", at)


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {"d": true} if shut() else {}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	_shown_shut = state.get("d", false)


static func aim_shapes(a: AbilityData) -> Array:
	if a.key == "R":
		return [{"shape": "strip", "size": Vector2(a.num("width"), a.num("reach")), "yaw": 0.0, "at": 0.0}]
	return []


static func make_zone(kind_: String) -> KitZone:
	return Door.new() if kind_ == "door" else Seal.new()


## Seal Off on somebody. `info`: n = dashes, pulls and pushes it still stops.
class Seal extends KitZone:
	var ability: AbilityData = null
	var looks = null

	func guards(u, _what: String) -> bool:
		return u == host and _stop(null)

	func stops_dash(who, from: Vector3, to: Vector3) -> bool:
		if not is_instance_valid(host) or not host.alive:
			return false
		var at: Vector3 = host.global_position
		var reach: float = radius + who.radius
		if AbilityRunner._seg_dist(from, to, at) > reach or Game.flat_dist(to, at) >= Game.flat_dist(from, at):
			return false
		return _stop(who)

	func _stop(who) -> bool:
		if int(info.n) <= 0:
			return false
		info["n"] = int(info.n) - 1
		if who != null and ability != null:
			who.apply_slow(ability.num("caught_slow"), ability.num("caught_seconds"))
			if is_instance_valid(caster):
				who.mark_cc(caster, ability.num("caught_seconds"), false)
		if kit() != null:
			kit().moment("sealed", "W", host)
		if int(info.n) <= 0:
			finish()
		return true

	func seen_by(viewer: int) -> bool:
		return host_seen_by(viewer)

	func present(delta: float) -> void:
		if not AbilityFx.enabled():
			return
		if looks == null:
			looks = FxKit.script_for(FxCatalog.recipe("bulkhead:W", "", caster if is_instance_valid(caster) else self)).seal(self)
			SkinKit.painting = null
		looks.follow(self, delta)


## Decompression. radius = half its width, dir = the way it faces.
class Door extends KitZone:
	const HALF_THICK := 0.3
	## A longer step in one frame is a blink, which goes past any door.
	const BLINK := 2.5

	var looks = null
	## Enemy -> [the side it stands on (1 or -1), where it was].
	var _sides := {}

	func _along() -> Vector3:
		return dir.cross(Vector3.UP)

	func simulate(_delta: float) -> void:
		if host is Champion:
			host.rotation.y = atan2(dir.x, dir.z)
		var seen := {}
		for e in Game.enemies_of(team):
			if is_instance_valid(e) and e.alive and not e.is_structure and not e.is_ward and not e.in_stasis() and (not e is Champion or e.carry == null):
				seen[e] = _hold(e)
		_sides = seen

	## Keeps `e` on the side it came from.
	func _hold(e) -> Array:
		var off: Vector3 = e.global_position - global_position
		var ahead := off.dot(dir)
		var side := 1.0 if ahead >= 0.0 else -1.0
		var known: Array = _sides.get(e, [])
		if not known.is_empty() and Game.flat_dist(known[1], e.global_position) <= BLINK and not e.knocked:
			side = known[0]
		var reach: float = HALF_THICK + e.radius
		if absf(off.dot(_along())) > radius + e.radius * 0.5:
			side = 1.0 if ahead >= 0.0 else -1.0
		elif ahead * side < reach and not e.knocked:
			var to: Vector3 = e.global_position + dir * (reach * side - ahead)
			e.global_position = Vector3(to.x, e.global_position.y, to.z)
		return [side, e.global_position]

	func stops_dash(who, from: Vector3, to: Vector3) -> bool:
		return Game.flat_dist(from, to) <= BLINK and _crosses(from, to, who.radius)

	func stops_shot(from: Vector3, to: Vector3, _damage: float, _attack: bool) -> bool:
		return _crosses(from, to, 0.0)

	## A step from one side of it to the other, or for a body, into its face.
	func _crosses(from: Vector3, to: Vector3, body: float) -> bool:
		var a := (from - global_position).dot(dir)
		var b := (to - global_position).dot(dir)
		var into := body > 0.0 and absf(b) < HALF_THICK + body and absf(b) < absf(a)
		if a * b > 0.0 and not into:
			return false
		var t := clampf(absf(a) / maxf(absf(a - b), 0.0001), 0.0, 1.0)
		return absf((from.lerp(to, t) - global_position).dot(_along())) <= radius + body * 0.5

	func finish() -> void:
		if not visual_only and is_instance_valid(caster) and kit() != null and not is_queued_for_deletion():
			kit().door_gone(self)
		super.finish()

	func present(delta: float) -> void:
		if not AbilityFx.enabled():
			return
		if looks == null:
			looks = FxKit.script_for(FxCatalog.recipe("bulkhead:R", "", caster if is_instance_valid(caster) else self)).wide_door(self)
			SkinKit.painting = null
		looks.follow(self, delta)
