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

## Released basic attacks used to predict last-hit timing.
var incoming_attacks: Array[Projectile] = []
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
## Which model it wears (NpcModels.CREEP_LOOKS): later waves come out in
## heavier armor (look_at_time), super minions in their own. Looks only: no
## number of the minion depends on it. Set it before it enters the tree.
var look := 0
const SUPER_LOOK := 3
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

## Unit collision: overlapping minions (any team) push each other apart so
## a wave spreads out instead of stacking in one spot, and minions and
## Voyagers bump each other too. Each frame a unit moves itself its share of
## the overlap with every unit it touches: half between two minions, and
## between a minion and a Voyager the minion yields VOYAGER_SHARE's
## complement, so a Voyager can shoulder through a wave (slowed) instead of
## being walled in. Pushes are eased in by SPREAD_RATE so crowds settle
## smoothly instead of jittering, capped at SPREAD_MAX_SPEED, and never go
## into a rock or past a lane wall. SPREAD_FILL lets bodies overlap a little,
## so a melee crowd can still close on its target.
const SPREAD_FILL := 0.9
const SPREAD_RATE := 20.0
## Most a unit is shoved per second by crowding, in meters.
const SPREAD_MAX_SPEED := 4.0
## A Voyager's share of the overlap with a minion (the minion takes the rest).
const VOYAGER_SHARE := 0.3
## Grid cell size for the crowd lookup, in meters (larger than any pair).
const SPREAD_CELL := 2.0
static var _grid := {}
static var _grid_frame := -1
## True while the C++ kernel holds this frame's crowd instead of _grid.
static var _grid_native := false
## Voyagers that collide with minions this frame (see collides_with_minions).
static var _voyagers: Array = []


var druid_spawn_owner = null
var druid_spawn_maturity := 0.0
var druid_claim_owner = null
var druid_claim_until := 0.0
var druid_tended_until := 0.0
var druid_tended_speed := 0.0
## Brood Shift passive: less damage from Voyagers until druid_guard_until.
var druid_guard_until := 0.0
var druid_guard_pct := 0.0
var druid_buff_until := 0.0
var druid_buff_hp := 0.0
var druid_buff_kin := 0.0
var druid_buff_as := 0.0
var druid_claim_hp := 0.0
var druid_claim_kin := 0.0
var druid_iron_herd := false
var druid_hornet_sting := false
var druid_focus_target = null
var druid_focus_until := 0.0
var druid_focus_bonus := 0.0
var druid_trample := false
var druid_trample_slow := 0.0
var druid_focus_speed := 0.0
var druid_splash_pct := 0.0
var druid_splash_radius := 0.0
var druid_damage_cut := 0.0
var druid_sting_slow := 0.0

func druid_buff(c) -> void:
	var w: AbilityData = c.abilities.W
	if kind == "cannon":
		var maturity := DroneDruidKit.maturity(c)
		var base_hp := (max_hp - druid_claim_hp) / (1.0 + druid_spawn_maturity)
		var base_kin := (attack_damage - druid_claim_kin) / (1.0 + druid_spawn_maturity)
		var bonus := maxf(0.0, maturity - druid_spawn_maturity)
		_set_druid_claim_stats(base_hp * (bonus + float(w.brood_health_pct)), base_kin * bonus)
		druid_claim_owner = c
		druid_claim_until = Game.match_time + w.buff_duration
		return
	druid_buff_until = Game.match_time + w.duration
	if kind == "melee":
		var extra_hp := w.brood_hp + w.brood_hp_ratio * float(c.ability_power)
		max_hp += extra_hp - druid_buff_hp
		hp = clampf(hp + maxf(0.0, extra_hp - druid_buff_hp), 0.0, max_hp)
		druid_buff_hp = extra_hp
		druid_buff_kin = w.brood_kin + w.brood_kin_ratio * c.ability_power
		druid_iron_herd = w.damage_cut_pct > 0.0
		druid_damage_cut = w.damage_cut_pct
	else:
		druid_buff_as = w.brood_as_pct
		druid_buff_kin = w.brood_kin + w.brood_kin_ratio * c.ability_power
		druid_hornet_sting = w.brood_sting
		druid_sting_slow = w.slow_pct

func _set_druid_claim_stats(extra_hp: float, extra_kin: float) -> void:
	max_hp += extra_hp - druid_claim_hp
	hp = clampf(hp + maxf(0.0, extra_hp - druid_claim_hp), 0.0, max_hp)
	attack_damage += extra_kin - druid_claim_kin
	druid_claim_hp = extra_hp
	druid_claim_kin = extra_kin

func druid_focus(c, target) -> void:
	var e: AbilityData = c.abilities.E
	var duration := float(e.duration)
	druid_focus_target = target
	druid_focus_until = Game.match_time + duration
	druid_focus_bonus = e.brood_focus_pct
	druid_focus_speed = e.move_speed_pct
	druid_trample = kind == "melee" and e.brood_trample
	druid_trample_slow = e.slow_pct
	druid_splash_pct = e.brood_splash_pct
	druid_splash_radius = e.radius
	if kind == "cannon":
		grant_shield(e.brood_shield + e.brood_shield_ratio * c.ability_power, duration, c)
	attack_target = target

func _tick_status(delta: float) -> bool:
	if has_meta("swarm_hidden") and (not is_instance_valid(Game.synergies) or not Game.synergies.has_mark(self, "hidden_swarm")):
		stealthed = false
		remove_meta("swarm_hidden")
	if druid_buff_until > 0.0 and druid_buff_until <= Game.match_time:
		max_hp -= druid_buff_hp
		hp = minf(hp, max_hp)
		druid_buff_hp = 0.0
		druid_buff_kin = 0.0
		druid_buff_as = 0.0
		druid_iron_herd = false
		druid_hornet_sting = false
		druid_buff_until = 0.0
	if druid_claim_until > 0.0 and (not is_instance_valid(druid_claim_owner) or not druid_claim_owner.alive or Game.match_time >= druid_claim_until):
		druid_claim_owner = null
		druid_claim_until = 0.0
		_set_druid_claim_stats(0.0, 0.0)
		set_lane(DroneDruidKit.nearest_team_lane(team, global_position))
		attack_target = null
	return super._tick_status(delta)

func _trample_ready(target) -> bool:
	_refresh_grid()
	# The crowd grid is built once per frame. Pad melee reach by a cell for
	# movement since then, and check current orders and range before counting.
	var p: Vector3 = target.global_position
	var reach: float = target.radius + radius + attack_range + SPREAD_CELL
	var attackers := 0
	if _grid_native:
		for m in Game._walk_native.crowd_within(p, reach):
			if m.alive and m.team == team and m.kind == "melee" and m.attack_target == target and m.in_attack_range(target):
				attackers += 1
		return attackers >= 3
	for x in range(floori((p.x - reach) / SPREAD_CELL), floori((p.x + reach) / SPREAD_CELL) + 1):
		for z in range(floori((p.z - reach) / SPREAD_CELL), floori((p.z + reach) / SPREAD_CELL) + 1):
			var cell = _grid.get(Vector2i(x, z))
			if cell == null:
				continue
			for m in cell:
				if is_instance_valid(m) and m.alive and m.team == team and m.kind == "melee" and m.attack_target == target and m.in_attack_range(target):
					attackers += 1
					if attackers == 3:
						return true
	return false


func _druid_orders() -> bool:
	if druid_focus_until > 0.0:
		if Game.match_time < druid_focus_until and is_instance_valid(druid_focus_target) and druid_focus_target.alive and druid_focus_target.targetable and Game.can_see(team, druid_focus_target) and (is_instance_valid(druid_claim_owner) or lane == null or maxf(lane.distance_to(global_position), lane.distance_to(druid_focus_target.global_position)) <= 12.0):
			attack_target = druid_focus_target
			attack_target.set_meta("druid_focus_end", Game.match_time + 0.2)
			if druid_trample and in_attack_range(attack_target) and _trample_ready(attack_target):
				attack_target.apply_slow(druid_trample_slow, 0.25)
			return true
		attack_target = null
		druid_focus_target = null
		druid_focus_until = 0.0
	if is_instance_valid(druid_claim_owner):
		var target = druid_claim_owner.attack_target
		if not is_instance_valid(target) or not target.alive or not target.targetable or not Game.can_see(team, target):
			target = _pick_target()
		attack_target = target
		if target == null:
			var behind: Vector3 = -druid_claim_owner.global_transform.basis.z.normalized()
			move_target = walk_destination(druid_claim_owner.global_position + behind * 2.0)
		return true
	return false

func current_move_speed() -> float:
	# Asked every frame for every minion: most have nothing that changes it.
	var now := Game.match_time
	if slow_time <= 0.0 and haste_time <= 0.0 and root_until <= now and druid_claim_owner == null and proximity_slows.is_empty() \
			and druid_tended_until <= now and druid_focus_until <= now:
		return move_speed * 1.3 if PrismKoiCamp.current_at(team, global_position) else move_speed
	var speed := super.current_move_speed()
	# Commandeered cannons walk at The Drone Druid's speed, still scaled by
	# their own slows, roots and haste (super already returns 0 when rooted).
	if is_instance_valid(druid_claim_owner):
		speed = druid_claim_owner.current_move_speed() * speed / maxf(move_speed, 0.01)
	if Game.match_time < druid_tended_until:
		speed *= 1.0 + druid_tended_speed
	if Game.match_time < druid_focus_until:
		speed *= 1.0 + druid_focus_speed
	return speed

func current_attack_speed() -> float:
	return super.current_attack_speed() * (1.0 + druid_buff_as)

func _attack_damage_against(t) -> float:
	var amount := super._attack_damage_against(t) + druid_buff_kin
	if Game.match_time < druid_focus_until and (t == druid_focus_target or kind == "cannon"):
		amount *= 1.0 + druid_focus_bonus
	return amount

func _modified_damage(amount: float, src) -> float:
	amount = super._modified_damage(amount, src)
	if Game.match_time < druid_guard_until and src != null and is_instance_valid(src) and src.counts_as_voyager() and src.team != team:
		amount *= 1.0 - druid_guard_pct
	return amount

func _incoming_kind_mult(damage_kind: int) -> float:
	return super._incoming_kind_mult(damage_kind) * (1.0 - druid_damage_cut if druid_iron_herd else 1.0)

func _on_attack_landed(t, amount: float) -> void:
	if amount <= 0.0 or not is_instance_valid(t):
		return
	if has_meta("garden_radius"):
		LoreBondsC.garden_hit(self, t)
	if druid_hornet_sting and t.counts_as_voyager():
		t.apply_slow(druid_sting_slow, 1.0)
	if kind == "caster" and t == druid_focus_target and Game.match_time < druid_focus_until:
		for other in Game.visible_enemies_near(team, t.global_position, druid_splash_radius):
			if other != t and other.team != Game.TEAM_NEUTRAL and (other.counts_as_voyager() or other is Minion) \
					and Game.flat_dist(t.global_position, other.global_position) <= druid_splash_radius:
				other.take_damage(_attack_damage_against(t) * druid_splash_pct, self, attack_damage_type)


func configure(k: String, t: int) -> void:
	kind = k
	team = t
	lane_dir = 1.0 if t == Game.TEAM_BLUE else -1.0
	sight_radius = 7.0
	unit_name = k.capitalize() + " Minion"
	match k:
		"melee":
			max_hp = 455.0
			attack_damage = 12.0
			attack_range = 0.4
			attack_speed = 0.94
			projectile_speed = 0.0
			move_speed = 3.2
			radius = 0.45
			gold_value = 21
			xp_value = 60
		"caster":
			max_hp = 290.0
			attack_damage = 23.0
			attack_range = 4.5
			attack_speed = 0.5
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
			attack_speed = 0.53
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
	look = SUPER_LOOK
	max_hp *= hp_mult
	hp = max_hp
	attack_damage *= dmg_mult
	unit_name = "Super " + unit_name
	gold_value = int(gold_value * 1.5)


## Reinforced Wave team buff: tougher and harder-hitting, and a touch larger
## so the wave reads as reinforced. Call before the minion enters the tree.
func reinforce(hp_mult: float, dmg_mult: float) -> void:
	is_reinforced = true
	max_hp *= hp_mult
	hp = max_hp
	attack_damage *= dmg_mult
	radius *= 1.12


## The look of a wave that comes out at match time `t`
## (ModeRules.minion_look_seconds).
static func look_at_time(t: float) -> int:
	var out := 0
	for at in Game.mode_rules().minion_look_seconds:
		if t >= at:
			out += 1
	return mini(out, SUPER_LOOK - 1)


func _build_visual() -> void:
	# Model per kind (bulwark, lancet, siege crawler): see visuals/npc_models.gd.
	var model := NpcModels.lane_creep(kind, team_color, look)
	model.scale = Vector3.ONE * radius
	# Lit Hull: minions wear the fleet paint; the team reads from this lit
	# ground ring (solid blue, notched red, dashed green) and their glow.
	model.add_child(NpcLook.minion_ring(team, team_color))
	add_child(model)


# Visual only: spark on each hit, a burst on death (see visuals/npc_fx.gd).
func _on_damaged(amount: float, _source) -> void:
	if hp <= 0.0:
		_last_hit = amount
	NpcFx.hit(get_parent(), global_position, team_color, radius)


func _on_death(killer) -> void:
	if Game._walk != null and not puppet:
		Game._walk.crowd_drop(self)
	if is_instance_valid(stow_rider) and stow_rider.stow_carrier == self:
		StowawayKit.leave(stow_rider, true)
	# Online clients learn of the death from this event (their puppets
	# never die): FxDirector.play draws it, core/audio.gd sounds it.
	if not puppet:
		death_how = MinionDeath.read(self, killer, _last_hit)
	Game.emit_fx("creep_died", self, global_position, {"kind": kind, "radius": radius, "look": look, "how": death_how})
	show_death()
	super(killer)


## The attack fires: offline the model strikes here; online the server's
## "attack" event calls play_strike() (FxDirector.play).
func _release_attack(t) -> void:
	super(t)
	play_strike()


## Visual only: the model's strike (melee lunge, caster cast, cannon recoil).
func play_strike() -> void:
	unpark()  # the flash belongs where it stands now
	var a := CreepAnim.of(self)
	if a != null:
		a.strike()


var _death_shown := false
## What the killing hit was (MinionDeath.read; online from the server's event),
## and the health it took. Looks only.
var death_how := {}
var _last_hit := 0.0


## Visual only: the death burst, and the model collapsing where it fell
## (it outlives the unit for a moment). Shown once.
func show_death() -> void:
	if _death_shown or not Game.presentation:
		return
	_death_shown = true
	unpark()
	var world := get_parent()
	NpcFx.death(world, global_position, kind, team_color, radius)
	var a := CreepAnim.of(self)
	if a != null and world != null and is_visible_in_tree():
		# Nobody watches one fall out of view.
		a.die_in(world, {} if Offstage.away(global_position) and Offstage.in_match(self) else death_how)


## Its model, bar and status signs while it walks out of view: [node, its own
## transform] each, or empty. They stay where they were, so moving the minion
## doesn't move some 25 nodes with it. Presentation only.
var _parked: Array = []
## Its model's animators (CreepAnim, NpcModels.Rig), which stop while it is
## parked, and for how long they have (seconds).
var _stopped: Array = []
var _stopped_for := 0.0


## Unit._process, less what a minion never needs: there are some 80 of them.
func _process(delta: float) -> void:
	var away := false
	if Game.presentation:
		# Its animators, stopped or started in this frame, miss it too.
		_stopped_for += delta
		away = Offstage.away(global_position)
		if not away or not Offstage.in_match(self):
			if not _parked.is_empty():
				unpark()
		elif _parked.is_empty():
			_park()
			_stopped_for = delta
	if not puppet and not Game.game_over:
		_settled = false
		_simulate(delta)
		if not _settled and alive and move_speed > 0.0 and not knocked:
			_collide_with_units(delta)
			_push_out_of_rocks()
			if not Game.team_doors.is_empty():
				TeamDoors.stop(self)
	if Game.presentation and _apply_fog() and not away:
		_update_bar()


func _park() -> void:
	for n in get_children():
		if n is Node3D and not n.top_level:
			_parked.append([n, n.transform])
			n.top_level = true
	Offstage.parked[self] = Offstage.ground(global_position)
	var a := CreepAnim.of(self)
	if a != null:
		for n: Node in [a, a.get_parent()]:
			if n.is_processing():
				_stopped.append(n)
				n.set_process(false)


## The model is back on the minion. Called when it comes into view, when the
## view reaches it or the spot it was left at (Offstage), and before anything
## that uses the model.
func unpark() -> void:
	if _parked.is_empty():
		return
	for row in _parked:
		if is_instance_valid(row[0]) and row[0].get_parent() == self:
			row[0].top_level = false
			row[0].transform = row[1]
	_parked.clear()
	Offstage.parked.erase(self)
	for n in _stopped:
		if is_instance_valid(n):
			n.rested(_stopped_for)
			n.set_process(true)
	_stopped.clear()


func _exit_tree() -> void:
	unpark()
	super()


func _collide_with_units(delta: float) -> void:
	if in_stasis():
		return
	var push: Vector2
	var walk = null if puppet else Game.walk_kernel()
	if walk != null:
		_refresh_grid()
		if walk.crowd(self, radius, delta) == NATIVE_DONE:
			return
		push = walk.crowd_push()
		if push.x == INF:
			push = crowd_push(self)
	else:
		push = crowd_push(self)
	var p := global_position
	for c in _voyagers:
		if not is_instance_valid(c):
			continue
		# Read live positions, even if a Voyager moved since the grid was
		# built. Only overlapping pairs need visibility and channel checks.
		var at: Vector3 = c.global_position
		if Vector2(p.x - at.x, p.z - at.z).length() >= (radius + c.radius) * SPREAD_FILL:
			continue
		if collides_with_minions(c) and (c.team == team or Game.can_see(team, c)):
			# An anchored Voyager doesn't budge: the minion steps all the way out.
			push += _pair_push(self, c, 1.0 if voyager_anchored(c) else 1.0 - VOYAGER_SHARE)
	apply_crowd_push(self, push, delta)


## Whether Voyager `c` bumps minions right now: not while dashing, leaping,
## knocked, in stasis, ghosted (ghost_time: shots and units pass through) or
## stealthed (minions shuffling round an empty spot would give it away), nor
## while riding inside one (Stowaway's Stow). Coupler never does (Right Of Way).
static func collides_with_minions(c) -> bool:
	return c.alive and c.scatter_time <= 0.0 and not c.knocked and not c.dashing and c.jump_time <= 0.0 \
		and c.ghost_time <= 0.0 and c.veil_time <= 0.0 and not c.stealthed and not c.in_stasis() and c.stow_left <= 0.0 \
		and not RightOfWay.owns(c)


## Whether Voyager `c` is held in place (recalling, channeling, winding up
## Transfer Orbit, rooted or stunned): minions bump off it without moving it.
static func voyager_anchored(c) -> bool:
	return c.is_recalling() or c.is_channeling() or c.is_beam_channeling() or c.orbit_windup > 0.0 \
		or c.is_rooted() or c.is_stunned()


## How far `u` should move (on the ground plane) to get out of the minions it
## overlaps: half the overlap from each minion for a minion, VOYAGER_SHARE of
## it for a Voyager. Before easing and capping (see apply_crowd_push).
static func crowd_push(u) -> Vector2:
	var is_minion: bool = u is Minion
	var share := 0.5 if is_minion else VOYAGER_SHARE
	if u.puppet:
		return _puppet_push(u, is_minion, share)
	_refresh_grid()
	var p: Vector3 = u.global_position
	if _grid_native:
		var near := Vector2.ZERO
		for o in Game._walk_native.crowd_near(u, u.radius):
			if o.alive and (is_minion or o.team == u.team or u.can_bump_enemy_wave(o.team)):
				near += _pair_push(u, o, share)
		return near
	var cx := floori(p.x / SPREAD_CELL)
	var cz := floori(p.z / SPREAD_CELL)
	var push := Vector2.ZERO
	for gx in range(cx - 1, cx + 2):
		for gz in range(cz - 1, cz + 2):
			var cell = _grid.get(Vector2i(gx, gz))
			if cell == null:
				continue
			for o in cell:
				if o == u or not is_instance_valid(o) or not o.alive:
					continue
				# A Voyager hidden from an enemy minion's team (fog, brush)
				# passes it untouched, so the wave never shows where it is.
				if not is_minion and o.team != u.team and not u.can_bump_enemy_wave(o.team):
					continue
				push += _pair_push(u, o, share)
	return push


## crowd_push online, where only the player's own Voyager asks and nothing else
## needs the crowd sorted into squares: one look at the minions the server shows.
static func _puppet_push(u, is_minion: bool, share: float) -> Vector2:
	var p: Vector3 = u.global_position
	var push := Vector2.ZERO
	for o in Game.units:
		if not is_instance_valid(o) or not o is Minion or o == u:
			continue
		var op: Vector3 = o.global_position
		if absf(op.x - p.x) > SPREAD_CELL or absf(op.z - p.z) > SPREAD_CELL:
			continue
		if not o.alive or not o.puppet or o.is_queued_for_deletion() or not o.get_meta("net_seen", false):
			continue
		if not is_minion and o.team != u.team and not u.can_bump_enemy_wave(o.team):
			continue
		push += _pair_push(u, o, share)
	return push


## `share` of the overlap between `u` and `o`, pointing away from `o`.
static func _pair_push(u, o, share: float) -> Vector2:
	var p: Vector3 = u.global_position
	var op: Vector3 = o.global_position
	var d := Vector2(p.x - op.x, p.z - op.z)
	var want: float = (u.radius + o.radius) * SPREAD_FILL
	var dl := d.length()
	if dl >= want:
		return Vector2.ZERO
	if u.team == o.team and not Game.clouds.is_empty() and (u is Champion or o is Champion):
		var voyager = u if u is Champion else o
		var pos: Vector3 = voyager.global_position
		# Observer-independent: a hidden ward must never change how allies move.
		if voyager.cloud_exposed_until <= Game.match_time and SightBlockers.current().cloud_at(Vector2(pos.x, pos.z)) >= 0:
			return Vector2.ZERO
	var n: Vector2
	if dl > 0.001:
		n = d / dl
	else:
		# Exactly on top of each other: split along a fixed direction picked
		# from the pair's ids, opposite for each.
		var a: int = u.get_meta("net_id", u.get_instance_id())
		var b: int = o.get_meta("net_id", o.get_instance_id())
		var ang := float((a ^ b) % 628) * 0.01
		n = Vector2(cos(ang), sin(ang))
		if a < b:
			n = -n
	return n * (want - dl) * share


## Moves `u` by `push`, eased in, capped and slid past rocks and lane walls.
static func apply_crowd_push(u, push: Vector2, delta: float) -> void:
	if push == Vector2.ZERO or delta <= 0.0:
		return
	push *= minf(1.0, SPREAD_RATE * delta)
	var cap := SPREAD_MAX_SPEED * delta
	if push.length() > cap:
		push = push.normalized() * cap
	var p: Vector3 = u.global_position
	u.global_position = Game.slide_past_rocks(p, Vector3(p.x + push.x, p.y, p.z + push.y), u.radius)


## Drops the crowd lookup's references to this match's units, so freed
## minions and Voyagers aren't held until the next match's first refresh.
static func release_world() -> void:
	_grid.clear()
	_voyagers.clear()
	_grid_frame = -1


## Buckets every live minion by SPREAD_CELL square and lists the Voyagers
## that collide, once per frame.
static func _refresh_grid() -> void:
	var f := Engine.get_process_frames()
	if f == _grid_frame:
		return
	_grid_frame = f
	_grid.clear()
	_voyagers.clear()
	var walk = Game.walk_kernel()
	_grid_native = walk != null
	if _grid_native:
		_fill_native_crowd(walk)
		return
	for u in Game.units:
		if not is_instance_valid(u) or u.puppet:
			continue
		if u is Champion:
			if collides_with_minions(u):
				_voyagers.append(u)
		elif u is Minion and u.alive:
			var k := Vector2i(floori(u.global_position.x / SPREAD_CELL), floori(u.global_position.z / SPREAD_CELL))
			var cell = _grid.get(k)
			if cell == null:
				_grid[k] = [u]
			else:
				cell.append(u)


## _refresh_grid for the C++ kernel, which buckets the minions itself.
static func _fill_native_crowd(walk) -> void:
	var minions := []
	var minion_radii := PackedFloat64Array()
	var voyager_radii := PackedFloat64Array()
	for u in Game.units:
		if not is_instance_valid(u) or u.puppet:
			continue
		if u is Minion:
			if u.alive:
				minions.append(u)
				minion_radii.append(u.radius)
		elif u is Champion and collides_with_minions(u):
			_voyagers.append(u)
			voyager_radii.append(u.radius)
	walk.set_crowd(minions, minion_radii, _voyagers, voyager_radii)


## False for the kinds built on this one, which may think or walk their own way
## (SiegeWalker, AlliedHauler): their updates stay in GDScript.
var _plain: bool = get_script().get_global_name() == &"Minion"
## The C++ step has pushed it out of the crowd and the rocks this frame.
var _settled := false
## LaneKernel's answers.
const STEP_SETTLED := 2
const STEP_STOOD := 4
const STEP_ROUTED := 8
const STEP_NEAR := 16
const STEP_WALKED := 32


func _even_side() -> float:
	return 1.0 if lane == null or (team == lane.team_a) != (lane_z > 0.0) else -1.0


func _act(delta: float) -> void:
	if not _quick_act(delta):
		super(delta)


## Most frames of most minions in one call to the C++ add-on: walking up the
## lane with nobody to fight, or fighting the target it has. It does what
## _think, _tick_combat, _collide_with_units and _push_out_of_rocks do, to the
## last bit. False, with nothing changed, when this frame holds anything else:
## a look for targets, a shot, a way round a wall or a tower, orders of The
## Drone Druid. Then those functions run.
func _quick_act(delta: float) -> bool:
	var look_in := _retarget_time - delta
	if look_in <= 0.0 or not _plain or lane == null or lane.native == null or druid_focus_until > 0.0 or druid_claim_owner != null \
			or scatter_time > 0.0 or _route_point != null or not _blast_path.is_empty() or not Game.team_doors.is_empty():
		return false
	var walk = Game.walk_kernel()
	if walk == null:
		return false
	# The first minion of a frame sorts the crowd, after its own step.
	var crowd := _grid_native and _grid_frame == Engine.get_process_frames()
	# Unit._route_aim.
	var walls: bool = Game.walls != null
	var age := _route_age + delta
	var goal = _route_goal if walls else null
	var regroup := maxf(0.0, _regroup_left - delta)
	var did: int
	if attack_target == null:
		if _windup_left >= 0.0:
			return false
		did = lane.native.march(self, lane._from_a(team), lane_z, LANE_LOOKAHEAD, radius, current_move_speed() * delta, _even_side(),
				goal, age >= ROUTE_RECHECK, crowd, delta, walk)
		if did == 0:
			return false
		_chase_from = null
		move_target = lane.native.goal()
	else:
		var foe = attack_target
		if not is_instance_valid(foe) or not foe.alive or not foe.targetable or not Game.can_see(team, foe):
			return false
		var winding := _windup_left >= 0.0
		if winding and _windup_left - delta <= 0.0:
			return false
		var from := global_position
		did = lane.native.fight(self, foe, attack_range + attack_reach_bonus() + radius + foe.radius,
				-1.0 if foe.is_structure else lane.width * 0.5 + leash_margin, -1.0 if regroup > 0.0 else chase_limit,
				from if _chase_from == null else _chase_from, winding, radius, current_move_speed() * delta, _even_side(),
				goal, age >= ROUTE_RECHECK, crowd, delta, walk)
		if did == 0:
			return false
		if _chase_from == null:
			_chase_from = from
		if winding:
			_windup_left -= delta
		elif did & STEP_NEAR and _attack_cooldown <= 0.0 and attack_ready(foe):
			var period := 1.0 / current_attack_speed()
			_windup_left = period * windup_fraction
			_attack_cooldown = period
	if did & STEP_ROUTED:
		_route_age = 0.0
		_route_goal = lane.native.routed_to()
	elif walls and did & STEP_WALKED:
		_route_age = age
	if did & STEP_WALKED and did & STEP_STOOD == 0:
		_bypass_version = -1
	_retarget_time = look_in
	_regroup_left = regroup
	_settled = did & STEP_SETTLED != 0
	return true


func _think(delta: float) -> void:
	if _druid_orders():
		return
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
		var guard = _core_guard_target()
		if guard != null:
			move_target = guard.global_position
		elif lane != null:
			move_target = _lane_walk_point()
		else:
			move_target = Vector3(global_position.x + lane_dir * 4.0, 0.0, lane_z)
	elif _chase_from == null:
		_chase_from = global_position


## In the enemy base past its lane's end, while the enemy core is still
## protected: the nearest standing structure the core waits on (its core
## towers), so the wave walks over and kills both before it turns on the
## core instead of idling beside a core it can't hurt. Null otherwise.
func _core_guard_target():
	if lane == null:
		return null
	if lane.team_progress(team, global_position) < lane.length() - 3.0:
		return null
	var info = Game.map_info.get(lane.enemy_of(team))
	if not (info is Dictionary):
		return null
	var core = info.get("core")
	if not is_instance_valid(core) or not core.alive or core.targetable or not (core.prerequisite is Array):
		return null
	var best = null
	var best_d := INF
	for s in core.prerequisite:
		if is_instance_valid(s) and s.alive and s.targetable:
			var d: float = Game.flat_dist(global_position, s.global_position)
			if d < best_d:
				best_d = d
				best = s
	return best


## Whether it may go on fighting (or start fighting) `e` without leaving
## its lane: `e` stands within the leash, the chase hasn't run past
## `chase_limit`, and the minion itself hasn't been pushed out of the lane.
## A target already in attack range is always fine while the minion is in
## its lane, and structures are always fine (some stand off the lane's ends).
func _may_fight(e) -> bool:
	if lane == null or e.is_structure or is_instance_valid(druid_claim_owner):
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
	if lane.native != null:
		var walk = Game.walk_kernel()
		if walk != null:
			return lane.native.walk_point(global_position, lane._from_a(team), lane_z, LANE_LOOKAHEAD, radius, walk)
	var end: float = lane.length()
	var ts: float = lane.team_progress(team, global_position)
	var off: float = lane.distance_to(global_position)
	var ahead := clampf(LANE_LOOKAHEAD - off, 1.0, LANE_LOOKAHEAD)
	if ts + ahead >= end:
		var d: Vector3 = lane.team_dir(team, end)
		var last: Vector3 = lane.team_point(team, end)
		return last + d * 6.0 + lane.normal_at(lane.progress(last)) * lane_z
	var target: Vector3 = lane.team_point(team, ts + ahead)
	target += lane.normal_at(lane.progress(target)) * lane_z
	# A moving look-ahead point is not an order to stop at the near rim.
	# Look beyond a tower before the destination solver pushes it sideways.
	if Game.near_structure(target, radius + 0.55):
		target = lane.team_point(team, ts + ahead + 4.5)
		target += lane.normal_at(lane.progress(target)) * lane_z
	return target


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
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.team == team:
			if Game.flat_dist(u.global_position, p) <= 9.0:
				return true
	return false


## How see-through a hurt minion's bar gets behind a Voyager's plate or body.
const BAR_BACK := 0.65
## Frames between two looks at whether a Voyager is in front.
const BAR_LOOK_EVERY := 6
var _bar_back := false


## Hide healthy bars unless a shield or a last-hit cue needs to be seen.
func _update_bar() -> void:
	if _bar_root == null:
		return
	_bar_root.visible = shield > 0.0 or hp < max_hp * 0.995 or _show_last_hit()
	if not _bar_root.visible:
		return
	super._update_bar()
	if (Engine.get_process_frames() + get_instance_id()) % BAR_LOOK_EVERY != 0:
		return
	var back := _behind_voyager()
	if back != _bar_back:
		_bar_back = back
		for part in _bar_root.get_children():
			(part as GeometryInstance3D).transparency = BAR_BACK if back else 0.0


func _behind_voyager() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or PlateStack.screen_rects.is_empty():
		return false
	var at := cam.unproject_position(_bar_root.global_position)
	for r in PlateStack.screen_rects:
		if r.has_point(at):
			return true
	return false


## The helper highlights enemies the player's next auto-attack would kill.
func _show_last_hit() -> bool:
	if not Game.last_hit_helper:
		return false
	var p = Game.player
	if not is_instance_valid(p) or p.team == team:
		return false
	return hp <= p.damage_after_resist(p.attack_damage + p.bonus_next_attack, self, p.attack_damage_type)


func _bar_color() -> Color:
	return Color.WHITE if _show_last_hit() else super._bar_color()
