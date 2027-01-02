class_name BridgeDrop
extends HoldoutTrick
## The Well's trick and its slings.
##
## Each of the three bridges has a switch on the Core's side. G at it
## (HoldoutDirector.interact) lights the bridge up for `warning` seconds, then
## folds its middle down for `down` seconds: every enemy on it falls into the
## black hole, except a boss (it jumps to the nearer end) and whatever flies.
## Voyagers on it are carried back to the Core's side. While it is down nobody
## walks over the gap (Game.team_doors, closed to every team), and whoever
## lands in it goes the same way. Each bridge can be dropped once; a fallen boss
## makes all of them ready again.
##
## A sling is a pad a Voyager of the team stands on to be thrown: one by the
## Core for each bridge, and one at each bridge to the next.

## Seconds between the switch and the fold, and how long the gap stays.
@export var warning := 1.0
@export var down := 5.0
## How near a switch G reaches it, from the edge of the Voyager.
@export var reach := 2.2
@export var sling_radius := 1.3
## How long someone has to stand on a sling, and how fast it throws.
@export var sling_wait := 0.25
@export var sling_speed := 24.0
## How fast those on a folding bridge are brought to its end.
@export var carry_speed := 16.0

enum {UP, WARNED, DOWN}

## How far from the end of the gap they are put down, and how near the rails.
const LANDING := 1.9
const SHOULDER := 1.2
## A boss's jump, in meters per second.
const BOSS_SPEED := 14.0
## How high a sling throws (looks only).
const ARC := 2.6
## Seconds the bridge takes to fold down and to come back up (looks only; it
## holds people again once it is all the way up).
const FOLD_TIME := 0.5
const RISE_TIME := 0.9
## How much each enemy on a bridge counts when a bot weighs dropping it.
const WEIGHT := {"cannon": 2.0, "super": 2.0, "raider": 1.5, "walker": 4.0}
## A bot goes for a switch this near, and takes a sling that saves it this much
## of the walk, once it has wanted to go there for a moment.
const BOT_REACH := 16.0
const BOT_SAVES := 8.0
const BOT_SURE := 0.8
## It leaves the switch to a player this near to it.
const PLAYER_NEAR := 12.0


class Bridge:
	var index := 0
	## Out from the Core, and across.
	var out := Vector3.RIGHT
	var side := Vector3.BACK
	var switch_at := Vector3.ZERO
	var state := UP
	var left := 0.0
	var used := false


class Sling:
	var at := Vector3.ZERO
	var to := Vector3.ZERO
	var bridge := 0


var bridges: Array[Bridge] = []
var slings: Array[Sling] = []
## Enemies dropped so far.
var dropped := 0

var _layout: Dictionary
var _from := 0.0
var _to := 0.0
var _half := 0.0
## Voyager -> seconds on a sling, and Voyager -> [where it was thrown from,
## meters it flies].
var _standing := {}
var _flying := {}
## Bot -> [the bridge it wants to be at, since when].
var _wants := {}
var _look: WellLook = null


func setup(layout: Dictionary, segs: PackedVector4Array, half: float) -> void:
	super(layout, segs, half)
	_layout = layout
	_from = layout.span[0]
	_to = layout.span[1]
	_half = layout.bridge_w * 0.5
	for i in layout.angles.size():
		var b := Bridge.new()
		var a := deg_to_rad(layout.angles[i])
		b.index = i
		b.out = Vector3(cos(a), 0, sin(a))
		b.side = Vector3(-b.out.z, 0, b.out.x)
		b.switch_at = HoldoutMap.v3(layout.switches[i])
		bridges.append(b)
	for row in layout.slings:
		var s := Sling.new()
		s.at = Vector3(row[0], 0, row[1])
		s.to = Vector3(row[2], 0, row[3])
		s.bridge = int(row[4])
		slings.append(s)
	_install()


func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	WellLook.draw(parent, root, layout)


func _ready() -> void:
	if Game.presentation:
		_look = WellLook.new()
		_look.trick = self
		_look.build(_layout)
		add_child(_look)


# ------------------------------------------------------------- the bridges

## Whether enemies use bridge `b` yet.
func is_open(b: Bridge) -> bool:
	return map.landing_from_wave[b.index] <= maxi(1, Game.holdout.wave if Game.holdout != null else 1)


func is_ready(b: Bridge) -> bool:
	return is_open(b) and not b.used


## Where `p` is on bridge `b`: meters from the Core, meters to the side.
func _on(b: Bridge, p: Vector3) -> Vector2:
	return Vector2(p.dot(b.out), p.dot(b.side))


## Whether `p` is over the part of `b` that folds.
func over(b: Bridge, p: Vector3) -> bool:
	var q := _on(b, p)
	return q.x > _from and q.x < _to and absf(q.y) <= _half + 1.0


func _place(b: Bridge, along: float, across: float) -> Vector3:
	return b.out * along + b.side * across


func tick(delta: float) -> void:
	for b in bridges:
		if b.state == UP:
			continue
		b.left -= delta
		if b.state == WARNED:
			if b.left <= 0.0:
				_fold(b)
		elif b.left > 0.0:
			_empty(b, delta)
		else:
			b.state = UP
			_install()
	_tick_slings(delta)


## Throws the switch of `b`. Returns why not, or "".
func pull(b: Bridge) -> String:
	if not is_open(b):
		return "This bridge opens on wave %d" % map.landing_from_wave[b.index]
	if b.state != UP:
		return "This bridge is already folding"
	if b.used:
		return "This bridge is ready again after the next boss"
	if Game.holdout.phase != "wave":
		return "Wait until the wave lands"
	b.used = true
	b.state = WARNED
	b.left = warning
	called.emit("%s Folds Down" % map.landing_names[b.index], DarkRelay.WARN)
	if Game.presentation:
		Audio.play_at("calldown_rail_charge", b.switch_at)
	return ""


func _fold(b: Bridge) -> void:
	b.state = DOWN
	b.left = down
	_install()
	var before := dropped
	_empty(b, 0.0)
	var n := dropped - before
	if n > 0:
		called.emit("%d %s Into The Black Hole" % [n, "Enemy Falls" if n == 1 else "Enemies Fall"], DarkRelay.GOLD)
	if Game.presentation:
		var mid := _place(b, (_from + _to) * 0.5, 0.0)
		Audio.play_at("structures/core_open", mid)
		Audio.play_at("world/rubble_crumble", mid)


## Nobody walks into an open gap, whichever side they are on.
func _install() -> void:
	var doors: Array[Dictionary] = []
	for b in bridges:
		if b.state == DOWN:
			for along: float in [_from, _to]:
				var p := _place(b, along, -_half - 1.0)
				var q := _place(b, along, _half + 1.0)
				doors.append({"team": Game.TEAM_NEUTRAL, "a": Vector2(p.x, p.z), "b": Vector2(q.x, q.z)})
	Game.team_doors = doors
	Game.invalidate_walk_obstacles()


## Everyone over the gap of `b`: enemies fall, the team and bosses get out.
func _empty(b: Bridge, delta: float) -> void:
	for u in Game.units.duplicate():
		if not is_instance_valid(u) or not u.alive or not over(b, u.global_position):
			continue
		if u is HoldoutBeast and u.flies():
			continue
		if u.get("is_boss") == true:
			_jump(b, u, delta)
		elif u.team == Game.TEAM_BLUE and u.move_speed > 0.0:
			_carry_back(b, u)
		else:
			_drop(b, u)
	for m in Game.holdout.markers:
		if over(b, m.global_position):
			m.global_position = _core_side(b, m.global_position)


func _core_side(b: Bridge, p: Vector3) -> Vector3:
	return _place(b, _from - LANDING, clampf(_on(b, p).y, SHOULDER - _half, _half - SHOULDER))


## Back to the Core's side, once nothing else is moving them.
func _carry_back(b: Bridge, u: Unit) -> void:
	if u.knocked or u.in_stasis() or u.get("dashing") == true:
		return
	u.knock_to(_core_side(b, u.global_position), carry_speed, 1.0, false)


## A boss clears the gap to the end it is nearer to.
func _jump(b: Bridge, u: Unit, delta: float) -> void:
	var q := _on(b, u.global_position)
	var end := _from - u.radius - 1.0 if q.x < (_from + _to) * 0.5 else _to + u.radius + 1.0
	u.global_position = u.global_position.move_toward(_place(b, end, clampf(q.y, -_half * 0.5, _half * 0.5)), BOSS_SPEED * delta)


## Into the black hole. Nobody is paid for it: the wave pays.
func _drop(b: Bridge, u: Unit) -> void:
	if u.team == Game.TEAM_RED:
		dropped += 1
	if _look != null:
		_look.fall(u, b.out)
	u.hp = 0.0
	u.die(null)


func boss_fell(_wave: int) -> void:
	for b in bridges:
		b.used = false


func interact(champ):
	for b in bridges:
		if Game.flat_dist(champ.global_position, b.switch_at) <= reach + champ.radius:
			return pull(b)
	return null


# --------------------------------------------------------------- the slings

func _tick_slings(delta: float) -> void:
	for c in _flying.keys():
		if not is_instance_valid(c) or not c.alive or not c.knocked:
			_land(c)
	var on := {}
	for s in slings:
		for c in Game.voyagers:
			if not is_instance_valid(c) or c.team != Game.TEAM_BLUE or not _wants_throw(c, s):
				continue
			on[c] = _standing.get(c, 0.0) + delta
			if on[c] >= sling_wait:
				on.erase(c)
				_throw(c, s)
	_standing = on


## Stands on it on purpose: not on the way past, and not in a fight.
func _wants_throw(c: Champion, s: Sling) -> bool:
	return c.alive and Game.flat_dist(c.global_position, s.at) <= sling_radius and c.can_start_interaction() \
		and c.attack_target == null and not c.is_rooted() and not c.is_grounded() \
		and (c.move_target == null or Game.flat_dist(c.move_target, s.at) <= sling_radius)


func _throw(c: Champion, s: Sling) -> void:
	c.stop()
	c.knock_to(s.to, sling_speed, 1.0, false)
	if not c.knocked:
		return
	_flying[c] = [c.global_position, maxf(1.0, Game.flat_dist(c.global_position, s.to))]
	if _look != null:
		_look.thrown(s)


func _land(c) -> void:
	_flying.erase(c)
	if not is_instance_valid(c):
		return
	c.global_position.y = 0.0
	if _look != null and c.alive:
		_look.landed(c.global_position)


## Looks only: the arc of whoever is in the air.
func _process(_delta: float) -> void:
	if not Game.presentation:
		return
	for c in _flying:
		if is_instance_valid(c) and c.knocked:
			var p := clampf(Game.flat_dist(c.global_position, _flying[c][0]) / _flying[c][1], 0.0, 1.0)
			c.global_position.y = 4.0 * ARC * p * (1.0 - p)


# ----------------------------------------------------------------- the waves

## Each boss takes another bridge: it comes with the first landing of the list.
func landings_used(w: int, at: Array) -> Array:
	var turn: int = HoldoutRules.get_rules().bosses.keys().find(w)
	if turn < 0:
		return at
	var first := turn % at.size()
	return at.slice(first) + at.slice(0, first)


# ------------------------------------------------------------------ the bots

func bot_turn(bot: HoldoutBot, d: HoldoutDirector) -> bool:
	return _bot_steps_off(bot) or _bot_drops(bot, d) or _bot_slings(bot, d)


## Off a bridge that is about to fold.
func _bot_steps_off(bot: HoldoutBot) -> bool:
	for b in bridges:
		if b.state == WARNED and over(b, bot.champ.global_position):
			bot.champ.order_move(_core_side(b, bot.champ.global_position))
			return true
	return false


## The nearest bot throws the switch when enough enemies are on the bridge and
## nobody of the team is.
func _bot_drops(bot: HoldoutBot, d: HoldoutDirector) -> bool:
	if d.phase != "wave":
		return false
	for b in bridges:
		if b.state != UP or not is_ready(b) or _near_player(b):
			continue
		var far := Game.flat_dist(bot.champ.global_position, b.switch_at)
		if far > BOT_REACH or bot._closer_teammate(b.switch_at, far) or on_bridge(b) < enough(b, d):
			continue
		if far > reach:
			bot.champ.order_move(b.switch_at)
			return true
		if d.team().any(func(c): return c.alive and over(b, c.global_position)) or not bot.champ.can_start_interaction():
			return false
		return pull(b) == ""
	return false


func _near_player(b: Bridge) -> bool:
	var who = Game.player
	return is_instance_valid(who) and who.alive and who.is_player \
		and Game.flat_dist(who.global_position, b.switch_at) <= PLAYER_NEAR


## The enemies that would fall if bridge `b` folded now.
func would_fall(b: Bridge) -> Array:
	return Game.holdout.foes.filter(func(f): return is_instance_valid(f) and f.alive and f.get("is_boss") != true \
		and not (f is HoldoutBeast and f.flies()) and over(b, f.global_position))


## The same, by weight.
func on_bridge(b: Bridge) -> float:
	var out := 0.0
	for f in would_fall(b):
		out += WEIGHT.get(f.get_meta("foe", ""), 1.0)
	return out


## How much a bot wants on `b` before it uses it up: most of what a wave sends
## over one bridge. Less when its towers are gone, and once the boss that makes
## it ready again is near; before that it saves it.
func enough(b: Bridge, d: HoldoutDirector) -> float:
	var all := 0.0
	var crowd := d.rules.crowd(d.wave, d.players)
	for id in crowd:
		all += crowd[id] * WEIGHT.get(id, 1.0)
	var want := all / maxi(1, d.landings_of(d.wave).size())
	if d.rules.boss(d.wave) != "" or d.rules.boss(d.wave + 1) != "" or HoldoutBot.front_of(d, b.index) < _from * 0.5:
		want *= 0.35
	elif d.rules.boss(d.wave + 2) != "":
		want *= 0.6
	else:
		return INF
	return maxf(3.0, want)


## Takes the sling that gets it to its bridge soonest.
func _bot_slings(bot: HoldoutBot, d: HoldoutDirector) -> bool:
	var me: Champion = bot.champ
	if bot._enemy_valid() and me.in_attack_range(bot.enemy):
		return false
	var at := bot._my_landing(d)
	var want: Array = _wants.get(me, [-1, 0.0])
	if want[0] != at:
		want = [at, Game.match_time]
		_wants[me] = want
	if Game.match_time - want[1] < BOT_SURE:
		return false
	var spot := bot._hold_spot(d, at)
	var best: Sling = null
	var least := Game.flat_dist(me.global_position, spot) - BOT_SAVES
	for s in slings:
		var way := Game.flat_dist(me.global_position, s.at) + Game.flat_dist(s.to, spot) \
			+ Game.flat_dist(s.at, s.to) / sling_speed * me.current_move_speed()
		if way < least:
			least = way
			best = s
	if best == null:
		return false
	me.order_move(best.at)
	return true


# --------------------------------------------------------------- the screens

func side_row() -> Array:
	var open := bridges.filter(is_open)
	return ["Bridges Ready", "%d Of %d" % [open.filter(is_ready).size(), open.size()]]


func minimap_marks() -> Array:
	var out := []
	for b in bridges:
		if is_open(b):
			out.append([b.switch_at, DarkRelay.GOLD, is_ready(b)])
	return out
