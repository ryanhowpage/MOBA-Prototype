class_name HooAhnKit
extends VoyagerKit
## Hoo-Ahn, a walking siege gun with two forms. Folded (Tank form) it is a melee
## tank whose attacks grow with health and resists. Unfolded (Cannon form, the
## "second form") it holds three shells, fires at a rate that never changes and
## reloads, and attack speed turns into KIN and a faster reload.
##
## Unfold (W) needs no skill points and takes a moment. The ultimates share one
## cooldown. No Retreat plants it: Last Call gets charges of its own, and Q and
## E in the slots are longer and stronger for as long as it lasts (tune).

## Hoo-Ahn counts as walking above this speed, in m/s.
const WALKING := 0.6

## Cannon form is out.
var unfolded := false
## Seconds left of the swap, or 0.
var swap_left := 0.0
## Shells loaded, and seconds left of a reload.
var shells := 3
var reload_left := 0.0
## Bonus attack speed, which Cannon form turns into KIN and reload speed.
var bonus_speed := 0.0
## Enemy Voyagers Scattershot marked, and the match time each mark ends.
var marks := {}
## Keep Walking: seconds left, shots left and seconds until the next one.
var walk_left := 0.0
var walk_shots := 0
var _walk_next := 0.0
var _walk: AbilityData
## Seconds left of Sights Up.
var sights_left := 0.0
## No Retreat: seconds left, and the Last Calls it still holds.
var plant_left := 0.0
var rounds := 0
## When it last pulled up early (R again).
var quit_at := -1.0
## Groundbreaker: seconds until it lands, and the ability as it was cast.
var jump_left := 0.0
var _slam: AbilityData
## Last Call while it aims. Clients only know that it does.
var _call: LastCall
var _aiming := false
## Seconds since the last attack, for the reload Hoo-Ahn does by itself.
var _idle := 0.0
var _hasted := 0.0


# --------------------------------------------------------------- the forms

func second_form() -> bool:
	return unfolded and not is_guest()


func splits_cooldown(key: String) -> bool:
	return key != "R"


func form_text() -> String:
	return "" if is_guest() else "Cannon" if unfolded else "Tank"


func swapping() -> bool:
	return swap_left > 0.0


func set_form(cannon: bool) -> void:
	if unfolded == cannon:
		return
	unfolded = cannon
	walk_left = 0.0
	sights_left = 0.0
	_load()
	c.cancel_attack()
	swap_form()


## Both resists together, which Tank form's attacks grow with.
func _resists() -> float:
	return c.armor + c.energy_resist


func add_stats(b: Dictionary) -> void:
	if is_guest():
		return
	bonus_speed = float(b.get("attack_speed_pct", 0.0)) + _hasted
	if unfolded:
		var from_resists := float(b.get("armor", 0.0)) + float(b.get("energy_resist", 0.0))
		b["attack_damage"] = float(b.get("attack_damage", 0.0)) + pnum("kin") + pnum("resist_kin") * from_resists + pnum("speed_kin") * bonus_speed * 100.0
		b["move_speed"] = float(b.get("move_speed", 0.0)) + pnum("move")
	else:
		b["armor"] = float(b.get("armor", 0.0)) + pnum("resist")
		b["energy_resist"] = float(b.get("energy_resist", 0.0)) + pnum("resist")


func final_stats(_b: Dictionary) -> void:
	if is_guest():
		return
	if unfolded:
		c.attack_speed = pnum("rate")
		c.attack_range = c.data.form_attack_range + pnum("barrel")
		c.projectile_speed = c.data.projectile_speed
		if sights_left > 0.0:
			var sights: AbilityData = c.abilities["E"]
			c.attack_range += sights.num("reach")
			c.armor_pen = 1.0 - (1.0 - c.armor_pen) * (1.0 - sights.num("pen"))
			c.energy_pen = 1.0 - (1.0 - c.energy_pen) * (1.0 - sights.num("pen"))
		return
	var base: float = c.data.attack_damage + c.data.ad_per_level * (c.level - 1)
	c.attack_damage = base + pnum("health_damage") * c.max_hp + pnum("resist_damage") * _resists()
	c.attack_speed = c.data.attack_speed * (1.0 + pnum("health_speed") * c.max_hp / 100.0 + pnum("resist_speed") * _resists())
	c.attack_range = c.data.attack_range
	c.projectile_speed = 0.0
	c.crit_chance = 0.0


## Cannon form fires at one rate, whatever speeds it up.
func attack_rate(rate: float) -> float:
	return c.attack_speed if second_form() else rate


## While planted, Last Call and Sights Up are the longer, stronger ones, and
## Last Call is free.
func tune(a: AbilityData) -> void:
	if plant_left <= 0.0 or is_guest():
		return
	match a.key:
		"Q":
			a.cast_range *= num("R", "reach_mult")
			a.damage *= num("R", "damage_mult")
			a.ad_ratio *= num("R", "damage_mult")
			a.mana_cost *= num("R", "mana_mult")
		"E":
			a.kit_nums["reach"] = a.num("reach") * num("R", "reach_mult")


# -------------------------------------------------------------- the shells

func _load() -> void:
	shells = int(pnum("shells"))
	reload_left = 0.0
	_idle = 0.0


## How long a reload takes now.
func reload_time() -> float:
	return maxf(pnum("reload_floor"), pnum("reload") / (1.0 + pnum("speed_reload") * maxf(0.0, bonus_speed)))


func _start_reload() -> void:
	if reload_left <= 0.0:
		reload_left = reload_time()
		moment("reload", "passive", c, Vector3.INF, {"dur": reload_left})


func can_attack(_t) -> bool:
	if is_guest():
		return true
	return not swapping() and (not unfolded or shells > 0)


func attack_released(_t) -> void:
	if not second_form():
		return
	shells = maxi(0, shells - 1)
	reload_left = 0.0
	_idle = 0.0
	if shells == 0:
		_start_reload()


func _tick_shells(delta: float) -> void:
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
		if reload_left <= 0.0:
			_load()
			moment("loaded", "passive", c)
	elif shells < int(pnum("shells")):
		_idle += delta
		if shells <= 0 or _idle >= pnum("idle_reload"):
			_start_reload()


# --------------------------------------------------------------- abilities

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			if second_form():
				_aim(a, dir)
			else:
				_scatter(a, dir)
		"W":
			swap_left = a.num("swap")
			moment("fold" if unfolded else "unfold", "W", c, Vector3.INF, {"dur": swap_left})
		"E":
			if second_form():
				sights_left = a.duration
				c.recalculate_stats()
			else:
				_keep_walking(a)
		"R":
			if second_form():
				_plant(a)
			else:
				_jump(a)


## Nothing works during a swap, and no swap works while planted or aiming.
func can_use(key: String, _a: AbilityData) -> bool:
	if is_guest():
		return true
	if swapping() or aiming():
		return false
	if plant_left > 0.0:
		return key != "W" and (key != "Q" or rounds > 0)
	return true


func _scatter(a: AbilityData, dir: Vector3) -> void:
	var cone := ConeEffect.new()
	cone.setup(c, dir, AbilityRunner.scaled_damage(c, a), a)
	c.get_parent().add_child(cone)
	cone.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)


func ability_hit(t) -> void:
	var by = Unit.pending_hit_ability
	if is_guest() or not by is AbilityData or by.key != "Q" or not is_instance_valid(t) or not t.alive:
		return
	if by.kit_nums.has("mark"):
		if t is Champion:
			marks[t] = Game.match_time + by.num("mark")
	elif by.kit_nums.has("execute"):
		_finish_off(t, by)


## Last Call's own share of its damage: more the less health is left.
func outgoing_mult(t) -> float:
	var by = Unit.pending_source
	if is_guest() or not by is AbilityData or not by.kit_nums.has("missing"):
		return 1.0
	return 1.0 + by.num("missing") * clampf(1.0 - t.hp / maxf(t.max_hp, 1.0), 0.0, 1.0)


## Voyagers, minions and jungle monsters can be executed; bosses can't.
static func can_execute(t) -> bool:
	return is_instance_valid(t) and t.alive and t.targetable and (t is Champion or t is Minion or t is Monster) \
			and not (t is RelayBeast or t is SalvageHauler)


func _finish_off(t, a: AbilityData) -> void:
	if not can_execute(t) or t.shield > 0.0 or t.hp >= t.max_hp * a.num("execute") or t._on_lethal(c):
		return
	moment("execute", "CQ", t)
	if t is Champion:
		t.recap.executed = true
	t.die(c)


# ------------------------------------------------------------ Keep Walking

func _keep_walking(a: AbilityData) -> void:
	_walk = a
	walk_left = a.duration
	walk_shots = int(a.num("shots"))
	_walk_next = a.num("every")
	c.add_shield(a.num("shield") + a.num("shield_health") * c.max_hp, a.duration, c)


func move_mult() -> float:
	return 1.0 + num("E", "speed") if walk_left > 0.0 and not is_guest() else 1.0


func walking() -> bool:
	return Vector2(c.velocity.x, c.velocity.z).length() > WALKING and not c.dashing and not c.knocked and not c.is_stunned()


func _tick_walk(delta: float) -> void:
	walk_left = maxf(0.0, walk_left - delta)
	_walk_next -= delta
	if _walk_next > 0.0001 or walk_shots <= 0 or swapping() or jump_left > 0.0 or not walking():
		return
	var t = _walk_target()
	if t == null:
		return
	walk_shots -= 1
	_walk_next = _walk.num("every")
	var shot := Projectile.new()
	shot.setup(c, t, c.attack_damage * _walk.num("share"), c.data.projectile_speed, c.data.color_tint)
	shot.follow_up = true
	Game.world.add_child(shot)
	shot.global_position = c.global_position + Vector3.UP * c.projectile_origin_height
	moment("walk_shot", "E", t)


## A marked Voyager in reach, else anyone who is in the fight.
func _walk_target():
	var near := []
	var marked := []
	for u in Game.visible_enemies_near(c.team, c.global_position, _walk.num("reach") + 2.0):
		if u.is_structure or u.is_ward or not u.targetable or Game.flat_dist(c.global_position, u.global_position) > _walk.num("reach") + u.radius:
			continue
		# A camp that nobody woke up is left asleep.
		if u.is_monster and u.attack_target == null and u.hp >= u.max_hp:
			continue
		near.append(u)
		if marks.has(u):
			marked.append(u)
	var pick := marked if not marked.is_empty() else near
	return pick[randi() % pick.size()] if not pick.is_empty() else null


# ----------------------------------------------------------- Groundbreaker

func _jump(a: AbilityData) -> void:
	_slam = a
	jump_left = a.num("jump")
	# It can be hit in the air, but nothing stops or moves it.
	c.cc_immune_time = maxf(c.cc_immune_time, jump_left)


func _land() -> void:
	var a := _slam
	_slam = null
	var amount := AbilityRunner.scaled_damage(c, a)
	moment("slam", "R", null, c.global_position, {"r": a.radius, "px": a.num("center"), "pz": a.num("middle")})
	for u in Game.enemies_of(c.team):
		if u.is_structure or u.is_ward:
			continue
		var ring := ring_of(a, Game.flat_dist(c.global_position, u.global_position) - u.radius)
		if ring == "":
			continue
		var hit: AbilityData = a.duplicate()
		hit.knockup = true
		hit.stun_duration = a.num(ring + "_up")
		AbilityRunner.hit(c, u, amount * a.num(ring + "_share"), hit)


## Which ring of Groundbreaker reaches `dist` meters: "center", "middle",
## "outer" or "".
static func ring_of(a: AbilityData, dist: float) -> String:
	if dist > a.radius:
		return ""
	if dist <= a.num("center"):
		return "center"
	return "middle" if dist <= a.num("middle") else "outer"


func playing() -> bool:
	return jump_left > 0.0


func move_locked() -> bool:
	return jump_left > 0.0 or aiming()


# --------------------------------------------------------------- Last Call

func aiming() -> bool:
	return _aiming if c.puppet else is_instance_valid(_call) and not _call.is_queued_for_deletion()


func _aim(a: AbilityData, dir: Vector3) -> void:
	if plant_left > 0.0:
		rounds -= 1
		c.cooldowns["Q"] = maxf(a.num("aim"), num("R", "gap")) if rounds > 0 else plant_left
	_call = LastCall.new()
	_call.aim(c, a, dir)


func _stop_aim() -> void:
	if is_instance_valid(_call) and not _call.is_queued_for_deletion():
		_call.finish()
	_call = null


# -------------------------------------------------------------- No Retreat

func planted() -> bool:
	return plant_left > 0.0 and not is_guest()


func _plant(a: AbilityData) -> void:
	plant_left = a.duration
	rounds = int(a.num("rounds"))
	c.move_target = null
	c.attack_move_dest = null
	c.cooldowns["Q"] = 0.0
	_replant()
	open_recast("R", a.duration)


## The slots and stats that change with No Retreat.
func _replant() -> void:
	c._refresh_ability("Q")
	c._refresh_ability("E")
	c.recalculate_stats()


func _pull_up() -> void:
	if plant_left <= 0.0:
		return
	plant_left = 0.0
	rounds = 0
	close_recast("R")
	_replant()
	c.cooldowns["Q"] = c.cooldown_after_haste(c.abilities["Q"])
	moment("pull_up", "CR", c)


func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key != "R" or not planted():
		return false
	quit_at = Game.match_time
	_pull_up()
	return true


# -------------------------------------------------------------- every frame

func tick(delta: float) -> void:
	if jump_left > 0.0 and c.alive:
		jump_left = maxf(0.0, jump_left - delta)
		if jump_left <= 0.0:
			_land()
	if is_guest() or not c.alive:
		return
	for u in marks.keys():
		if not is_instance_valid(u) or not u.alive or Game.match_time >= marks[u]:
			marks.erase(u)
	var hasted: float = c.haste_attack_pct if c.haste_time > 0.0 else 0.0
	if not is_equal_approx(hasted, _hasted):
		_hasted = hasted
		c.recalculate_stats()
	if swap_left > 0.0:
		swap_left = maxf(0.0, swap_left - delta)
		if swap_left <= 0.0:
			set_form(not unfolded)
	if walk_left > 0.0:
		_tick_walk(delta)
	if sights_left > 0.0:
		sights_left = maxf(0.0, sights_left - delta)
		if sights_left <= 0.0:
			c.recalculate_stats()
	if plant_left > 0.0:
		# A shot that is being aimed as the time runs out still leaves.
		plant_left = maxf(0.001 if aiming() else 0.0, plant_left - delta)
		if plant_left <= 0.0:
			plant_left = 0.001
			_pull_up()
	if unfolded:
		_tick_shells(delta)


func controlled(what: String) -> void:
	if what == "root" or is_guest():
		return
	_stop_aim()
	_pull_up()


func died(_killer) -> void:
	jump_left = 0.0
	_slam = null
	if is_guest():
		return
	_stop_aim()
	_pull_up()
	swap_left = 0.0
	walk_left = 0.0
	sights_left = 0.0
	marks.clear()


func respawned() -> void:
	if is_guest():
		return
	set_form(false)
	_load()
	c.recalculate_stats()


# ---------------------------------------------------------- what others see

func public_state(team: int, id_of: Callable) -> Dictionary:
	if is_guest():
		return {"j": snappedf(jump_left, 0.01)} if jump_left > 0.0 else {}
	var out := {"f": int(unfolded), "n": shells}
	if reload_left > 0.0:
		out["r"] = [snappedf(reload_left, 0.02), snappedf(reload_time(), 0.02)]
	for row in [["s", swap_left], ["w", walk_left], ["k", sights_left], ["p", plant_left], ["j", jump_left]]:
		if row[1] > 0.0:
			out[row[0]] = snappedf(row[1], 0.01)
	if rounds > 0:
		out["q"] = rounds
	if sights_left > 0.0:
		# Other players' clients don't know its talents.
		out["g"] = snappedf(c.attack_range, 0.1)
	if aiming():
		out["a"] = 1
	var on := []
	for u in marks:
		if is_instance_valid(u) and (team < 0 or u.team == team or Game.can_see(team, u)):
			on.append(id_of.call(u))
	if not on.is_empty():
		out["m"] = on
	return out


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	jump_left = state.get("j", 0.0)
	if is_guest():
		return
	var was := [sights_left > 0.0, plant_left > 0.0]
	swap_left = state.get("s", 0.0)
	walk_left = state.get("w", 0.0)
	sights_left = state.get("k", 0.0)
	plant_left = state.get("p", 0.0)
	rounds = state.get("q", 0)
	_aiming = state.has("a")
	_shown_reach = state.get("g", 0.0)
	marks.clear()
	for id in state.get("m", []):
		var u = unit_of.call(id)
		if u != null:
			marks[u] = INF
	if unfolded != (int(state.get("f", 0)) == 1):
		unfolded = not unfolded
		swap_form()
	if was[1] != (plant_left > 0.0):
		_replant()
	elif was[0] != (sights_left > 0.0):
		c.recalculate_stats()
	shells = state.get("n", int(pnum("shells")))
	reload_left = state.r[0] if state.has("r") else 0.0
	_reload_total = state.r[1] if state.has("r") else 0.0


var _reload_total := 0.0
var _shown_reach := 0.0


## How far its attacks reach with the sights up, for the ring on the deck.
func sights_reach() -> float:
	return _shown_reach if c.puppet and _shown_reach > 0.0 else c.attack_range


## The reload from 0 to 1, or -1 while nothing reloads.
func reload_share() -> float:
	var whole := _reload_total if c.puppet else reload_time()
	return 1.0 - clampf(reload_left / maxf(whole, 0.01), 0.0, 1.0) if reload_left > 0.0 else -1.0


## How far it is unfolded: 0 folded, 1 all the way out.
func open_share() -> float:
	var whole: float = maxf(c.base_abilities["W"].num("swap"), 0.01)
	var moved := 1.0 - clampf(swap_left / whole, 0.0, 1.0) if swapping() else 0.0
	return 1.0 - moved if unfolded else moved


func plate_text() -> String:
	if is_guest() or not unfolded:
		return ""
	if plant_left > 0.0:
		return "Last Call x%d" % rounds
	return "Reloading" if shells <= 0 else "%d/%d" % [shells, int(pnum("shells"))]


func counter_text() -> String:
	return str(shells) if second_form() else ""


func present(delta: float) -> void:
	if c.model != null and c.model.has_method("show_gun") and not is_guest():
		c.model.show_gun(self, delta)
	if AbilityFx.enabled():
		var fx: FxKit = FxKit.script_for(FxCatalog.recipe("hoo_ahn:Q", "", c))
		if fx != null and fx.has_method("show_state"):
			fx.show_state(self, delta)
		SkinKit.painting = null


static func make_zone(_kind: String) -> KitZone:
	return LastCall.new()


## Groundbreaker shows its three rings.
static func aim_shapes(a: AbilityData) -> Array:
	if not a.kit_nums.has("center"):
		return []
	return [a.radius, a.num("middle"), a.num("center")].map(func(r): return {"shape": "disc", "size": Vector2(r, 0.0), "yaw": 0.0, "at": 0.0})


# -------------------------------------------------------------------- bots

## Folds out of trouble's way: the shield and speed of Keep Walking.
func bot_urgent(ai) -> bool:
	if not unfolded and c.hp < c.max_hp * 0.4 and c.can_cast("E") and _nearest_foe(5.0) != null:
		c.cast("E", c.global_position)
	return false


func bot(ai, hp_ratio: float) -> bool:
	if is_guest():
		return false
	var foe = ai.enemy if ai._enemy_valid() and Game.can_see(c.team, ai.enemy) else null
	if unfolded:
		return _bot_cannon(ai, foe, hp_ratio)
	return _bot_tank(ai, foe, hp_ratio)


func _nearest_foe(reach: float):
	var best = null
	for u in Game.visible_enemies_near(c.team, c.global_position, reach):
		if u.is_champion and u.targetable and (best == null or Game.flat_dist(c.global_position, u.global_position) < Game.flat_dist(c.global_position, best.global_position)):
			best = u
	return best


## An ally stands between Hoo-Ahn and `foe`.
func _covered(foe) -> bool:
	var mine := Game.flat_dist(c.global_position, foe.global_position)
	for u in Game.units:
		if u is Champion and u != c and u.alive and u.team == c.team and Game.flat_dist(u.global_position, foe.global_position) < mine - 1.0 \
				and Game.flat_dist(u.global_position, c.global_position) < 10.0:
			return true
	return false


func _bot_tank(ai, foe, hp_ratio: float) -> bool:
	if foe == null:
		return false
	var dist := Game.flat_dist(c.global_position, foe.global_position)
	if foe.is_champion and c.can_cast("R") and hp_ratio > 0.15:
		var a: AbilityData = c.abilities["R"]
		var caught := 0
		var held := false
		for u in Game.visible_enemies_near(c.team, c.global_position, a.radius):
			if u.is_champion:
				caught += 1
				held = held or Game.flat_dist(c.global_position, u.global_position) <= a.num("center") + u.radius
		if caught >= 2 or (held and foe.hp < foe.max_hp * 0.6):
			return c.cast("R", c.global_position)
	if c.can_cast("Q") and dist <= c.abilities["Q"].cast_range and (foe.is_champion or (foe.is_proc_target() and c.mana > c.max_mana * 0.5)):
		return c.cast("Q", ai._predict(0.1))
	if not foe.is_champion:
		return false
	if c.can_cast("E") and hp_ratio > 0.4 and dist > 2.5 and dist < 9.0 and (marks.has(foe) or foe.hp < foe.max_hp * 0.6):
		return c.cast("E", foe.global_position)
	var finish: bool = dist > 3.5 and dist <= 12.0 and foe.hp < foe.max_hp * 0.35
	var hurt: bool = hp_ratio < 0.35 and dist > 3.0 and dist < 12.0 and _covered(foe)
	if (finish or hurt) and _nearest_foe(3.0) == null and c.can_cast("W"):
		return c.cast("W", foe.global_position)
	return false


func _bot_cannon(ai, foe, hp_ratio: float) -> bool:
	var close = _nearest_foe(3.0)
	if planted():
		if foe != null and _bot_last_call(ai, true):
			return true
		# Nothing left to stand still for, or in trouble: pull the spades up.
		var idle: bool = rounds <= 0 and (close != null or _nearest_foe(c.attack_range + 2.0) == null)
		return not aiming() and (idle or (close != null and hp_ratio < 0.3)) and c.cast("R", c.global_position)
	if foe != null and foe.is_champion:
		var dist := Game.flat_dist(c.global_position, foe.global_position)
		if c.can_cast("R") and dist > 6.0 and dist <= 20.0 and foe.hp < foe.max_hp * 0.55 and _nearest_foe(6.0) == null and hp_ratio > 0.25:
			return c.cast("R", foe.global_position)
		if _bot_last_call(ai, false):
			return true
		var reach: float = c.attack_range + c.radius + foe.radius
		if c.can_cast("E") and shells > 0 and dist > reach - 1.0 and dist <= reach + 2.0:
			return c.cast("E", foe.global_position)
	elif foe == null and _nearest_foe(14.0) == null and c.can_cast("W"):
		return c.cast("W", c.global_position)
	# Someone is on top of it: fold, unless it is safer to walk away.
	if close != null and hp_ratio > 0.3 and c.can_cast("W"):
		return c.cast("W", close.global_position)
	return false


## Fires Last Call when it would finish someone, when it goes through two, or
## (`always`, planted) at any Voyager in the line.
func _bot_last_call(ai, always: bool) -> bool:
	if not c.can_cast("Q"):
		return false
	var a: AbilityData = c.abilities["Q"]
	var at: Vector3 = ai._predict(a.num("aim"))
	if Game.flat_dist(c.global_position, at) > a.cast_range:
		return false
	var dir := AbilityRunner.cast_direction(c, at)
	var amount := AbilityRunner.scaled_damage(c, a)
	var caught := 0
	var kills := false
	for u in Game.visible_enemies_of(c.team):
		if not u.is_champion:
			continue
		var off: Vector3 = u.global_position - c.global_position
		var along := off.dot(dir)
		if along < 0.0 or along > a.cast_range or absf(off.dot(Vector3(dir.z, 0.0, -dir.x))) > a.width * 0.5 + u.radius:
			continue
		caught += 1
		var share: float = 1.0 + a.num("missing") * (1.0 - u.hp / u.max_hp)
		kills = kills or u.hp + u.shield - u.preview_damage(amount * share, c, Unit.DMG_KINETIC) <= u.max_hp * a.num("execute")
	var poke: bool = ai.enemy.is_champion and c.mana > c.max_mana * 0.6 and caught > 0
	return (kills or caught >= 2 or poke or (always and caught > 0)) and c.cast("Q", at)


## Last Call from the press until it fires: the line it will take, seen by both
## teams.
class LastCall extends KitZone:
	var ability: AbilityData


	func aim(owner: Champion, a: AbilityData, toward: Vector3) -> void:
		ability = a
		kind = "last_call"
		dir = toward
		radius = a.cast_range * 0.5
		always_seen = true
		info = {"w": a.width, "l": a.cast_range}
		place(owner, owner.global_position + toward * radius, a.num("aim"))


	func simulate(_delta: float) -> void:
		if not is_instance_valid(caster) or AbilityRunner.windup_broken(caster) or caster.is_frightened() or caster.is_taunted():
			finish()
			return
		caster.rotation.y = atan2(dir.x, dir.z)
		if left > 0.0:
			return
		var shot := Skillshot.new()
		shot.setup(caster, dir, AbilityRunner.scaled_damage(caster, ability), ability.speed, ability.cast_range, ability.width, ability)
		shot.fx_style = "hoo_ahn:CQ"
		caster.get_parent().add_child(shot)
		shot.global_position = Vector3(caster.global_position.x, 0.9, caster.global_position.z)
		kit().moment("fire", "CQ", caster, Vector3.INF, {"px": dir.x, "pz": dir.z, "r": ability.cast_range})


	func present(_delta: float) -> void:
		if not AbilityFx.enabled():
			return
		var fx: FxKit = FxKit.script_for(FxCatalog.recipe("hoo_ahn:CQ", "", self))
		if fx != null and fx.has_method("show_line"):
			fx.show_line(self)
		SkinKit.painting = null
