class_name RetrogradeKit
extends VoyagerKit
## Retrograde, The Backward Orbit. Everything he does reads one thing: where
## people walked in the last seconds (Steps). Retraced Steps shows enemies'
## paths, Take It Back uses his own, and Walk It Back plays an enemy's path
## backward as a forced walk. Only spots his team could see are kept, so a path
## never gives away anyone in the fog.
##
## Clients keep the same steps from the Voyagers they are shown, so no path is
## ever sent: present() draws them (visuals/retrograde_fx.gd).

## The longest anything looks back, with talents, and a little more.
const KEEP := 4.4
## Seconds between two remembered spots.
const EVERY := 0.1
## A gap in the steps: nobody saw where they were.
const GAP := Vector3(INF, INF, INF)
## Any faster than this between two spots is a jump, not a walk.
const JUMP := 3.0

## Unit -> Steps, for him, for every enemy Voyager and for Gemini beside him (bond
## Three Was Enough).
var steps := {}
## Health he lost lately, as [match time, amount].
var hurt := []
## Enemies whose path he stands on, or stood on a moment ago -> until when his
## next ability hit on them is worth more.
var primed := {}
## Enemy -> when Retraced Steps can hurt them again.
var rested := {}
var on_path := false
var _read_at := 0.0
## Cut Ahead while he is dashing: {a, base, hit, last}.
var cut := {}
## Walk It Back: the wind-up {t, a, left}, then the walk {t, k}.
var winding := {}
var walking := {}
## The last enemy he walked back and until when a takedown on them refunds.
var undone = null
var undone_until := -1.0
## Seconds his ultimate would undo while it is ready, else 0 (sent to all who see him).
var threat := 0.0
var fx: RetrogradeFx


## Where one Voyager was, newest last.
class Steps:
	var at := PackedVector3Array()
	var when := PackedFloat64Array()
	var _porting := false
	var _last := Vector3.ZERO

	func note(u, seen: bool) -> void:
		var here: Vector3 = u.global_position
		var now := Game.match_time
		# Nobody is walked back through a death, a respawn or a channeled
		# teleport (Relay Transit, the trip to base): their steps start again.
		if not u.alive or (_porting and Game.flat_dist(_last, here) > JUMP):
			clear()
		var jumped: bool = Game.flat_dist(_last, here) > 1.0
		_porting = u.channel_teleport != ""
		if not u.alive:
			_last = here
			return
		if when.is_empty() or now - when[-1] >= EVERY - 0.001 or jumped:
			if jumped and not when.is_empty() and now > when[-1] and at[-1] != GAP and seen:
				# Both ends of a dash or blink, so the walk back passes them.
				_add(_last, now - 0.001)
			_add(Vector3(here.x, 0.0, here.z) if seen else GAP, now)
		_last = Vector3(here.x, 0.0, here.z)
		while when.size() > 2 and when[1] < now - KEEP:
			at.remove_at(0)
			when.remove_at(0)

	func _add(p: Vector3, t: float) -> void:
		if p == GAP and not at.is_empty() and at[-1] == GAP:
			when[-1] = t
			return
		at.append(Vector3(p.x, 0.0, p.z) if p != GAP else GAP)
		when.append(t)

	func clear() -> void:
		at.clear()
		when.clear()

	## The spots of the last `seconds`, newest first, as unbroken pieces.
	func pieces(seconds: float) -> Array:
		var out := []
		var now := PackedVector3Array()
		var from := Game.match_time - seconds
		for i in range(at.size() - 1, -1, -1):
			if at[i] == GAP or (when[i] < from and now.is_empty()):
				if now.size() > 1:
					out.append(now)
				now = PackedVector3Array()
				if when[i] < from:
					return out
				continue
			if when[i] < from:
				# Between two spots: exactly `seconds` ago.
				now.append(at[i].lerp(at[i + 1], clampf((from - when[i]) / maxf(0.001, when[i + 1] - when[i]), 0.0, 1.0)))
				break
			now.append(at[i])
		if now.size() > 1:
			out.append(now)
		return out

	## Where they were `seconds` ago, or the oldest spot known since then.
	func spot(seconds: float, fallback: Vector3) -> Vector3:
		var got := pieces(seconds)
		return got[0][-1] if not got.is_empty() else fallback


# -------------------------------------------------------------------- steps

func _follow() -> void:
	if is_guest() and not c.kit.on_tape(id()):
		steps.clear()
		return
	var seen_now := {}
	var friend = LoreBondsT.walks_with(c)
	for u in Game.units:
		if not is_instance_valid(u) or not u is Champion or u.is_ward or (u != c and u != friend and u.team == c.team):
			continue
		seen_now[u] = true
		if not steps.has(u):
			steps[u] = Steps.new()
		steps[u].note(u, u == c or _sees(u))
	for u in steps.keys():
		if not seen_now.has(u):
			steps.erase(u)


func _sees(u) -> bool:
	return u.visible if c.puppet and c.team != _viewer() else Game.can_see(c.team, u)


## The team of whoever sits at this machine (-1: nobody, or a spectator).
func _viewer() -> int:
	return Game.player.team if is_instance_valid(Game.player) else -1


## How long ago a path starts to show.
func look_back() -> float:
	return pnum("seconds")


## The paths he can see right now: enemy -> its pieces.
func paths() -> Dictionary:
	var out := {}
	if not c.alive:
		return out
	var reach := pnum("sight")
	for u in steps:
		if not is_instance_valid(u) or u.team == c.team or not u.alive:
			continue
		var got: Array = steps[u].pieces(look_back())
		var near := false
		for p in got:
			for i in range(p.size()):
				if Game.flat_dist(p[i], c.global_position) <= reach:
					near = true
					break
			if near:
				break
		if near:
			out[u] = got
	return out


## True when `p` is on one of `path`'s pieces.
func _stands_on(path: Array, p: Vector3) -> bool:
	var reach := pnum("path_width") * 0.5 + c.radius
	for piece in path:
		for i in range(piece.size() - 1):
			# Someone who stood still left no path there.
			if piece[i].distance_squared_to(piece[i + 1]) > 0.0025 and AbilityRunner._seg_dist(piece[i], piece[i + 1], p) <= reach:
				return true
	return false


## Ten times a second is as often as the steps change.
func _read_paths() -> void:
	if absf(Game.match_time - _read_at) < EVERY and Game.match_time >= _read_at:
		return
	_read_at = Game.match_time
	on_path = false
	var got := paths()
	for u in got:
		if _stands_on(got[u], c.global_position):
			on_path = true
			primed[u] = Game.match_time + pnum("memory")


func move_mult() -> float:
	return 1.0 + (pnum("haste") if on_path else 0.0)


func ability_hit(t) -> void:
	if not t is Champion or not t.alive or primed.get(t, -1.0) < Game.match_time or rested.get(t, -1.0) > Game.match_time:
		return
	primed.erase(t)
	rested[t] = Game.match_time + pnum("rest")
	t.take_damage_as(c.data.passive, pnum("bonus") + pnum("nrg") * c.ability_power, c, Unit.DMG_ENERGY)
	if is_instance_valid(t):
		Game.emit_fx("passive", c, null, {"target": t})


# --------------------------------------------------------------------- casts

func can_use(key: String, _a: AbilityData) -> bool:
	# Take It Back moves him, so Grounded stops it. That is asked here and not
	# with the "moves" flag: with Clean Slate it is the way out of a root, which
	# grounds as well.
	if not is_guest() and key == "W" and c.is_grounded():
		return num("W", "clean") > 0.0 and c.grounded_time <= 0.0
	return true


func playing() -> bool:
	return not winding.is_empty() or not walking.is_empty()


func why_not(a: AbilityData, point: Vector3) -> String:
	if a.key == "R" and AbilityRunner.strike_target(c, point, a.cast_range) == null:
		return "No enemy Voyager in range"
	return ""


func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			var ring := Ring.new()
			ring.kind = "ring"
			ring.radius = a.rectangle_width * 0.5
			ring.dir = dir
			ring.ability = a
			ring.base = AbilityRunner.scaled_damage(c, a)
			ring.place(c, c.global_position + dir * 0.6, 6.0)
		"W":
			_take_back(a)
		"E":
			cut = {"a": a, "base": AbilityRunner.scaled_damage(c, a), "hit": {}, "last": c.global_position}
			c.start_dash(AbilityRunner.forward_dash(c, a, point), a.speed)
		"R":
			var t = AbilityRunner.strike_target(c, point, a.cast_range)
			if t != null:
				winding = {"t": t, "a": a, "left": a.delay}
				moment("aim", "R", t, Vector3.INF, {"dur": a.delay})


## Take It Back: where he goes and how much he gets back.
func way_back() -> Vector3:
	return was_at(c, num("W", "seconds"))


## Where `u` was `seconds` ago, as far as he knows.
func was_at(u, seconds: float) -> Vector3:
	return steps[u].spot(seconds, u.global_position) if steps.has(u) else u.global_position


func undo_amount() -> float:
	var sum := 0.0
	for row in hurt:
		if row[0] >= Game.match_time - num("W", "seconds"):
			sum += row[1]
	return sum * num("W", "heal")


func _take_back(a: AbilityData) -> void:
	var from := c.global_position
	var to := way_back()
	var back := undo_amount()
	if a.num("clean") > 0.0:
		c.slow_time = 0.0
		c._slow_durations.clear()
		if c.is_rooted():
			c.root_until = 0.0
			Game.emit_fx("root_cleansed", c)
	c.note_dash()
	ReactorPage.move_self(c, Vector3(to.x, from.y, to.z))
	c._last_pos = c.global_position
	c.move_target = null
	moment("undo", "W", c, from, {"px": c.global_position.x, "pz": c.global_position.z})
	hurt.clear()
	if back > 0.0:
		c.heal(back, c)
	LoreBondsT.take_along(c, from, a.num("seconds"))


func damaged(amount: float, _src) -> void:
	if amount > 0.0:
		hurt.append([Game.match_time, amount])


# ----------------------------------------------------------------- each frame

func tick(delta: float) -> void:
	_follow()
	while not hurt.is_empty() and hurt[0][0] < Game.match_time - KEEP:
		hurt.pop_front()
	if not c.alive:
		on_path = false
		threat = 0.0
		return
	if not is_guest():
		_read_paths()
		threat = num("R", "seconds") if c.ability_rank("R") > 0 and c.cooldowns.get("R", 1.0) <= 0.0 and c.mana >= c.abilities["R"].mana_cost else 0.0
	if not cut.is_empty():
		_cut_step()
	if not winding.is_empty():
		winding.left -= delta
		if winding.left <= 0.0:
			var w := winding
			winding = {}
			_walk_back(w.t, w.a)
	if not walking.is_empty():
		var t = walking.t
		if not is_instance_valid(t) or t.carry != walking.k:
			walking = {}
		elif not t.is_stunned() and walking.k.left > 0.05:
			# Whatever took the stun off lets them go as well.
			walking.k.finish("broken")
			walking = {}


## Everyone the dash passed since the last frame.
func _cut_step() -> void:
	var here := c.global_position
	for e in Game.enemies_of(c.team):
		if e.is_structure or e.is_ward or not e.targetable or cut.hit.has(e):
			continue
		if AbilityRunner._seg_dist(cut.last, here, e.global_position) <= cut.a.rectangle_width * 0.5 + e.radius:
			cut.hit[e] = true
			AbilityRunner.hit(c, e, cut.base, cut.a)
	if not c.dashing:
		cut = {}
	else:
		cut.last = here


## The path Walk It Back would send `t` along, newest spot first: `seconds` of
## it, `limit` meters at most, never onto a fountain or through a closed door.
func route(t, seconds: float, limit: float) -> PackedVector3Array:
	var here := Vector3(t.global_position.x, 0.0, t.global_position.z)
	var out := PackedVector3Array([here])
	if not steps.has(t):
		return out
	var got: Array = steps[t].pieces(seconds)
	if got.is_empty():
		return out
	var left := limit
	for p in got[0]:
		var d: float = out[-1].distance_to(p)
		var to: Vector3 = p if d <= left else out[-1].lerp(p, left / d)
		var stop := _before_pads(out[-1], to, t.radius)
		var door: Vector3 = AirlockKit.clip(out[-1], stop)
		out.append(door)
		left -= d
		if left <= 0.0 or not door.is_equal_approx(p):
			break
	return out


static func length_of(path: PackedVector3Array) -> float:
	var sum := 0.0
	for i in range(path.size() - 1):
		sum += path[i].distance_to(path[i + 1])
	return sum


## `to`, or the last point on the way there outside every fountain pad.
static func _before_pads(from: Vector3, to: Vector3, body: float) -> Vector3:
	for side in Game.teams():
		if not Game.map_info.get(side, {}).has("fountain"):
			continue
		var pad: Vector3 = Game.map_info[side].fountain
		var r: float = Champion.FOUNTAIN_RADIUS + body
		if Game.flat_dist(from, pad) <= r:
			return from
		var hit := Geometry2D.segment_intersects_circle(Vector2(from.x, from.z), Vector2(to.x, to.z), Vector2(pad.x, pad.z), r)
		if hit >= 0.0:
			to = from.lerp(to, hit)
	return to


func _walk_back(t, a: AbilityData) -> void:
	if not is_instance_valid(t) or not t.alive or not t.targetable:
		return
	var path := route(t, a.num("seconds"), a.num("limit") * ReactorPage.displacement_mult(t))
	var far := length_of(path)
	var dmg := AbilityRunner.scaled_damage(c, a) * (1.0 + minf(a.num("far_cap"), a.num("far_bonus") * far))
	undone = t
	undone_until = Game.match_time + a.num("refund_window")
	if not AbilityRunner.hit(c, t, dmg, a) or not is_instance_valid(t) or not t.alive or t.carry != null:
		return
	# A stun for as long as the walk lasts, so tenacity shortens it and whatever
	# removes stuns ends it.
	if not t.apply_stun(a.num("walk")) or not t.is_stunned():
		return
	var seconds: float = t.cc_duration(a.num("walk"))
	t.mark_cc(c, seconds, true)
	if path.size() < 2:
		path.append(path[0])
	var k := Carry.walk(t, c, path, seconds)
	if k != null:
		walking = {"t": t, "k": k}
		moment("walk", "R", t, Vector3.INF, {"dur": seconds, "px": path[-1].x, "pz": path[-1].z, "n": roundi(far)})


func takedown(victim) -> void:
	var back := num("R", "refund")
	if back > 0.0 and victim == undone and Game.match_time <= undone_until:
		undone = null
		c.refund_cooldown_share(c.abilities["R"], back)


func controlled(what: String) -> void:
	# A stop in the wind-up: Walk It Back never happens.
	if what in ["stun", "sleep", "fright", "knock", "stasis"]:
		winding = {}


func died(_killer) -> void:
	winding = {}
	cut = {}
	primed.clear()
	hurt.clear()
	if not walking.is_empty() and is_instance_valid(walking.t) and walking.t.carry == walking.k:
		# Only his own stun ends with him; a longer one from someone else stays.
		if walking.t.stun_time <= walking.k.left + 0.1:
			walking.t.stun_time = 0.0
		walking.k.finish("broken")
	walking = {}


func respawned() -> void:
	if steps.has(c):
		steps[c].clear()


# ----------------------------------------------------------------- the ring

static func make_zone(_kind: String) -> KitZone:
	return Ring.new()


## True while his ring is away from his back.
func ring_out() -> bool:
	for z in KitZone.active:
		if z is Ring and z.caster == c and not z.is_queued_for_deletion():
			return true
	return false


## Return Path: out along `dir`, then home to wherever he is.
class Ring extends KitZone:
	const SPEED := 13.0
	const HOME_SPEED := 15.0
	var ability: AbilityData
	var base := 0.0
	var flown := 0.0
	var _hit := {}
	## Clients: where the ring is by the server's word, moved on between snapshots.
	var _goal := Vector3.ZERO
	var _placed := false
	var look: Node3D

	func homing() -> bool:
		return info.has("home")

	func simulate(delta: float) -> void:
		if not is_instance_valid(caster) or not caster.alive:
			finish()
			return
		var from := global_position
		var step := (HOME_SPEED if homing() else SPEED) * delta
		var to_him := Vector3(caster.global_position.x - from.x, 0.0, caster.global_position.z - from.z)
		if homing():
			dir = to_him.normalized() if to_him.length() > 0.01 else dir
			step = minf(step, to_him.length())
		else:
			step = minf(step, ability.cast_range - flown)
		var to := AirlockKit.clip(from, from + dir * step)
		var stopped := not to.is_equal_approx(from + dir * step)
		if not Construct.barriers.is_empty() and Construct.blocks(team, from, to):
			Construct.spark_at(to, Game.team_color(team))
			stopped = true
		if not OrbitBelt.belts.is_empty() and OrbitBelt.blocks(team, from, to, radius, false):
			stopped = true
		global_position = to
		flown += step
		_sweep(from, to)
		if is_queued_for_deletion():
			return
		if homing():
			# A wall between the ring and him holds nothing back for long.
			if stopped or to_him.length() <= caster.radius + 0.3:
				finish()
		elif stopped or flown >= ability.cast_range - 0.001:
			_turn_home()

	func _turn_home() -> void:
		info = {"home": 1}
		dir = -dir
		_hit.clear()
		if is_instance_valid(caster) and caster.get("kit") != null:
			caster.kit.moment("turn", "Q", null, global_position)

	func _sweep(from: Vector3, to: Vector3) -> void:
		for e in Game.enemies_of(team):
			if e.is_structure or e.is_ward or _hit.has(e) or AbilityRunner._seg_dist(from, to, e.global_position) > radius + e.radius:
				continue
			if e.get("ghost_time") != null and e.ghost_time > 0.0:
				continue
			_hit[e] = true
			if e.get("reflect_time") != null and e.reflect_time > 0.0:
				# Mirror Plate knocks the ring back the way it came.
				e.reflect_time = 0.0
				if homing():
					finish()
				else:
					_turn_home()
				return
			var was = AirlockKit.effect_origin
			AirlockKit.effect_origin = global_position
			AbilityRunner.hit(caster, e, base * (1.0 + (ability.num("return_bonus") if homing() else 0.0)), ability)
			AirlockKit.effect_origin = was

	func sync(row: Array, unit_of: Callable) -> void:
		var was := global_position
		super.sync(row, unit_of)
		_goal = global_position
		if _placed:
			global_position = was
		_placed = true

	func present(delta: float) -> void:
		if visual_only:
			_goal += dir * (HOME_SPEED if homing() else SPEED) * delta
			global_position = global_position.lerp(_goal, 1.0 - exp(-20.0 * delta))
		if look == null:
			look = RetrogradeFx.ring(radius, team, self)
			add_child(look)
		RetrogradeFx.fly_ring(look, delta, dir, homing())

	func finish() -> void:
		if Game.presentation and look != null:
			RetrogradeFx.catch_ring(self)
		super.finish()


# ----------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	if not ai._enemy_valid():
		return false
	var foe = ai.enemy
	var here := c.global_position
	var there: Vector3 = foe.global_position
	var dist := Game.flat_dist(here, there)
	if _bot_undo(ai, hp_ratio, foe):
		return true
	if foe is Champion:
		if dist <= c.abilities["R"].cast_range and c.can_cast("R") and _bot_wants_back(ai, foe) and c.cast("R", there):
			return true
	if c.can_cast("Q") and dist <= c.abilities["Q"].cast_range + 0.5:
		# The ring passes twice, the second time on its way to him: lead them.
		var aim: Vector3 = ai._predict(dist / Ring.SPEED)
		if foe is Champion or foe.is_monster:
			return c.cast("Q", aim)
		if foe is Minion and c.mana > c.max_mana * 0.6 and _bot_in_line(aim) >= 3:
			return c.cast("Q", aim)
	if foe is Champion:
		# Through them, when the fight is worth it and the far side is safe.
		if dist > c.attack_range and dist <= c.abilities["E"].cast_range + 0.5 and c.can_cast("E"):
			var past := there + here.direction_to(there) * 1.2
			var good: bool = foe.hp < foe.max_hp * 0.55 or (hp_ratio > 0.5 and ai._numbers_advantage() >= 0)
			if good and not ai._in_enemy_tower_range(past, 1.0) and c.cast("E", past):
				return true
	return false


func _bot_in_line(aim: Vector3) -> int:
	var from := c.global_position
	var far: Vector3 = from + from.direction_to(aim) * c.abilities["Q"].cast_range
	var n := 0
	for e in Game.visible_enemies_of(c.team):
		if not e.is_structure and not e.is_ward and AbilityRunner._seg_dist(from, far, e.global_position) <= c.abilities["Q"].rectangle_width * 0.5 + e.radius:
			n += 1
	return n


## Take It Back after a burst, when the old spot isn't deeper in trouble.
func _bot_undo(ai, hp_ratio: float, foe) -> bool:
	if hp_ratio > 0.45 or not c.can_cast("W") or undo_amount() < c.max_hp * 0.06:
		return false
	var spot := way_back()
	if ai._in_enemy_tower_range(spot, 0.5):
		return false
	if foe is Champion and Game.flat_dist(spot, foe.global_position) + 1.0 < Game.flat_dist(c.global_position, foe.global_position):
		return false
	return c.cast("W", c.global_position)


## Walk It Back is worth it on someone who just got away, or whose path leads
## under an allied tower or into his team.
func _bot_wants_back(ai, foe) -> bool:
	var a: AbilityData = c.abilities["R"]
	var path := route(foe, a.num("seconds"), a.num("limit"))
	var far := length_of(path)
	var end := path[-1]
	if ai._in_enemy_tower_range(end, 0.0) and not ai._in_enemy_tower_range(foe.global_position, 0.0):
		return false
	if foe.dashed_within(1.5) and far >= 3.0:
		return true
	for u in Game.units:
		if u is Tower and u.alive and u.team == c.team and Game.flat_dist(u.global_position, end) <= u.attack_range:
			return true
	var closer := Game.flat_dist(c.global_position, foe.global_position) - Game.flat_dist(c.global_position, end)
	return foe.hp < foe.max_hp * 0.5 and (far >= 5.0 or closer > 1.5 or foe.hp < AbilityRunner.scaled_damage(c, a))


# ------------------------------------------------------------ shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {"back": threat} if threat > 0.0 else {}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	threat = state.get("back", 0.0)


func present(delta: float) -> void:
	if c.puppet:
		_follow()
		if c == Game.player and not is_guest():
			_read_paths()
	if is_guest() or not Game.presentation or not c.is_inside_tree():
		return
	if c.model != null and "ring_away" in c.model:
		c.model.ring_away = ring_out()
	if fx == null or not is_instance_valid(fx):
		fx = RetrogradeFx.new()
		fx.kit = self
		c.add_child(fx)
	fx.show_steps(delta)
