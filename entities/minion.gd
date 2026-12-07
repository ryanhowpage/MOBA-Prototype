class_name Minion
extends Unit
## Lane minion. Walks toward the enemy core and fights whatever is closest,
## preferring minions over champions, unless an enemy champion has just
## attacked one of its allied champions nearby. On a map with several lanes
## it follows its lane's path (`lane`); it never fights jungle monsters.
## It stays in its lane: it won't pick or keep a target more than
## `leash_margin` past the lane's edge, gives up a chase after `chase_limit`
## meters, and always walks toward a point on the lane just ahead of where it
## stands, so after a fight or a knockback it heads straight back to the lane.

var kind := "melee"
var lane_dir := 1.0
var lane_z := 0.0
var acquire_range := 6.0
## The lane it walks (map/lane.gd). Null on the old straight lane, where it
## simply walks along X.
var lane = null
## Spawned behind a fallen enemy gate: tougher and harder hitting.
var is_super := false
## Spawned under the Reinforced Wave team buff.
var is_reinforced := false
## How far past its lane's edge it will fight, in meters. Structures and the
## bases at either end of the lane are exempt.
var leash_margin := 3.0
## How far it follows one target before giving up, in meters from where the
## chase started (it still finishes a target already in attack range).
var chase_limit := 9.0
## After giving up a chase it ignores targets out of attack range this long,
## so it walks back to the lane instead of turning around at once.
var regroup_time := 1.5
## How far ahead along the lane it aims while walking, in meters.
const LANE_LOOKAHEAD := 4.0
var _retarget_time := 0.0
var _chase_from = null          ## Vector3 where the current chase began, or null.
var _regroup_left := 0.0

## Unit collision between minions: overlapping minions (any team) push each
## other apart so a wave spreads out instead of stacking in one spot. Each
## frame a minion moves itself half the overlap with every minion it touches
## (the other one does its half), eased in by SPREAD_RATE so crowds settle
## smoothly instead of jittering, and never into a rock or past a lane wall.
## SPREAD_FILL lets bodies overlap a little, so a melee crowd can still close
## on its target.
const SPREAD_FILL := 0.9
const SPREAD_RATE := 10.0
## Most a minion is shoved per second by crowding, in meters.
const SPREAD_MAX_SPEED := 4.0
## Grid cell size for the crowd lookup, in meters (larger than any minion pair).
const SPREAD_CELL := 2.0
static var _grid := {}
static var _grid_frame := -1


func configure(k: String, t: int) -> void:
	kind = k
	team = t
	lane_dir = 1.0 if t == Game.TEAM_BLUE else -1.0
	sight_radius = 7.0
	unit_name = k.capitalize() + " minion"
	match k:
		"melee":
			max_hp = 455.0
			attack_damage = 12.0
			attack_range = 0.4
			attack_speed = 1.25
			projectile_speed = 0.0
			move_speed = 3.2
			radius = 0.45
			gold_value = 21
			xp_value = 60
		"caster":
			max_hp = 290.0
			attack_damage = 23.0
			attack_range = 4.5
			attack_speed = 0.67
			projectile_speed = 14.0
			move_speed = 3.2
			radius = 0.4
			attack_damage_type = DMG_ENERGY
			gold_value = 14
			xp_value = 30
		"cannon":
			max_hp = 900.0
			armor = 15.0
			energy_resist = 15.0
			attack_damage = 40.0
			attack_range = 5.5
			attack_speed = 0.7
			projectile_speed = 12.0
			move_speed = 3.2
			radius = 0.6
			gold_value = 60
			xp_value = 90
	hp = max_hp
	bar_width = 0.9 if k != "cannon" else 1.2
	bar_height_offset = radius * 3.0 + 0.4


## Puts the minion on `l`, walking from its own team's end. Call after configure().
func set_lane(l) -> void:
	lane = l


## Makes this a super minion (`hp_mult` health, `dmg_mult` damage).
func make_super(hp_mult: float, dmg_mult: float) -> void:
	is_super = true
	max_hp *= hp_mult
	hp = max_hp
	attack_damage *= dmg_mult
	unit_name = "Super " + unit_name.to_lower()
	gold_value = int(gold_value * 1.5)


## Reinforced Wave team buff: tougher and harder-hitting, and a touch larger
## so the wave reads as reinforced. Call before the minion enters the tree.
func reinforce(hp_mult: float, dmg_mult: float) -> void:
	is_reinforced = true
	max_hp *= hp_mult
	hp = max_hp
	attack_damage *= dmg_mult
	radius *= 1.12


func _build_visual() -> void:
	# Model per kind (bulwark, lancet, siege crawler): see visuals/npc_models.gd.
	var model := NpcModels.lane_creep(kind, team_color)
	model.scale = Vector3.ONE * radius
	add_child(model)


# Visual only: spark on each hit, a burst on death (see visuals/npc_fx.gd).
func _on_damaged(_amount: float, _source) -> void:
	NpcFx.hit(get_parent(), global_position, team_color, radius)


func _on_death(killer) -> void:
	# Online clients learn of the death from this event (their puppets
	# never die): FxDirector.play draws it, core/audio.gd sounds it.
	Game.emit_fx("creep_died", self, global_position, {"kind": kind, "radius": radius})
	show_death()
	super(killer)


## The attack fires: offline the model strikes here; online the server's
## "attack" event calls play_strike() (FxDirector.play).
func _release_attack(t) -> void:
	super(t)
	play_strike()


## Visual only: the model's strike (melee lunge, caster cast, cannon recoil).
func play_strike() -> void:
	var a := CreepAnim.of(self)
	if a != null:
		a.strike()


var _death_shown := false


## Visual only: the death burst, and the model collapsing where it fell
## (it outlives the unit for a moment). Shown once.
func show_death() -> void:
	if _death_shown or not Game.presentation:
		return
	_death_shown = true
	var world := get_parent()
	NpcFx.death(world, global_position, kind, team_color, radius)
	var a := CreepAnim.of(self)
	if a != null and world != null and is_visible_in_tree():
		a.die_in(world)


func _simulate(delta: float) -> void:
	super._simulate(delta)
	if alive and not knocked and delta > 0.0:
		_spread_from_crowd(delta)


## Pushes this minion out of any minion it overlaps (see SPREAD_FILL).
func _spread_from_crowd(delta: float) -> void:
	_refresh_grid()
	var p := global_position
	var cx := floori(p.x / SPREAD_CELL)
	var cz := floori(p.z / SPREAD_CELL)
	var push := Vector2.ZERO
	for gx in range(cx - 1, cx + 2):
		for gz in range(cz - 1, cz + 2):
			var cell = _grid.get(Vector2i(gx, gz))
			if cell == null:
				continue
			for o in cell:
				if o == self or not is_instance_valid(o) or not o.alive:
					continue
				var op: Vector3 = o.global_position
				var d := Vector2(p.x - op.x, p.z - op.z)
				var want: float = (radius + o.radius) * SPREAD_FILL
				var dl := d.length()
				if dl >= want:
					continue
				var n: Vector2
				if dl > 0.001:
					n = d / dl
				else:
					# Exactly on top of each other: split along a fixed
					# direction picked from the pair's ids, opposite for each.
					var ang := float((get_instance_id() ^ o.get_instance_id()) % 628) * 0.01
					n = Vector2(cos(ang), sin(ang))
					if get_instance_id() < o.get_instance_id():
						n = -n
				push += n * (want - dl) * 0.5
	if push == Vector2.ZERO:
		return
	push *= minf(1.0, SPREAD_RATE * delta)
	var cap := SPREAD_MAX_SPEED * delta
	if push.length() > cap:
		push = push.normalized() * cap
	var to := Vector3(p.x + push.x, p.y, p.z + push.y)
	global_position = Game.slide_past_rocks(p, to, radius)


## Buckets every live minion by SPREAD_CELL square, once per frame.
static func _refresh_grid() -> void:
	var f := Engine.get_process_frames()
	if f == _grid_frame:
		return
	_grid_frame = f
	_grid.clear()
	for u in Game.units:
		if is_instance_valid(u) and u is Minion and u.alive and not u.puppet:
			var k := Vector2i(floori(u.global_position.x / SPREAD_CELL), floori(u.global_position.z / SPREAD_CELL))
			var cell = _grid.get(k)
			if cell == null:
				_grid[k] = [u]
			else:
				cell.append(u)


func _think(delta: float) -> void:
	_regroup_left = maxf(0.0, _regroup_left - delta)
	if attack_target != null and is_instance_valid(attack_target) and not _may_fight(attack_target):
		# Leashed: drop the target and head back to the lane for a moment.
		attack_target = null
		_chase_from = null
		_regroup_left = regroup_time
	_retarget_time -= delta
	if _retarget_time <= 0.0:
		_retarget_time = 0.4
		var picked = _pick_target()
		if picked != attack_target:
			_chase_from = null
		attack_target = picked
	if attack_target == null:
		_chase_from = null
		if lane != null:
			move_target = _lane_walk_point()
		else:
			move_target = Vector3(global_position.x + lane_dir * 4.0, 0.0, lane_z)
	elif _chase_from == null:
		_chase_from = global_position


## Whether it may go on fighting (or start fighting) `e` without leaving
## its lane: `e` stands within the leash, the chase hasn't run past
## `chase_limit`, and the minion itself hasn't been pushed out of the lane.
## A target already in attack range is always fine while the minion is in
## its lane, and structures are always fine (some stand off the lane's ends).
func _may_fight(e) -> bool:
	if lane == null or e.is_structure:
		return true
	var leash: float = lane.width * 0.5 + leash_margin
	if _lane_offset(global_position) > leash:
		return false
	if in_attack_range(e):
		return true
	if _regroup_left > 0.0:
		return false
	if _lane_offset(e.global_position) > leash:
		return false
	if _chase_from != null and e == attack_target and Game.flat_dist(global_position, _chase_from) > chase_limit:
		return false
	return true


## Distance from `p` to its lane's center line, or 0 in the bases at either
## end of the lane (minions walk off the lane's end to reach the core).
func _lane_offset(p: Vector3) -> float:
	var s: float = lane.progress(p)
	if s <= 0.01 or s >= lane.length() - 0.01:
		return 0.0
	return lane.distance_to(p)


## Where to walk next: a point on the lane a little ahead of the closest lane
## point, shifted sideways by lane_z. The further off the lane it stands, the
## shorter the look-ahead, so it walks back to the lane almost square-on
## instead of cutting through the jungle toward a far waypoint. Past the
## lane's end it aims a little beyond it so the wave keeps walking into the base.
func _lane_walk_point() -> Vector3:
	var end: float = lane.length()
	var ts: float = lane.team_progress(team, global_position)
	var off: float = lane.distance_to(global_position)
	var ahead := clampf(LANE_LOOKAHEAD - off, 1.0, LANE_LOOKAHEAD)
	if ts + ahead >= end:
		var d: Vector3 = lane.team_dir(team, end)
		var last: Vector3 = lane.team_point(team, end)
		return last + d * 6.0 + lane.normal_at(lane.progress(last)) * lane_z
	var target: Vector3 = lane.team_point(team, ts + ahead)
	return target + lane.normal_at(lane.progress(target)) * lane_z


func _pick_target():
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_near(team, global_position, acquire_range):
		if e.is_ward or e.is_monster or e is ShelterDome:
			continue
		var d: float = Game.flat_dist(global_position, e.global_position)
		if d > acquire_range + e.radius:
			continue
		if not _may_fight(e):
			continue
		var score := d
		if e.is_champion or e.is_pet:
			if e.call_for_help_time > 0.0 and _ally_champion_near(e.global_position):
				score -= 100.0
			else:
				score += 50.0
		elif e.is_structure:
			score += 20.0
		if e == attack_target:
			score -= 1.0
		if score < best_score:
			best_score = score
			best = e
	return best


func _ally_champion_near(p: Vector3) -> bool:
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == team:
			if Game.flat_dist(u.global_position, p) <= 9.0:
				return true
	return false


## Optional practice aid: the health bar turns white when the player's next
## auto-attack would kill it. Off unless Game.last_hit_helper is on.
func _bar_color() -> Color:
	var p = Game.player
	if Game.last_hit_helper and p != null and is_instance_valid(p) and p.team != team:
		if hp <= p.damage_after_resist(p.attack_damage + p.bonus_next_attack, self, p.attack_damage_type):
			return Color(1, 1, 1)
	return team_color.lightened(0.15)
