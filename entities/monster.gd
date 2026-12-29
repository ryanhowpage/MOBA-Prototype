class_name Monster
extends Unit
## A neutral jungle monster. It waits at its spot until someone hurts it or a
## camp-mate, then fights back against whoever hit it. Pulled past its leash
## (or with no target left) it walks home, healing as it goes. Pays gold and
## XP to the champion who kills it (see Game._on_unit_died).

var home := Vector3.ZERO
var leash_radius := 9.0
## The camp it belongs to (entities/jungle_camp.gd); camp-mates aggro together.
var camp = null
## Online puppets: the camp it was first seen at, and whether the server said
## it died (the puppet can outlive that by a moment). See JungleCamp.
var seen_camp = null
var fell := false
var _resetting := false
var _recent_attackers := {}  # Attacker -> last hit on this camp.
var _model_id := "minor_a"
var _lead := false
var koi_flee_until := -1.0
## Per-creature behavior (entities/monster_brains.gd), or null for the default.
var brain = null
## Its camp's data (null on an online puppet): buff and pulse numbers.
var camp_data: CampData = null
## Basic attacks landed since the last pulse (CampData.pulse_every).
var _attacks_since_pulse := 0
## Seconds until a started pulse deals its damage, or -1.
var _pulse_left := -1.0
var _pulse_at := Vector3.ZERO


func configure(d: CampData, lead: bool) -> void:
	team = Game.TEAM_NEUTRAL
	is_monster = true
	unit_name = d.display_name
	_model_id = d.model_id
	_lead = lead
	camp_data = d
	var mult := d.lead_scale if lead else 1.0
	max_hp = d.max_hp * mult
	if d.model_id == "prism_koi":
		max_hp += 35.0 * floorf(Game.match_time / 60.0)
	hp = max_hp
	armor = d.armor
	energy_resist = d.energy_resist
	attack_damage = d.attack_damage * mult
	attack_range = d.attack_range
	attack_speed = d.attack_speed
	move_speed = d.move_speed
	radius = d.radius * (1.25 if lead and mult > 1.0 else 1.0)
	gold_value = int(round(d.gold * mult))
	xp_value = int(round(d.xp * mult))
	leash_radius = d.leash_radius
	projectile_speed = 0.0
	sight_radius = 0.0
	bar_width = 1.0 + radius
	bar_height_offset = radius * 2.4 + 0.6
	brain = MonsterBrains.make(d.model_id)


var _camp_model: Node3D


func prepare_model() -> void:
	var id := model_id()
	_camp_model = NpcModels.jungle(id, _lead and id != "major")
	add_child(_camp_model)


func _build_visual() -> void:
	if _camp_model == null:
		prepare_model()
	_camp_model.scale = Vector3.ONE * radius


## The model id it uses: its camp's override first, else its data's. Fx and
## sounds key off this ("raider", "minor_c"...); online it is sent to clients.
func model_id() -> String:
	# (A Salvage drone is a Monster too, but its `camp` is TeamSystems.)
	if camp is JungleCamp and camp.model_id != "":
		return camp.model_id
	return _model_id


## True while it walks home to heal after losing its fight.
func is_resetting() -> bool:
	return _resetting


## True for the big first monster of its camp.
func is_lead() -> bool:
	return _lead


## Online: a puppet takes its model from the server's snapshot (before it
## enters the tree, so _build_visual builds the right creature).
func set_model(id: String, lead: bool) -> void:
	_model_id = id
	_lead = lead


func _on_death(killer) -> void:
	_grant_buff(killer)
	# Online clients learn of the death from this event (the puppet just
	# leaves the snapshot): FxDirector.play draws it, core/audio.gd sounds it.
	Game.emit_fx("monster_died", self, global_position, {"model": model_id(), "lead": _lead, "radius": radius})
	show_death()
	super(killer)


## The attack fires: offline the model strikes here; online the server's
## "attack" event calls play_strike() (FxDirector.play).
func _release_attack(t) -> void:
	super(t)
	play_strike()


## Visual only: the model's strike (visuals/monster_anim.gd).
func play_strike() -> void:
	var a := MonsterAnim.of(self)
	if a != null:
		a.strike()


var _death_shown := false


## Visual only: the death burst (visuals/npc_fx.gd) and the model collapsing
## where it fell (it outlives the unit for a moment). Shown once.
func show_death() -> void:
	if _death_shown or not Game.presentation:
		return
	_death_shown = true
	if camp_data != null and not is_visible_in_tree():
		return
	var world := get_parent()
	NpcFx.death(world, global_position, model_id(), death_color(), radius)
	var a := MonsterAnim.of(self)
	if a != null and world != null and is_visible_in_tree():
		a.die_in(world)


## The color of its death burst.
func death_color() -> Color:
	return DarkRelay.NEBULA


func _tick_status(delta: float) -> bool:
	if not super(delta):
		return false
	# The pulse warning keeps counting down even when a stun skips _think.
	_tick_pulse(delta)
	return alive


func _think(delta: float) -> void:
	if _resetting:
		_pulse_left = -1.0
		_attacks_since_pulse = 0
	# A creature's own behavior runs first, every frame (walking home too:
	# check is_resetting()); returning true skips the default below.
	if brain != null and brain.think(self, delta):
		return
	if _resetting:
		attack_target = null
		hp = minf(max_hp, hp + max_hp * 0.25 * delta)
		if Game.flat_dist(global_position, home) < 0.5:
			_resetting = false
			hp = max_hp
			move_target = null
		else:
			move_target = home
		return
	var t = attack_target
	var lost: bool = t == null or not is_instance_valid(t) or not t.alive or not t.targetable
	if not lost and Game.flat_dist(t.global_position, home) > leash_radius + 3.0:
		lost = true
	if Game.flat_dist(global_position, home) > leash_radius:
		lost = true
	elif lost:
		var latest := Game.match_time - 3.0
		for u in _recent_attackers.keys():
			if not is_instance_valid(u):
				_recent_attackers.erase(u)
				continue
			if _recent_attackers[u] >= latest and u.alive and u.targetable \
					and u.team != team and Game.flat_dist(u.global_position, home) <= leash_radius:
				latest = _recent_attackers[u]
				attack_target = u
				lost = false
	if lost:
		_recent_attackers.clear()
		if attack_target != null or Game.flat_dist(global_position, home) > 0.5:
			_resetting = true
		attack_target = null
		move_target = null if Game.flat_dist(global_position, home) <= 0.5 else home
		return
	move_target = null


func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if brain is PrismKoiBrain and brain.flee_until > Game.match_time:
		amount *= 0.7
	return super(amount, source, kind)


func _move_toward(target: Vector3, delta: float) -> void:
	var before := global_position
	super(target, delta)
	if brain is PrismKoiBrain and camp is PrismKoiCamp:
		# Knocked out of bounds, the Koi swims back in (its brain aims inside)
		# instead of snapping to the edge; inside, it can't leave.
		var inside: Vector3 = camp.clamp_swim_position(global_position, radius)
		if Game.flat_dist(before, camp.clamp_swim_position(before, radius)) <= 0.05 or Game.flat_dist(global_position, inside) <= 0.3:
			global_position = inside


func _on_damaged(amount: float, source) -> void:
	# The hit burst comes from the "hit" event (visuals/camp_fx.gd).
	if source == null or not is_instance_valid(source) or source.team == team:
		return
	if brain != null and not puppet:
		brain.damaged(self, amount, source)
	if _resetting:
		return
	if camp != null:
		camp.aggro(source)
	else:
		take_aggro(source)


## Starts fighting `u` unless it is already busy with someone.
func take_aggro(u) -> void:
	if _resetting or brain is PrismKoiBrain:
		return
	if is_instance_valid(u):
		_recent_attackers[u] = Game.match_time
	if attack_target == null or not is_instance_valid(attack_target) or not attack_target.alive:
		attack_target = u
		if u != null and camp is JungleCamp:
			Game.emit_fx("monster_aggro", self, global_position, {"model": model_id(), "lead": _lead, "radius": radius})


## A buff camp's lead monster (the Overclock Sentinel) gives its buff to the
## Voyager who killed it, or to the Voyager behind a pet or decoy that did.
func _grant_buff(killer) -> void:
	if puppet or not _lead or camp_data == null or camp_data.buff_id == "":
		return
	var champ = killer if killer != null and is_instance_valid(killer) else null
	if champ != null and not champ.is_champion:
		var owner = champ.get("owner_champ")
		if owner == null:
			owner = champ.get("maker")
		champ = owner if owner != null and is_instance_valid(owner) else null
	if champ != null and champ.is_champion and champ.has_method("grant_camp_buff"):
		champ.grant_camp_buff(camp_data)


## Every CampData.pulse_every landed attacks, the monster starts a ground
## pulse (the Overclock Sentinel's Overclock pulse): its model slams and a
## "sentinel_pulse" event fires now, damage hits everyone hostile within
## pulse_radius after pulse_delay.
func _on_attack_landed(t, dealt: float) -> void:
	super(t, dealt)
	if camp_data == null or camp_data.pulse_every <= 0 or _pulse_left >= 0.0:
		return
	_attacks_since_pulse += 1
	if _attacks_since_pulse >= camp_data.pulse_every:
		_attacks_since_pulse = 0
		_pulse_left = camp_data.pulse_delay
		_pulse_at = global_position
		Game.emit_fx("sentinel_pulse", self, _pulse_at, {"r": camp_data.pulse_radius, "delay": camp_data.pulse_delay, "model": model_id(), "radius": radius})
		var a := SentinelAnim.of_sentinel(self)
		if a != null:
			a.pulse()


func _tick_pulse(delta: float) -> void:
	if _pulse_left < 0.0:
		return
	_pulse_left -= delta
	if _pulse_left > 0.0 and not is_zero_approx(_pulse_left):
		return
	_pulse_left = -1.0
	var dmg := attack_damage * camp_data.pulse_damage_mult
	for u in Game.units.duplicate():
		if not is_instance_valid(u) or not u.alive or not u.targetable or u.team == team or u.is_ward:
			continue
		if Game.flat_dist(u.global_position, _pulse_at) <= camp_data.pulse_radius + u.radius:
			u.take_damage(dmg, self, DMG_KINETIC)
