class_name Pet
extends Unit
## A champion's pet (Goobler's Pickler): a real unit that follows its owner,
## joins the owner's fights and is sent in by the owner's abilities. Its brain
## runs here in the simulation, so it plays the same for a player, a bot and
## online. Each frame it takes the first rule that applies:
##   1. owner dead, or itself down: nothing (it reboots after a while);
##   2. farther than warp_range from the owner (a recall, a teleport): warp
##      to the owner's side;
##   3. farther than leash_range: drop everything and run back until within
##      return_range;
##   4. commanded (pet_leap): chase and ram that target;
##   5. guard: ram an enemy champion that hit the owner in the last
##      guard_window seconds and is within guard_range;
##   6. assist: ram whatever the owner attacked in the last assist_window
##      seconds;
##   7. heel: trail just behind the owner.
## It never starts a fight on its own. Killing it pays its gold_value to the
## killer (no XP, not a champion kill); it reboots at the owner's side after
## respawn_time, minus the owner's pet_heel ranks. Its hits count as the
## owner's for on-hit item effects, relics and Binary Lock. Numbers live in
## PetData (ChampionData.pet), changed by talents' pet_mods.

const LEAP_SPEED := 16.0
## The leap still hits a target that ran this far (m) out of ram range in the air.
const LEAP_SLACK := 3.0
const HEEL_SPEED := 18.0
const STAT_SYNC := 0.25
## Health per second at the fountain, as a share of max health.
const FOUNTAIN_HEAL := 0.2

var owner_champ = null
var data: PetData
## Online client: the owner's net id, until the owner puppet is found.
var owner_net_id := -1
## Seconds until a downed pet reboots (0 while up or while the owner is dead).
var respawn_left := 0.0
## Set while the owner is dead: the pet comes back when the owner does.
var powered_down := false

# Abilities on the pet (see AbilityData pet_* kinds).
var frenzy_time := 0.0
var frenzy_ability: AbilityData = null
var grow_time := 0.0
var grow_ability: AbilityData = null
var size_scale := 1.0
var model: ChampionModel = null

var _command_target = null
var _command_time := 0.0
var _returning := false
var _leap_target = null
var _leap_ability: AbilityData = null
var _leap_crouch := -1.0
var _leaping := false
## pet_leap's second ram: [target, damage, ability, seconds left].
var _pending_ram: Array = []
var _grow_windup := -1.0
var _grow_pending: AbilityData = null
## Enemy champions already stunned by this Red Giant.
var _grow_stunned := {}
var _sync_left := 0.0
## The pet_mods of the owner's talents added up, and the hash of the picks
## they are from (value() reads them several times a frame).
var _mods := {}
var _mods_picks := 0
var _last_pos := Vector3.ZERO
var _speed := 0.0


## Ties the pet to `owner` and its PetData. Call before adding it to the tree.
func setup(owner, d: PetData) -> void:
	owner_champ = owner
	data = d
	team = owner.team
	is_pet = true
	unit_name = d.display_name
	radius = d.radius
	attack_range = d.attack_range
	sight_radius = d.sight_radius
	projectile_speed = 0.0
	windup_fraction = 0.3
	gold_value = d.gold_value
	bar_width = 0.7
	bar_height_offset = radius * 2.6 + 0.6
	sync_stats()
	hp = max_hp


## Online client: a puppet of a pet on the server, owned by the champion with
## net id `owner_id` (linked once that puppet exists).
func setup_puppet(t: int, d: PetData, owner_id: int) -> void:
	data = d
	team = t
	is_pet = true
	owner_net_id = owner_id
	unit_name = d.display_name
	radius = d.radius
	attack_range = d.attack_range
	sight_radius = d.sight_radius
	gold_value = d.gold_value
	max_hp = d.max_hp
	hp = max_hp
	move_speed = 3.8
	bar_width = 0.7
	bar_height_offset = radius * 2.6 + 0.6


## PetData `field` plus the owner's talents' pet_mods.
func value(field: String) -> float:
	if data == null or not (field in data):
		return 0.0
	var v := float(data.get(field))
	if is_instance_valid(owner_champ) and owner_champ is Champion:
		var picks: int = owner_champ.talent_picks.hash()
		if picks != _mods_picks:
			_mods_picks = picks
			_mods.clear()
			for opt in owner_champ.picked_talents():
				for f in opt.pet_mods:
					_mods[f] = _mods.get(f, 0.0) + float(opt.pet_mods[f])
		v += _mods.get(field, 0.0)
	return v


## Copies the owner's level, items and talents into the pet's stats.
func sync_stats() -> void:
	var o = owner_champ
	if o == null or not is_instance_valid(o) or data == null:
		return
	var lv := float(o.level - 1)
	var new_max := (value("max_hp") + value("hp_per_level") * lv) * (1.0 + value("hp_mult"))
	if grow_time > 0.0 and grow_ability != null:
		new_max += grow_ability.pet_bonus_hp
	var gained := new_max - max_hp
	max_hp = new_max
	if alive and gained > 0.0:
		hp += gained
	hp = minf(hp, max_hp)
	var bonus_ad: float = o.bonus_attack_damage() if o.has_method("bonus_attack_damage") else 0.0
	attack_damage = value("attack_damage") + value("ad_per_level") * lv + value("bonus_ad_ratio") * bonus_ad + value("ap_ratio") * o.ability_power
	armor = o.armor * value("resist_ratio")
	energy_resist = o.energy_resist * value("resist_ratio")
	armor_pen = o.armor_pen
	energy_pen = o.energy_pen
	attack_speed = o.attack_speed
	move_speed = o.move_speed + value("move_speed_bonus")


func current_attack_speed() -> float:
	var s := super()
	if frenzy_time > 0.0 and frenzy_ability != null:
		s *= 1.0 + frenzy_ability.attack_speed_pct
	return s


func current_move_speed() -> float:
	var s := super()
	if frenzy_time > 0.0 and frenzy_ability != null:
		s *= 1.0 + frenzy_ability.move_speed_pct
	return s


## While big (Red Giant) it can't be slowed.
func apply_slow(pct: float, duration: float) -> void:
	if grow_time > 0.0:
		return
	super(pct, duration)


## Towers hit it for only tower_damage_mult of their damage.
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if source != null and is_instance_valid(source) and source is Tower:
		amount *= value("tower_damage_mult")
	return super(amount, source, kind)


func is_up() -> bool:
	return alive and not powered_down


# ------------------------------------------------------------ simulation

func _simulate(delta: float) -> void:
	var o = owner_champ
	if o == null or not is_instance_valid(o):
		return
	if not alive:
		if not powered_down and o.alive and respawn_left > 0.0:
			respawn_left -= delta
			if respawn_left <= 0.0:
				rebuild(1.0)
		return
	_sync_left -= delta
	if _sync_left <= 0.0:
		_sync_left = STAT_SYNC
		sync_stats()
	if frenzy_time > 0.0:
		frenzy_time = maxf(0.0, frenzy_time - delta)
	if grow_time > 0.0:
		grow_time = maxf(0.0, grow_time - delta)
		if grow_time <= 0.0:
			_end_grow()
	if _grow_windup >= 0.0:
		_grow_windup -= delta
		if _grow_windup < 0.0:
			_begin_grow(_grow_pending)
	if not _pending_ram.is_empty():
		_pending_ram[3] -= delta
		if _pending_ram[3] <= 0.0:
			var r := _pending_ram
			_pending_ram = []
			if _valid_enemy(r[0]):
				ram(r[0], r[1], r[2], false)
	_command_time = maxf(0.0, _command_time - delta)
	if o.has_method("at_fountain") and o.at_fountain() and Game.flat_dist(global_position, o.spawn_point) <= Champion.FOUNTAIN_RADIUS + 2.0:
		hp = minf(max_hp, hp + max_hp * FOUNTAIN_HEAL * delta)
	# Crouching before a leap: it holds still (a stun cancels the leap).
	if _leap_crouch >= 0.0:
		if stun_time > 0.0 or knocked:
			_leap_crouch = -1.0
		else:
			_leap_crouch -= delta
			if _valid_enemy(_leap_target):
				face_point(_leap_target.global_position)
			if _leap_crouch < 0.0:
				_launch_leap()
			return
	super(delta)
	if _leaping and not knocked:
		_leaping = false
		_land_leap()


func _think(_delta: float) -> void:
	var o = owner_champ
	if not o.alive:
		attack_target = null
		move_target = null
		return
	var d := Game.flat_dist(global_position, o.global_position)
	if d > value("warp_range"):
		warp_to_owner()
		return
	if _returning or d > value("leash_range"):
		_returning = d > value("return_range")
		if _returning:
			attack_target = null
			_command_target = null
			_command_time = 0.0
			move_target = o.global_position
			return
	if _command_time > 0.0 and _valid_enemy(_command_target):
		attack_target = _command_target
		return
	var foe = o.get("last_hit_by")
	if _valid_enemy(foe) and foe.counts_as_voyager() and Game.match_time - float(o.last_hit_at) <= value("guard_window") \
			and Game.flat_dist(global_position, foe.global_position) <= value("guard_range"):
		attack_target = foe
		return
	var mark = o.get("last_attack_target")
	if _valid_enemy(mark) and Game.match_time - float(o.last_attack_at) <= value("assist_window"):
		attack_target = mark
		return
	attack_target = null
	move_target = _heel_spot()
	if Game.flat_dist(global_position, move_target) < 0.5:
		move_target = null


func _valid_enemy(t) -> bool:
	return t != null and is_instance_valid(t) and t.alive and t.targetable and t.team != team \
		and not t.is_ward and Game.can_see(team, t)


## Just behind the owner's shoulder.
func _heel_spot() -> Vector3:
	var o = owner_champ
	var back := Vector3(-sin(o.rotation.y), 0.0, -cos(o.rotation.y))
	var side := Vector3(back.z, 0.0, -back.x)
	return o.global_position + back * value("heel_distance") + side * 0.8


func warp_to_owner() -> void:
	global_position = Game.push_out_of_rocks(_heel_spot(), radius)
	attack_target = null
	move_target = null
	_returning = false
	_command_time = 0.0
	knocked = false
	Game.emit_fx("pet_warp", self, null, {})


# ------------------------------------------------------------ hits

func _release_attack(t) -> void:
	super(t)
	if model != null:
		model.on_attack()


## The pet's own attacks land: they count as the owner's hits.
func _on_attack_landed(target, amount: float) -> void:
	_after_ram(target, amount, true)


## Credits the owner with damage the pet deals (on-hit item effects).
func _on_damage_dealt(target, amount: float, kind: int = DMG_KINETIC) -> void:
	var o = owner_champ
	if o != null and is_instance_valid(o) and o.alive:
		# Flagged so Starless items fire only on the owner's own hits.
		if o.inventory != null:
			o.inventory.pet_hit = true
		o._on_damage_dealt(target, amount, kind)
		if o.inventory != null:
			o.inventory.pet_hit = false


## An ability ram (pet_leap): `amount` damage of the ability's type to `t`.
func ram(t, amount: float, a: AbilityData, first := true) -> void:
	if not _valid_enemy(t):
		return
	face_point(t.global_position)
	# A ram is the owner's ability hit, so it can fire pair synergy combos
	# (Landing Party), before its own slow lands.
	if t.is_proc_target(true) and Game.synergies != null and owner_champ != null and is_instance_valid(owner_champ):
		Game.synergies.on_ability_hit(owner_champ, t, a)
	Game.emit_fx("attack", self, null, {"target": t, "ranged": false, "empowered": true, "crit": false})
	var dealt: float = t.take_damage(amount, self, a.damage_type_id() if a != null else DMG_KINETIC)
	if not is_instance_valid(t) or not t.is_proc_target(true):
		return
	if a != null and a.slow_pct > 0.0 and a.slow_duration > 0.0 and t.alive:
		t.apply_slow(a.slow_pct, a.slow_duration)
		t.mark_cc(owner_champ, a.slow_duration, false)
	_after_ram(t, dealt, false, a)
	if first and a != null and a.repeat_share > 0.0:
		_pending_ram = [t, amount * a.repeat_share, a, 0.3]


## What every ram does on top of its damage: Binary Lock, relics, Solar Flare
## and Red Giant.
func _after_ram(t, dealt: float, is_attack: bool, ability: AbilityData = null) -> void:
	var o = owner_champ
	if not is_instance_valid(t) or not t.is_proc_target(true) or not is_instance_valid(o):
		return
	if o.has_method("note_hunt_hit"):
		o.note_hunt_hit(t, true)
	if is_attack and not t.is_structure:
		Relics.on_attack(o, t)
		Relics.on_attack_landed(o, t, dealt)
		ReactorPage.on_attack_landed(o, t, dealt)
	elif not is_attack:
		Relics.on_ability_hit(o, t, ability, dealt)
		ReactorPage.on_ability_hit(o, t, ability, dealt)
	if not t.alive or t.team == team:
		return
	if frenzy_time > 0.0 and frenzy_ability != null and not t.is_structure:
		var f := frenzy_ability
		if f.slow_pct > 0.0 and f.slow_duration > 0.0:
			t.apply_slow(f.slow_pct, f.slow_duration)
			t.mark_cc(o, f.slow_duration, false)
		if f.heal_cut_pct > 0.0 and t.counts_as_voyager() and t.has_method("apply_wounds"):
			t.apply_wounds(f.heal_cut_pct, f.heal_cut_duration)
		if f.owner_heal_share > 0.0 and dealt > 0.0 and o.alive:
			o.heal(dealt * f.owner_heal_share, o)
	if grow_time > 0.0 and grow_ability != null and is_attack and not t.is_structure:
		var g := grow_ability
		if t.counts_as_voyager() and g.stun_duration > 0.0 and not _grow_stunned.has(t):
			_grow_stunned[t] = true
			t.apply_stun(g.stun_duration)
			t.mark_cc(o, g.stun_duration, true)
			Game.emit_fx("stunned", t, null, {"source": self})
		# Rams hit everything around the target too.
		for e in Game.enemies_of(team):
			if e == t or e.is_structure or e.is_ward:
				continue
			if Game.flat_dist(e.global_position, t.global_position) <= g.radius + e.radius:
				e.take_damage(attack_damage, self, attack_damage_type)


# ------------------------------------------------------------ abilities

## pet_leap: crouch, leap at `t`, ram it, then stay on it.
func start_leap(t, a: AbilityData) -> void:
	if not is_up():
		return
	_leap_target = t
	_leap_ability = a
	_leap_crouch = maxf(a.delay, 0.0)
	cancel_attack()
	attack_target = null
	move_target = null
	_returning = false
	if model != null:
		model.on_cast("pet_leap")
	Game.emit_fx("pet_crouch", self, null, {"target": t})


func _launch_leap() -> void:
	if not _valid_enemy(_leap_target):
		return
	var t = _leap_target
	var to: Vector3 = global_position - t.global_position
	to.y = 0.0
	if to.length() < 0.05:
		to = Vector3(1, 0, 0)
	var dest: Vector3 = t.global_position + to.normalized() * (radius + t.radius + 0.2)
	knock_to(dest, LEAP_SPEED, 1.0, false)
	_leaping = true


func _land_leap() -> void:
	var a := _leap_ability
	var t = _leap_target
	_leap_target = null
	_leap_ability = null
	if a == null or not _valid_enemy(t) \
			or Game.flat_dist(global_position, t.global_position) > attack_range + LEAP_SLACK + radius + t.radius:
		return
	var o = owner_champ
	var dmg := AbilityRunner.scaled_damage(o, a)
	ram(t, dmg, a)
	command(t, a.duration)
	if o != null and is_instance_valid(o) and t.counts_as_voyager():
		o.on_ability_hit(t)


## Chase and ram `t` for `seconds` (rule 4).
func command(t, seconds: float) -> void:
	_command_target = t
	_command_time = seconds
	_returning = false


## pet_frenzy on the pet.
func start_frenzy(a: AbilityData) -> void:
	frenzy_ability = a
	frenzy_time = a.duration
	if model != null:
		model.on_cast("pet_frenzy")


## pet_heel: dash back to the owner's side.
func heel_to_owner() -> void:
	_command_time = 0.0
	_command_target = null
	attack_target = null
	_leap_crouch = -1.0
	_leaping = false
	_leap_target = null
	_leap_ability = null
	_returning = false
	knock_to(_heel_spot(), HEEL_SPEED, 1.0, false)


## pet_grow: grows after the ability's wind-up.
func start_grow(a: AbilityData) -> void:
	_grow_pending = a
	_grow_windup = maxf(a.delay, 0.0)
	if model != null:
		model.on_cast("pet_grow")
	Game.emit_fx("pet_rear", self, null, {})


func _begin_grow(a: AbilityData) -> void:
	_grow_windup = -1.0
	if a == null or not alive:
		return
	grow_ability = a
	grow_time = a.duration
	_grow_stunned.clear()
	size_scale = a.pet_scale
	slow_time = 0.0
	sync_stats()


func _end_grow() -> void:
	grow_time = 0.0
	size_scale = 1.0
	sync_stats()
	grow_ability = null


## Accretion: a takedown during Red Giant keeps it going.
func on_owner_takedown() -> void:
	if grow_time > 0.0 and grow_ability != null and grow_ability.refresh_on_takedown > 0.0:
		grow_time = maxf(grow_time, grow_ability.refresh_on_takedown)


# ------------------------------------------------------------ death

## Seconds a downed pet takes to reboot: respawn_time, minus the owner's
## pet_heel ranks.
func reboot_time() -> float:
	var t := value("respawn_time")
	var o = owner_champ
	if o != null and is_instance_valid(o) and o.get("abilities") != null:
		for k in o.abilities:
			var a: AbilityData = o.abilities[k]
			if a.kind == "pet_heel":
				t -= a.pet_respawn_cut_per_rank * o.ability_rank(k)
	return maxf(2.0, t)


func _on_death(_killer) -> void:
	_clear_state()
	visible = false
	targetable = false
	respawn_left = reboot_time()
	if not puppet:
		NpcFx.death(get_parent(), global_position, "melee", team_color, radius)


func _clear_state() -> void:
	attack_target = null
	move_target = null
	_command_time = 0.0
	_command_target = null
	_leap_crouch = -1.0
	_leaping = false
	_pending_ram = []
	_grow_windup = -1.0
	frenzy_time = 0.0
	if grow_time > 0.0:
		_end_grow()
	knocked = false
	stun_time = 0.0
	slow_time = 0.0
	silence_time = 0.0
	burn_time = 0.0
	burn_source = null
	burn_from = null
	_burn_tick = 0.0
	shred_time = 0.0
	shred_stacks = 0
	shred_pct_per = 0.0
	blind_time = 0.0
	sight_cap_time = 0.0
	grounded_time = 0.0
	root_until = 0.0
	airborne_until = 0.0
	jam_time = 0.0
	leash_time = 0.0
	leash_by = null
	taunt_time = 0.0
	taunt_by = null
	drawn_fire_time = 0.0
	drawn_fire_source = null
	mark_time = 0.0
	marked_by = null
	brand_time = 0.0
	hunted_time = 0.0
	hunted_by = null
	flock_time = 0.0
	flock_stacks = 0
	flock_by = null
	marks_time = 0.0
	magnet_time = 0.0
	signal_marks.clear()
	shield = 0.0
	_returning = false


## The owner died: the pet powers down where it stands, with no reward.
func power_down() -> void:
	powered_down = true
	_clear_state()
	alive = false
	visible = false
	targetable = false
	respawn_left = 0.0


## Back at the owner's side with `hp_share` of its health (the owner
## respawned, the reboot finished, or Docking Burn rebuilt it).
func rebuild(hp_share: float) -> void:
	powered_down = false
	alive = true
	targetable = true
	visible = true
	respawn_left = 0.0
	sync_stats()
	hp = max_hp * clampf(hp_share, 0.05, 1.0)
	global_position = Game.push_out_of_rocks(_heel_spot(), radius)
	_last_pos = global_position
	Game.emit_fx("pet_rebuild", self, null, {})


func _shown_when_seen() -> bool:
	return alive


# ------------------------------------------------------------ visuals

func _ready() -> void:
	super()
	_last_pos = global_position


func _build_visual() -> void:
	if data != null and data.model_id != "":
		var path := "res://entities/models/%s.gd" % data.model_id
		if ResourceLoader.exists(path):
			model = load(path).new()
			model.voyager_id = data.model_id
			var tint: Color = owner_champ.data.color_tint if owner_champ != null and owner_champ.get("data") != null else Color.WHITE
			model.setup(tint, team_color)
			add_child(model)
			return
	super()


func _process(delta: float) -> void:
	super(delta)
	if puppet and owner_champ == null and owner_net_id >= 0:
		_find_owner()
	if delta > 0.0:
		_speed = lerpf(_speed, Game.flat_dist(global_position, _last_pos) / delta, 0.3)
	_last_pos = global_position
	if model != null and visible:
		var want := size_scale if not puppet else (1.5 if grow_time > 0.0 else 1.0)
		var s := lerpf(model.scale.x, want, minf(1.0, delta * 6.0))
		model.scale = Vector3.ONE * s
		model.update_state(delta, _speed, maxf(move_speed, 0.1), is_winding_up() or _leap_crouch >= 0.0, stun_time > 0.0)


## Online client: links this puppet to its owner's puppet.
func _find_owner() -> void:
	for u in Game.voyagers:
		if is_instance_valid(u) and u.has_meta("net_id") and int(u.get_meta("net_id")) == owner_net_id:
			owner_champ = u
			u.pet = self
			return
