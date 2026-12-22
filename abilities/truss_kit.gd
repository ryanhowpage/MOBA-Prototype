class_name TrussKit
extends RefCounted
## Truss, Field Engineer (Mage, Halcyon): a construction drone who builds a
## fighting position and is stronger standing in it.
##   P Dug In       ("dug_in" passive): bonus max health and NRG per own
##                  construct within the passive's radius (tick_dug_in).
##   Q Arc Turret   ("arc_turret"): an attackable TrussBuild turret.
##   W Blast Wall   ("blast_wall"): a Construct "blast" that blocks walking,
##                  dashes and blinks for everyone and stops the first
##                  skillshot from either team.
##   E Tripwire     ("tripwire"): a hidden TripwireMine with charges.
##   R Keystone     ("keystone"): a TrussBuild pylon with a field that slows
##                  enemies and powers up his constructs (tick_field,
##                  in_field).
## The server owns every timer; online clients draw turrets, pylons and mines
## from snapshots and walls from "cons" effects.

const KINDS := ["arc_turret", "blast_wall", "tripwire", "keystone"]


static func handles(kind: String) -> bool:
	return kind in KINDS


static func owns(c) -> bool:
	return c != null and c.get("data") != null and c.data.passive != null and c.data.passive.effect == "dug_in"


## A ground point for `a` toward `point`, no farther than its cast range.
static func _place_point(caster, a: AbilityData, point: Vector3, dir: Vector3) -> Vector3:
	var origin: Vector3 = caster.global_position
	var target := Vector3(point.x, 0.0, point.z)
	if Game.flat_dist(origin, target) > a.cast_range:
		target = origin + dir * a.cast_range
	target.y = 0.0
	return Game.clamp_near(origin, target)


static func execute(caster, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"arc_turret":
			_build_turret(caster, a, _place_point(caster, a, point, dir))
		"blast_wall":
			_raise_wall(caster, a, _place_point(caster, a, point, dir), dir)
		"tripwire":
			_throw_mine(caster, a, _place_point(caster, a, point, dir))
		"keystone":
			_drop_keystone(caster, a, _place_point(caster, a, point, dir))


# ------------------------------------------------------------ Q Arc Turret

static func _build_turret(caster, a: AbilityData, at: Vector3) -> void:
	var cap := a.max_builds if a.max_builds > 0 else 2
	var mine := TrussBuild.of(caster, "turret")
	while mine.size() >= cap:
		mine.pop_front()._end(null)
	var t := TrussBuild.new()
	t.configure(caster.team, "turret", a.build_hp)
	t.maker = caster
	t.ability = a
	# The turret sees as far as it shoots, so it can fire alone in fog.
	t.sight_radius = maxf(t.sight_radius, a.bolt_range)
	t.position = Game.world.to_local(Game.push_out_of_rocks(at, 0.55))
	Game.world.add_child(t)
	Game.emit_fx("truss_build", t, null, {"role": "turret", "ability": a, "source": caster})


## The build pulse: damage to enemies around the finished turret.
static func turret_pulse(t: TrussBuild) -> void:
	AirlockKit.at_origin(t.global_position, _pulse.bind(t))


static func _pulse(t: TrussBuild) -> void:
	var a := t.ability
	var src = t.maker if is_instance_valid(t.maker) else null
	if a == null or src == null:
		return
	var dmg := AbilityRunner.scaled_damage(src, a) * a.build_damage_mult
	for e in Game.enemies_of(t.team):
		if e.is_ward or not e.alive:
			continue
		if Game.flat_dist(e.global_position, t.global_position) <= a.radius + e.radius:
			AbilityRunner.hit(src, e, dmg * (a.tower_share if e.is_structure else 1.0), a)
	Game.emit_fx("truss_pulse", t, null, {"ability": a, "source": src, "r": a.radius})


## Bolt priority: the enemy Voyager that hit Truss within retaliate_window,
## then the nearest enemy Voyager, then the nearest enemy, all within
## bolt_range and seen by Truss's team. Jungle monsters only count while
## they are already fighting Truss's team (a turret never pulls a camp).
static func bolt_target(t: TrussBuild):
	var a := t.ability
	var reach := a.bolt_range if a != null else 6.0
	var src = t.maker if is_instance_valid(t.maker) else null
	var pos: Vector3 = t.global_position
	if src != null and src.alive and src.get("last_hit_by") != null and is_instance_valid(src.last_hit_by):
		var h = src.last_hit_by
		if h.alive and h.targetable and Game.match_time - src.last_hit_at <= (a.retaliate_window if a != null else 3.0) \
				and not AirlockKit.separated(pos, h.global_position) and Game.flat_dist(h.global_position, pos) <= reach + h.radius and Game.can_see(t.team, h):
			return h
	var best_champ = null
	var best_champ_d := INF
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_near(t.team, pos, reach):
		if e.is_ward or not e.alive or not e.targetable:
			continue
		if e.is_monster and not _fighting(e, t.team):
			continue
		var d: float = Game.flat_dist(e.global_position, pos) - e.radius
		if d > reach:
			continue
		if e.is_champion and d < best_champ_d:
			best_champ_d = d
			best_champ = e
		if d < best_d:
			best_d = d
			best = e
	return best_champ if best_champ != null else best


## True if monster `m` is attacking a unit of `team`.
static func _fighting(m, team: int) -> bool:
	var at = m.get("attack_target")
	return at != null and is_instance_valid(at) and at.team == team


static func fire_bolt(t: TrussBuild, target) -> void:
	var a := t.ability
	var src = t.maker if is_instance_valid(t.maker) else null
	if a == null or src == null or AirlockKit.clip(t.global_position, target.global_position) != target.global_position:
		return
	var dmg: float = (a.bolt_damage + a.bolt_ap_ratio * src.ability_power) * a.build_damage_mult
	if target.is_structure:
		dmg *= a.tower_share
	Game.emit_fx("truss_bolt", t, target.global_position, {"target": target, "ability": a, "source": src})
	var hit_a := a.duplicate()
	hit_a.slow_pct = 0.0
	hit_a.stun_duration = 0.0
	AirlockKit.at_origin(t.global_position, AbilityRunner.hit.bind(src, target, dmg, hit_a))


# ------------------------------------------------------------ W Blast Wall

static func _raise_wall(caster, a: AbilityData, at: Vector3, dir: Vector3) -> void:
	for old in Construct.of_kind("blast", caster):
		old._finish()
	var across := Vector3(-dir.z, 0.0, dir.x) * a.wall_length * 0.5
	var wall := Construct.new()
	wall.kind = "blast"
	wall.caster = caster
	wall.team = caster.team
	wall.ability = a
	wall.delay = 0.0 if in_field(caster, at) else a.delay
	wall.duration = a.duration
	wall.a = at - across
	wall.b = at + across
	Game.world.add_child(wall)


## The rise: enemies on the line take the damage and the slow (Hard Stop:
## a stun instead); every unit on it, allies and Truss too, is pushed to
## the nearer side.
static func wall_rise(wall: Construct) -> void:
	AirlockKit.at_origin((wall.a + wall.b) * 0.5, _wall_hits.bind(wall))


static func _wall_hits(wall: Construct) -> void:
	var a := wall.ability
	var src = wall.caster if (wall.caster != null and is_instance_valid(wall.caster)) else null
	if a == null:
		return
	var hit_a := a
	if a.stun_duration > 0.0:
		hit_a = a.duplicate()
		hit_a.slow_pct = 0.0
	var dmg := AbilityRunner.scaled_damage(src, a) if src != null else a.damage
	var line := wall.b - wall.a
	line.y = 0.0
	var normal := Vector3(-line.z, 0.0, line.x).normalized()
	for u in Game.units.duplicate():
		if not is_instance_valid(u) or not u.alive or u.is_structure or u.is_ward or u is TrussBuild:
			continue
		var p: Vector3 = u.global_position
		var reach: float = 0.5 + u.radius
		if wall.seg_dist(p) > reach or AirlockKit.blocked(null, u):
			continue
		if u.team != wall.team and u.targetable and src != null:
			AbilityRunner.hit(src, u, dmg, hit_a)
			if not is_instance_valid(u) or not u.alive:
				continue
		if u.move_speed > 0.0 and not u.in_stasis():
			var side := signf((p - wall.a).dot(normal))
			if side == 0.0:
				side = 1.0
			var off := (p - wall.a).dot(normal)
			var push := normal * side * (reach + 0.1 - absf(off))
			u.knock_to(p + push, 14.0, 1.0, u.team != wall.team)


# ------------------------------------------------------------ E Tripwire

static func _throw_mine(caster, a: AbilityData, at: Vector3) -> void:
	var cap := a.max_builds if a.max_builds > 0 else 3
	var mines := TripwireMine.of(caster)
	while mines.size() >= cap:
		mines.pop_front().die(null)
	at = Game.push_out_of_rocks(at, TripwireMine.PLACEMENT_RADIUS)
	var m := TripwireMine.new()
	m.setup(caster.team, caster, a, in_field(caster, at))
	m.position = Game.world.to_local(at)
	Game.world.add_child(m)
	Game.emit_fx("truss_mine", m, null, {"ability": a, "source": caster})


static func mine_blast(m: TripwireMine) -> void:
	AirlockKit.at_origin(m.global_position, _mine_hits.bind(m))


static func _mine_hits(m: TripwireMine) -> void:
	var a := m.ability
	var src = m.maker if is_instance_valid(m.maker) else null
	if a != null and src != null:
		var dmg := AbilityRunner.scaled_damage(src, a)
		for e in Game.enemies_of(m.team):
			if e.is_ward or e.is_structure or not e.alive:
				continue
			if Game.flat_dist(e.global_position, m.global_position) <= a.radius + e.radius:
				AbilityRunner.hit(src, e, dmg, a)
	Game.emit_fx("truss_mine_blast", null, m.global_position, {"ability": a, "source": src, "r": a.radius if a != null else 2.0, "team": m.team})
	m.die(null)


# ------------------------------------------------------------ R Keystone

static func _drop_keystone(caster, a: AbilityData, at: Vector3) -> void:
	for old in TrussBuild.of(caster, "pylon"):
		old._end(null)
	at = Game.push_out_of_rocks(at, 0.8)
	Game.emit_fx("truss_keystone", caster, at, {"ability": a, "source": caster, "delay": a.delay, "r": a.field_radius})
	var world_ref: WeakRef = weakref(Game.world)
	var caster_ref: WeakRef = weakref(caster)
	Game.world.get_tree().create_timer(maxf(a.delay, 0.01), false).timeout.connect(func():
		var w = world_ref.get_ref()
		var c = caster_ref.get_ref()
		if w == null or w != Game.world or Game.game_over or c == null:
			return
		var p := TrussBuild.new()
		p.configure(c.team, "pylon", a.build_hp, a.duration)
		p.maker = c
		p.ability = a
		p.position = w.to_local(Game.push_out_of_rocks(at, 0.8))
		w.add_child(p)
		AirlockKit.at_origin(p.global_position, _pylon_impact.bind(p, c, a))
		Game.emit_fx("truss_keystone_land", p, null, {"ability": a, "source": c, "r": a.radius}))


static func _pylon_impact(p: TrussBuild, caster, a: AbilityData) -> void:
	var dmg := AbilityRunner.scaled_damage(caster, a)
	for e in Game.enemies_of(caster.team):
		if not e.is_ward and e.alive and Game.flat_dist(e.global_position, p.global_position) <= a.radius + e.radius:
			AbilityRunner.hit(caster, e, dmg, a)


## Every 0.25 s while a pylon stands: slow enemies in its field. The slow
## counts as Truss's crowd control (bonds such as Forward Base, assists), but
## is only re-marked when it is about to lapse, so a stun isn't overwritten
## and CC stats aren't counted four times a second.
static func tick_field(p: TrussBuild) -> void:
	var a := p.ability
	if a == null or a.field_slow_pct <= 0.0:
		return
	var src = p.maker if p.maker != null and is_instance_valid(p.maker) else null
	for e in Game.enemies_of(p.team):
		if e.is_structure or e.is_ward or not e.alive:
			continue
		if not AirlockKit.separated(p.global_position, e.global_position) and Game.flat_dist(e.global_position, p.global_position) <= a.field_radius + e.radius:
			e.apply_slow(a.field_slow_pct, 0.35)
			if src != null and not (e.cc_was_stun and e.cc_until > Game.match_time):
				if e.cc_by != src or e.cc_until - Game.match_time < 0.2:
					e.mark_cc(src, 0.35, false)


## True if `pos` is inside a Keystone field that `who` built.
static func in_field(who, pos: Vector3) -> bool:
	if who == null:
		return false
	for b in TrussBuild.active:
		if is_instance_valid(b) and b.alive and b.role == "pylon" and b.maker == who and b.ability != null \
				and not AirlockKit.separated(b.global_position, pos) and Game.flat_dist(b.global_position, pos) <= b.ability.field_radius:
			return true
	return false


# ------------------------------------------------------------ P Dug In

## Stacks `c` gets right now: each own turret and Blast Wall within the
## passive's radius counts 1, a Keystone pylon 2; mines never count.
static func count_stacks(c) -> int:
	var p: PassiveData = c.data.passive
	var reach := p.radius
	var n := 0
	for b in TrussBuild.active:
		if is_instance_valid(b) and b.alive and b.maker == c and Game.flat_dist(b.global_position, c.global_position) <= reach:
			n += 2 if b.role == "pylon" else 1
	for w in Construct.of_kind("blast", c):
		if w._up and w.seg_dist(c.global_position) <= reach:
			n += 1
	return mini(n, int(c.passive_value("cap")))


## Four times a second. A stack that is lost lingers stack_duration seconds
## (walking past a construct doesn't flicker); stacks change max health and
## NRG through timed_stats, and a lost max health never kills.
static func tick_dug_in(c, delta: float) -> void:
	c.dug_in_check -= delta
	if c.dug_in_check > 0.0:
		return
	c.dug_in_check = 0.25
	var p: PassiveData = c.data.passive
	var now := count_stacks(c) if c.alive else 0
	var shown: int = c.passive_stacks
	if now >= shown:
		shown = now
		c.dug_in_hold_until = Game.match_time + p.stack_duration
	elif Game.match_time >= c.dug_in_hold_until or not c.alive:
		shown = now
		c.dug_in_hold_until = Game.match_time + p.stack_duration
	if c.passive_stacks > 0:
		# Keeps the generic stack timer (Champion._process) from clearing them.
		c.passive_stack_left = 1.0
	if shown == c.passive_stacks and (shown == 0 or c.dug_in_level == c.level) and (shown > 0 or not c.timed_stats.has("dug_in")):
		return
	c.dug_in_level = c.level
	var before: int = c.passive_stacks
	c.passive_stacks = shown
	c.passive_stack_left = 1.0 if shown > 0 else 0.0
	if shown <= 0:
		c.timed_stats.erase("dug_in")
	else:
		var lv := float(c.level - 1)
		c.timed_stats["dug_in"] = {"until": INF, "stats": {
			"max_hp": shown * (p.amount + p.amount_per_level * lv),
			"ability_power": shown * (p.stack_nrg + p.stack_nrg_per_level * lv)}}
	var hp_before: float = c.hp
	c.recalculate_stats()
	if c.alive and c.hp < 1.0 and hp_before >= 1.0:
		c.hp = 1.0
	if shown > before:
		Game.emit_fx("passive", c, null, {"effect": "dug_in", "n": shown})
