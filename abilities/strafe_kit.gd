class_name StrafeKit
extends RefCounted
## Twin Rhythm selects a gun on release. Each projectile keeps that selection
## until impact, even when a later shot overtakes it or the first is blocked.

static func owns(c) -> bool:
	return c != null and c.get("data") != null and c.data.passive != null and c.data.passive.effect == "twin_rhythm"


static func next_gun(c) -> String:
	if c.strafe_reload_until > Game.match_time or c.timed_stats.has("twin_overclock"):
		return "both"
	return c.strafe_next_gun


static func prepare_attack(c) -> void:
	c.strafe_gun = next_gun(c)
	if c.strafe_gun != "L":
		c.bonus_next_attack += c.attack_damage * c.passive_value("right_kin")
	if c.strafe_reload_until > Game.match_time:
		c.bonus_next_attack += c.attack_damage * c.abilities.Q.reload_ad_ratio
	c.strafe_reload_until = 0.0
	if c.strafe_gun != "both":
		c.strafe_next_gun = "L" if c.strafe_gun == "R" else "R"
	if c.strafe_camouflaged:
		c.strafe_camouflaged = false
		c.phase_until = 0.0
		c.stealthed = false
		c.reveal_radius = 0.0


static func grant_tally(c, count: int) -> void:
	var p: PassiveData = c.data.passive
	var old: int = c.strafe_tally
	c.strafe_tally = mini(old + count, p.tally_cap)
	if old == c.strafe_tally:
		return
	c.recalculate_stats()
	Game.emit_fx("passive", c, null, {"effect": "tally", "n": c.strafe_tally})
	if old < p.tally_unlock and c.strafe_tally >= p.tally_unlock:
		Game.emit_fx("passive", c, null, {"effect": "true_shot"})


static func landed(c, t, gun: String, true_shot: bool) -> void:
	if not is_instance_valid(t) or t.team == c.team:
		return
	var p: PassiveData = c.data.passive
	if c.timed_stats.has("hot_mags"):
		c.cooldowns.Q = maxf(0.0, c.cooldowns.Q - c.abilities.W.slide_refund)
	if t.counts_as_voyager():
		c.strafe_voyager_hit = Game.match_time
		if Game.match_time <= c.strafe_slide_end + p.tally_window and Game.match_time >= c.strafe_slide_ready:
			c.strafe_slide_ready = Game.match_time + c.passive_value("slide_tally_cd")
			grant_tally(c, 1)
	if t.alive and gun != "R":
		t.apply_shred(p.shred_pct, 1, int(c.passive_value("shred_max_stacks")), p.duration)
	if true_shot and t.alive and not t.is_structure and not t.is_ward:
		t.take_damage_as(p, p.tally_true * t.max_hp, c, Unit.DMG_TRUE)


static func takedown(c) -> void:
	grant_tally(c, c.data.passive.takedown_tally)
	if c.timed_stats.has("twin_overclock"):
		c.timed_stats["twin_overclock"]["until"] += c.abilities.R.takedown_extension


static func execute(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"slide_step":
			var distance := clampf(Game.flat_dist(c.global_position, point), 1.0, a.cast_range)
			c.start_dash(Game.clamp_near(c.global_position, c.global_position + dir * distance), a.speed,
				func(): c.strafe_slide_end = Game.match_time)
			c._attack_cooldown = 0.0
			c.strafe_reload_until = Game.match_time + a.duration
			if c.timed_stats.has("twin_overclock"):
				c.start_phase(c.abilities.R.slide_camo)
				c.strafe_camouflaged = true
		"hot_mags":
			c.add_timed_stats(a.kind, {"attack_speed_pct": a.attack_speed_pct}, a.duration)
		"twin_overclock":
			c.add_timed_stats(a.kind, {"attack_damage": a.gun_kin}, a.duration)


## Hot Mags: she shoots while she walks, on move and attack-move orders.
static func shoots_walking(c) -> bool:
	return c.timed_stats.has("hot_mags")


static func moving_target(c):
	if c.attack_move_dest != null:
		return _attack_move_target(c)
	var last = c.last_attack_target
	if is_instance_valid(last) and last.alive and last.targetable and last.team != c.team and Game.can_see(c.team, last) and c.in_attack_range(last):
		return last
	var best = null
	var nearest := INF
	for t in Game.visible_enemies_of(c.team):
		if not t.counts_as_voyager() or not c.in_attack_range(t):
			continue
		var dist := Game.flat_dist(c.global_position, t.global_position)
		if dist < nearest:
			best = t
			nearest = dist
	return best


## On an attack-move she shoots whatever it would pick (minions too), and stays
## on that target until it dies, hides or leaves range.
static func _attack_move_target(c):
	var pick = c._attack_move_pick
	if not (is_instance_valid(pick) and pick.alive and pick.targetable and pick.team != c.team and Game.can_see(c.team, pick) and c.in_attack_range(pick)):
		pick = c.attack_move_candidate()
		c._attack_move_pick = pick
	return pick


## Stop at the first wall along the knockback, including thin terrain.
static func knock_path(c, t, a: AbilityData, fallback: Vector3) -> Dictionary:
	var start: Vector3 = t.global_position
	var direction: Vector3 = start - c.global_position
	direction.y = 0.0
	direction = fallback if direction.is_zero_approx() else direction.normalized()
	var steps := maxi(1, ceili(a.pin_distance / maxf(t.radius * 0.5, 0.1)))
	var last := start
	for i in range(1, steps + 1):
		var at := start + direction * (a.pin_distance * i / steps)
		if Skillshot._hits_wall(at, t.radius):
			return {"dest": last, "wall": true}
		last = at
	return {"dest": last, "wall": false}


static func pin(c, t, a: AbilityData, dir: Vector3) -> void:
	if not is_instance_valid(c) or not t.alive or t.is_structure or t.is_ward or t.in_stasis():
		return
	var path := knock_path(c, t, a, dir)
	t.knock_to(path.dest, a.speed)
	if path.wall and t.cc_immune_time <= 0.0:
		t.apply_stun(a.pin_stun)
		t.mark_cc(c, a.pin_stun, true)
		Game.emit_fx("stunned", t, null, {"ability": a, "source": c, "pinned": true})
		if owns(c) and Game.match_time >= c.strafe_pin_ready:
			c.strafe_pin_ready = Game.match_time + c.data.passive.pin_tally_cd
			grant_tally(c, 1)
