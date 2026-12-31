class_name Skillshot
extends Node3D
## A straight projectile that hits the first enemy minion or champion in its
## path, applying its ability's stun or slow. Structures are ignored. A hook
## also pulls the enemy it hits toward the caster (with pull_meet, both meet in
## the middle). A grapple flies past
## minions; the first enemy champion it hits pulls the caster to it, and a
## miss refunds half its item cooldown. With `pierce` it keeps going and hits
## every enemy in its path once. A hook with a leash (Safety Tether) also
## leashes the enemy it pulls. A hook with hook_terrain that reaches a wall
## first pulls the caster to the wall instead (Salvor's Tow Line). A pin shot (Momentum Shot) stuns the first
## enemy it hits, flies on pin_distance meters, and if it reaches a second
## enemy or a wall there, stuns both for longer. A wave (Ion Storm) is a flat
## front `width` meters across: it always pierces, and hits whoever its front
## line passes over, not just a circle around its middle.

## Half the depth of a wave's front, in meters (how thick the line that hits is).
const WAVE_DEPTH := 0.6

## Every live shot (server and offline), for bots.
static var live: Array = []

var caster = null
var team := 0
var dir := Vector3.FORWARD
var damage := 0.0
var speed := 20.0
var max_range := 8.0
var width := 0.6
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key). Worked out from the caster
## and ability when left empty; online clients get it from the server.
var fx_style := ""
var _traveled := 0.0
## Online clients draw the shot flying its full range; the server decides hits.
var visual_only := false
## Enemies already hit (pierce only).
var _snag_owner: WeakRef
var _snag_serial := -1
var _shark_life := -1
var _hit := {}
## Pin shot: the first enemy hit, and how far the shot still flies after it.
var _pinned = null
var _pin_left := 0.0
## Starline: the first ally it passed through has been shielded.
var _shielded_ally := false
## Several shots from one cast (Peck Swarm) share this: enemy -> hits so far.
var shared_hits = null
## Already turned around once by a Mirror Plate (it can't bounce forever).
var _reflected := false
## Looks only. How many enemies it can hit (EVERY: all in its way), and
## whether a talent lets it fly through them, which gives it a look of its
## own (PierceFx). Online clients get both from the server.
const EVERY := 99
var hits := 1
var talent_pierce := false
var voyager_targets_only := false
var _fetch_partner: WeakRef


func setup(c, d: Vector3, dmg: float, spd: float, rng: float, w: float, ab: AbilityData = null) -> void:
	ability = ab
	if c is Champion and c.shark_kit() != null and ab != null and ab.kind in ["javelin_of_jarvis", "blood_trail"]:
		_shark_life = c.shark_kit().life
	caster = c
	team = c.team
	dir = d
	damage = dmg
	speed = spd
	max_range = rng
	width = w
	if ab != null:
		hits = EVERY if ab.pierce or ab.kind == "wave" else maxi(ab.max_hits, 1)
		# Double Snag grants another recast, not another impact.
		if ab.kind == "snag":
			hits = 1
		voyager_targets_only = ab.kind in ["grapple", "hitch_chain", "blood_trail"] or ab.hook_lunge > 0.0
		talent_pierce = hits > 1 and _pierces_by_talent(c, ab)
	if ab != null and ab.display_name == "Winch Line":
		var ally = LoreBondsA.fetch_target(c)
		if ally != null:
			_fetch_partner = weakref(ally)


## True if `ab` hits more enemies than it does without `c`'s talents.
static func _pierces_by_talent(c, ab: AbilityData) -> bool:
	if not c is Champion:
		return false
	var base: AbilityData = c.base_abilities.get(ab.key)
	return base != null and base.display_name == ab.display_name and base.kind != "wave" and not base.pierce \
			and (ab.pierce or ab.max_hits > maxi(base.max_hits, 1))


## Online: the server's shot is over at `spot` (it hit someone, or a wall
## stopped it), so this copy stops there too instead of flying on.
func end_at(spot: Vector3) -> void:
	var left := Vector3(spot.x - global_position.x, 0.0, spot.z - global_position.z).dot(dir)
	if left <= 0.05:
		queue_free()
	else:
		max_range = _traveled + left


func _exit_tree() -> void:
	live.erase(self)
	if _snag_owner != null:
		var owner_c = _snag_owner.get_ref()
		if owner_c != null and owner_c.hawser != null and owner_c.hawser.shot_serial == _snag_serial and owner_c.hawser.snag_in_flight:
			owner_c.hawser.end_snag(owner_c)


func _ready() -> void:
	if not visual_only:
		live.append(self)
	if not visual_only and ability != null and ability.kind == "snag" and caster is Champion and caster.hawser != null:
		_snag_owner = weakref(caster)
		_snag_serial = caster.hawser.shot_serial
	rotation.y = atan2(dir.x, dir.z)
	if fx_style == "":
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		# Once the caster has placed it (right after add_child).
		_dress.call_deferred()


func _dress() -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		AbilityFx.dress_shot(self)


func _process(delta: float) -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = global_position
	_advance_shot(delta)
	AirlockKit.effect_origin = previous


func _advance_shot(delta: float) -> void:
	var step := speed * delta
	var before := global_position
	var hitch := ability != null and ability.kind == "hitch_chain"
	var shark_shot := ability != null and ability.kind in ["blood_trail", "javelin_of_jarvis"]
	var snag := ability != null and ability.kind == "snag"
	var dual_hook := ability != null and ability.hook_lunge > 0.0
	var splitter := ability != null and ability.kind == "splitter"
	var pin_down := ability != null and ability.kind == "pin_down"
	var candidates: Array = []
	var strict_range := ability != null and ability.strict_shot_range
	var pin_shot := ability != null and ability.kind == "pin_shot" and _pinned == null
	var fetch_ally = _fetch_partner.get_ref() if _fetch_partner != null else null
	var fetching: bool = is_instance_valid(fetch_ally) and fetch_ally.alive
	if _pinned != null:
		step = minf(step, _pin_left)
	elif visual_only or splitter or hitch or snag or dual_hook or pin_down or pin_shot or strict_range or fetching:
		step = minf(step, max_range - _traveled)
	var end := before + dir * step
	var clipped := AirlockKit.clip(before, end)
	var hit_door := not clipped.is_equal_approx(end)
	if hit_door:
		step = before.distance_to(clipped)
	# Pinned travel checks contacts later, after shields and barriers.
	var sweep := splitter or hitch or snag or dual_hook or pin_down or pin_shot or fetching or shark_shot
	if not visual_only and (_pinned == null or sweep):
		candidates = Game.enemies_of(team)
		# Sail Shot (Vela): falloff goes by order along the shot, so enemies
		# touched in the same frame are taken nearest first.
		if ability != null and ability.pierce_falloff > 0.0 and candidates.size() > 1:
			var from := before
			var d := dir
			candidates.sort_custom(func(a, b): return (a.global_position - from).dot(d) < (b.global_position - from).dot(d))
		if fetching:
			candidates.append(fetch_ally)
		if shark_shot:
			var origin := before - dir * _traveled
			candidates = candidates.filter(func(u): return u.is_proc_target() and Game.flat_dist(origin, u.global_position) <= max_range)
		if sweep:
			step = _sweep_contacts(candidates, before, step, dual_hook or hitch or ability.kind == "blood_trail", pin_down and ability.pierce)
	global_position += dir * step
	_traveled += step
	# An enemy Scaffold Wall or Dry Dock ring stops it.
	if not Construct.barriers.is_empty() and Construct.blocks(team, before, global_position, visual_only):
		Construct.spark_at(global_position, Game.team_color(team))
		_stop_flight()
		return
	if not KitZone.active.is_empty() and KitZone.shot_stopped(team, before, global_position, damage, visual_only):
		Construct.spark_at(global_position, Game.team_color(team))
		_stop_flight()
		return
	# An enemy Oort's orbiting shard stops it (and breaks).
	if not OrbitBelt.belts.is_empty() and OrbitBelt.blocks(team, before, global_position, width * 0.5, visual_only):
		_stop_flight()
		return
	if not visual_only and ability != null and ability.display_name == "Tow Line" and LoreBondsB.tow_friend(self, before, global_position):
		_done()
		return
	if not visual_only and ability != null and ability.ally_pass_shield > 0.0 and not _shielded_ally:
		_try_ally_shield()
	if _pinned != null:
		if hit_door:
			_pin(_pinned, null)
			return
		_pin_step(before, step)
		return
	for e in candidates:
		if e.is_structure or e.is_ward:
			continue
		# The Javelin of Jarvis never sticks in a Shelter Dome or similar.
		if shark_shot and not e.is_proc_target():
			continue
		if ability != null and ability.kind == "grapple" and not e.is_champion:
			continue
		if _hit.has(e):
			continue
		var touched: bool
		if strict_range:
			var origin := global_position - dir * _traveled
			if Game.flat_dist(origin, e.global_position) > max_range:
				continue
			touched = AbilityRunner._seg_dist(before, global_position, e.global_position) <= width * 0.5 + e.radius
		else:
			touched = _touches(e)
		if fetching and e == fetch_ally:
			if LoreBondsA.fetch_contact(self, e):
				_done()
				return
			continue
		if sweep or touched:
			# Fade (Mirage): shots pass through a ghosted Voyager.
			if e.get("ghost_time") != null and e.ghost_time > 0.0:
				continue
			# Mirror Plate (Albedo): the shot turns around as theirs.
			if e.get("reflect_time") != null and e.reflect_time > 0.0 and not _reflected:
				_reflect(e)
				return
			if ability != null and ability.display_name == "Sail Shot" and before != global_position:
				var contact := Geometry3D.get_closest_point_to_segment(e.global_position, before, global_position)
				LoreBondsA.pass_mirror(self, before, contact)
			var dmg := damage
			# Sail Shot (Vela): each enemy after the first takes less, to a floor.
			if ability != null and ability.pierce_falloff > 0.0 and not _hit.is_empty():
				dmg *= maxf(ability.pierce_min_share, 1.0 - ability.pierce_falloff * _hit.size())
			if shared_hits is Dictionary:
				if shared_hits.has(e) and ability != null:
					dmg *= ability.extra_shot_share
				shared_hits[e] = int(shared_hits.get(e, 0)) + 1
			var landed := true
			if shark_shot and _shark_owner_valid():
				caster.shark_kit().shot_hit(caster, e, ability, dmg, global_position)
			elif snag and _snag_owner != null and is_instance_valid(caster) and _snag_owner.get_ref() == caster and caster.hawser.shot_serial == _snag_serial:
				caster.hawser.snag_hit(caster, e, _traveled, dmg, ability)
			else:
				landed = AbilityRunner.hit(caster, e, dmg, ability)
			if landed and hitch and is_instance_valid(caster) and caster is Champion and caster.coupler != null:
				CouplerKit.hitch(caster, e)
			var can_proc: bool = landed and e.is_proc_target()
			if can_proc:
				if ability != null and ability.wall_speedup > 0.0 and e.is_champion and caster != null and is_instance_valid(caster):
					caster.set("wall_speedup", ability.wall_speedup)
				if ability != null and ability.kind == "hook" and e.alive:
					AbilityRunner.pull(caster, e, ability)
					AbilityRunner.leash(caster, e, ability)
				if ability != null and ability.kind == "pin_down":
					StrafeKit.pin(caster, e, ability, dir)
				if ability != null and ability.kind == "pin_shot":
					_pinned = e
					# Measure follow-through from the victim along the shot line.
					# First contact is at the near edge of their collision radius.
					_pin_left = ability.pin_distance + (e.global_position - global_position).dot(dir)
					if _pin_left <= 0.0 or not e.alive:
						_done()
					return
				if ability != null and ability.kind == "grapple" and e.alive:
					AbilityRunner.grapple_to(caster, e, ability)
				if ability != null and ability.refund_per_extra_hit > 0.0 and _hit.values().has(true) and is_instance_valid(caster) and caster.has_method("refund_cooldown_share"):
					caster.refund_cooldown_share(ability, ability.refund_per_extra_hit)
			_hit[e] = can_proc
			if landed and is_instance_valid(caster) and caster is Champion and caster.kit != null:
				caster.kit.shot_hit(self, e)
			if snag or ability == null or (not (ability.pierce or ability.kind == "wave") and (ability.max_hits <= 1 or _hit.size() >= ability.max_hits)):
				_done()
				return
	if not visual_only:
		LoreBondsA.pass_mirror(self, before, global_position)
	if not visual_only and ability != null and ability.kind == "hook" and ability.hook_terrain \
			and _hits_wall(global_position, width * 0.5):
		AbilityRunner.pull_to_terrain(caster, global_position, dir, ability)
		_done()
		return
	if not visual_only and ability != null and "stops_at_walls" in ability.kit_flags and _hits_wall(global_position, 0.0):
		if is_instance_valid(caster) and caster is Champion and caster.kit != null:
			caster.kit.shot_hit(self, null)
		_done()
		return
	if hit_door or _traveled >= max_range:
		_stop_flight()


## Reached range or struck a barrier without another contact.
func _stop_flight() -> void:
	if not visual_only and ability != null and ability.kind == "javelin_of_jarvis" and _shark_owner_valid():
		caster.shark.stick(caster, null, global_position, ability.duration)
	if not visual_only and ability != null and ability.kind == "grapple" and _hit.is_empty() \
			and caster != null and is_instance_valid(caster) and caster.has_method("refund_active_cooldown"):
		caster.refund_active_cooldown(ability, 0.5)
	_done()


func _shark_owner_valid() -> bool:
	return not _reflected and is_instance_valid(caster) and caster is Champion and caster.shark_kit() != null and caster.alive and caster.shark_kit().life == _shark_life


## Order contacts by entry along this frame's segment. Hook lunges stop on
## the first Voyager; Pin Down stops on the first enemy unless it pierces.
func _sweep_contacts(candidates: Array, before: Vector3, step: float, voyagers_only: bool, pierce: bool) -> float:
	var contacts := []
	for e in candidates:
		if e.is_structure or e.is_ward or _hit.has(e) or (voyagers_only and not e.is_champion):
			continue
		if e.get("ghost_time") != null and e.ghost_time > 0.0:
			continue
		var offset := Vector3(e.global_position.x - before.x, 0.0, e.global_position.z - before.z)
		var along := offset.dot(dir)
		var reach: float = e.radius + width * 0.5
		var chord_squared := reach * reach - (offset - dir * along).length_squared()
		if chord_squared < 0.0:
			continue
		var half_chord := sqrt(chord_squared)
		var entry := maxf(0.0, along - half_chord)
		if along + half_chord >= 0.0 and entry <= step:
			contacts.append([entry, e])
	candidates.clear()
	contacts.sort_custom(func(a, b): return a[0] < b[0])
	for contact in contacts:
		candidates.append(contact[1])
		if not pierce:
			return contact[0]
	return step


## Frees the shot. Field Line (trail_duration) leaves the path it flew on
## the ground first.
func _done() -> void:
	if not visual_only and ability != null and ability.trail_duration > 0.0 and not is_queued_for_deletion():
		var here := Vector3(global_position.x, 0.0, global_position.z)
		AbilityRunner.shot_trail(caster, ability, here - dir * _traveled, here)
	queue_free()


## Mirror Plate: `e` reflects this shot. It flies back at whoever threw it
## (or straight back), as `e`'s own, with the same damage and effects, and
## this one ends. Uses up the plate.
func _reflect(e) -> void:
	e.reflect_time = 0.0
	var aim := -dir
	if caster != null and is_instance_valid(caster) and caster.alive:
		var to := Vector3(caster.global_position.x - e.global_position.x, 0.0, caster.global_position.z - e.global_position.z)
		if to.length() > 0.2:
			aim = to.normalized()
	var ab: AbilityData = null
	if ability != null:
		ab = ability.duplicate()
		ab.refund_on_hit = 0.0
		ab.refund_per_extra_hit = 0.0
		ab.wall_speedup = 0.0
		ab.ally_pass_shield = 0.0
		ab.shots = 1
	var back := Skillshot.new()
	back.setup(e, aim, damage, speed, maxf(max_range, 6.0), width, ab)
	back.fx_style = fx_style
	back._reflected = true
	back.talent_pierce = talent_pierce
	Game.world.add_child(back)
	back.global_position = Vector3(e.global_position.x, global_position.y, e.global_position.z) + aim * (e.radius + 0.3)
	var plate = e.get("reflect_ability")
	Game.emit_fx("ability_hit", e, null, {"ability": plate, "source": e, "reflected": true})
	queue_free()


## Starline: shields the first allied champion it passes through.
func _try_ally_shield() -> void:
	for u in Game.units:
		if u == caster or not (is_instance_valid(u) and u.alive and u.is_champion and u.team == team):
			continue
		if Game.flat_dist(global_position, u.global_position) <= width * 0.5 + u.radius:
			_shielded_ally = true
			var amt: float = AbilityRunner.ally_amount(caster, u, ability.ally_pass_shield)
			AbilityRunner._give_shield(u, amt, 2.5, caster)
			Game.emit_fx("shielded", u, null, {"ability": ability, "source": caster})
			return


## True if enemy `e` is under the shot: within a circle of the shot's
## half-width, or for a wave, along its flat front line.
func _touches(e) -> bool:
	if ability != null and ability.kind == "wave":
		var to := Vector3(e.global_position.x - global_position.x, 0.0, e.global_position.z - global_position.z)
		var along := to.dot(dir)
		var side := to - dir * along
		return absf(along) <= WAVE_DEPTH + e.radius and side.length() <= width * 0.5 + e.radius
	return Game.flat_dist(global_position, e.global_position) <= width * 0.5 + e.radius


## Momentum Shot after its first hit: flies on, and pins the first target
## if it reaches a second enemy or a wall within pin_distance.
func _pin_step(before: Vector3, step: float) -> void:
	_pin_left -= step
	var first = _pinned
	if not is_instance_valid(first) or not first.alive:
		queue_free()
		return
	for e in Game.enemies_of(team):
		if e == first or e.is_ward or not e.alive:
			continue
		if not e.is_proc_target() and not (ability.pin_on_towers and e is Tower):
			continue
		if AbilityRunner._seg_dist(before, global_position, e.global_position) <= width * 0.5 + e.radius:
			_pin(first, null if e.is_structure else e)
			return
	if _hits_wall(global_position, width * 0.5):
		_pin(first, null)
		return
	if _pin_left <= 0.0 or _traveled >= max_range + ability.pin_distance:
		queue_free()


## True if a shot at `p` of half-width `r` touches a lane wall, a rock or the
## edge of the map.
static func _hits_wall(p: Vector3, r: float) -> bool:
	var flat := Vector3(p.x, 0.0, p.z)
	var clamped: Vector3 = Game.clamp_to_map(flat)
	if Game.flat_dist(clamped, flat) > 0.01 or absf(p.x) >= Game.map_half.x - r or absf(p.z) >= Game.map_half.y - r:
		return true
	return Game.flat_dist(Game.push_out_of_rocks(flat, r, null, false), flat) > 0.01


func _pin(first, second) -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	for u in [first, second]:
		if u == null or not is_instance_valid(u) or not u.alive:
			continue
		u.apply_stun(ability.pin_stun)
		u.mark_cc(src, ability.pin_stun, true)
		Game.emit_fx("stunned", u, null, {"ability": ability, "source": src, "pinned": true})
	queue_free()
