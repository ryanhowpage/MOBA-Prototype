class_name HitReact
extends RefCounted
## Decides when a Voyager visibly reacts to being hit: a flinch for a solid hit
## and a stagger for a heavy one. HitReactPose draws the moves.
##
## Looks only. Nothing here slows, turns or moves the unit, and the unit never
## reads it. Everything comes from what every client already has (health, stuns,
## knockbacks), so offline matches, online matches, spectators and replays
## show the same thing with nothing new on the wire.
##
## The rules:
## - Only lost health counts. A hit a shield takes in full, or a shield that
##   runs out, shows nothing.
## - Hits close together add up (`_tally`), and the sum drains at DRAIN, so a
##   combo counts as one heavy hit while burns and poisons never add up to one.
## - A knockback, knock-up or stun that comes with damage is always a stagger.
## - What the Voyager does itself comes first: no reaction starts during a
##   wind-up, cast, charge, channel, dash, jump or recall, and one that is
##   playing lets go within about 0.1 s, so it never hides what is coming.
## - After a reaction the body stays calm for a moment (REST), so a long fight
##   is not a constant shake. A stagger may still cut into a flinch.

enum { NONE, FLINCH, STAGGER }

## Share of maximum health lost at once that makes a flinch, and a stagger.
const FLINCH_AT := 0.08
const STAGGER_AT := 0.18
## The sum never holds more than this, so one huge hit doesn't react twice.
const TALLY_MAX := 0.2
## Share of maximum health the sum loses per second.
const DRAIN := 0.6
## Damage and the knockback or stun it belongs to arrive within this (seconds).
const TOGETHER := 0.25
## How long each move plays, by kind (seconds).
const LENGTH := [0.0, 0.3, 0.6]
## How long until the next one may start, counted from its start.
const REST := [0.0, 0.9, 1.6]
## How fast a move lets go when it is cut short (per second).
const LET_GO := 12.0
## An attacker further away than this is not looked for (meters).
const REACH := 18.0


## One reaction being played. Two exist, so a stagger can take over from a
## flinch without a jump.
class Move:
	var kind := NONE
	## Seconds since the hit.
	var t := 0.0
	## 1 while it plays as meant, falling to 0 once it is cut short.
	var weight := 0.0
	## Where the hit pushes the body, seen from the body: x to its left, y
	## to its front. Always of length 1.
	var push := Vector2(0.0, -1.0)
	var cut := false

	## 0 at the hit, 1 at the end.
	func progress() -> float:
		return clampf(t / LENGTH[kind], 0.0, 1.0)


## The latest move and the one it took over from.
var now := Move.new()
var before := Move.new()

var _hp := -1.0
var _max_hp := 0.0
var _tally := 0.0
var _rest := 0.0
var _since_hit := INF
var _since_held := INF
var _was_held := false
var _last_pos := Vector3.INF
var _slide := Vector3.ZERO


## True while there is anything to pose.
func active() -> bool:
	return now.weight > 0.0 or before.weight > 0.0


## Drops everything at once: death, a respawn, a unit put somewhere else.
func clear() -> void:
	now.weight = 0.0
	before.weight = 0.0
	_hp = -1.0
	_tally = 0.0
	_rest = 0.0
	_since_hit = INF
	_since_held = INF
	_last_pos = Vector3.INF


## One frame of `u` (a Champion or a Decoy), whose model is `m`, before the
## model is posed.
func watch(u: Unit, m: ChampionModel, delta: float) -> void:
	# What fog hid can't be known: start afresh when it comes back.
	if not Display.effect("hit_reactions") or not u.alive or not u.is_visible_in_tree():
		if _hp >= 0.0 or active():
			clear()
		return
	var at := u.global_position
	_slide = at - _last_pos if _last_pos != Vector3.INF else Vector3.ZERO
	_last_pos = at
	_rest = maxf(0.0, _rest - delta)
	_tally = maxf(0.0, _tally - DRAIN * delta)
	_since_hit += delta
	_since_held += delta
	# A change of maximum health (a level, an item, a buff that ends) moves
	# health too, and is not a hit.
	if _hp >= 0.0 and u.max_hp == _max_hp and u.hp < _hp:
		_tally = minf(TALLY_MAX, _tally + (_hp - u.hp) / maxf(u.max_hp, 1.0))
		_since_hit = 0.0
	_hp = u.hp
	_max_hp = u.max_hp
	var held := u.knocked or u.is_stunned()
	if held and not _was_held:
		_since_held = 0.0
	_was_held = held
	# Nothing plays and no hit is fresh enough to start anything: most frames.
	if _since_hit > TOGETHER and not active():
		return
	var busy := _busy(u, m)
	advance(delta, busy)
	if busy:
		return
	var kind := NONE
	if _since_hit <= TOGETHER and _since_held <= TOGETHER:
		kind = STAGGER
	elif _since_hit == 0.0:
		kind = STAGGER if _tally >= STAGGER_AT else (FLINCH if _tally >= FLINCH_AT else NONE)
	if kind == NONE or (_rest > 0.0 and not (kind == STAGGER and now.kind == FLINCH)):
		return
	_since_held = INF
	start(kind, _push_on(u))


## Starts a move of `kind`; `push` as in Move. Films and tests call it too.
func start(kind: int, push: Vector2) -> void:
	var old := before
	before = now
	now = old
	now.kind = kind
	now.t = 0.0
	now.weight = 1.0
	now.cut = false
	now.push = push.normalized() if push.length_squared() > 0.0001 else Vector2(0.0, -1.0)
	_rest = REST[kind]


## Moves what is playing on by `delta`, letting go of it if `cut`.
func advance(delta: float, cut := false) -> void:
	_play(now, cut, delta)
	_play(before, true, delta)


## Poses `m` for whatever is playing, over the pose it holds this frame.
func pose(m: ChampionModel) -> void:
	if before.weight > 0.0:
		HitReactPose.play(m, before)
	if now.weight > 0.0:
		HitReactPose.play(m, now)


func _play(v: Move, cut: bool, delta: float) -> void:
	if v.weight <= 0.0:
		return
	v.t += delta
	v.cut = v.cut or cut
	if v.cut:
		v.weight = maxf(0.0, v.weight - LET_GO * delta)
	if v.t >= LENGTH[v.kind]:
		v.weight = 0.0


## Whether the Voyager is doing something the others must be able to read.
func _busy(u: Unit, m: ChampionModel) -> bool:
	if u.is_winding_up() or m.cast_pulse > 0.0 or m.hold_w > 0.0 or u.in_stasis():
		return true
	var c := u as Champion
	return c != null and (c.dashing or c.jump_time > 0.0 or c.charging_key != "" or c.orbit_windup > 0.0
		or c.is_recalling() or c.is_channeling() or c.is_beam_channeling())


## The way the hit pushes `u`, seen from its body. A knockback shows it. For
## anything else the attacker isn't known on a client, so it is the likeliest
## one in sight: an enemy that just struck or cast, or else the nearest.
func _push_on(u: Unit) -> Vector2:
	var away := Vector3.ZERO
	if u.knocked and Vector2(_slide.x, _slide.z).length() > 0.01:
		away = _slide
	else:
		var best := INF
		for e in Game.units:
			if not is_instance_valid(e) or not e.alive or e.team == u.team or e.is_ward or not e.is_visible_in_tree():
				continue
			var d := Game.flat_dist(e.global_position, u.global_position)
			if d > REACH:
				continue
			var em := e.get("model") as ChampionModel
			if em == null:
				d += 4.0
			elif em.attack_kick > 0.3 or em.cast_pulse > 0.3:
				d -= REACH
			if d < best:
				best = d
				away = u.global_position - e.global_position
	away.y = 0.0
	if away.length_squared() < 0.0001:
		return Vector2(0.0, -1.0)
	var seen := u.global_transform.basis.orthonormalized().inverse() * away
	return Vector2(seen.x, seen.z)
