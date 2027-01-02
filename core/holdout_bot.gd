class_name HoldoutBot
extends BotAI
## A teammate bot in Holdout (core/holdout_director.gd). It holds beside the
## first tower on the way from the landing that needs it most, fights what comes, keeps clear
## of a boss's big moves, falls back to the Core to heal and shop, revives
## fallen teammates, takes the Reactor, rebuilds towers it can afford and picks
## its relics. Its casts, items and heals are BotAI's.

## How far in front of the towers it goes to meet an enemy (meters of road).
const MEET := 9.0
const WALKER_MEET := 6.0
## It leaves a fight below this share of its health, and comes back above the other.
const LEAVE := 0.3
const RETURN := 0.9
## It walks to a teammate's marker from this far, past at most this many enemies.
const REVIVE_REACH := 22.0
const REVIVE_RISK := 3
## Enemies this close to a Core are loose (flyers from farther out, walkers only
## on the last meters of the road), and one bot goes back per this much health.
const GUARD := 12.0
const GUARD_FLYER := 24.0
const GUARD_WAY := 16.0
const GUARD_HEALTH := 900.0
## With this many enemies or fewer left beside a boss, everyone goes for the boss.
const BOSS_COMPANY := 4

## Healing up beside the Core.
var _home := false
var _seat := 0


func _ready() -> void:
	super()
	_seat = Game.voyagers.find(champ)


func _think() -> void:
	var d: HoldoutDirector = Game.holdout
	if d == null:
		return
	if d.offers.has(champ):
		d.pick_relic(champ, 0)
	if champ.kit != null and champ.kit.bot_urgent(self):
		note = "ability"
		return
	if champ.pad_locked() or champ.hard_over_winding():
		return
	if champ.skill_points > 0:
		_spend_skill_points()
	var hp_ratio: float = champ.hp / champ.max_hp
	if champ.at_fountain():
		_shop()
	elif not champ.dashing:
		_try_relic_active()
		_try_item_actives(hp_ratio)
		_try_consumables()
	enemy = _pick_foe(d)
	if champ.is_charging():
		if _enemy_valid():
			champ.update_charge_aim(_predict(0.3))
		note = "cast"
		return
	if champ.beam_channel_left > 0.0 and _enemy_valid():
		champ.beam_aim = _predict(0.35)
		return
	if champ.dashing or champ.is_recalling():
		return
	if champ.is_channeling():
		note = "channel"
		return
	_try_spells(hp_ratio)
	if _dodge(d):
		note = "dodge"
		return
	if _support_delay <= 0.0 and not champ.at_fountain() and ((champ.kit != null and champ.kit.bot_support(self)) or _try_support()):
		_support_delay = _rng.randf_range(tune.support_delay_min, tune.support_delay_max)
		note = "support"
		return
	if _go_home(d, hp_ratio):
		return
	if _revive(d):
		note = "revive"
		return
	if _take_reactor(d):
		note = "reactor"
		return
	if _guard(d):
		note = "guard"
		return
	if d.trick().bot_turn(self, d):
		note = "trick"
		return
	if not _enemy_valid() and d.boss_alive() and d.boss.targetable and d.left() <= BOSS_COMPANY + 1:
		enemy = d.boss
	if _enemy_valid():
		note = "fight"
		_engage(enemy, hp_ratio)
		return
	if d.phase == "break":
		if _rebuild(d):
			note = "rebuild"
			return
		if not _wants_to_shop():
			d.set_ready(champ)
	note = "hold"
	var spot := _hold_spot(d, _my_landing(d))
	if Game.flat_dist(champ.global_position, spot) > 1.2:
		champ.order_move(spot)


# ---------------------------------------------------------------- where to be

## The landing `f` came from, or has walked past: on one road, the nearest one
## that isn't closer to the Core than it is.
static func landing_of(d: HoldoutDirector, f) -> int:
	var best := -1
	var far := -1
	for i in d.map.landing_from_wave.size():
		if d.map.landing_from_wave[i] > maxi(1, d.wave):
			continue
		var at: Array = d.landings()[i]
		if Game.lanes[at[0]] != f.get("lane"):
			continue
		if far < 0 or at[1] > d.landings()[far][1]:
			far = i
		if at[1] >= Game.lanes[at[0]].progress(f.global_position) - 4.0 and (best < 0 or at[1] < d.landings()[best][1]):
			best = i
	return best if best >= 0 else maxi(far, 0)


## The landing this bot looks after: every Voyager takes the one with the most
## enemies per defender, in seat order, so the team spreads by need.
func _my_landing(d: HoldoutDirector) -> int:
	var open := {}
	for at in d.landings_of(mini(d.wave_count(), d.wave + (1 if d.phase == "break" else 0))):
		open[at] = 1.0
	for f in d.foes:
		if is_instance_valid(f) and f.alive:
			var at := landing_of(d, f)
			open[at] = open.get(at, 1.0) + f.hp / 400.0
	if open.size() == 1:
		return open.keys()[0]
	var there := {}
	# The player counts where they stand.
	if is_instance_valid(Game.player) and Game.player.alive:
		var near := -1
		for at in open:
			if near < 0 or Game.flat_dist(Game.player.global_position, _hold_spot(d, at)) < Game.flat_dist(Game.player.global_position, _hold_spot(d, near)):
				near = at
		there[near] = 1
	for c in Game.voyagers:
		if c == Game.player:
			continue
		var best := -1
		for at in open:
			if best < 0 or open[at] / (1.0 + there.get(at, 0)) > open[best] / (1.0 + there.get(best, 0)) + 0.01:
				best = at
		if c == champ:
			return best
		there[best] = there.get(best, 0) + 1
	return open.keys()[0]


## Meters of road between the Core and the first tower or gate that stands in
## the way of landing `at`.
static func front_of(d: HoldoutDirector, at: int) -> float:
	var way: Lane = Game.lanes[d.landings()[at][0]]
	var from: float = d.landings()[at][1]
	var out := 8.0
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team == Game.TEAM_BLUE and (u is Tower or u is LaneGate) and way.distance_to(u.global_position) <= way.width * 0.5 + 4.0:
			var s := way.progress(u.global_position)
			if s <= from + 2.0:
				out = maxf(out, s)
	return out


func _hold_spot(d: HoldoutDirector, at: int) -> Vector3:
	var way: Lane = Game.lanes[d.landings()[at][0]]
	var s := front_of(d, at) - (1.0 if champ.attack_range < 4.0 else 3.5)
	return Game.push_out_of_rocks(way.point_at(s) + way.normal_at(s) * hold_z, champ.radius)


# ------------------------------------------------------------------- fighting

## Who to fight: what is at the team's towers or past them, the nearest and
## the weakest first, and whoever hunts this bot. Never something that is still
## on another turn of the road.
func _pick_foe(d: HoldoutDirector):
	var fronts := {}
	var best = null
	var best_score := INF
	var me: Vector3 = champ.global_position
	for f in d.foes:
		if not is_instance_valid(f) or not f.alive or not f.targetable:
			continue
		var dist := Game.flat_dist(me, f.global_position)
		var on: Variant = f.attack_target if is_instance_valid(f.attack_target) else null
		var on_me: bool = on == champ
		if dist > (awareness_range * 2.0 if f.get("is_boss") == true else awareness_range) and not on is HoldoutCore:
			continue
		if not on_me and not champ.in_attack_range(f) and f.get("foe") != "salvage_drone":
			var way = f.get("lane")
			if way is Lane:
				var from := landing_of(d, f)
				if not fronts.has(from):
					fronts[from] = front_of(d, from) + MEET
				# A Siege Walker shells the towers from farther out.
				if way.progress(f.global_position) > fronts[from] + (WALKER_MEET if f is HoldoutWalker else 0.0):
					continue
		var score: float = dist + 4.0 * f.hp / f.max_hp
		if champ.in_attack_range(f):
			score -= 6.0
		if f == enemy:
			score -= 1.5
		if on_me:
			score -= 2.0
		if on is HoldoutCore:
			score -= 10.0
		if f is HoldoutWalker:
			score -= 3.0
		if score < best_score:
			best_score = score
			best = f
	return best


func _engage(f, hp_ratio: float) -> void:
	if _ability_delay <= 0.0 and not f.counts_as_voyager() and _try_wave_clear():
		return
	if _ability_delay <= 0.0 and champ.mana >= champ.max_mana * 0.25 and _try_abilities(hp_ratio):
		_ability_delay = _rng.randf_range(0.4, 1.1)
		return
	# A ranged Voyager steps back from something melee that is on it.
	var reach: float = champ.attack_range + champ.radius + f.radius
	if champ.attack_range > 4.0 and f.attack_target == champ and f.attack_range < 3.0 and not champ.is_winding_up() \
			and champ._attack_cooldown > 0.25 and Game.flat_dist(champ.global_position, f.global_position) < reach * 0.55:
		var away: Vector3 = f.global_position.direction_to(champ.global_position)
		var spot := Game.push_out_of_rocks(champ.global_position + away * 2.5, champ.radius)
		if Game.flat_dist(spot, f.global_position) > Game.flat_dist(champ.global_position, f.global_position) + 1.0:
			champ.order_move(spot)
			return
	if champ.attack_target != f:
		champ.order_attack(f)


## Steps out of a boss's warning ring.
func _dodge(d: HoldoutDirector) -> bool:
	if not d.boss_alive() or champ.is_rooted():
		return false
	var warning: Dictionary = d.boss.telegraph()
	if warning.is_empty() or warning.get("elapsed", 1.0) < 0.25:
		return false
	var at: Vector3 = warning.center
	at.y = champ.global_position.y
	var reach: float = warning.radius + champ.radius + 0.3
	var off: Vector3 = champ.global_position - at
	if off.length() > reach or (warning.kind == "gust" and not d.boss.in_gust(champ)):
		return false
	var out := off.normalized() if off.length() > 0.1 else Vector3.RIGHT
	for turn in [0.0, 0.7, -0.7, 1.4, -1.4, PI]:
		var spot := at + out.rotated(Vector3.UP, turn) * (reach + 0.6)
		if Game.flat_dist(Game.push_out_of_rocks(spot, champ.radius), spot) < 0.2:
			champ.order_move(spot)
			return true
	return false


# ------------------------------------------------------------- between fights

## Hurt: back to the Core until it is whole again. Also between waves, when it
## is not whole or has something to buy.
func _go_home(d: HoldoutDirector, hp_ratio: float) -> bool:
	var calm: bool = d.phase == "break" and not _enemy_valid()
	if _home and hp_ratio >= RETURN:
		_home = false
	if hp_ratio < LEAVE or (calm and hp_ratio < 0.75 and d.break_left > 8.0):
		_home = true
	if not _home and not (calm and d.break_left > 8.0 and not champ.at_fountain() and _wants_to_shop()):
		return false
	# Nowhere to run to: the enemies are at the Core.
	if champ.at_fountain():
		if _enemy_valid() and champ.in_attack_range(enemy):
			note = "fight"
			_engage(enemy, hp_ratio)
			return true
		if calm and hp_ratio >= RETURN:
			return false
		note = "heal"
		champ.stop()
		return true
	note = "home"
	_retreat()
	return true


## Enemies that got past the towers, or fly over them, draw bots back to the
## Core: the nearest ones, as many as it takes.
func _guard(d: HoldoutDirector) -> bool:
	var loose := {}
	for f in d.foes:
		if not is_instance_valid(f) or not f.alive:
			continue
		var core = HoldoutMarch.nearest_core(f.global_position)
		if core == null:
			continue
		var way = f.get("lane")
		if Game.flat_dist(f.global_position, core.global_position) < (GUARD_FLYER if f.get("foe") == "salvage_drone" else GUARD) \
				and (f.get("foe") == "salvage_drone" or f.attack_target == core or (way is Lane and way.progress(f.global_position) < GUARD_WAY)):
			loose[core] = loose.get(core, 0.0) + f.hp
	for core in loose:
		var want := ceili(loose[core] / GUARD_HEALTH)
		var far := Game.flat_dist(champ.global_position, core.global_position)
		for c in Game.voyagers:
			if is_instance_valid(c) and c != champ and c.alive and Game.flat_dist(c.global_position, core.global_position) < far - 0.01 and c.hp > c.max_hp * LEAVE:
				want -= 1
		if want <= 0:
			continue
		if _enemy_valid() and Game.flat_dist(enemy.global_position, core.global_position) < GUARD_FLYER:
			_engage(enemy, champ.hp / champ.max_hp)
		elif far > 6.0:
			champ.order_move(core.global_position)
		else:
			return false
		return true
	return false


func _revive(d: HoldoutDirector) -> bool:
	for m in d.markers:
		var far := Game.flat_dist(champ.global_position, m.global_position)
		if far > REVIVE_REACH or _closer_teammate(m.global_position, far) or m.fallen.respawn_left < far / 3.5 + d.rules.revive_seconds:
			continue
		var risk := 0
		for f in d.foes:
			if is_instance_valid(f) and f.alive and Game.flat_dist(f.global_position, m.global_position) <= 6.0:
				risk += 1
		if risk > REVIVE_RISK:
			continue
		if far > d.rules.revive_radius * 0.5:
			champ.order_move(m.global_position)
		elif _enemy_valid() and champ.in_attack_range(enemy):
			_engage(enemy, champ.hp / champ.max_hp)
		else:
			champ.stop()
		return true
	return false


## Whether another bot that isn't on its way home stands nearer to `p`.
func _closer_teammate(p: Vector3, far: float) -> bool:
	for c in Game.voyagers:
		if is_instance_valid(c) and c != champ and c != Game.player and c.alive and c.hp > c.max_hp * LEAVE and Game.flat_dist(c.global_position, p) < far - 0.01:
			return true
	return false


## One bot stands on the open Reactor: the nearest, when two or more play.
func _take_reactor(d: HoldoutDirector) -> bool:
	var reactor: HoldoutReactor = Game.map_info.reactor
	if reactor.state != "ready" or d.players < 2:
		return false
	var at := reactor.global_position
	var far := Game.flat_dist(champ.global_position, at)
	if _closer_teammate(at, far) or reactor.closes_at - Game.match_time < far / 4.0 + 2.0:
		return false
	if Game.player != null and Game.player.alive and Game.flat_dist(Game.player.global_position, at) <= reactor.rules.radius:
		return false
	if far > reactor.rules.radius * 0.6:
		champ.order_move(at)
	elif _enemy_valid() and champ.in_attack_range(enemy):
		_engage(enemy, champ.hp / champ.max_hp)
	else:
		champ.stop()
	return true


## Rebuilds the nearest ruin once its own build can spare the gold.
func _rebuild(d: HoldoutDirector) -> bool:
	var r = d.nearest_ruin(champ.global_position, 40.0)
	if r == null or _closer_teammate(r.global_position, Game.flat_dist(champ.global_position, r.global_position)) or champ.gold < r.cost_for(champ) * 1.2:
		return false
	if r.why_cannot_recapture(champ) == "":
		r.start_recapture(champ)
	else:
		champ.order_move(r.global_position)
	return true
