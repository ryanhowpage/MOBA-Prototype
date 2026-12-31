class_name TardigradeKit
extends VoyagerKit
## Tardigrade's rules. Numbers are in data/tardigrade.tres.
## Dry Spell: a killing blow curls him into a dried-out ball instead. The ball
## keeps its own health in his health bar; he uncurls if it lasts.
## Q Hang On: a lunge that grabs the first enemy Voyager and clings (Carry).
## W Soak: heals over time and blocks part of every hit.
## E Belly Flop: a hop that lands on everyone under it and leaves a puddle. Soak
## started in it heals more, and Cannonball rolls faster once it is wet.
## R Cannonball: a straight roll that speeds up, then bursts open.

## Seconds between two scratches, and between two gulps.
const BEAT := 0.25
## A jump longer than this by whoever he holds (a trip across the map) shakes him off.
const LONGEST_JUMP := 20.0
## A roll that gets less than this share of its step has hit a wall.
const WALL_SHARE := 0.35
## The same enemy is shoved again only after this long.
const SHOVE_REST := 0.8
## Bots within this of the ball come to stand by it.
const RALLY_RANGE := 14.0

enum Doing { ROLL = 1, SOAK = 2, CLING = 4 }

## Dry Spell: seconds until he uncurls (0: not a ball) and the ball's health.
var husk := 0.0
var husk_health := 0.0
## Bivouac patched this ball (bond Thawed Out): more health when he uncurls.
var thaw := 0.0
## Hang On.
var lunging := false
var held: Champion = null
var _q: AbilityData
var _scratches := 0
var _scratch_in := 0.0
## Soak.
var soak := 0.0
var _w: AbilityData
var _gulp := 0.0
var _gulps := 0
var _gulp_in := 0.0
## Belly Flop: the circle he is about to land on.
var _landing: AreaEffect
## Cannonball.
var rolling := false
var roll_dir := Vector3.FORWARD
var roll_age := 0.0
## How much faster his own puddle made this roll.
var slick := 0.0
var _r: AbilityData
var _shoved := {}
## Clients: what he is doing, as sent, and when Dry Spell is ready again.
var _doing := 0
var _dry_until := 0.0
## Shown on screen.
var _shown_form := 0
var _ring: MeshInstance3D
var _trail_from := Vector3.INF
var _rumble_in := 0.0


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			_let_go("cast")
			_q = a
			lunging = true
			c.start_dash(c.global_position + dir * a.cast_range, a.speed)
		"W":
			_w = a
			soak = a.duration
			_gulp = (a.num("heal") + a.num("missing") * maxf(0.0, c.max_hp - c.hp)) * BEAT / a.duration
			if puddle() != null:
				_gulp *= 1.0 + num("E", "soak_more")
				moment("lap", "W", c, Vector3.INF, {"dur": a.duration})
			_gulps = roundi(a.duration / BEAT)
			_gulp_in = 0.0
		"E":
			_let_go("cast")
			_hop(a, point, dir)
		"R":
			if not is_guest():
				_let_go("cast")
			_r = a
			rolling = true
			roll_dir = dir
			roll_age = 0.0
			slick = 0.0
			_shoved.clear()
			c.stop_motion()
			c.attack_target = null
			c.note_dash()
			open_recast("R", a.duration)


func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key == "Q" and held != null:
		_let_go("recast")
		return true
	if a.key == "R" and rolling:
		_stop_roll(true)
		return true
	return false


func playing() -> bool:
	return is_rolling()


func move_locked() -> bool:
	return husk > 0.0 or is_rolling()


func is_rolling() -> bool:
	return rolling or _doing & Doing.ROLL != 0


func is_soaking() -> bool:
	return soak > 0.0 or _doing & Doing.SOAK != 0


func is_clinging() -> bool:
	return held != null or _doing & Doing.CLING != 0


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	if not c.alive:
		return
	if husk > 0.0:
		_tick_husk(delta)
		return
	if lunging:
		_tick_lunge()
	if held != null:
		_tick_hold(delta)
	if soak > 0.0:
		_tick_soak(delta)
	if rolling:
		_tick_roll(delta)


func _tick_lunge() -> void:
	var prey := _in_claws()
	if prey != null:
		lunging = false
		_grab(prey)
	elif not c.dashing:
		lunging = false


## The nearest enemy Voyager he can reach right now, or null.
func _in_claws() -> Champion:
	var best: Champion = null
	var best_d := INF
	for u in Game.enemies_of(c.team):
		if not u is Champion or not u.alive or not u.targetable or u.in_stasis():
			continue
		var d := Game.flat_dist(c.global_position, u.global_position)
		if d <= c.radius + u.radius + _q.num("claws") and d < best_d:
			best_d = d
			best = u
	return best


func _grab(prey: Champion) -> void:
	c.cancel_dash()
	# He hangs on the side he came from.
	var way := c.global_position - prey.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.05 else -roll_dir
	var seat := way.rotated(Vector3.UP, -prey.rotation.y) * (prey.radius + c.radius * 0.6)
	var hold := Carry.start(c, prey, Carry.CLING, _q.duration, seat)
	if hold == null:
		return
	hold.max_jump = LONGEST_JUMP
	hold.on_end = func(_why: String) -> void:
		held = null
		close_recast("Q")
	held = prey
	c.attack_target = prey
	open_recast("Q", _q.duration)
	_scratches = maxi(1, roundi(_q.duration / BEAT))
	_scratch_in = 0.0
	moment("grab", "Q", prey, Vector3.INF, {"dur": _q.duration})


func _tick_hold(delta: float) -> void:
	if not is_instance_valid(held) or not held.targetable:
		_let_go("untargetable")
		return
	c.face_point(held.global_position)
	_scratch_in -= delta
	if _scratch_in > 0.0 or _scratches <= 0:
		return
	_scratch_in += BEAT
	_scratches -= 1
	var count := maxi(1, roundi(_q.duration / BEAT))
	AbilityRunner.hit(c, held, AbilityRunner.scaled_damage(c, _q) / count, _q)


## Lets go of whoever he holds, and stops a lunge that has caught nobody.
func _let_go(why: String) -> void:
	if lunging:
		c.cancel_dash()
		lunging = false
	if held != null and c.carry != null:
		c.carry.finish(why)
	held = null
	close_recast("Q")


func _tick_soak(delta: float) -> void:
	_gulp_in -= delta
	if _gulp_in <= 0.0 and _gulps > 0:
		_gulp_in += BEAT
		_gulps -= 1
		c.heal(_gulp, c)
	soak = maxf(0.0, soak - delta)


func _hop(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	var from := c.global_position
	var far := minf(Game.flat_dist(from, point), a.cast_range)
	c.start_leap(from + dir * far, a.num("air"), func() -> void: _flop(a))
	_landing = AreaEffect.new()
	_landing.setup(c, AbilityRunner.scaled_damage(c, a), a.radius, a.num("air"), a)
	_landing.wait_for_result = true
	Game.world.add_child(_landing)
	_landing.global_position = Vector3(c._dash_target.x, 0.0, c._dash_target.z)


func _flop(a: AbilityData) -> void:
	if a.num("shield") > 0.0:
		c.grant_shield(a.num("shield") * c.max_hp, a.num("shield_time"), c)
		Game.emit_fx("shielded", c, null, {"ability": a, "source": c})
	if is_instance_valid(_landing):
		_landing.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)
		_landing.land()
		var z := Puddle.new()
		z.kind = "puddle"
		z.radius = a.radius
		z.place(c, c.global_position, a.num("puddle"))
	_landing = null


## His own puddle, if he stands in one now.
func puddle() -> Puddle:
	for z in puddles():
		if z.holds(c):
			return z
	return null


func puddles() -> Array:
	return KitZone.active.filter(func(z): return z is Puddle and not z.visual_only and z.caster == c and not z.is_queued_for_deletion())


func _stop_hop() -> void:
	if not is_instance_valid(_landing):
		return
	c.cancel_dash()
	_landing.cancel()
	_landing = null


func _tick_roll(delta: float) -> void:
	roll_age += delta
	var from := c.global_position
	var step := roll_speed() * delta
	var to := AirlockKit.clip(from, Construct.clip_dash(c.team, from, from + roll_dir * step))
	to = Game.push_out_of_rocks(Game.clamp_to_map(to), c.radius, from)
	c.global_position = Vector3(to.x, from.y, to.z)
	c.face_point(c.global_position + roll_dir)
	if slick <= 0.0 and not is_guest() and puddle() != null:
		slick = num("E", "roll_more")
		moment("slick", "R", c)
	_shove()
	if (to - from).dot(roll_dir) < step * WALL_SHARE or roll_age >= _r.duration or c.is_rooted() or c.is_grounded():
		_stop_roll(true)


func roll_speed() -> float:
	return lerpf(_r.num("speed_start"), _r.num("speed_end"), clampf(roll_age / _r.duration, 0.0, 1.0)) * (1.0 + _r.num("faster")) * (1.0 + slick)


func _shove() -> void:
	for e in Game.enemies_of(c.team):
		if not e.alive or e.is_structure or e.is_ward or not e.targetable or _shoved.get(e, -INF) > Game.match_time - SHOVE_REST:
			continue
		if Game.flat_dist(c.global_position, e.global_position) > c.radius + e.radius + 0.25:
			continue
		_shoved[e] = Game.match_time
		var to: Vector3 = e.global_position - c.global_position
		var side := 1.0 if roll_dir.x * to.z - roll_dir.z * to.x >= 0.0 else -1.0
		var aside := Vector3(-roll_dir.z, 0.0, roll_dir.x) * side
		e.knock_to(e.global_position + (aside + roll_dir * 0.4).normalized() * _r.num("shove"), 9.0)


## Ends the roll. `burst` knocks up everyone around him; a stun ends it without.
func _stop_roll(burst: bool) -> void:
	if not rolling:
		return
	rolling = false
	close_recast("R")
	if not burst:
		return
	var blast := AreaEffect.new()
	blast.setup(c, AbilityRunner.scaled_damage(c, _r), _r.radius, 0.0, _r)
	Game.world.add_child(blast)
	blast.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)


func controlled(what: String) -> void:
	if husk > 0.0:
		return
	if is_guest():
		if what != "root":
			_stop_roll(false)
		return
	_stop_hop()
	if what != "root":
		_let_go(what)
		_stop_roll(false)


# --------------------------------------------------------------- Dry Spell

func incoming(_src, amount: float, _kind: int) -> float:
	if soak > 0.0:
		amount *= 1.0 - _w.num("cut")
	if rolling:
		amount *= 1.0 - _r.num("cut")
	return amount


func damaged(amount: float, _src) -> void:
	if husk > 0.0:
		husk_health -= amount


func survive(_killer) -> bool:
	if rolling or husk > 0.0 or c.passive_cooldown_left > 0.0:
		return false
	_drop_all()
	c.stop_motion()
	c.cancel_recall()
	c.cancel_charge()
	c.attack_target = null
	husk = pnum("seconds")
	husk_health = c.max_hp * pnum("ball")
	thaw = 0.0
	c.hp = husk_health
	c.passive_cooldown_left = dry_cooldown()
	moment("passive", "passive", c, Vector3.INF, {"dur": husk})
	LoreBondsT.curled(c, husk)
	_call_allies()
	return true


func dry_cooldown() -> float:
	return pnum("cooldown_13") if c.level >= 13 else pnum("cooldown_7") if c.level >= 7 else pnum("cooldown_1")


func _tick_husk(delta: float) -> void:
	# Someone else saved the broken ball (Mirage's Shimmer): go on from there.
	if husk_health <= 0.0:
		husk_health = c.hp
	# Its health is its own: healing him does nothing until he uncurls.
	c.hp = minf(c.hp, husk_health)
	c.knocked = false
	husk = maxf(0.0, husk - delta)
	if husk <= 0.0:
		c.hp = c.max_hp * minf(1.0, pnum("wake") + thaw)
		moment("uncurl", "passive", c)


## Allied bots nearby come and stand by the ball.
func _call_allies() -> void:
	if not c.is_inside_tree():
		return
	for n in c.get_parent().get_children():
		if n is BotAI and is_instance_valid(n.champ) and n.champ != c and n.champ.team == c.team and n.champ.alive \
				and Game.flat_dist(n.champ.global_position, c.global_position) <= RALLY_RANGE:
			n.ping_job = {"pos": c.global_position, "type": Pings.ASSIST, "until": Game.match_time + husk}


func _drop_all() -> void:
	_let_go("dry")
	_stop_hop()
	_stop_roll(false)
	soak = 0.0


func died(_killer) -> void:
	if is_guest():
		_stop_roll(false)
		return
	_drop_all()
	husk = 0.0


func respawned() -> void:
	husk = 0.0


# -------------------------------------------------------------------- bots

func bot_urgent(_ai) -> bool:
	if not rolling:
		return husk > 0.0
	# Open up once two are in reach, or the last one is about to slip out.
	var near := 0
	var leaving := false
	for u in _foes(_r.radius + 6.0):
		var to: Vector3 = u.global_position - c.global_position
		var d := Game.flat_dist(u.global_position, c.global_position)
		if d <= _r.radius + u.radius - 0.4:
			near += 1
			leaving = leaving or to.dot(roll_dir) < 0.3
	if near >= 2 or leaving:
		c.cast("R", c.global_position + roll_dir)
	return true


func bot(ai, hp_ratio: float) -> bool:
	if c.at_fountain():
		return false
	var fighting: bool = ai._enemy_valid() and ai.enemy.is_champion and Game.flat_dist(ai.enemy.global_position, c.global_position) < 8.0
	if fighting and hp_ratio < 0.6 and not is_soaking() and c.can_cast("W"):
		if is_instance_valid(_landing):
			return true  # He drinks as soon as he is down.
		# Flop first, then drink in the puddle.
		var wet: bool = held == null and hp_ratio >= 0.3 and puddle() == null and c.can_cast("E") \
				and c.mana >= c.abilities["E"].mana_cost + c.abilities["W"].mana_cost
		if wet and _bot_flop(ai):
			return true
		if c.cast("W", c.global_position):
			return true
	if held != null:
		return false
	if hp_ratio < 0.3 and fighting:
		# Hop away home.
		return c.can_cast("E") and c.cast("E", c.global_position.move_toward(c.spawn_point, 5.0))
	if c.can_cast("R") and hp_ratio > 0.35:
		var crowd := _foes(10.0)
		if crowd.size() >= 2:
			var mid: Vector3 = (crowd[0].global_position + crowd[1].global_position) * 0.5
			if not ai._in_enemy_tower_range(mid, c.radius) and c.cast("R", _across(mid)):
				return true
	if c.can_cast("Q"):
		var prey := _threat(c.abilities["Q"].cast_range + c.radius)
		if prey != null and (not ai._in_enemy_tower_range(prey.global_position, c.radius) or ai._tower_dive_ok(prey, hp_ratio)) \
				and c.cast("Q", prey.global_position):
			return true
	return fighting and c.can_cast("E") and _bot_flop(ai)


func _bot_flop(ai) -> bool:
	var a: AbilityData = c.abilities["E"]
	var spot: Vector3 = ai._predict(a.num("air"))
	return Game.flat_dist(spot, c.global_position) <= a.cast_range + a.radius * 0.6 and not ai._in_enemy_tower_range(spot, c.radius) and c.cast("E", spot)


## Where to aim Cannonball to reach `to`: over his puddle, when it lies on the
## way and the roll still ends close enough.
func _across(to: Vector3) -> Vector3:
	var here := c.global_position
	var far := Game.flat_dist(here, to)
	for z in puddles():
		var way: Vector3 = z.global_position - here
		way.y = 0.0
		if z.holds(c) or way.length() >= far:
			continue
		var end := here + way.normalized() * far
		if Game.flat_dist(end, to) <= c.abilities["R"].radius * 0.6:
			return end
	return to


## Enemy Voyagers his team can see within `reach`, nearest first.
func _foes(reach: float) -> Array:
	var out := []
	for u in Game.enemies_of(c.team):
		if u is Champion and u.alive and u.targetable and Game.can_see(c.team, u) and Game.flat_dist(u.global_position, c.global_position) <= reach:
			out.append(u)
	out.sort_custom(func(x, y): return Game.flat_dist(x.global_position, c.global_position) < Game.flat_dist(y.global_position, c.global_position))
	return out


## The enemy in reach who stands closest to one of his team's damage dealers.
func _threat(reach: float) -> Champion:
	var best: Champion = null
	var best_d := INF
	for u in _foes(reach):
		var d := 100.0 + Game.flat_dist(u.global_position, c.global_position)
		for ally in Game.units:
			if ally is Champion and ally != c and ally.alive and ally.team == c.team and ally.data.champion_class in ["Marksman", "Mage", "Assassin"]:
				d = minf(d, Game.flat_dist(ally.global_position, u.global_position))
		if d < best_d:
			best_d = d
			best = u
	return best


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	var out := {}
	if husk > 0.0:
		out.h = snappedf(husk, 0.01)
	var doing := (Doing.ROLL if rolling else 0) | (Doing.SOAK if soak > 0.0 else 0) | (Doing.CLING if held != null else 0)
	if doing != 0:
		out.d = doing
	if c.passive_cooldown_left > 0.0 and not is_guest():
		out.cd = ceili(c.passive_cooldown_left)
	return out


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	husk = state.get("h", 0.0)
	_doing = state.get("d", 0)
	# Out of sight nothing is sent: the last cooldown seen keeps running.
	if state.has("cd"):
		_dry_until = Game.match_time + float(state.cd)


## Seconds until Dry Spell can save him again.
func dry_left() -> float:
	return maxf(c.passive_cooldown_left, _dry_until - Game.match_time)


## For the scoreboard, for both teams.
func score_text() -> String:
	return "Dry Spell %d s" % ceili(dry_left()) if dry_left() > 0.0 else "Dry Spell ready"


func present(delta: float) -> void:
	if not is_guest() and c._cd_label != null and c.alive and husk <= 0.0 and dry_left() > 0.0:
		# Under his health bar, for both teams, after the cooldowns Champion
		# writes there afresh every frame.
		c._cd_label.text = ("%s  Dry Spell %d" % [c._seen_cooldown_text(), ceili(dry_left())]).strip_edges()
	if c.puppet:
		husk = maxf(0.0, husk - delta)
	var form := 1 if husk > 0.0 else 2 if is_rolling() else 0
	if c.model != null and c.model.has_method("take_shape"):
		if form != _shown_form:
			c.model.take_shape(form)
		c.model.clinging = is_clinging()
		c.model.drinking = is_soaking()
	_shown_form = form
	_show_ring()
	_show_roll(delta)


## The ring that empties while he is a ball.
func _show_ring() -> void:
	if husk <= 0.0 or not c.alive:
		if _ring != null:
			_ring.queue_free()
			_ring = null
		return
	if _ring == null and AbilityFx.enabled():
		_ring = FxKit.script_for(FxCatalog.recipe("passive:tardigrade", "", c)).timer_ring(c.radius)
		SkinKit.painting = null
		c.add_child(_ring)
	if _ring != null:
		_ring.material_override.set_shader_parameter("left", husk / pnum("seconds"))


## Dust and a rumble that rises in pitch while he rolls.
func _show_roll(delta: float) -> void:
	if not is_rolling():
		_trail_from = Vector3.INF
		_rumble_in = 0.0
		return
	var here := c.global_position
	if not _trail_from.is_finite():
		_trail_from = here
		roll_age = 0.0 if c.puppet else roll_age
	if c.puppet:
		roll_age += delta
	if not AbilityFx.enabled() or not AbilityFx.viewer_sees(c):
		return
	if Game.flat_dist(here, _trail_from) >= 0.7:
		var rec := FxCatalog.recipe("tardigrade:R", "", c)
		FxKit.script_for(rec).roll_dust(here, (here - _trail_from).normalized(), rec)
		SkinKit.painting = null
		_trail_from = here
	_rumble_in -= delta
	if _rumble_in <= 0.0:
		_rumble_in = 0.36
		var p := Audio.play_at(Audio.champion_sound(c, "roll"), here, 0.0, "champions/tardigrade_roll")
		if p != null:
			p.pitch_scale *= lerpf(0.8, 1.5, clampf(roll_age / 3.0, 0.0, 1.0))


static func make_zone(_what: String) -> KitZone:
	return Puddle.new()


## What Belly Flop leaves on the floor. It does nothing by itself: Soak and
## Cannonball ask for it.
class Puddle extends KitZone:
	func present(delta: float) -> void:
		var rec: Dictionary = get_meta("rec", {})
		if rec.is_empty():
			rec = FxCatalog.recipe("tardigrade:W", "", self)
			set_meta("rec", rec)
		FxKit.script_for(rec).puddle_look(self, rec, delta)
		SkinKit.painting = null
